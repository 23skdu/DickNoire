# Dick Noire — Roadmap

## Gap Analysis (current state)

The project has a working vertical slice but lacks authored content and
production hardening. Key gaps:

- Only one room and one clue; no multi-room Chapter 1.
- NPC and door prefabs are not placed in any scene.
- No accusation/outcome flow after deduction.
- No settings UI (volume, keybinds, display).
- No gamepad support or input remapping.
- No rain particles or authored lighting rigs.
- No unit tests for GameManager/save logic.
- No CI workflow.
- No export presets or release packaging.
- No localization pipeline.

## Completed Steps

1. ✅ Interaction System
2. ✅ Room Transitions
3. ✅ Inventory & Clue Inspection
4. ✅ Case Data Resources
5. ✅ NPCs & Dialogue
6. ✅ Interrogation & Evidence
7. ✅ Deduction Board
8. ✅ Noir Presentation
9. ✅ Audio & Atmosphere
10. ✅ Save/Load & Settings (basic)

## Next 10 Steps

1. **Author Chapter 1** — Build 4+ rooms, place clues, NPCs, and doors with a complete solvable case.
2. **Accusation Flow** — Add final accusation UI, success/failure outcomes, and reputation tracking.
3. **Settings Menu** — Volume sliders, keybind remapping, display options, persisted to config.
4. **Gamepad Support** — Add controller input actions and UI navigation.
5. **Lighting & Particles** — Authored per-room lighting rigs and rain particle systems.
6. **NPC Placement** — Place NPCs in scenes with portraits and dialogue tuning.
7. **Unit Tests** — Add GUT/gdUnit tests for GameManager, save/load, and clue logic.
8. **CI Pipeline** — GitHub Actions running `make precommit` on push/PR.
9. **Export Presets** — Configure Windows/Linux/macOS exports and build artifacts.
10. **Localization** — Externalize strings and add at least one additional language.

## Stretch Goals

- Co-op detectives
- Branching cases
- Mod support
