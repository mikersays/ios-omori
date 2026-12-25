---
type: Decision
title: Cheats and their safeguards
description: What the Cheats panel does, and how it protects saves and story progress.
tags: [omori, ios]
status: draft
generated:
  by: "claude-code/opus-5.6"
  at: "2026-12-25T07:39:04Z"
sources:
  - id: cheats
    resource: ../../../games/omori/web/patches/omori/cheats.js
    title: cheats.js
---

The Cheats panel wraps the game's own methods.[^cheats] Every switch is off at
each launch.

# Safeguards

- **Backups:** the first cheat of a session copies the saves to
  `Documents/data/cheat-backups/`. If the copy fails, the cheat does not run.
  The port never deletes a backup.
- **Undo:** a restore first copies the current saves, then replaces them.
- **Story:** the panel never changes switches or variables, and it lists no key
  items.
- **Scripted battles:** a battle whose events abort the battle or end the game
  blocks "No damage" and "One-hit wins". There are 58 of 336.
- **Battle phases:** a battle with HP phases, transformations, or late arrivals
  blocks "One-hit wins". With the scripted battles, there are 80 of 336.

# Facts that are easy to miss

- `YEP_BaseTroopEvents` adds the pages of troop 1 to every battle, and those
  pages contain an abort command. The check ignores them. Otherwise, it blocks
  the cheats in all battles.
- "Can lose" does not identify a scripted battle, because 376 of 494 battle
  calls set it.
- At 2x and 4x speed, the input advances with each extra step. Otherwise, one
  press counts several times.
- The game keeps no list of items that the party has held. The port records
  items from its first run, so older saves show more hidden names.

[^cheats]: cheats.js
