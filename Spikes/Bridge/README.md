# Bridge and codec spike

This app tests the WKWebView features that the port depends on. It uses
generated media and contains no game files.

Results on the iOS 27.0 Simulator (iPhone 18 Pro, 2026-12-24):

| Check | Result |
| --- | --- |
| Synchronous XHR to a `WKURLSchemeHandler`, 16 bytes | 0.37 to 0.44 ms per call |
| Synchronous XHR, 1 MB, including the copy to a `Uint8Array` | 3.4 ms |
| Binary data through `x-user-defined` text | Exact for all 256 byte values |
| POST with a 300,000-byte `Uint8Array` body | Received whole |
| WebGL 2, secure context, Gamepad API | Available |
| `AudioContext` state before a touch | `suspended` |
| `decodeAudioData` with Ogg Vorbis | Fails, including on a real game track |
| VP8 and Vorbis in WebM, in a `<video>` element | Plays |
| VP9 and Opus in WebM | Fails: "Media failed to decode" |
| H.264 and AAC in MP4 | Plays |

## Decisions

- The bridge uses synchronous XHR to a custom scheme. A localhost server would
  add a port, a lifecycle, and a network permission without a benefit.
- The app decodes Ogg Vorbis natively and returns WAV data to WebKit.
- VP8 movies stay unchanged. The one VP9 movie needs a conversion to H.264.

The device can differ from the Simulator, mainly for video codecs.
