# Undertale for iPhone and iPad

This app runs your own Steam copy of Undertale on an iPhone or iPad. The
repository contains no game files. The built app does contain them, so keep the
app for personal use, and never share or publish it.

The app uses [Butterscotch](https://github.com/ButterscotchRunner/Butterscotch),
an open-source runner for GameMaker games.

## Build and install

Follow [the shared steps](../../README.md#build-and-install) with the game name
`undertale`. You also need your own copy of Undertale, installed through Steam on
the Mac.

The first build downloads a fixed version of Butterscotch into `engine/`, and
copies the game's data from Steam into `game/`. Git ignores both folders. The
Steam copy doesn't change.

- **Another Steam library:** set `STEAM_LIBRARY` to the folder that contains
  `steamapps/`.
- **A new version of Undertale:** delete `game/` in this folder, and then build
  again.

## Controls

| Action | Touch | Controller | Keyboard |
| --- | --- | --- | --- |
| Move | Touch the left half of the screen and drag | D-pad or left stick | Arrow keys |
| Confirm | Z | Bottom button | Z or Return |
| Cancel | X | Right button | X or Shift |
| Menu | C | Left, top, or Menu button | C or Control |

The touch controls disappear while a controller is connected.

If the game closes itself, tap the screen to start it again.

## Saves

Your saves are in the Files app, under **On My iPhone** or **On My iPad**, in
`UNDERTALE/save`. To import saves from a computer, close the app, copy the files
into that folder, and then open the app.

## Learn more

- [REPORT.md](REPORT.md) lists what works and what nobody has verified.
- [The architecture overview](../../knowledge/undertale/architecture/overview.md)
  explains the design.

## License and credits

The code in this folder is under the [GNU AGPL 3.0](LICENSE), not the MIT License
of the other folders. It links with Butterscotch, which uses the AGPL, and
`GameBridge.c` follows Butterscotch's Android host.

Undertale belongs to Toby Fox. This is an unofficial project, and neither Toby
Fox nor Valve endorses it. The license doesn't cover the game or its files.
