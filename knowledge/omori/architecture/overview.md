---
type: Architecture
title: Architecture of the port
description: How the Swift host, the web bridge, and the unmodified game files fit together.
tags: [omori, ios]
status: draft
generated:
  by: "claude-code/opus-5.6"
  at: "2026-12-25T07:39:04Z"
sources:
  - id: server
    resource: ../../../games/omori/App/Sources/GameServer.swift
    title: GameServer.swift
  - id: host
    resource: ../../../games/omori/web/ios/host.js
    title: host.js
  - id: nwcompat
    resource: https://github.com/fifomori/nwcompat
    title: nwcompat (MIT), commit 6e8db27
---

OMORI is an RPG Maker MV game that runs in NW.js. The port runs the user's own
Steam copy in a WKWebView. Paths on this page
are relative to `games/omori/`. The port has three layers:

| Layer | Location | Job |
| --- | --- | --- |
| Swift host | `App/Sources/` | Serves files, stores saves, and handles suspend, audio, and controller events. |
| Web layer | `web/` | Supplies the Node and NW.js modules, the PixiJS 6 upgrade, the touch controls, and the cheats. |
| Game files | `game/` (ignored by Git) | The Steam files, still encrypted. The web layer decrypts them in memory. |

# Requests

`GameServer` answers every request for `omori://game/`:[^server]

- Paths under `/__bridge/` are Node file calls. JavaScript sends each one as a
  synchronous XHR.[^host]
- Other paths return a web-layer file if one exists, and otherwise a game file.
- Game paths ignore case, because device storage is case-sensitive and the game
  was written for file systems that are not.

# Folders that JavaScript sees

| Path | Real location | Access |
| --- | --- | --- |
| `/game` | The app bundle | Read only |
| `/game/save` | `Documents/save` | Read and write |
| `/data` | `Documents/data` | Read and write |

Writes are atomic, so an interrupted save leaves the old file whole. An app
update replaces the bundle and keeps `Documents`.

# Changes to nwcompat

The web layer starts from nwcompat.[^nwcompat] The iOS files are `web/ios/`,
`web/patches/common/joystick.js`, and `web/patches/omori/cheats.js`. The port
also changes `node/fs.js`, `nwcompat.js`, `index.html`, and
`patches/common/gamepad.js`.

[^server]: GameServer.swift
[^host]: host.js
[^nwcompat]: nwcompat, commit 6e8db27
