# Status report: 2026-12-25

Undertale plays in the Simulator from the opening story into the Ruins. The app
is installed on an iPhone, where it starts and reaches the name menu.

## Verified in the Simulator (iOS 27.2, iPhone 18 Pro)

| Area | Evidence |
| --- | --- |
| Start | The opening story, the settings, the name menu, and a new game work. |
| Play | The player walks through the first six rooms, reads dialogue, and solves the switch puzzle. |
| Battle | The first scripted battle runs to its end. One normal battle runs through the menu, the attack bar, and a win. |
| Save and load | After a cold launch, the game continues in the same room at the save point. |
| Sound | A recording of the mixed output has music at 48,000 Hz, without clipping. Sound stops when the app leaves the screen, and it resumes when the app returns. |
| Touch | Real system touches press Z, X, C, four directions, and a diagonal. A drag from the screen's edge works. After Home and a return, no key stays down. |
| Restart | After the game closes itself, a tap starts it again. |
| Engine | Loritta and the Stars, a free game from Butterscotch's tests, plays 9,000 frames of recorded keys to the same final screen as the reference picture, compared by eye. |
| iPad layout | On an iPad mini, the ring and the buttons do not cover the name menu. |

## On a real iPhone 18 Pro

The app's log shows the start, the opening, the settings, and the name menu,
without errors. The owner reported that the joystick covered the menus. The ring
now stays beside the picture. The owner has not confirmed that change yet.

## Not verified

- Sound, speed, memory, and battery use on a device.
- Save and load on a device.
- Play on an iPad.
- Everything after the first normal battle, and dodging attacks by touch.
- Controllers and hardware keyboards.
- Saves that come from a computer.

## Known limits

- Butterscotch is still in development, and it can differ from the original
  runner.
- Steam achievements do not exist in this port.
- The Simulator draws OpenGL ES without a GPU, so its speed says nothing about a
  device.
