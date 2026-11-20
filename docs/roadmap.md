# Dick Noire — Roadmap

## Gap Analysis (current state vs. design.md)

The repository now contains a playable vertical slice: main menu with chapter
discovery and continue, first-person player, interactable clues, doors/room
transitions, inventory, NPC dialogue with evidence presentation, deduction
board, in-world noir post-processing, save/load, audio feedback, and smoke
tests with a precommit hook.

## Completed Steps

1. ✅ **Interaction System** — Raycast-based interact prompts for clues, doors, NPCs.
2. ✅ **Room Transitions** — Doors load target scenes with spawn points.
3. ✅ **Inventory & Clue Inspection** — Toggleable inventory panel listing clues.
4. ✅ **Case Data Resources** — Data-driven cases via `.tres` resources.
5. ✅ **NPCs & Dialogue** — Interactable NPCs with branching dialogue lines.
6. ✅ **Interrogation & Evidence** — Present clues during dialogue; contradiction flag.
7. ✅ **Deduction Board** — Toggleable board listing clues with conclude action.
8. ✅ **Noir Presentation** — In-world post-processing shader + menu shader.
9. ✅ **Audio & Atmosphere** — Ambient rain, footsteps, clue stinger.
10. ✅ **Save/Load & Settings** — Save slots via ConfigFile, continue button, precommit tests.

## Next Phase (Stretch)

1. Author full Chapter 1 with multiple rooms and NPCs.
2. Add authored lighting rigs and rain particles.
3. Implement accusation outcomes and reputation.
4. Add gamepad input and remappable keys UI.
5. Add CI workflow running `make precommit`.
