# Games for iPhone and iPad

This repository is a collection of games ported to iOS and iPadOS. Each port
runs a copy of the game that you own. The repository contains no game files.

## Games

| Game | Folder | You need | Status |
| --- | --- | --- | --- |
| OMORI | [games/omori](games/omori/README.md) | The Steam version, installed on a Mac | Works on an iPhone. Not tested on an iPad. See the [report](games/omori/REPORT.md). |
| Undertale | [games/undertale](games/undertale/README.md) | The Steam version, installed on a Mac | Starts on an iPhone. The first area plays in the Simulator. See the [report](games/undertale/REPORT.md). |

A built app contains the game's files. Keep it for personal use, and never share
or publish it.

## Before you start

You need:

- A Mac with [Xcode](https://developer.apple.com/xcode/) and
  [Homebrew](https://brew.sh).
- An iPhone or iPad with iOS or iPadOS 18 or later.
- An Apple Account. A paid developer membership is optional. With a free
  account, an app stops opening after 7 days. To renew it, repeat steps 5 and 6
  of the build. Don't delete the app, because that erases your saves.
- The game and the tools that the game's own README lists.

## Build and install

These steps use `omori` as the game name.

1. Install XcodeGen: `brew install xcodegen`
2. In Xcode, open **Settings > Accounts** and add your Apple Account. Select
   your team, select **Manage Certificates**, and add an **Apple Development**
   certificate.
3. Find your team ID, and then save it. The first command lists your teams. You
   do this once for all games.

   ```bash
   scripts/configure.sh
   scripts/configure.sh <team ID>
   ```

4. Connect the device, unlock it, and turn on **Settings > Privacy & Security >
   Developer Mode**.
5. Find the device's UDID, and then build the game:

   ```bash
   xcrun devicectl list devices
   scripts/build-device.sh omori <device UDID>
   ```

6. Install the game: `scripts/install-device.sh omori <device UDID>`

If iOS reports an untrusted developer, open **Settings > General > VPN & Device
Management** on the device and trust your account.

The bundle ID is `personal.<team ID>.<game>`. To choose another prefix, run
`scripts/configure.sh <team ID> <prefix>`. An update keeps your saves if the
team ID and the prefix stay the same.

## Add a game

See [the guide](knowledge/playbooks/add-a-game.md). The other files in
[knowledge/](knowledge/index.md) explain how each port works.

## License

The code is under the [MIT License](LICENSE), with two exceptions:
`games/undertale` is under the [GNU AGPL 3.0](games/undertale/LICENSE), and
third-party code keeps its own terms. Each game's README lists its third-party code. The games
belong to their owners, who don't endorse this project. The license doesn't
cover the games or their files.
