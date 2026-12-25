---
type: Decision
title: Synchronous bridge and media formats
description: Why the port uses synchronous XHR, the game's own Vorbis decoder, and one converted movie.
tags: [omori, ios]
status: draft
generated:
  by: "claude-code/opus-5.6"
  at: "2026-12-25T07:39:04Z"
sources:
  - id: spike
    resource: ../../../games/omori/Spikes/Bridge/README.md
    title: Bridge and codec spike
  - id: prepare
    resource: ../../../games/omori/scripts/prepare-game.mjs
    title: prepare-game.mjs
---

These results were measured on the iOS 27.0 Simulator on 2026-12-24.[^spike]

# Bridge

Node's file calls are synchronous, and WKWebView has no synchronous script
message. A synchronous XHR to a `WKURLSchemeHandler` takes about 0.4 ms for a
small call and 3.4 ms for 1 MB. A localhost server would add a port and a
lifecycle to manage, without a benefit.

# Sound

`decodeAudioData` rejects the game's Ogg Vorbis files. The game ships a Vorbis
decoder for browsers without Ogg support. `host.js` reports that Ogg is not
supported, and the game then uses that decoder.

The game resumes its audio context in every frame. `host.js` therefore ignores
`resume` while the app is in the background. Without that rule, the sound
continues after the user leaves the app.

# Movies

Fifteen of the 16 movies are VP8, which plays. The other movie is VP9, which
failed to decode. `prepare-game.mjs` converts it to H.264, and `GameServer`
returns the `.mp4` file when the game asks for the `.webm` name.[^prepare]

[^spike]: Bridge and codec spike
[^prepare]: prepare-game.mjs
