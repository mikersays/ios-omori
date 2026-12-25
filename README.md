# OMORI for iPhone and iPad

This app runs your own Steam copy of OMORI on an iPhone or iPad. The repository
contains no game files. The built app does contain them, so keep the app for
personal use, and never share or publish it.

## Before you start

You need:

- A Mac with [Xcode](https://developer.apple.com/xcode/) and
  [Homebrew](https://brew.sh).
- Your own copy of OMORI, installed through Steam on that Mac.
- An iPhone or iPad with iOS or iPadOS 18 or later, and about 2 GB of free
  space.
- An Apple Account. A paid developer membership is optional. With a free
  account, the app stops opening after 7 days. To renew it, repeat steps 4 and
  5 of the build. Don't delete the app, because that erases your saves.

## Build and install

1. Install the tools: `brew install node xcodegen ffmpeg`
2. In Xcode, open **Settings > Accounts** and add your Apple Account. Select
   your team, select **Manage Certificates**, and add an **Apple Development**
   certificate.
3. Find your team ID, and then save it. The first command lists your teams:

   ```bash
   scripts/configure.sh
   scripts/configure.sh <team ID>
   ```

4. Connect the device, unlock it, and turn on **Settings > Privacy & Security >
   Developer Mode**. Find its UDID, and then build the app:

   ```bash
   xcrun devicectl list devices
   scripts/build-device.sh <device UDID>
   ```

   The first build also copies the game from Steam into the ignored `game/`
   folder. The Steam copy doesn't change.
5. Install the app: `scripts/install-device.sh <device UDID>`

If iOS reports an untrusted developer, open **Settings > General > VPN & Device
Management** on the device and trust your account.

An update keeps your saves if the team ID and the bundle ID stay the same.

### Options

- **Bundle ID:** the default is `personal.omori.<team ID>`. To choose another,
  run `scripts/configure.sh <team ID> <bundle ID>`.
- **Another Steam library:** set `STEAM_LIBRARY` to the folder that contains
  `steamapps/`, and then run `node scripts/prepare-game.mjs`.
- **A new version of OMORI:** delete `game/`, and then build again. A game
  update can break the patches in `web/patches/`.

## Controls

| Action | Touch | Controller | Keyboard |
| --- | --- | --- | --- |
| Move | Touch the left half of the screen and drag | D-pad or left stick | Arrow keys |
| Confirm | A | Bottom button | Z |
| Cancel or open the menu | B | Right button | X |
| Run | X | Left button | Shift |
| Tag | Y | Top button | A |
| Previous or next page | LB or RB | Shoulder buttons | Q or W |
| Cheats | Cheats button | Click both sticks | Backquote (`` ` ``) |

The touch controls disappear while a controller is connected.

## Saves

Your saves are in the Files app, under **On My iPhone** or **On My iPad**, in
`OMORI/save`. To import saves from a computer, close the app, copy the
`.rpgsave` files into that folder, and then open the app.

## Cheats

Every cheat is off when the app starts. The first cheat of a session copies your
saves. To go back, open **Cheats**, select **Undo**, and restore a copy.
Walking through walls can skip events and break a save.

## Learn more

- [REPORT.md](REPORT.md) lists what works and what nobody has verified.
- [knowledge/](knowledge/index.md) explains the design and the tests.

## License and credits

The code is under the [MIT License](LICENSE), except for third-party code, which
keeps its own terms:

- `web/` is based on [nwcompat](https://github.com/fifomori/nwcompat) by
  fifomori, under its own [MIT License](web/LICENSE).
- `web/patches/omori/YSP_VideoPlayer.js` is a patched plugin by Dr.Yami. The
  file names its source.

OMORI belongs to OMOCAT, LLC. This is an unofficial project, and neither OMOCAT
nor Valve endorses it. The license doesn't cover the game or its files.
