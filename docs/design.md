# Dick Noire — Design Document

## Overview

**Dick Noire** is a 3D detective adventure game built in Godot 4, set in the
"film moiré" detective genre: hardboiled film noir filtered through a moiré
pattern aesthetic — high-contrast black and white, venetian-blind shadows,
rain-slicked streets, and shimmering interference fringes that hint at
hidden truths.

You play as **Dick Noire**, a private eye operating out of a cramped
third-floor office. Each case sends him into the city's underbelly to
uncover conspiracies, interrogate suspects, and piece together clues.

## Protagonist

- **Name:** Dick Noire
- **Role:** Private Investigator
- **Look:** Trench coat, fedora, perpetually lit cigarette, world-weary eyes.
- **Voice:** Dry, sardonic internal monologue (noir narration).
- **Skills:** Observation, interrogation, lockpicking, marksmanship (last resort).

## Core Gameplay Loop

1. **Receive a case** — a client visits the office or leaves a note.
2. **Investigate** — explore 3D environments, collect clues, photograph evidence.
3. **Interrogate** — dialogue trees with suspects; present evidence to break lies.
4. **Deduce** — pin clues on the case board to form conclusions.
5. **Confront** — final accusation; outcomes affect reputation and future cases.

## Setting

- **City:** An unnamed, rain-soaked metropolis of the 1940s–50s.
- **Key Locations:** Dick's office, the docks, a jazz club, a mansion, the
  police precinct, a warehouse district.
- **Time:** Always night or dusk; daylight never breaks.

## Art Direction

- **Palette:** Pure black and white with a single accent color per case
  (e.g. crimson blood, amber lamplight, emerald neon).
- **Lighting:** Low-key, high contrast, long shadows, venetian-blind slats.
- **Moiré Motif:** Interference patterns appear on surfaces hiding secrets;
  aligning the pattern reveals hidden text/objects.
- **Characters:** Stylized silhouettes, exaggerated features, minimal animation
  cycles emphasizing mood.

## Main Menu

- Black and white crime-scene backdrop.
- Slow rain, distant neon flicker, a lone streetlamp.
- Title "DICK NOIRE" in noir title card typography.
- Menu options fade in like case-file stamps.

## Audio

- Jazz trio score (piano, upright bass, brushed snare).
- Diegetic rain, footsteps on wet pavement, typewriter clicks.
- Stingers on clue discovery and accusation.

## Technical Notes

- Engine: Godot 4.x (Forward+ renderer).
- Target: PC (Windows/Linux/macOS), 1080p minimum.
- Input: Keyboard + mouse; gamepad supported.
- Save system: Per-case save slots with autosave.

## Milestones

1. **Prototype** — movement, camera, one room, one clue.
2. **Vertical Slice** — full case with interrogation and deduction board.
3. **Alpha** — three cases, all core systems.
4. **Beta** — content complete, polish, bug fixing.
5. **Release** — ship.

## Open Questions

- How forgiving should failed accusations be?
- Should cases be linear or branching?
- Multiplayer interrogation (co-op detectives)?
