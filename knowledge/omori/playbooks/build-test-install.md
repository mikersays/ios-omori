---
type: Playbook
title: Build, test, and install OMORI
description: Commands to prepare the game files, test in the Simulator, and install on a device.
tags: [omori, ios]
status: draft
generated:
  by: "claude-code/opus-5.6"
  at: "2026-12-25T13:00:00Z"
sources:
  - id: build
    resource: ../../../scripts/build-device.sh
    title: build-device.sh
  - id: test
    resource: ../../../games/omori/tools/sim-test.sh
    title: sim-test.sh
---

# Build and install

1. Install OMORI (app 1150690) in Steam on this Mac.
2. Save your team ID: `scripts/configure.sh <team ID>`.
3. Build a signed app: `scripts/build-device.sh omori <UDID>`.[^build] The first
   build runs `games/omori/scripts/prepare-game.mjs`, which copies the game and
   reads the key from the Steam cache. The script never prints the key.
4. Unlock the device, and then run `scripts/install-device.sh omori <UDID>`.

`Signing.xcconfig` holds the shared defaults. `configure.sh` writes your team and
bundle ID prefix to `Signing.local.xcconfig`, which Git ignores. Over SSH, the build
script uses `sudo` to reach the desktop session's keychain.

Keep the prefix the same between builds. A different prefix installs a second
app with no saves.

# Test in the Simulator

Run these commands in `games/omori/`.

1. Generate the project: `scripts/prepare.sh && xcodegen generate`.
2. Build the `Omori` scheme for a Simulator into `build-sim/`, and install it.
   `sim-test.sh` reads the bundle ID from that build.
3. Run a page script: `tools/sim-test.sh <UDID> tools/tests/<name>.js <image.png>`.[^test]

Run the scripts in number order, because script 1 creates the save that the
others load. Script 7 needs the name of the converted movie in place of `MP4`.
Script 8 runs with the `OmoriUITests` target, which sends real touches.

# Known problems

- Xcode does not sign the app again when only the bundled web files change.
  `build-device.sh` deletes the old app first and verifies the signature.
- A locked device blocks the launch, but not the install. If Xcode's device
  support image is not mounted, a locked device also blocks the install.
- The game log is `Documents/log.txt` in the app's container.

[^build]: build-device.sh
[^test]: sim-test.sh
