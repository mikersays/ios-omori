# OMORI for iPhone and iPad

This app runs your own Steam copy of OMORI on an iPhone or iPad. The repository
contains no game files. The built app does contain them, so keep the app for
personal use, and never share or publish it.

## Build and install

Follow [the shared steps](../../README.md#build-and-install) with the game name
`omori`. OMORI also needs:

- Your own copy of OMORI, installed through Steam on the Mac.
- Two more tools: `brew install node ffmpeg`
- About 2 GB of free space on the device.

The first build copies the game from Steam into the ignored `game/` folder. The
Steam copy doesn't change.

- **Another Steam library:** set `STEAM_LIBRARY` to the folder that contains
  `steamapps/`, and then run `node scripts/prepare-game.mjs` in this folder.
- **A new version of OMORI:** delete `game/` in this folder, and then build
  again. A game update can break the patches in `web/patches/`.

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
- [The architecture overview](../../knowledge/omori/architecture/overview.md)
  explains the design.

## License and credits

The code is under the [MIT License](../../LICENSE), except for third-party code,
which keeps its own terms:

- `web/` is based on [nwcompat](https://github.com/fifomori/nwcompat) by
  fifomori, under its own [MIT License](web/LICENSE).
- `web/patches/omori/YSP_VideoPlayer.js` is a patched plugin by Dr.Yami. The
  file names its source.

OMORI belongs to OMOCAT, LLC. This is an unofficial project, and neither OMOCAT
nor Valve endorses it. The license doesn't cover the game or its files.
