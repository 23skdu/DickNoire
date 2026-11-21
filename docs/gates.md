# Dick Noire — CI/CD Quality & Accuracy Gates

This document explains the automated quality and accuracy gates enforced locally
(via `.git/hooks/pre-commit` and `make precommit`) and in GitHub Actions CI
(`.github/workflows/ci.yml`).

---

## 1. Gate Overview

Every commit and pull request must pass all four stages of the `make precommit`
pipeline before code is accepted:

| Gate | Target / Command | Purpose |
|------|------------------|---------|
| **G1: Dead-Code & Orphan Script Gate** | `make check-deadcode` (`python3 tools/check_deadcode.py`) | Scans all `.gd`, `.tscn`, `.godot`, and `.cfg` files to verify every script in `scripts/` is referenced by at least one scene, resource, test, or autoload. Fails immediately if any unused script exists. |
| **G2: Asset & Translation Import Gate** | `godot --headless --import` | Runs Godot 4.7 headless asset import across textures (`assets/sprites/**`), audio (`assets/audio/**`), shaders (`shaders/**`), and localization CSVs (`locales/en.csv` -> `locales/en.en.translation`). Fails if any resource or global `class_name` fails to register or import. |
| **G3: Resource & Scene Integrity Gate** | `godot --headless --scene res://tests/TestRunner.tscn --quit` | Loads every core script (`scripts/*.gd`), every scene (`scenes/*.tscn`, `scenes/rooms/*.tscn`), every shader (`shaders/*.gdshader`), and every case resource (`resources/cases/case_1..11.tres`). Fails with exit code `1` on any parse error, broken `ExtResource`, or missing file. |
| **G4: Functional & Accuracy Unit Test Gate** | `godot --headless --max-fps 60 --scene res://tests/UnitTests.tscn --quit-after 1800` | Executes the automated unit and integration suite in `tests/UnitTests.gd` and verifies that `"Unit tests passed."` is emitted and the process exits `0`. |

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
