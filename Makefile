.PHONY: test check-deadcode coverage precommit

# Unit tests write their output here so the success marker can be verified
# afterwards. .godot/ is gitignored.
UNIT_LOG := .godot/unit_tests.log

test:
	mkdir -p .godot
	godot --headless --scene res://tests/TestRunner.tscn --quit
	godot --headless --max-fps 60 --scene res://tests/UnitTests.tscn --quit-after 1800 > $(UNIT_LOG) 2>&1; status=$$?; cat $(UNIT_LOG); \
		[ $$status -eq 0 ] || exit $$status; \
		grep -q "Unit tests passed." $(UNIT_LOG)

check-deadcode:
	python3 tools/check_deadcode.py

coverage:
	godot --headless --import
	$(MAKE) test

precommit: check-deadcode coverage
	@echo "Precommit checks passed."
