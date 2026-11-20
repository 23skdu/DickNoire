# Dick Noire — Roadmap

## Gap Analysis (current state vs. design.md)

The repository currently contains a minimal playable scaffold: a main menu with
chapter buttons, a first-person player, one room, a single collectible clue,
a HUD counter, and a noir post-process shader. Missing relative to the design:

- No interaction/raycast system or on-screen prompts.
- No doors or room-to-room transitions.
- No inventory UI or clue inspection.
- No case/chapter data model (clues are hard-coded in scenes).
- No NPCs, dialogue, or interrogation.
- No deduction board.
- No audio (music/SFX).
- No save/load or settings.
- No pause menu or gamepad support.
- No in-world noir lighting/post-processing beyond the menu shader.
- No tests or CI.

## Next 10 Steps

1. **Interaction System** — Add a raycast-based interact prompt (E) that
   detects doors, clues, and NPCs within range; show contextual UI text.
2. **Room Transitions** — Implement door nodes that load adjacent rooms and
   spawn the player at a matching spawn point; fade transition.
3. **Inventory & Clue Inspection** — Build an inventory panel (I) listing
   collected clues with icons/descriptions and a 3D inspection view.
4. **Case Data Resources** — Move chapter/clue definitions into `.tres`
   resources so cases are data-driven and authorable without code.
5. **NPCs & Dialogue** — Add interactable NPCs with a branching dialogue
   system and portrait UI; gate lines on collected clues.
6. **Interrogation & Evidence** — Let the player present clues during
   dialogue to break lies; track contradictions per suspect.
7. **Deduction Board** — Implement the case board: pin clues, draw links,
   and require a correct conclusion to progress.
8. **Noir Presentation** — Apply in-game post-processing (B&W, vignette,
   film grain, rain) and authored lighting rigs per room.
9. **Audio & Atmosphere** — Integrate jazz score, ambient rain, footsteps,
   and UI stingers; add volume settings.
10. **Save/Load & Settings** — Per-chapter save slots, autosave, keybind
    remapping, and a pause menu; add basic smoke tests for scene loading.
