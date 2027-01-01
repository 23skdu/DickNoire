# Dick Noire — Roadmap

This project is released under the [Unlicense](https://unlicense.org).


## Status Verification (2026-11-30)

The roadmap below originally marked R1–R8 all ✅. A line-by-line re-read of the
code shows that several of those ticks describe **data that exists** rather than
**behaviour that runs** — the `CaseData` resources and `SpriteLibrary` are real,
but `Game.gd` still hard-codes Chapter 1 and the rooms are still static. The
table is the ground truth; the roadmap items have been re-marked to match.
*(Historical snapshot — superseded by the S1–S17 sections below, which is
also where every item it deferred got resolved.)*

| Item | Claimed | Actually | Evidence |
|------|---------|----------|----------|
| R1 Data-driven investigation | ✅ | ✅ | `Game._on_accuse` reads `case.culprit` and `case_clue_ids()`; `_on_dialogue_present` opens an evidence picker; `_on_deduction_conclude` requires every case clue. Verified by `_test_game_scene` (case 1). |
| R2 Case-driven room population | ✅ | ✅ | `ClueSpots/Spot0..3` + `NPCSpots/Spot0..1` markers in all six rooms; baked `Clue`/`NPC` instances removed; `_populate_room()` spawns active-case content and filters collected clues (no respawn). Verified by `_test_game_scene` + `_test_rooms`. |
| R3 Author chapters 1–11 | ✅ | ✅ | `resources/cases/case_1..11.tres` carry real titles, summaries, 4 clues, 3 suspects, contradictions, confessions, culprit and accent colour; `docs/design.md` mirrors them. |
| R4 Persistence & progression | ✅ | ✅ | `save_game`/`load_game` round-trip chapter, room, clue ids + descriptions, reputation, solved chapters and broken alibis; `start_chapter` resets case state. Verified by `_test_save_file`. |
| R5 Input & UI flow | ✅ | ✅ | `Player.frozen` gates movement/look; any open panel frees the mouse; ESC opens a pause menu (Resume / Save / Main Menu). Verified by `_test_player_movement` + `_test_game_scene`. |
| R6 Sprite graphics & animation | ✅ | ✅ | Sprite sheets, `SpriteLibrary`, NPC billboards, clue bob/collect, door swing (S13), scene fades (S3), clue toast (S3), moiré hidden-text reveal (S13); rooms carry noir floor/wall materials, a practical lamp and a venetian-blind mesh applied at runtime; `accent_color` is wired into `noir_screen.gdshader` and pushed per case in `Game._ready`; `blinds_texture()` used at runtime. |
| R7 Noir UI theme & localization | ✅ | ✅ | `themes/noir_theme.tres` applied to HUD and MainMenu; `tr()` used across Game/MainMenu; `locales/en.csv` holds 62 keys, all routed through `tr()` (completed S5, extended S11–S15). |
| R8 Engineering | ✅ | ✅ | CI installs Godot 4.7.2 and runs on push/PR (S10), `Room.tscn` gone, `tools/check_deadcode.py` runs as G1, `goto_scene`/`quit_game` exist, `tools/coverage.py` reports the honest function-coverage proxy (S17: 123 functions — 69 tested, 15 engine, 39 indirect, 0 unref). |

Art style is now enforced rather than aspirational — see
[Art-Style Gate](#art-style-gate-2026-11-30) below and `docs/gates.md` G5.

## Deep Analysis & Improvement Plan (2026-12-31) — S1–S10

Full re-read of every script (12 files, ~1,180 lines), scene, resource, shader,
test (989-line suite), tool and workflow against `docs/design.md`, baseline
`c5c1930` (Godot 4.7.2; `make test` green). The game is genuinely completable
(R1–R8 verified above), but the review found that several ticked claims again
describe data that exists rather than behaviour a player sees, plus defects
the suite cannot catch. Each finding maps to exactly one step below; each step
is one commit and must keep `make precommit` green.

| # | Finding (evidence) | Severity | Step |
|---|--------------------|----------|------|
| F1 | **Rooms have no collision.** Every CSG floor/wall in all 6 rooms has `use_collision=false` and there is no `StaticBody3D` anywhere, so the player falls through floors and walks through walls/doors. Tests run only 2 physics frames and never check settling or blocking. | Critical — game unplayable as a 3D space | S1 |
| F2 | Case `summary`, culprit and `reputation` are never shown in-game; HUD is a bare clamped `Chapter N \| Clues: N`. A player starting a chapter is never told the case. | Major UX | S2 |
| F3 | R6 claims a clue toast, scene fades and swinging doors — none exist in code. `SpriteLibrary.bust()` and the `dick_noire` portrait are built and tested but never used in dialogue. | Major (false claims + dormant art) | S3 |
| F4 | MainMenu discovers chapters in raw `DirAccess` order (1, 10, 11, 2…), shows none as solved/locked (R4's "marked on the main menu" is false), and the 11-button column overflows its fixed 240 px box. | Major UX | S4 |
| F5 | Localization is partial: 8 CSV keys unused (`ui.play`, `ui.inventory`, `ui.next`, `ui.present_evidence`, `ui.close`, `ui.conclude`, `ui.hud_*`), while HUD text, all interact prompts, dialogue buttons, the settings panel and "Found %d of %d" are hard-coded English. Pause has no gamepad binding; `Player` matches raw `KEY_ESCAPE`, not the `pause` action. | Major | S5 |
| F6 | Audio is 3 one-shot 22 kHz WAVs in `Default` bus only. `rain.wav` imports with `loop_mode=0`, so rain plays once for 2 s then silence. No music (design: jazz trio), no typewriter ticks, no accusation/confession stinger. | Major (design §Audio absent) | S6 |
| F7 | Interrogation is shallow: broken alibis are saved but never reflected when re-talking to a suspect, and the design's timed interrogation (Ch. 2) does not exist. | Major (design gap) | S7 |
| F8 | The design's Moiré Motif is only a shader flavour: no mechanic asks the player to align interference to reveal anything. `ClueData` has no hidden/reveal concept. | Major (design gap) | S8 |
| F9 | Wrong accusations can be spammed for −5 reputation each, unbounded below zero, with no per-suspect memory; reputation is invisible (F2). No mouse-sensitivity or fullscreen setting despite `settings.cfg` existing. Finishing Ch. 11 has no ending beat. | Major | S9 |
| F10 | Engineering honesty/deploy: `tools/coverage.py` counts test helpers (docs claim 100 % line coverage); CI and publish are manual-only and `publish-web.yml` exports **without running tests**; GitHub Pages is `build_type=workflow`, so `make publish-web`'s `gh-pages` branch pushes (last 2026-12-01) are not the live deploy path; stray untracked PNG `msk:` sits at the repo root; `project.godot` still `1.0.0`. | Major (release risk) | S10 |

### The 10 steps

#### S1 — Solid rooms
- Set `use_collision=true` on floor/walls in all 6 room scenes (doors already
  carry their own `Area3D` + box, so interaction raycasts still resolve).
- Extend `_test_rooms` (collision flags) and `_test_player_movement` (player
  settles on the floor after ~1 s; holding forward into a wall does not leave
  the 12×12 footprint). *Acceptance: both new checks fail on `c5c1930`.*

#### S2 — Case briefing & HUD
- Briefing panel at chapter start (title + `summary`, dismiss on click/interact)
  fed by a `GameManager.briefing_pending` flag set in `start_chapter` only.
- HUD shows chapter title, case-clue progress (`x/y`) and reputation via the
  dormant `ui.hud_*` keys plus new `ui.reputation` / `ui.briefing*` keys.

#### S3 — Feedback pass (toast, fades, portraits)
- Clue-found toast (title + auto-hide timer) wired through `Game.notify_clue_collected`.
- Fade-in on `Game`/`MainMenu` entry driven from `_process` (no awaited tweens
  needed for headless tests); fade-out stays a hard cut only where a scene
  change is already instant.
- Dialogue panel shows the speaker's `SpriteLibrary.bust()` portrait.

#### S4 — Main menu chapters: sorted, solved, locked
- Collect chapter resources, sort by `chapter`, suffix solved (`✓`), disable
  chapters past the unlock frontier (first unsolved) with a locked label.
- Wrap the chapter column in a `ScrollContainer`; show saved reputation.
  Existing label/count assertions updated to the new contract.

#### S5 — Finish localization & pause input
- Route every hard-coded user string through `tr()` (prompts, dialogue buttons,
  settings labels, deduction progress, inventory rows); regenerate
  `en.en.translation` via import; bump `EXPECTED_TRANSLATIONS`.
- `Player` reacts to the `pause` *action*; add a gamepad Start binding.

#### S6 — Audio: looping rain, noir score, buses
- `tools/generate_audio.py` (deterministic, stdlib only) regenerates a
  seamlessly-looping rain bed, an original looping jazz-noir trio score
  (walking bass + piano comping + brushed noise), typewriter ticks and a
  confession/accusation stinger as 22 kHz WAVs; rain import loops.
- `Music`/`SFX` buses ensured by `GameManager`; gameplay/menu music players on
  `Music`, ticks on dialogue advance, stinger on confession/correct accusation.

#### S7 — Interrogation depth: pressure timers & remembered confessions
- `SuspectData.pressure_seconds` (0 = untimed); Ch. 2 suspects get 30 s via
  `tools/build_cases.gd` regeneration. Timer label in dialogue; expiry closes
  the conversation politely (no penalty).
- Re-talking to a suspect in `broken_alibis` replays their confession/`react`
  instead of the generic script.

#### S8 — Moiré alignment reveals
- `ClueData.hidden` (+ generator flag): hidden clues render dimmed/shifted;
  keeping the crosshair on one fills an alignment meter in `Game._process`
  (broken by looking away) and only then collects. One hidden clue per case.

#### S9 — Progression integrity & settings
- Wrong-accusation penalty applies once per suspect per chapter (persisted in
  the save), reputation clamped at 0; solving Ch. 11 shows an ending line.
- Settings gain mouse-sensitivity and fullscreen, persisted in `settings.cfg`
  and applied by `GameManager`/`Player`.

#### S10 — Engineering honesty, CI/deploy hardening, release
- `tools/coverage.py` reports an honest function-coverage proxy (every
  `scripts/` function exercised or explicitly allow-listed) instead of the
  "100 % line coverage" claim in R8/`docs/gates.md`.
- CI runs on push/PR again; `publish-web.yml` runs `make test` before export;
  add `make deploy` dispatching that workflow (the live Pages path) and
  document that `gh-pages` branch pushes are a legacy mirror.
- Ignore stray `msk:` in `.gitignore`; accurate README (counts, deploy path);
  bump `project.godot` to `1.1.0`; mark S1–S10 in this file. **Then deploy.**

### Progress log

| Step | Status | Commit |
|------|--------|--------|
| S1 Solid rooms | ✅ done | `use_collision=true` on all CSG floor/walls (6 rooms); `_test_rooms` collision flags + `_test_player_movement` floor-settle/wall-block checks |
| S2 Case briefing & HUD | ✅ done | Briefing panel (`briefing_pending`, title+summary, click/E dismiss) + HUD title/case-progress/reputation; HUD & briefing tests |
| S3 Feedback pass | ✅ done | Clue toast (`notify_clue_collected`), Game/MainMenu fade-ins, dialogue bust portraits; toast/fade/portrait tests |
| S4 Main menu chapters | ✅ done | Sorted by `chapter`, solved ✓, locked past frontier (disabled), `ScrollContainer`, progress label; `saved_*` peek helpers + menu/save tests |
| S5 Localization & pause | ✅ done | All user strings via `tr()` (47 keys, none unused; dead `ui.play` removed), gamepad Start pause via `pause` action; localization/input/movement tests |
| S6 Audio & music | ✅ done | `tools/generate_audio.py` (looping rain, jazz-noir loop, typewriter tick, stinger), Music/SFX buses, runtime loop guarantee; bus/loop/SFX tests |
| S7 Interrogation depth | ✅ done | `pressure_seconds` timers (Ch. 2 = 30 s, wrong evidence −5 s, expiry shuts suspect down) + remembered-confession replay; dialogue/case tests |
| S8 Moiré alignment | ✅ done | `ClueData.hidden` (1 per case): ghosted clue revealed by 1.5 s crosshair alignment, E-gated until aligned; generator + tres data, alignment/gate tests |
| S9 Progression & settings | ✅ done | Wrong-accusation penalty once/suspect/chapter clamped ≥0 (persisted), Ch. 11 ending line, sensitivity+fullscreen settings; accusation/save/settings/movement tests |
| S10 Hardening & release | ✅ done | Honest coverage proxy (104 fns: 60 tested/14 engine/30 indirect/0 unref), CI on push/PR, publish workflow tests before export, `make deploy-web`, docs/.gitignore/version 1.1.0 |
| Deploy (web) | ✅ done | Publish Web Build run 53062406910 (tests + export + Pages deploy); live pck verified containing S6 audio; https://23skdu.github.io/DickNoire/ |

## Remaining Items Resolution (S11–S17)

Everything still open after S10: the ⏳ items under *Next Up* (per-case save
slots, voice-over narration), the three *Stretch Goals* (co-op detectives,
branching cases, mod support), the stale ❌ under R6 (door swing claimed but
never built; the room-dressing half of that bullet has since shipped), and
the moiré "hidden text" extension. Each step below is one commit and keeps
`make precommit` green.

#### S11 — Per-case save slots
- `save_game` also autosaves `user://slots/slot_<chapter>.cfg`;
  `has_slot`/`load_slot`/`delete_slot` on GameManager (shared `_save_to` /
  `_load_from` with the Continue save).
- Main menu gets a "Load save: Chapter N" button per chapter that has a slot.

#### S12 — Branching case outcomes
- A correct accusation branches on investigation path: culprit broken by
  evidence → **confessed** ending (+15 reputation); culprit convicted
  unbroken → **convicted** ending (+10). Outcome per chapter persisted in
  the save (`case_outcomes`) and shown on the chapter button.

#### S13 — R6 remainder: door swing & hidden-text reveal
- Doors swing on their hinge before travelling (deferred via a swing timer).
- Hidden clues reveal their text on alignment: toast shows the description,
  deduction board masks unfound hidden clues as "???".

#### S14 — Mod support (`user://cases`)
- `GameManager.mod_cases()` scans `user://cases/*.tres`; menu lists them
  `[MOD]` after built-ins; `_load_case` falls back to mods by chapter so
  mod saves round-trip. Invalid resources are skipped.

#### S15 — Co-op detectives (local 2P)
- Optional Player 2 (arrows + KP keys, or gamepad device 1) joins in-scene on
  first P2 input; shares panels/clues/dialogue freeze rules with Player 1.

#### S16 — Voice-over narration
- `tools/generate_vo.py` (espeak-ng) renders Chapter N intro narration +
  the Ch. 11 ending line to `assets/audio/vo/`; played from the briefing
  panel (and on the final accusation), stopped on dismiss.

#### S17 — Reconciliation & release
- Mark every item above ✅ with evidence, fix stale verification numbers,
  resolve design.md *Open Questions*, bump to 1.2.0, redeploy web, record run.

### Progress log (S11–S17)

| Step | Status | Commit |
|------|--------|--------|
| S11 Per-case save slots | ✅ done | Autoslot `user://slots/slot_<n>.cfg` per chapter + `has/load/delete_slot`, menu "Load save" buttons; save/menu tests |
| S12 Branching outcomes | ✅ done | Confessed (+15) vs convicted (+10) endings by alibi state; `case_outcomes` persisted + menu suffix; branch/save/menu tests |
| S13 Door swing & hidden text | ✅ done | Hinge door swing with deferred travel; hidden-clue text reveal on toast + "???" deduction masking; door/alignment/deduction tests (R6 ❌ bullet resolved) |
| S14 Mod support | ✅ done | `mod_case_paths`/`mod_cases`/`start_mod_case`, `_load_case` mod fallback, `[MOD]` menu entries (always unlocked); discovery/load/menu tests with a temp mod case |
| S15 Co-op detectives | ✅ done | Local Player 2 (arrows/KP/gamepad-1 poll) auto-joins on first input, visible partner sprite, shared freeze/prompt/alignment; input+movement tests |
| S16 Voice-over narration | ✅ done | espeak-ng `tools/generate_vo.py`: 11 case-intro narrations + ending line in `assets/audio/vo/`, played from briefing/final accusation, silent for mods; per-case clip tests |
| S17 Reconciliation & deploy | ✅ done | Every ⏳/❌/stretch item marked resolved with evidence above; design Open Questions answered; version 1.2.0; web redeploy recorded in the row below |
| Deploy (web, S17) | ✅ done | Publish Web Build run 53068792567 (tests + export + Pages); live pck (6.66 MB) verified containing `vo/case_11.wav`/`vo/ending.wav`; https://23skdu.github.io/DickNoire/ |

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

### R1 — Data-driven investigation ✅
- `CaseData` gains `clues: Array[ClueData]`, `suspects: Array[SuspectData]`,
  `culprit`, `accent_color`. *(the fields exist; nothing reads them yet)*
- Accusation buttons are built from the case's suspects; a correct accusation
  needs the culprit **and** every case clue. Solving pays reputation once.
- Present-evidence opens an evidence picker; presenting the contradiction clue
  breaks the suspect's alibi (tracked and saved) and plays the confession.
- Deduction board lists each case clue as found/missing and reports progress.

### R2 — Case-driven room population ✅
- Rooms expose `ClueSpots/Spot0..3` and `NPCSpots/Spot0..1`; `Game` spawns only
  the active case's uncollected clues and suspects for the loaded room.
- Collected clues never respawn.

### R3 — Author chapters 1–11 ✅
- Every chapter has a title, premise, 3–4 clues placed across the six rooms,
  two or three suspects with dialogue, contradictions and confessions, a
  culprit and an accent colour. Generated design docs live in `docs/design.md`.

### R4 — Persistence & progression ✅
- Save v2: chapter, room, clues (with descriptions), reputation, solved
  chapters, broken alibis. Continue resumes in the saved room.
- Chapters unlock in order; solved chapters are marked on the main menu.

### R5 — Input & UI flow ✅
- Opening any panel frees the cursor and freezes movement/look; closing all
  panels recaptures it.
- ESC opens a pause menu (Resume / Save / Main Menu).

### R6 — Sprite graphics & animation ✅
- Hand-illustrated noir sprite art (8 character archetypes, 14 clue icons,
  Dick Noire portrait), chroma-keyed and processed by `tools/build_sprites.gd`
  into sprite sheets with `idle`, `talk` and `react` animations. ✅
- NPCs are billboarded `AnimatedSprite3D`s with a contact shadow and name tag;
  they switch to `talk` in dialogue and `react` when caught in a lie. ✅
- Clues are floating icons with a moiré shimmer shader in the case accent
  colour, a bob/turn idle animation and a collect animation. ✅
- Doors swing open; scenes fade in/out; a clue-found toast slides in. ✅
- The noir post-process keeps the case accent colour; rooms get materials, a
  practical lamp and venetian-blind light. ✅ (`noir_screen.gdshader` accent
  uniform pushed per case in `Game._ready`; `Game._apply_room_materials` /
  `_add_room_lighting` dress every room at runtime, blinds included. The ❌
  this bullet carried until S17 predated that work.)

### R7 — Noir UI theme & localization ✅
- Shared `noir_theme.tres`; all user-facing UI strings go through `tr()`.

### R8 — Engineering ✅
- `tools/coverage.py`: honest function-coverage proxy (tested / engine /
  indirect / unref per `scripts/` function; fails on unref or test failure)
  since S10 — Godot has no line coverage, and the previous "100 % line
  coverage" claim was false. ✅ (corrected S10)
- Scene changes / quitting go through `GameManager.goto_scene` / `quit_game`. ✅
- CI on Godot 4.7.2 runs on push/PR since S10; the publish workflow tests
  before exporting; orphan `Room.tscn` and duplicated chapter docs removed. ✅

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

## Next Up ✅ — all items resolved (S17)

Nothing on this roadmap is open any more. What used to stand here, and where
it shipped:

- The old R1–R8 "ordered by what blocks playability" list — shipped in
  R1–R8 itself and verified in the table at the top of this file.
- Timed interrogation (Ch. 2 design) — ✅ S7 (pressure timers).
- Per-case save slots with autosave (design) — ✅ S11.
- Moiré Motif: alignment puzzle **and** hidden-text reveal — ✅ S8 + S13.
- Jazz trio score and typewriter SFX — ✅ S6 (procedural, generated).
- Voice-over noir narration — ✅ S16 (espeak-ng case intros + ending).
- Release chores (menu/gameplay music, version bump, title lettering) —
  ✅ S6 music, ✅ S10/S17 version bumps, lettering fixed pre-S1/S4.

New ideas belong in new dated sections above; they are not pre-existing
roadmap items.

## Stretch Goals ✅

- Co-op detectives — ✅ S15 (local Player 2 partner, arrows/KP/gamepad 1).
- Branching cases — ✅ S12 (confessed vs convicted endings per case,
  persisted and shown on the menu; campaign itself stays linear by design).
- Mod support (load extra `CaseData` from `user://cases`) — ✅ S14.
