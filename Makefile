.PHONY: test check-deadcode coverage precommit install-tools install-hooks export-web publish-web deploy-web

# Unit tests write their output here so the success marker can be verified
# afterwards. .godot/ is gitignored.
UNIT_LOG := .godot/unit_tests.log

BREW_TOOLS := oxipng pngquant optipng glslang spirv-tools actionlint shellcheck jq ffmpeg

install-tools:
	yes | HOMEBREW_NO_AUTO_UPDATE=1 brew install $(BREW_TOOLS)

install-hooks:
	chmod +x tools/pre-commit
	cp tools/pre-commit .git/hooks/pre-commit
	chmod +x .git/hooks/pre-commit
	@echo "Installed git pre-commit hook -> .git/hooks/pre-commit"

test:
	mkdir -p .godot
	godot --headless --scene res://tests/TestRunner.tscn --quit
	godot --headless --max-fps 60 --scene res://tests/UnitTests.tscn --quit-after 1800 > $(UNIT_LOG) 2>&1; status=$$?; cat $(UNIT_LOG); \
		[ $$status -eq 0 ] || exit $$status; \
		grep -q "Unit tests passed." $(UNIT_LOG)

check-deadcode:
	python3 tools/check_deadcode.py
	@if command -v shellcheck >/dev/null 2>&1; then shellcheck tools/pre-commit; fi
	@if command -v actionlint >/dev/null 2>&1; then actionlint; fi

coverage:
	python3 tools/coverage.py

precommit: check-deadcode coverage
	@echo "Precommit checks passed."

export-web:
	mkdir -p builds/web
	godot --headless --export-release "Web" builds/web/index.html

# Legacy mirror only: GitHub Pages for this repo is workflow-sourced
# (build_type=workflow), so pushing the gh-pages branch does NOT deploy.
# The live deploy path is `make deploy-web` below (S10).
publish-web: export-web
	@WT=$$(mktemp -d); \
	git worktree add "$$WT" gh-pages; \
	cp -f builds/web/* "$$WT"/; \
	cd "$$WT" && git add -A && \
	if ! git diff --cached --quiet; then \
		git commit -m "Publish web build to GitHub Pages"; \
		git push origin gh-pages; \
	else \
		echo "Web build unchanged."; \
	fi; \
	cd - >/dev/null && git worktree remove --force "$$WT"


# Deploy the live web build: dispatch the Publish Web Build workflow,
# which runs `make test`, exports Web, and deploys via GitHub Pages.
deploy-web:
	gh workflow run publish-web.yml
	@echo "Dispatched publish-web.yml - watch with: gh run watch"
