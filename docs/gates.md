# Dick Noire — CI/CD Quality & Accuracy Gates

This document explains the automated quality and accuracy gates enforced locally
(via `.git/hooks/pre-commit` and `make precommit`) and in GitHub Actions CI
(`.github/workflows/ci.yml`).

---

## 1. Gate Overview

Every commit and pull request must pass all five stages of the `make precommit`
pipeline before code is accepted:

| Gate | Target / Command | Purpose |
|------|------------------|---------|
| **G1: Dead-Code & Orphan Script Gate** | `make check-deadcode` (`python3 tools/check_deadcode.py`) | Scans all `.gd`, `.tscn`, `.godot`, and `.cfg` files to verify every script in `scripts/` is referenced by at least one scene, resource, test, or autoload. Fails immediately if any unused script exists. |
| **G2: Asset & Translation Import Gate** | `godot --headless --import` | Runs Godot 4.7 headless asset import across textures (`assets/sprites/**`), audio (`assets/audio/**`), shaders (`shaders/**`), and localization CSVs (`locales/en.csv` -> `locales/en.en.translation`). Fails if any resource or global `class_name` fails to register or import. |
| **G3: Resource & Scene Integrity Gate** | `godot --headless --scene res://tests/TestRunner.tscn --quit` | Loads every core script (`scripts/*.gd`), every scene (`scenes/*.tscn`, `scenes/rooms/*.tscn`), every shader (`shaders/*.gdshader`), and every case resource (`resources/cases/case_1..11.tres`). Fails with exit code `1` on any parse error, broken `ExtResource`, or missing file. |
| **G4: Functional & Accuracy Unit Test Gate** | `godot --headless --max-fps 60 --scene res://tests/UnitTests.tscn --quit-after 1800` | Executes the automated unit and integration suite in `tests/UnitTests.gd` and verifies that `"Unit tests passed."` is emitted and the process exits `0`. |
| **G5: Film-Noir Art-Style Gate** | `_test_art_style()` inside G4 (`tests/ArtStyle.gd`) | Verifies every PNG under `assets/sprites/**` conforms to the design's art direction — see §5. Fails G4 (and therefore the commit) if any asset drifts off style. |

G1–G4 run as separate `make precommit` stages; **G5 runs inside G4** because it
is implemented as a test, so it needs no extra Makefile target and is reported
with the rest of the suite.

---

## 2. Accuracy Checks Enforced in `UnitTests.gd`

Gate **G4** validates gameplay, content, and technical accuracy across the entire
project:

1. **Input & Gamepad Bindings (`_test_input_bindings`)**
   - Confirms all 9 keyboard actions (`move_forward`, `move_back`, `move_left`,
     `move_right`, `interact`, `inventory`, `deduction`, `accusation`, `pause`)
     and gamepad axis/button bindings are registered idempotently.
2. **Clue Collection & Save/Load Round-Trip (`_test_clue_helpers`, `_test_save_file`)**
   - Verifies deduplicated clue collection, description lookup, autosave on
     pickup, and full state restoration (`chapter`, `reputation`, `clues`,
     `current_case`) from `user://save.cfg`.
3. **Case Data & Content Accuracy (`_test_case_data`)**
   - Audits all 11 cases (`case_1.tres` through `case_11.tres`): non-empty
     title, summary, culprit, unique clue IDs, valid room clue/suspect queries,
     and confirming every case's `culprit` exists in its `suspects` list.
4. **Sprite & Animation Library (`_test_sprite_library`)**
   - Verifies all 8 character archetypes (`aristocrat`, `bartender`, `cop`,
     `doctor`, `dockworker`, `femme_fatale`, `mobster`, `socialite`) load valid
     `SpriteFrames` with `idle`, `talk`, and `react` animations, all 14 clue
     icons load, Dick Noire's portrait loads, and procedural shadow/venetian-blind
     textures initialize.
5. **World Interactables & NPC Dialogue (`_test_interactables`, `_test_npc_dialogue`)**
   - Tests `Interactable`, `Clue` (sprite creation, bob animation, collection,
     despawn), `Door` (safe no-op when `target_room` is empty), and `NPC`
     (dialogue progression, reset, and empty-dialogue fallback).
6. **Room Topology & Bidirectional Reachability (`_test_rooms`)**
   - Instantiates all 6 rooms (`office`, `docks`, `warehouse`, `blue_parrot`,
     `mansion`, `precinct`), checks floor and `Spawns/DefaultSpawn`, verifies
     every door sits flush in its wall within the 12x12 footprint, and runs a
     forward and reverse BFS from `office` to guarantee no room is unreachable
     or a dead-end trap.
7. **In-Game HUD, Interrogation, Deduction & Accusation (`_test_game_scene`)**
   - Tests room loading, fallback to `office` on unknown room names, HUD
     counters, inventory/deduction board population, evidence presentation,
     contradiction detection, and reputation scoring on right/wrong accusations.
8. **Main Menu & Audio Settings (`_test_main_menu`)**
   - Verifies dynamic discovery of all 11 chapters, `Continue` button visibility,
     settings panel toggle, Master bus dB volume conversion, and persistence to
     `user://settings.cfg`.
9. **Localization Table Accuracy (`_test_localization`)**
   - Parses `locales/en.csv`, checks for duplicate or empty keys, and verifies
     compiled translations in `locales/en.en.translation` match the CSV source.
10. **Real-Frame Physics & Camera Controls (`_test_player_movement`)**
    - Steps real physics frames to verify `CharacterBody3D` velocity, footstep
      audio cooldown triggering, deceleration on key release, camera pitch
      clamping, and mouse cursor release on `ESC`.
11. **Film-Noir Art Style (`_test_art_style`)** — *gate G5*
    - Loads every PNG under `assets/sprites/{icons,characters,portraits}` and
      runs `tests/ArtStyle.problems()` against it, failing on any asset that is
      not greyscale, lacks contrast, has no hot highlights or crushed blacks,
      lacks fine line work, or is missing the moiré interference motif. Also
      asserts at least 20 assets are covered, so a deleted sprite cannot quietly
      shrink the gate.

---

## 3. Developer Tooling (`make install-tools`)

Run `make install-tools` to install useful Godot game development and CI validation
utilities via Homebrew:

- **`oxipng` / `pngquant` / `optipng`** — Lossless and lossy PNG sprite-sheet and
  icon optimization for `assets/sprites/**`.
- **`glslang` / `spirv-tools`** — GLSL / SPIR-V shader validation tools for Godot
  Forward+ shaders.
- **`ffmpeg`** — Audio/video conversion and processing for `assets/audio/**`.
- **`actionlint` / `shellcheck` / `jq`** — Linting and inspection for GitHub
  Actions workflows, hook scripts, and JSON/resource data.

---

## 4. Pre-Commit Hook Setup (`make install-hooks`)

To ensure no commit bypasses the quality gates locally:

```shell
make install-hooks
```

This installs `tools/pre-commit` into `.git/hooks/pre-commit`, which runs
`make precommit` automatically before every `git commit`. If any gate fails, the
commit is aborted with a non-zero exit status.

---

## 5. Art-Style Gate (G5) — `tests/ArtStyle.gd`

`docs/design.md` fixes the look of the game in three numbers-bearing rules:
**"Pure black and white"**, **"high contrast"** and the **"Moiré Motif —
interference patterns appear on surfaces"**. G5 turns each into a measurable
check so a sprite cannot silently drift off style.

### Metrics

All metrics are computed over **opaque pixels only** (`alpha >= 0.5`), so the
transparent padding around a sprite cannot dilute a result.

| Metric | Design rule | Threshold |
|--------|-------------|-----------|
| `spread` | Pure black and white | greyscale channel spread `<= 2` |
| `sd` | High contrast | luminance std. dev. `>= 0.25` |
| `hi_frac` | Hot highlights | fraction at luminance `>= 0.80` is `>= 0.01` |
| `lo_frac` | Crushed blacks | fraction at luminance `<= 0.12` is `>= 0.10` |
| `detail` | Fine line work | mean horizontal `abs(delta L)` `>= 0.02` |
| `moire` | Moiré Motif | correlation with the reference grating `>= 0.06` |

### The moiré check

`moire` is a **Pearson correlation between a high-passed copy of the artwork and
the exact reference grating** that `tools/apply_art_style.gd` stamps — two
interference gratings of 6 px and 7 px period rotated to ±0.14 rad.

Two details make it discriminate:

- **High-passing** with a 4 px difference tap. Faces, fabric and hand-drawn
  detail carry far more variance than the stamp does and would otherwise drown
  it; the tap cancels anything broader than a few pixels while passing the
  6 px and 7 px gratings at full gain.
- **Matching against the known pattern** rather than "some high frequency", so
  the gate verifies *the* motif rather than generic sharpness.

Measured on the current corpus: unstyled art scores **−0.04 … 0.01**, styled art
**0.12 … 0.36**. The threshold of `0.06` sits in the middle of that gap.

### Tools

| Command | Purpose |
|---------|---------|
| `godot --path . --script res://tools/art_report.gd` | Prints the metric table for all assets and exits non-zero on any failure. |
| `godot --path . --script res://tools/art_report.gd -- --from <dir>` | Re-runs the gate against another directory — used to prove it rejects art that has not been styled. |
| `godot --path . --script res://tools/apply_art_style.gd` | One-shot re-grade: greyscale → filmic S-curve (black 0.05 / white 0.95, strength 0.40) → moiré stamp. Writes in place; add `--out <dir>` to preview elsewhere first. |
| `godot --path . --headless --script res://tools/build_fallback_icons.gd -- --force` | Regenerates the 10 procedural icons with low-key noir lighting (key/fill/rim/spec, AO, ink outline, filmic shoulder). The 4 illustrated icons are never touched. |

> **The grade compounds.** `apply_art_style.gd` is a pipeline step, not an
> idempotent filter — re-running it pushes the contrast further each time.
> Restore the originals with `git checkout -- assets/sprites` before re-grading.

### Proven to bite

Restoring a single pre-style `bottle.png` from the previous commit makes the
suite fail:

```
FAIL: bottle.png is too flat for noir (luminance sd 0.124, want >= 0.25)
FAIL: bottle.png has no hot highlights (hi_frac 0.0000, want >= 0.01)
FAIL: bottle.png lacks fine line work (detail 0.0095, want >= 0.02)
FAIL: bottle.png lacks the moiré interference motif (correlation -0.006, want >= 0.06)
Unit tests FAILED (4)
```

Exit status `1`, so `make precommit` and CI both abort.

---

## 6. Coverage Proxy, CI Triggers & Deploy Path (S10)

- **`make coverage` (`tools/coverage.py`)** is a *function-coverage proxy*,
  not line coverage (Godot has none built in, and earlier docs claiming
  "100 % line coverage" were wrong). It classifies every function under
  `scripts/` as **tested** (named in `tests/`), **engine** (lifecycle
  callback), **indirect** (referenced by a caller but not named in tests) or
  **unref** (defined, referenced nowhere). The gate fails on test failures
  or any unref function. Being named in a test is a proxy for exercise, not
  proof every branch ran.
- **CI** (`.github/workflows/ci.yml`) runs `make precommit` on push to
  `main`, on pull requests, and by manual dispatch.
- **User content & generated assets**: mod cases under `user://cases` (S14)
  are validated as `CaseData` at load and skipped if malformed — they are
  player content, never a repo gate (G3 covers the built-ins). Voice-over
  clips under `assets/audio/vo/` (S16) are ordinary WAV imports under G2.
  Co-op inputs (S15) are covered by `_test_input_bindings` like the rest.
- **Deploy**: GitHub Pages for this repo is workflow-sourced
  (`build_type=workflow`), so the live path is
  `.github/workflows/publish-web.yml`, which now runs `make test` *before*
  exporting. Dispatch it with `make deploy-web`
  (`gh workflow run publish-web.yml`). `make publish-web` only mirrors a
  build onto the legacy `gh-pages` branch and does **not** deploy.
