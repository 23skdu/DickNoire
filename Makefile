.PHONY: test check-deadcode coverage precommit

test:
	godot --headless --scene res://tests/TestRunner.tscn --quit
	godot --headless --scene res://tests/UnitTests.tscn --quit

check-deadcode:
	python3 tools/check_deadcode.py

coverage:
	godot --headless --import
	$(MAKE) test

precommit: check-deadcode coverage
	@echo "Precommit checks passed."
