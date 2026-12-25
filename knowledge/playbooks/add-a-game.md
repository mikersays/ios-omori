---
type: Playbook
title: Add a game to the collection
description: The folder layout and the rules that the shared scripts expect from every port.
tags: [ios, structure]
status: draft
generated:
  by: "claude-code/opus-5.6"
  at: "2026-12-25T14:00:00Z"
sources:
  - id: game
    resource: ../../scripts/game.sh
    title: game.sh
  - id: build
    resource: ../../scripts/build-device.sh
    title: build-device.sh
---

# Layout

Each port is one folder, `games/<name>/`. Use lowercase letters, digits, and
hyphens in the name.[^game]

| Path | Required | Purpose |
| --- | --- | --- |
| `project.yml` | Yes | The XcodeGen project. Its `name`, app target, scheme, and product must match. |
| `scripts/prepare.sh` | Yes | An executable script that gets the game files and builds the web or native parts. It must be safe to run again. |
| `README.md` | Yes | Requirements, controls, saves, and third-party code. |
| `REPORT.md` | Yes | What works, and what nobody has verified. |
| `game/` | No | The user's copy of the game. Git ignores it. |

`scripts/build-device.sh <name>` runs `prepare.sh`, generates the project, and
builds the signed app in `games/<name>/build-device/`.[^build]

# Steps

1. Check that the port can work without the game's files in the repository.
2. Add the game's file types and key names to `.gitignore` before you copy any
   game file.
3. Create the folder. In `project.yml`:
   - Point `configFiles` at `../../Signing.xcconfig`.
   - Set the app's bundle ID to `$(BUNDLE_ID_PREFIX).<name>`.
   - Do not set a team ID.
4. Build and install it with the shared scripts.
5. Add a row to the table in the root `README.md`.
6. Add the port's concepts in `knowledge/<name>/`.

# Shared code

Only signing, building, and installing are shared. The code that runs RPG Maker
MV games in a web view is in `games/omori/`. When a second RPG Maker MV game
arrives, move the common parts to a shared folder, because only then is it clear
which parts are common.

[^game]: game.sh
[^build]: build-device.sh
