# Dick Noire — Roadmap

## Status Verification (2026-11-30)

The roadmap below originally marked R1–R8 all ✅. A line-by-line re-read of the
code shows that several of those ticks describe **data that exists** rather than
**behaviour that runs** — the `CaseData` resources and `SpriteLibrary` are real,
but `Game.gd` still hard-codes Chapter 1 and the rooms are still static. The
table is the ground truth; the roadmap items have been re-marked to match.

| Item | Claimed | Actually | Evidence |
|------|---------|----------|----------|
| R1 Data-driven investigation | ✅ | ❌ | `Game._on_accuse` still tests `suspect == "Mara Voss"` and `clues.size() >= 3`; `_on_dialogue_present` still auto-presents the first unshown clue; `_on_deduction_conclude` still succeeds on `>= 1` clue. `CaseData.clue_ids`/`culprit`/`suspects` are never read by these paths. |
| R2 Case-driven room population | ✅ | ❌ | No `ClueSpots/` or `NPCSpots/` markers exist in any room scene; all six rooms `instance` a baked-in `Clue.tscn`. Nothing filters collected clues, so they respawn on re-entry. |
| R3 Author chapters 1–11 | ✅ | ✅ | `resources/cases/case_1..11.tres` carry real titles, summaries, 4 clues, 3 suspects, contradictions, confessions, culprit and accent colour; `docs/design.md` mirrors them. |
| R4 Persistence & progression | ✅ | ❌ | `GameManager.save_game` writes only `chapter`, `clues` (ids), `reputation`. No room, no clue descriptions, no solved-chapter list, no broken alibis; `load_game` restores descriptions as `""`. |
| R5 Input & UI flow | ✅ | ❌ | Nothing handles `pause` (`Player.gd` has no pause branch), no pause menu scene exists, and `Game.gd` never touches `Input.mouse_mode`, so the cursor stays captured behind open panels. |
| R6 Sprite graphics & animation | 🟡 | 🟡 | Sprite sheets, `SpriteLibrary`, NPC billboards, clue bob/collect, door swing, scene fades and the clue toast **do** exist. But rooms have zero `material` properties, `accent_color` is declared on `CaseData` and read nowhere, `blinds_texture()` is only called from a test, and `noir_screen.gdshader` is pure greyscale. |
| R7 Noir UI theme & localization | ✅ | ❌ | No `noir_theme.tres` anywhere; no `tr()` call in `scripts/` or `scenes/` (the three hits are `str(...)`); `locales/en.csv` holds 6 keys, all unused at runtime. |
| R8 Engineering | 🟡 | 🟡 | **Done:** CI installs Godot 4.7.2, `Room.tscn` is gone, `tools/check_deadcode.py` runs as G1. **Not done:** no `tools/coverage.py` (the `coverage` Makefile target just re-runs tests), and `goto_scene`/`quit_game` do not exist — `start_chapter`, `Door.interact` and the menu still call `change_scene_to_file`/`quit` directly. |

Art style is now enforced rather than aspirational — see
[Art-Style Gate](#art-style-gate-2026-11-30) below and `docs/gates.md` G5.

## Gap Analysis (2026-11 deep code review)

A full read of every script, scene, resource and test (Godot 4.7.2) against
`docs/design.md`. Findings are grouped by severity; each one maps to a roadmap
item below.

### Critical — the game cannot be completed as designed

| # | Gap | Where | Item |
|---|-----|-------|------|
| G1 | Accusation is hard-coded to "Mara Voss" and "≥ 3 clues" for **every** chapter; `CaseData.clue_ids` is never read, so chapters 2–11 cannot be solved correctly. | `Game._on_accuse`, `Game.tscn` | R1 |
| G2 | Chapters 3–11 are placeholders (`"Case 3"`, `clue_3_a`…) and none of their clues or suspects exist in any room, so they are unwinnable. | `resources/cases/case_3..11.tres` | R3 |
| G3 | Clues and NPCs are baked into room scenes, so every chapter shows Chapter 1/2 evidence regardless of the active case. | `scenes/rooms/*.tscn` | R2 |
| G4 | The mouse stays captured while dialogue / deduction / accusation panels are open, so their buttons cannot be clicked with a mouse, and the player keeps walking and looking around behind them. | `Player.gd`, `Game.gd` | R5 |

### Major — broken or missing systems

| # | Gap | Where | Item |
|---|-----|-------|------|
| G5 | A collected clue respawns every time its room is re-entered (it is only freed, never filtered). | `Clue._ready` | R2 |
| G6 | `load_game()` drops clue descriptions (restored as `""`) and the current room; the Continue button always lands in the office. | `GameManager.load_game` | R4 |
| G7 | No record of solved chapters; reputation can be farmed by re-accusing the same culprit; no campaign progression. | `GameManager`, `MainMenu` | R4 |
| G8 | `pause` is bound to ESC but nothing handles it — no pause menu, no way to save or return to the main menu, and once ESC frees the cursor it is never recaptured. | `Player._unhandled_input` | R5 |
| G9 | Present-evidence always shows the *first* unshown clue — the player cannot choose what to present; broken alibis are not tracked. | `Game._on_dialogue_present` | R1 |
| G10 | The deduction board "concludes" with any single clue; it never checks the case's evidence. | `Game._on_deduction_conclude` | R1 |
| G11 | Only the Chapter 1 NPC exists; Chapter 2's suspects (Silk Malone, Councilman Voss) are missing. | rooms | R2, R3 |

### Visual / audio / UX

| # | Gap | Where | Item |
|---|-----|-------|------|
| G12 | All world objects are untextured primitives (sphere clue, capsule NPC, grey box door, grey CSG rooms); no sprites or animation of any kind. | `Clue.gd`, `NPC.gd`, `Door.gd`, rooms | R6 |
| G13 | Design calls for "a single accent colour per case"; the noir post-process is pure greyscale with no accent support. | `noir_screen.gdshader` | R6 |
| G14 | No feedback on clue pickup beyond a sound; scene changes are hard cuts. | `Clue.gd`, `Door.gd` | R6 |
| G15 | The UI uses the default Godot theme; the localization table exists but no string goes through `tr()`. | `Game.tscn`, `MainMenu.gd` | R7 |

### Engineering

| # | Gap | Where | Item |
|---|-----|-------|------|
| G16 | No real coverage measurement — `make coverage` just re-runs the tests. | `Makefile` | R8 |
| G17 | `start_chapter`, `Door.interact`, and the menu's Continue/Quit call `change_scene_to_file`/`quit` directly, which makes those paths untestable. | several | R8 |
| G18 | CI installs Godot 4.3 while the project is now on 4.7. | `.github/workflows/ci.yml` | R8 |
| G19 | `Room.tscn` is an orphan template (never instanced) and chapter design docs are duplicated between `design.md` and `chapterN_design.md`. | `scenes/`, `docs/` | R8 |

## Roadmap

Status: ✅ done · 🟡 partial · 🚧 in progress · ⏳ planned

Statuses reflect the [verification table](#status-verification-2026-11-30) above,
not the original plan.

### R1 — Data-driven investigation ⏳
- `CaseData` gains `clues: Array[ClueData]`, `suspects: Array[SuspectData]`,
  `culprit`, `accent_color`. *(the fields exist; nothing reads them yet)*
- Accusation buttons are built from the case's suspects; a correct accusation
  needs the culprit **and** every case clue. Solving pays reputation once.
- Present-evidence opens an evidence picker; presenting the contradiction clue
  breaks the suspect's alibi (tracked and saved) and plays the confession.
- Deduction board lists each case clue as found/missing and reports progress.

### R2 — Case-driven room population ⏳
- Rooms expose `ClueSpots/Spot0..3` and `NPCSpots/Spot0..1`; `Game` spawns only
  the active case's uncollected clues and suspects for the loaded room.
- Collected clues never respawn.

### R3 — Author chapters 1–11 ✅
- Every chapter has a title, premise, 3–4 clues placed across the six rooms,
  two or three suspects with dialogue, contradictions and confessions, a
  culprit and an accent colour. Generated design docs live in `docs/design.md`.

### R4 — Persistence & progression ⏳
- Save v2: chapter, room, clues (with descriptions), reputation, solved
  chapters, broken alibis. Continue resumes in the saved room.
- Chapters unlock in order; solved chapters are marked on the main menu.

### R5 — Input & UI flow ⏳
- Opening any panel frees the cursor and freezes movement/look; closing all
  panels recaptures it.
- ESC opens a pause menu (Resume / Save / Main Menu).

### R6 — Sprite graphics & animation 🟡
- Hand-illustrated noir sprite art (8 character archetypes, 14 clue icons,
  Dick Noire portrait), chroma-keyed and processed by `tools/build_sprites.gd`
  into sprite sheets with `idle`, `talk` and `react` animations. ✅
- NPCs are billboarded `AnimatedSprite3D`s with a contact shadow and name tag;
  they switch to `talk` in dialogue and `react` when caught in a lie. ✅
- Clues are floating icons with a moiré shimmer shader in the case accent
  colour, a bob/turn idle animation and a collect animation. ✅
- Doors swing open; scenes fade in/out; a clue-found toast slides in. ✅
- The noir post-process keeps the case accent colour; rooms get materials, a
  practical lamp and venetian-blind light. ❌ *(rooms are untextured CSG boxes,
  the shader has no accent uniform, `blinds_texture()` is never used at runtime)*

### R7 — Noir UI theme & localization ⏳
- Shared `noir_theme.tres`; all user-facing UI strings go through `tr()`.

### R8 — Engineering 🟡
- `tools/coverage.py`: instruments every executable line in `scripts/`, runs
  the unit tests and fails below 100 % line coverage (`make coverage`). ❌
- Scene changes / quitting go through `GameManager.goto_scene` / `quit_game`. ❌
- CI on Godot 4.7.2; orphan `Room.tscn` and duplicated chapter docs removed. ✅

## Art-Style Gate (2026-11-30)

`docs/design.md` calls for "pure black and white", "high contrast" and a
"Moiré Motif ... interference patterns appear on surfaces". That is now
measured instead of asserted:

- **`tests/ArtStyle.gd`** — computes, over opaque pixels only, the greyscale
  channel spread, luminance standard deviation, hot-highlight and crushed-black
  fractions, fine-detail energy, and a Pearson correlation against the exact
  reference grating that `tools/apply_art_style.gd` stamps.
- **`tools/apply_art_style.gd`** — one-shot re-grade: forces greyscale, applies
  a filmic S-curve (black point 0.05, white point 0.95), then stamps two
  interference gratings (6 px and 7 px, ±0.14 rad) suppressed below luminance
  0.12 so crushed shadows stay clean.
- **`tools/art_report.gd`** — prints the metric table for every asset and exits
  non-zero on any failure (`--from <dir>` re-runs the gate against another
  directory, used to prove it rejects unstyled art).
- **`tools/build_fallback_icons.gd`** — rewrites the 10 procedural icons with
  low-key noir lighting: hard key light from the upper left, weak cold fill,
  hot rim, tight specular, ambient occlusion, directional falloff and an ink
  outline, finished with a filmic shoulder.
- **`_test_art_style()`** in `tests/UnitTests.gd` — gate G5. All 23 assets pass;
  restoring a single pre-style icon to the repo's previous version fails the
  suite with exit 1.

Measured separation on the current corpus: unstyled art scores **−0.04 … 0.01**
moiré correlation, styled art **0.12 … 0.36**, so the threshold sits at 0.06 —
midway through a wide gap.

## Next Up ⏳

Ordered by what currently blocks the game from being playable as designed:

1. **R1** — read `CaseData` in `Game._on_accuse` / `_on_dialogue_present` /
   `_on_deduction_conclude` (critical: chapters 2–11 are unwinnable today).
2. **R2** — `ClueSpots`/`NPCSpots` markers + spawn from the active case, and
   stop collected clues respawning (critical: every room shows Ch. 1 evidence).
3. **R5** — release the mouse and freeze movement while a panel is open; pause
   menu on ESC (critical: panel buttons are unclickable with a mouse).
4. **R4** — save v2 (room, clue descriptions, solved chapters, broken alibis).
5. **R7** — `noir_theme.tres` and route UI strings through `tr()`.
6. **R6 remainder** — room materials, practical lamp, venetian-blind light, and
   wire `accent_color` into the noir post-process.
7. **R8 remainder** — real `tools/coverage.py`, `goto_scene`/`quit_game`.

Then, from the design doc:

- Timed interrogation (pressure timer) from the Chapter 2 design.
- Per-case save slots (design: "Per-case save slots with autosave").
- Moiré-alignment puzzle: hidden text revealed by aligning interference
  patterns (design "Moiré Motif").
- Jazz trio score and typewriter SFX.
- Voice-over noir narration.

Release chores outstanding: main-menu music and default gameplay music,
main-menu lettering (the "DICK NOIRE" title is tiny, low-contrast and occluded
by the chapter list), and a version bump in `project.godot`.

## Stretch Goals

- Co-op detectives
- Branching cases
- Mod support (load extra `CaseData` from `user://cases`)
