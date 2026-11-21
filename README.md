# Dick Noire

A 3D detective adventure game built with Godot 4 — the "film moiré" detective
genre: hardboiled film noir filtered through a moiré pattern aesthetic.

## Running

Open `project.godot` in the Godot 4.3+ editor and press **Play**. The main
scene is the title menu, `scenes/MainMenu.tscn`.

```shell
godot --path . --headless
```

## Development

- `make install-tools` — installs Homebrew utilities for Godot development (`oxipng`, `pngquant`, `optipng`, `glslang`, `spirv-tools`, `actionlint`, `shellcheck`, `jq`, `ffmpeg`).
- `make install-hooks` — installs the Git `pre-commit` hook so every commit passes all quality gates.
- `make test` — runs the headless test scenes (`tests/TestRunner.tscn`,
  `tests/UnitTests.tscn`).
- `make check-deadcode` — checks scripts for unused functions.
- `make coverage` — imports the project, then runs `make test`.
- `make precommit` — `check-deadcode` + `coverage`; this is what CI runs.

## Documentation

- `docs/design.md` — the main design document (includes chapter designs).
- `docs/roadmap.md` — the project roadmap.
- `docs/gates.md` — CI/CD quality and accuracy gates.

## License

Public domain — see [LICENSE](LICENSE).
