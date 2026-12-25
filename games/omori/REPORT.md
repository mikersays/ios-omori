# Status report: 2026-12-25

The game works on an iPhone. The detailed tests ran in the Simulator. The iPad
has no build yet.

## Devices

| Device | State |
| --- | --- |
| iPhone 18 Pro | Works, as reported by the owner on 2026-12-25. The report did not cover each feature. The app's log shows that the build with the joystick and the cheats started. It also has one `AbortError` promise rejection, without a visible effect. The cause is not known. |
| iPad | Not installed, because the iPad was locked. |

## Verified in the Simulator (iOS 27.0)

| Area | Evidence |
| --- | --- |
| Start | The title screen appears about 13 seconds after launch in a debug build. |
| Play | A new game reaches the first playable map, and the player walks in four directions. |
| Save and load | After a cold launch, Continue restores the same position and step count. |
| Battle | A battle runs to a win. |
| Speed | About 60 frames per second on the title screen, a map, a battle, and a movie. |
| Sound | Measured output for music and a sound effect. Sound stops when the app leaves the screen, and it resumes when the app returns. |
| Movies | One VP8 movie and the converted VP9 movie play. |
| Joystick | The ring stays beside the picture, so that it does not cover the menus. The owner has not confirmed this change on a device yet. Real system touches walk in all four directions, also from the screen edge. Synthetic events cover the dead zone, diagonals, a held direction with A pressed, and every release. |
| Cheats | Each cheat changes the game's value. Level, money, statistics, and a skill survive a save and a cold launch. Undo restores the save byte for byte. |
| Memory | The web process used 842 MB, the app 283 MB, and the GPU process 246 MB after a test session. |

## Not verified

The iPhone report did not name these items, so they stay on the list.

- Signing with a free Apple Account, or with a team other than the author's.
- The first registration of a device through `scripts/build-device.sh`.
- Sound, frame rate, memory, heat, and battery use, measured on a device.
- Save and load on a device.
- How the joystick feels under a thumb.
- 8BitDo, DualSense, and Backbone controllers, and the controller shortcut for
  cheats.
- A hardware keyboard.
- Movies on a device, and the other 14 movies.
- A phone call or an alarm during play.
- Most of the story. The tests cover the opening and single battles.
- "No random or chasing encounters" during real play. The test checked the
  game's encounter and chase conditions only.
- Item counts after a cold launch. The test checked them before the save.
- Emotions and scripted-battle blocks in the game's real story battles.

## Known limits

- The port doesn't download saves from Steam. README.md explains how to import
  them from a computer.
- On the iPad, the A, B, X, and Y buttons cover part of the game's lower-right
  corner, because the side bars are 71 points wide.
- If iOS ends the web process to free memory, the app returns to the title
  screen, and unsaved progress is lost.
- "Quit" in the game's options returns to the title screen.
- iCloud save sync does not exist.
- The first cheat of a session makes a backup. Backups are never deleted
  automatically.

## Rebuild and install

See [README.md](README.md). For the tests, see
[the playbook](../../knowledge/omori/playbooks/build-test-install.md).
