// Compiles the engine's audio with a playback-only device.
//
// By default, miniaudio selects an iOS session that can also record. That
// session can run at 8,000 Hz, which makes the music dull. The app sets up the
// session itself, so this file gives miniaudio a context that leaves it alone.
#define STB_VORBIS_HEADER_ONLY
#include "stb_vorbis.c"

#define MA_NO_FLAC
#define MA_NO_MP3
#define MINIAUDIO_IMPLEMENTATION
#include "miniaudio.h"
#undef MINIAUDIO_IMPLEMENTATION
#undef MA_NO_FLAC
#undef MA_NO_MP3
#undef STB_VORBIS_HEADER_ONLY

static ma_result initPlaybackDevice(ma_context *unused, const ma_device_config *config, ma_device *device) {
    (void)unused;
    static ma_context context; // The devices need it until the app ends.
    static bool ready;
    if (!ready) {
        ma_context_config settings = ma_context_config_init();
        settings.coreaudio.sessionCategory = ma_ios_session_category_none;
        settings.coreaudio.noAudioSessionActivate = MA_TRUE;
        settings.coreaudio.noAudioSessionDeactivate = MA_TRUE;
        ma_result result = ma_context_init(NULL, 0, &settings, &context);
        if (result != MA_SUCCESS) return result;
        ready = true;
    }
    ma_device_config playback = *config;
    playback.sampleRate = 48000;
    return ma_device_init(&context, &playback, device);
}

#define ma_device_init initPlaybackDevice
#include "ma_audio_system.c"
