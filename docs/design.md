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

# Chapter 2 — "The Neon Widow" Design

## Premise

A jazz singer vanishes after her final set at the Blue Parrot club.
Her husband, a city councilman, hires Dick Noire to find her — but
every lead points to a blackmail ring operating out of the docks.

## Key Characters

- **Vivian Voss** — Missing singer, last seen at the Blue Parrot.
- **Councilman Voss** — Her husband, anxious and evasive.
- **"Silk" Malone** — Club owner with ties to the docks.
- **Detective Mara Voss** — (Returning NPC) now a suspect.

## Locations

- Blue Parrot club (new room set)
- Councilman's mansion
- Docks warehouse (reused, expanded)
- Police precinct (new)

## Clues

- `setlist_note` — A setlist with a coded message.
- `locket` — A locket found in the club's lost-and-found.
- `blackmail_letter` — A letter demanding payment.
- `photo_alibi` — A photo contradicting the husband's alibi.

## Flow

1. Visit club, collect setlist note and locket.
2. Interrogate Silk Malone; present locket to break his lie.
3. Visit mansion; find blackmail letter.
4. Confront councilman with photo_alibi.
5. Deduction: all four clues → accuse councilman.

## New Mechanics

- Timed interrogation (pressure timer).
- Multi-room clue chaining across chapters.
- Reputation carries over from Chapter 1.
# Chapter 3 — "Case 3" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_3_a
- clue_3_b
- clue_3_c
- clue_3_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 4 — "Case 4" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_4_a
- clue_4_b
- clue_4_c
- clue_4_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 5 — "Case 5" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_5_a
- clue_5_b
- clue_5_c
- clue_5_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 6 — "Case 6" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_6_a
- clue_6_b
- clue_6_c
- clue_6_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 7 — "Case 7" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_7_a
- clue_7_b
- clue_7_c
- clue_7_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 8 — "Case 8" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_8_a
- clue_8_b
- clue_8_c
- clue_8_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 9 — "Case 9" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_9_a
- clue_9_b
- clue_9_c
- clue_9_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 10 — "Case 10" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_10_a
- clue_10_b
- clue_10_c
- clue_10_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
# Chapter 11 — "Case 11" Design

## Premise

A new case for Dick Noire involving chapter-specific intrigue.

## Clues

- clue_11_a
- clue_11_b
- clue_11_c
- clue_11_d

## Flow

Investigate locations, collect clues, interrogate suspects, deduce, accuse.
