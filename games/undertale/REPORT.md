# Status report: 2026-12-25

The app and the engine work in the Simulator with a free test game. Undertale
itself has not run yet, because Steam has not installed it on the Mac.

## Verified in the Simulator (iOS 27.2, iPhone 18 Pro)

| Area | Evidence |
| --- | --- |
| Engine | Loritta and the Stars, a free game from Butterscotch's tests, plays 9,000 frames of recorded keys. The last frame shows the same screen as the reference picture, compared by eye. |
| Touch | Real system touches press Z, X, C, four directions, and a diagonal. A drag from the screen's edge works. |
| Suspend | After Home and a return, no key stays down, and the next tap works. |
| Device build | The code compiles for a device. The build then stops, as intended, because `game/` is missing. |

## Not verified

- Undertale: start, play, battles, saves, and loads.
- `scripts/prepare.sh` with a real Undertale install.
- Sound. No test measured it.
- Everything on a real iPhone or iPad, and the layout on an iPad.
- Controllers and hardware keyboards.
- The restart after the game closes itself.

## Known limits

- The Simulator draws OpenGL ES without a GPU, so its speed says nothing about a
  device.
- Butterscotch is still in development, and it can differ from the original
  runner.
