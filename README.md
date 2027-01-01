# Dick Noire

A 3D detective adventure game built with Godot 4 — the "film moiré" detective
genre: hardboiled film noir filtered through a moiré pattern aesthetic.

## Running

Open `project.godot` in the Godot 4.3+ editor and press **Play**. The main
scene is the title menu, `scenes/MainMenu.tscn`.

```shell
godot --path . --headless
```

The game ships **11 authored cases** (`resources/cases/case_1..11.tres`) across
**6 rooms** (office, docks, warehouse, blue_parrot, mansion, precinct), with
evidence presentation, timed interrogations (Chapter 2), moiré-alignment
hidden clues, branching case endings, voice-over narration, a local
two-player co-op partner detective, per-case save slots, mod cases from
`user://cases`, and a procedural jazz-noir score. See `docs/roadmap.md` for
the S1–S17 improvement plans and their completion logs.

## Development

- `make install-tools` — installs Homebrew utilities for Godot development (`oxipng`, `pngquant`, `optipng`, `glslang`, `spirv-tools`, `actionlint`, `shellcheck`, `jq`, `ffmpeg`).
- `make install-hooks` — installs the Git `pre-commit` hook so every commit passes all quality gates.
- `make test` — runs the headless test scenes (`tests/TestRunner.tscn`,
  `tests/UnitTests.tscn`).
- `make check-deadcode` — checks scripts for unused functions.
- `make coverage` — imports the project, runs the tests, and reports the
  honest function-coverage proxy (tested / engine / indirect / unref per
  `scripts/` function; see `tools/coverage.py` — it is **not** line coverage).
- `make precommit` — `check-deadcode` + `coverage`; this is what CI runs
  (on push to `main` and on pull requests).
- `python3 tools/generate_audio.py` — regenerates the procedural audio
  (looping rain, jazz-noir music loop, typewriter tick, stinger).

## Deploying (web)

GitHub Pages is workflow-sourced, so the live deploy path is the
**Publish Web Build** workflow — it imports, runs `make test`, exports the
Web preset and deploys to Pages:

```shell
make deploy-web        # gh workflow run publish-web.yml
gh run watch           # optional: follow the run
```

Play the deployed build at <https://23skdu.github.io/DickNoire/>.
`make publish-web` only mirrors a build onto the legacy `gh-pages` branch;
it does **not** update the live site.

## Documentation

- `docs/design.md` — the main design document (includes chapter designs).
- `docs/roadmap.md` — the project roadmap.
- `docs/gates.md` — CI/CD quality and accuracy gates.

## License

Public domain — see [LICENSE](LICENSE).
