---
type: Architecture
title: Architecture of the Undertale port
description: How the Swift host, the C bridge, and the Butterscotch engine fit together, and why the port uses them.
tags: [undertale, ios]
status: draft
generated:
  by: "claude-code/opus-5.6"
  at: "2026-12-25T14:30:00Z"
sources:
  - id: bridge
    resource: ../../../games/undertale/App/Sources/GameBridge.c
    title: GameBridge.c
  - id: project
    resource: ../../../games/undertale/project.yml
    title: project.yml
  - id: engine
    resource: https://github.com/ButterscotchRunner/Butterscotch
    title: Butterscotch (AGPL-3.0), commit 4ffed7f
---

Undertale is a GameMaker: Studio game. Its data file holds bytecode, which
Butterscotch interprets.[^engine] Paths on this page are relative to
`games/undertale/`.

| Layer | Location | Job |
| --- | --- | --- |
| Swift app | `App/Sources/` | Screen, frame timing, touch controls, controllers, keyboard, sound session, and suspend. |
| C bridge | `App/Sources/GameBridge.c` | Starts, steps, and stops the engine, and queues keys. |
| Engine | `engine/` (ignored by Git) | `scripts/fetch-engine.sh` downloads one fixed commit. |
| Game files | `game/` (ignored by Git) | The data file and the music from Steam. |

# Decisions

- **Engine as a download:** the repository stays small, and the commit hash fixes
  the version. Read the changes before you move to another commit.
- **OpenGL ES 3:** the engine's Android code draws with it, and the iOS 27.2 SDK
  still contains it, although Apple deprecated it. `__ANDROID__` is defined only
  for the graphics files and the bridge.[^project]
- **Playback-only sound:** by default, miniaudio selects an iOS session that can
  also record, and the sound then ran at 8,000 Hz in the Simulator.
  `EngineAudio.m` compiles the engine's audio file with a context that leaves
  the session alone and asks for 48,000 Hz.
- **Joystick beside the picture:** a drag works anywhere on the left half of the
  screen, but the ring stays in the black bar. A ring under the thumb covered the
  menus. OMORI uses the same rule.
- **Keys for all input:** touch and controllers press the keyboard keys that
  Undertale reads. A key stays down for at least one game step, because a short
  tap can start and end between two steps.[^bridge]
- **Picture size:** the picture is a whole multiple of 320 x 240 pixels when that
  uses at least 95% of the space.
- **Left out:** physics, FMOD, and video. Butterscotch supports them, but they
  add dependencies.

# Tests

- `tools/play.sh` steers the game in the Simulator with commands such as
  `"right 30"` and `"z 2"`. The game stops between calls, and the app records its
  sound.
- `tools/sim-test.sh` replays recorded keys and stops at a frame.
- The `UndertaleUITests` target sends real touches.

[^bridge]: GameBridge.c
[^project]: project.yml
[^engine]: Butterscotch, commit 4ffed7f
