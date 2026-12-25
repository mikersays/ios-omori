// The C interface between the Swift app and the Butterscotch engine.
// Call every function on the main thread, with the app's OpenGL ES context set.
#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef enum {
    GAME_SHOW,  // A new frame is ready to show.
    GAME_SKIP,  // The room is changing. Keep the frame that is on the screen.
    GAME_ENDED, // The game closed itself.
} GameResult;

/// Loads the game and enters its first room. `framebuffer` receives each frame.
bool game_start(const char *dataPath, const char *savePath, uint32_t framebuffer);
void game_stop(void);

/// Frames per second that the current room asks for.
double game_rate(void);
int game_frame(void);

/// Queues a key change. `key` is a GameMaker (Windows) virtual key code.
void game_key(int key, bool down);

/// Runs one game step and draws it. Sizes are in pixels.
GameResult game_step(int width, int height, float seconds);

void game_suspend_audio(void);
void game_resume_audio(void);

/// Writes the engine's messages to a file.
void game_log_to(const char *path);
void game_log(const char *message);

/// For tests: plays recorded keys from a Butterscotch input file.
void game_play_inputs(const char *path);
/// For tests: logs the room, the player's position, and the number of playing
/// sounds. With `list`, also logs every object in the room.
void game_log_state(bool list);
/// For tests: writes the mixed sound to a file as 32-bit float stereo.
void game_record_sound(const char *path);
