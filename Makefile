.PHONY: test check-deadcode coverage precommit install-tools install-hooks export-web publish-web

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
	godot --headless --import
	$(MAKE) test

precommit: check-deadcode coverage
	@echo "Precommit checks passed."

export-web:
	mkdir -p builds/web
	godot --headless --export-release "Web" builds/web/index.html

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

