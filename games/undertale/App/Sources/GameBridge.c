// Drives the Butterscotch engine from the iOS app. The start, step, and stop
// sequences follow the engine's Android host, src/android/main.c.
// Copyright of that file: the Butterscotch contributors. License: AGPL-3.0.
#include "GameBridge.h"

#include <errno.h>
#include <math.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

#include <GLES3/gl3.h>

#include "common.h"
#include "data_win.h"
#include "gl/gl_renderer.h"
#include "input_recording.h"
#include "log.h"
#include "ma_audio_system.h"
#include "noop_audio_system.h"
#include "overlay_file_system.h"
#include "runner.h"
#include "stb_ds.h"
#include "utils.h"

static Runner *runner;
static GLuint hostFramebuffer;
static int32_t windowWidth, windowHeight;
static FILE *logFile;
static InputRecording *inputs;
static int inputFrame;

typedef struct {
    int key;
    bool down;
} KeyEvent;
static KeyEvent queue[256];
static int queued;

// MARK: - Log

void platformLog(const logType type, const char *format, va_list arguments) {
    static const char *const prefix[] = {"", "warn: ", "error: ", "debug: "};
    if (!logFile) return;
    fputs(prefix[type], logFile);
    vfprintf(logFile, format, arguments);
    size_t length = strlen(format);
    if (length == 0 || format[length - 1] != '\n') fputc('\n', logFile);
}

void game_log_to(const char *path) {
    if (logFile) fclose(logFile);
    logFile = fopen(path, "w");
    if (logFile) setvbuf(logFile, NULL, _IOLBF, 0);
}

void game_log(const char *message) { logInfo("%s", message); }

// MARK: - Start and stop

static bool getWindowSize(int32_t *width, int32_t *height) {
    if (windowWidth <= 0 || windowHeight <= 0) return false;
    if (width) *width = windowWidth;
    if (height) *height = windowHeight;
    return true;
}

static void setWindowTitle(const char *title) { (void)title; }

bool game_start(const char *dataPath, const char *savePath, uint32_t framebuffer) {
    if (runner) return false;
    if (mkdir(savePath, 0777) != 0 && errno != EEXIST) logError("No save folder: %s", strerror(errno));

    DataWin *data = DataWin_parse(dataPath, (DataWinParserOptions){
        .parseGen8 = true, .parseOptn = true, .parseLang = true, .parseExtn = true, .parseSond = true,
        .parseAgrp = true, .parseSprt = true, .parseBgnd = true, .parsePath = true, .parseScpt = true,
        .parseGlob = true, .parseShdr = true, .parseFont = true, .parseTmln = true, .parseObjt = true,
        .parseRoom = true, .parseTgin = true, .parseTpag = true, .parseCode = true, .parseVari = true,
        .parseFunc = true, .parseStrg = true, .parseTxtr = true, .parseAudo = true,
        .skipLoadingPreciseMasksForNonPreciseSprites = true,
        .loadType = DATAWINLOADTYPE_LOAD_IN_MEMORY_AHEAD_OF_TIME,
    });
    if (!data) {
        logError("The engine cannot read the game data.");
        return false;
    }

    char *folder = safeStrdup(dataPath);
    bsGetDirname(folder);
    OverlayFileSystem *files = OverlayFileSystem_create(folder, savePath);
    free(folder);

    hostFramebuffer = framebuffer;
    VMContext *vm = VM_create(data);
    Renderer *renderer = GLRenderer_create();
    ((GLModernRenderer *)renderer)->hostFramebuffer = framebuffer;
    ((GLRenderer *)renderer)->textureFormat = GL_RGBA;

    AudioSystem *audio = (AudioSystem *)MaAudioSystem_create(data);
    if (!audio) {
        logError("No audio device. The game runs without sound.");
        audio = (AudioSystem *)NoopAudioSystem_create();
    }

    runner = Runner_create(data, vm, renderer, (FileSystem *)files, audio, 0);
    runner->osType = OS_WINDOWS;
    runner->setWindowTitle = setWindowTitle;
    runner->windowHasFocus = NULL;
    runner->getWindowSize = getWindowSize;
    char *arguments[] = {"butterscotch"};
    Runner_setGameArgs(runner, arguments, 1);
    Runner_initFirstRoom(runner);
    queued = 0;
    inputFrame = 0;
    logInfo("Started WAD version %d", data->gen8.wadVersion);
    return true;
}

void game_stop(void) {
    if (!runner) return;
    Runner *old = runner;
    runner = NULL;
    old->audioSystem->vtable->destroy(old->audioSystem);
    old->audioSystem = NULL;
    old->renderer->vtable->destroy(old->renderer);
    DataWin *data = old->dataWin;
    VMContext *vm = old->vmContext;
    Runner_free(old);
    VM_free(vm);
    DataWin_free(data);
}

// MARK: - Input

void game_key(int key, bool down) {
    if (key < 0 || key >= GML_KEY_COUNT || queued == (int)(sizeof queue / sizeof *queue)) return;
    queue[queued++] = (KeyEvent){key, down};
}

/// Applies the queued keys. A key that goes down in this step stays down until
/// the next one, because the game can miss a tap that is shorter than a step.
static void applyKeys(void) {
    bool pressed[GML_KEY_COUNT] = {false};
    int kept = 0;
    for (int i = 0; i < queued; i++) {
        KeyEvent event = queue[i];
        if (pressed[event.key]) {
            queue[kept++] = event;
        } else if (event.down) {
            RunnerKeyboard_onKeyDown(runner->keyboard, event.key);
            pressed[event.key] = true;
        } else {
            RunnerKeyboard_onKeyUp(runner->keyboard, event.key);
        }
    }
    queued = kept;
}

void game_play_inputs(const char *path) {
    inputs = InputRecording_createPlayer(path, NULL);
    inputFrame = 0;
}

// MARK: - Tests

/// miniaudio calls this with the mixed output.
static void recordSound(void *file, float *samples, ma_uint64 frames) {
    fwrite(samples, sizeof(float) * 2, frames, file); // Stereo.
}

void game_record_sound(const char *path) {
    if (!runner) return;
    ma_engine *engine = &((MaAudioSystem *)runner->audioSystem)->engine;
    engine->pProcessUserData = fopen(path, "wb");
    if (engine->pProcessUserData) engine->onProcess = recordSound;
    logInfo("app: records %u Hz, %u channels", ma_engine_get_sample_rate(engine), ma_engine_get_channels(engine));
}

void game_log_state(bool list) {
    if (!runner) return;
    MaAudioSystem *audio = (MaAudioSystem *)runner->audioSystem;
    float x = -1, y = -1;
    for (int i = 0; i < arrlen(runner->instances); i++) {
        Instance *instance = runner->instances[i];
        if (instance->objectIndex < 0 || !instance->active || instance->destroyed) continue;
        const char *name = runner->dataWin->objt.objects[instance->objectIndex].name;
        if (list) logInfo("  %s %g %g", name, instance->x, instance->y);
        if (strcmp(name, "obj_mainchara") == 0) x = instance->x, y = instance->y;
    }
    int playing = 0;
    for (int i = 0; i < MAX_SOUND_INSTANCES; i++) {
        playing += audio->instances[i].active && ma_sound_is_playing(&audio->instances[i].maSound);
    }
    logInfo("TEST STATE frame %d %s player %g,%g, %d sounds", runner->frameCount, runner->currentRoom->name, x, y, playing);
}

// MARK: - Frames

double game_rate(void) {
    if (!runner || !runner->currentRoom || runner->currentRoom->speed == 0) return 30;
    return runner->currentRoom->speed;
}

int game_frame(void) { return runner ? runner->frameCount : 0; }

GameResult game_step(int width, int height, float seconds) {
    if (!runner || runner->shouldExit) return GAME_ENDED;

    RunnerKeyboard_beginFrame(runner->keyboard);
    RunnerMouse_beginFrame(runner->mouse);
    applyKeys();
    if (inputs) InputRecording_processFrame(inputs, runner->keyboard, inputFrame++);

    runner->deltaTime = seconds * 1000000;
    Runner_step(runner);
    runner->audioSystem->vtable->update(runner->audioSystem, seconds);

    windowWidth = width;
    windowHeight = height;
    if (!runner->appSurfaceEnabled) {
        runner->applicationWidth = width;
        runner->applicationHeight = height;
        runner->usingAppSurface = false;
    } else {
        if (runner->applicationWidth <= 0 || runner->applicationHeight <= 0) {
            runner->applicationWidth = (int32_t)runner->dataWin->gen8.defaultWindowWidth;
            runner->applicationHeight = (int32_t)runner->dataWin->gen8.defaultWindowHeight;
        }
        runner->usingAppSurface = true;
    }
    int32_t gameWidth = runner->applicationWidth, gameHeight = runner->applicationHeight;
    runner->freeCamZoom = 1;

    glBindFramebuffer(GL_FRAMEBUFFER, hostFramebuffer);
    glClearColor(0, 0, 0, 1);
    glClear(GL_COLOR_BUFFER_BIT);
    Runner_drawPre(runner, width, height);
    Runner_beginFrame(runner, gameWidth, gameHeight, width, height, width, height);
    Runner_drawViews(runner, gameWidth, gameHeight, false);
    runner->renderer->vtable->endFrameInit(runner->renderer);
    Runner_drawPost(runner, width, height);
    runner->renderer->vtable->endFrameEnd(runner->renderer);
    Runner_drawGUI(runner, width, height, gameWidth, gameHeight);

    // The original runner does not show the frame in which a room change starts.
    bool show = runner->pendingRoom == -1;
    Runner_handlePendingRoomChange(runner);
    return show ? GAME_SHOW : GAME_SKIP;
}

void game_suspend_audio(void) {
    if (runner) runner->audioSystem->vtable->suspend(runner->audioSystem);
}

void game_resume_audio(void) {
    if (runner) runner->audioSystem->vtable->resume(runner->audioSystem);
}
