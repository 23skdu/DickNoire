extends Node

# Unit + integration tests for Dick Noire.
#
# Checks go through _check() instead of assert(): a failed assert() aborts the
# script, and because the suite is started by the Makefile the process could
# still exit 0 - silently "passing" a broken run. _check() records the failure
# so the whole suite keeps running, _finish() exits non-zero at the end, and the
# Makefile greps for the success marker to catch runs that die early.

const ROOMS: Array[String] = [
	"office", "docks", "warehouse", "blue_parrot", "mansion", "precinct",
]
const CASE_COUNT: int = 11
const KEY_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right",
	"interact", "inventory", "deduction", "accusation", "pause",
]
const PAD_AXIS_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right",
]
const PAD_BUTTON_ACTIONS: Array[String] = [
	"interact", "inventory", "deduction", "accusation", "pause",
]
const P2_ACTIONS: Array[String] = [
	"p2_move_forward", "p2_move_back", "p2_move_left", "p2_move_right",
	"p2_interact", "p2_turn_left", "p2_turn_right",
]
const EXPECTED_TRANSLATIONS: int = 62
## Floor on the number of sprite assets the art-style gate covers.
const EXPECTED_ART_ASSETS: int = 20
const ArtStyle := preload("res://tests/ArtStyle.gd")

var _failures: Array[String] = []


func _ready() -> void:
	var gm = get_node("/root/GameManager")
	_reset_manager(gm)

	_test_input_bindings(gm)
	_test_clue_helpers(gm)
	_test_save_file(gm)
	_test_case_data(gm)
	_test_sprite_library()
	_test_art_style()
	_test_interactables(gm)
	_test_npc_dialogue()
	_test_rooms()
	_test_game_scene(gm)
	_test_main_menu(gm)
	_test_localization()

	# Movement needs real physics frames, so it runs asynchronously and is the
	# last test before the report.
	await _test_player_movement(gm)
	# Give nodes deleted with queue_free() a frame to be flushed before exit.
	await get_tree().process_frame
	await get_tree().process_frame
	_finish()


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		print("FAIL: " + msg)


func _finish() -> void:
	if _failures.is_empty():
		print("Unit tests passed.")
		get_tree().quit(0)
	else:
		print("Unit tests FAILED (%d):" % _failures.size())
		for f in _failures:
			print("  - " + f)
		get_tree().quit(1)


func _reset_manager(gm) -> void:
	gm.current_chapter = 1
	gm.current_room = "office"
	gm.pending_room = "office"
	gm.pending_spawn = "DefaultSpawn"
	gm.clues.clear()
	gm.reputation = 0
	gm.solved_chapters.clear()
	gm.broken_alibis.clear()
	gm.wrong_accusations.clear()
	gm.case_outcomes.clear()
	gm.briefing_pending = false
	gm._load_case(1)


# Children queued for deletion are still in the tree until the end of the
# frame, so refresh helpers must count only the live ones.
func _live_count(node: Node) -> int:
	var n := 0
	for c in node.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n


func _live_child(node: Node, index: int) -> Node:
	var live := []
	for c in node.get_children():
		if not c.is_queued_for_deletion():
			live.append(c)
	if index < 0 or index >= live.size():
		return null
	return live[index] as Node


func _collect_doors(node: Node, out: Array) -> void:
	if "target_room" in node and "target_spawn" in node:
		out.append(node)
	for c in node.get_children():
		_collect_doors(c, out)


# Collects every node exposing the given script property, so tests can find
# case-spawned clues (clue_id) and suspects (npc_name) inside a room.
func _find_by_property(node: Node, prop: String, out: Array) -> void:
	if prop in node:
		out.append(node)
	for c in node.get_children():
		_find_by_property(c, prop, out)


# Game.tscn autoplays rain; stop every player before freeing so the dummy
# headless audio driver does not keep the playbacks alive until exit.
func _stop_audio(game) -> void:
	for path in ["Audio/RainPlayer", "Audio/FootstepPlayer", "Audio/CluePlayer", "Audio/MusicPlayer", "Audio/TypewriterPlayer", "Audio/StingerPlayer", "Audio/NarrationPlayer"]:
		var player = game.get_node_or_null(path)
		if player != null:
			player.stop()


# --- GameManager -------------------------------------------------------------

func _test_input_bindings(gm) -> void:
	# GameManager._setup_input() must register every action the game reads.
	for a in KEY_ACTIONS:
		_check(InputMap.has_action(a), "input action missing: " + a)
		if not InputMap.has_action(a):
			continue
		var has_key := false
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				has_key = true
		_check(has_key, "no keyboard binding for action: " + a)
	for a in PAD_AXIS_ACTIONS:
		var has_axis := false
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadMotion:
				has_axis = true
		_check(has_axis, "no gamepad axis binding for action: " + a)
	for a in PAD_BUTTON_ACTIONS:
		var has_button := false
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton:
				has_button = true
		_check(has_button, "no gamepad button binding for action: " + a)

	# co-op partner actions (S15): keyboard-bound, no pad bindings (polled)
	for a in P2_ACTIONS:
		_check(InputMap.has_action(a), "co-op input action missing: " + a)
		if InputMap.has_action(a):
			var has_key := false
			for e in InputMap.action_get_events(a):
				if e is InputEventKey:
					has_key = true
			_check(has_key, "no keyboard binding for co-op action: " + a)

	# Re-running setup must be idempotent - no duplicated events.
	var before := {}
	for a in KEY_ACTIONS:
		before[a] = InputMap.action_get_events(a).size()
	gm._setup_input()
	gm._setup_input()
	for a in KEY_ACTIONS:
		_check(InputMap.action_get_events(a).size() == before[a],
			"_setup_input duplicated bindings for action: " + a)


func _test_clue_helpers(gm) -> void:
	gm.clues.clear()
	gm.reputation = 0
	gm.collect_clue("test_clue", "desc")
	_check(gm.has_clue("test_clue"), "collect_clue failed")
	_check(gm.clues.size() == 1, "clue count wrong after collect")
	gm.collect_clue("test_clue", "desc")
	_check(gm.clues.size() == 1, "duplicate clue was added")
	_check(not gm.has_clue("missing_clue"), "unknown clue reported as collected")
	_check(gm.get_clue_description("missing_clue") == "", "unknown clue should have an empty description")
	_check(gm.get_clue_description("test_clue") == "desc", "clue description not returned")
	_check(gm.has_save(), "collect_clue should autosave")

	# case progress helpers drive the deduction board and the accusation check
	var ids: Array = gm.case_clue_ids()
	_check(ids.size() == 3 and ids[0] == "cigarette_case" and ids[1] == "ledger" and ids[2] == "photo",
		"case_clue_ids wrong: %s" % str(ids))
	_check(not gm.has_all_case_clues(), "no case clue collected yet")
	gm.collect_clue("cigarette_case", "Case clue")
	_check(not gm.has_all_case_clues(), "one of three case clues is not enough")
	gm.collect_clue("ledger", "Case clue")
	gm.collect_clue("photo", "Case clue")
	_check(gm.has_all_case_clues(), "all case clues collected")
	_check(gm.case_clue_progress()[0] == 3 and gm.case_clue_progress()[1] == 3,
		"case_clue_progress wrong: %s" % str(gm.case_clue_progress()))
	_check(not gm.is_chapter_solved(1), "chapter 1 should not be solved yet")
	_check(gm.mark_chapter_solved(1), "first conviction should be recorded")
	_check(gm.is_chapter_solved(1), "chapter 1 should now be solved")
	_check(not gm.mark_chapter_solved(1), "re-convicting should not pay twice")
	gm.break_alibi("Eddie Malloy")
	gm.break_alibi("Eddie Malloy")
	_check(gm.broken_alibis.size() == 1 and gm.broken_alibis[0] == "Eddie Malloy",
		"break_alibi should record a suspect once: %s" % str(gm.broken_alibis))
	_check(gm.has_broken_alibi("Eddie Malloy") and not gm.has_broken_alibi("Nobody"),
		"has_broken_alibi wrong (S7)")
	# wrong-accusation penalty records once per suspect per chapter (S9)
	_check(gm.record_wrong_accusation(1, "Eddie Malloy"), "first wrong accusation should record")
	_check(not gm.record_wrong_accusation(1, "Eddie Malloy"), "repeat wrong accusation must not record again")
	_check(gm.has_wrong_accusation(1, "Eddie Malloy") and not gm.has_wrong_accusation(2, "Eddie Malloy"),
		"wrong accusations should be keyed by chapter")
	# branching outcomes record per chapter (S12)
	gm.record_case_outcome(2, "confessed")
	_check(gm.case_outcome(2) == "confessed" and gm.case_outcome(3) == "",
		"case_outcome wrong: '%s' / '%s'" % [gm.case_outcome(2), gm.case_outcome(3)])
	_check(gm.has_method("goto_scene") and gm.has_method("quit_game"),
		"scene/quit helpers missing (roadmap R8)")


func _test_save_file(gm) -> void:
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists("user://save.cfg"):
		dir.remove("save.cfg")
	_check(not gm.has_save(), "has_save() should be false without a save file")
	_check(gm.load_game() == false, "load_game() should fail without a save file")
	gm.delete_slot(4)
	_check(not gm.has_slot(4) and gm.load_slot(4) == false, "slot 4 should be absent after delete (S11)")
	# save peeks (S4) fall back to defaults with no save file
	_check(gm.saved_chapter() == 1 and gm.saved_reputation() == 0 and gm.saved_solved_chapters().is_empty(),
		"save peeks should default without a save file")

	# full round trip: chapter + clues + reputation + case progress
	gm.current_chapter = 4
	gm.reputation = 30
	gm.clues.clear()
	gm.collect_clue("save_a", "Alpha")
	gm.collect_clue("save_b", "Beta")
	gm.solved_chapters.clear()
	gm.solved_chapters.append(2)
	gm.solved_chapters.append(4)
	gm.broken_alibis.clear()
	gm.broken_alibis.append("Eddie Malloy")
	gm.wrong_accusations.clear()
	gm.wrong_accusations.append("4:Eddie Malloy")
	gm.case_outcomes.clear()
	gm.record_case_outcome(4, "confessed")
	gm.save_game()
	_check(gm.has_save(), "has_save() should be true after save_game()")
	gm.current_chapter = 1
	gm.reputation = 0
	gm.clues.clear()
	gm.solved_chapters.clear()
	gm.broken_alibis.clear()
	gm.wrong_accusations.clear()
	gm.case_outcomes.clear()
	gm.current_case = null
	_check(gm.load_game(), "load_game() failed on an existing save")
	_check(gm.current_chapter == 4, "chapter not restored (got %s)" % gm.current_chapter)
	_check(gm.reputation == 30, "reputation not restored (got %s)" % gm.reputation)
	_check(gm.clues.size() == 2, "clue count not restored (got %d)" % gm.clues.size())
	_check(gm.has_clue("save_a") and gm.has_clue("save_b"), "clue ids not restored")
	# without descriptions the evidence picker and inventory are blank after Continue
	_check(gm.get_clue_description("save_a") == "Alpha" and gm.get_clue_description("save_b") == "Beta",
		"clue descriptions not restored: %s" % str(gm.clues))
	_check(gm.solved_chapters.size() == 2 and gm.solved_chapters[0] == 2 and gm.solved_chapters[1] == 4,
		"solved_chapters not restored: %s" % str(gm.solved_chapters))
	_check(gm.broken_alibis.size() == 1 and gm.broken_alibis[0] == "Eddie Malloy",
		"broken_alibis not restored: %s" % str(gm.broken_alibis))
	_check(gm.wrong_accusations.size() == 1 and gm.has_wrong_accusation(4, "Eddie Malloy")
		and not gm.has_wrong_accusation(1, "Eddie Malloy"),
		"wrong_accusations not restored: %s" % str(gm.wrong_accusations))
	_check(gm.case_outcome(4) == "confessed" and gm.case_outcome(2) == "",
		"case_outcomes not restored: %s" % str(gm.case_outcomes))
	_check(gm.current_case != null and gm.current_case.get("chapter") == 4,
		"case for the saved chapter was not loaded")
	# peeks (S4) read the same file the menu uses, independent of live state
	gm.solved_chapters.clear()
	gm.reputation = 0
	_check(gm.saved_chapter() == 4 and gm.saved_reputation() == 30
		and gm.saved_solved_chapters().size() == 2 and gm.saved_solved_chapters()[1] == 4,
		"save peeks wrong: ch=%s rep=%s solved=%s" % [gm.saved_chapter(), gm.saved_reputation(), gm.saved_solved_chapters()])
	# per-case slot (S11): autosave wrote slot 4; loading it restores that case
	_check(gm.has_slot(4), "save_game should autosave a per-case slot for chapter 4")
	gm.current_chapter = 9
	gm.reputation = 0
	gm.clues.clear()
	_check(gm.load_slot(4) and gm.current_chapter == 4 and gm.reputation == 30 and gm.has_clue("save_a"),
		"load_slot(4) should restore the chapter 4 slot")
	_check(gm.load_slot(99) == false, "load_slot for an unknown chapter should fail")
	gm.delete_slot(4)
	_check(not gm.has_slot(4), "delete_slot should remove the slot file")
	_reset_manager(gm)
	gm.save_game()


func _test_case_data(gm) -> void:
	var chapters := []
	for i in range(1, CASE_COUNT + 1):
		var path := "res://resources/cases/case_%d.tres" % i
		var c = load(path)
		_check(c != null, "case file missing: " + path)
		if c == null:
			continue
		_check(str(c.get("title")) != "", "case %d has no title" % i)
		_check(str(c.get("summary")) != "", "case %d has no summary" % i)
		_check(str(c.get("culprit")) != "", "case %d has no culprit" % i)
		var ids: PackedStringArray = c.get_clue_ids()
		_check(ids.size() >= 1, "case %d has no clue ids" % i)
		var seen := {}
		for id in ids:
			_check(not seen.has(id), "case %d has a duplicate clue id: %s" % [i, id])
			seen[id] = true
			_check(c.get_clue(id) != null, "case %d get_clue(%s) failed" % [i, id])
		_check(c.get_clue("nonexistent") == null, "get_clue should return null for missing id")
		_check(c.get_suspect(str(c.get("culprit"))) != null, "case %d culprit not in suspects" % i)
		var hidden_count := 0
		for cl in c.clues:
			if bool(cl.get("hidden")):
				hidden_count += 1
		_check(hidden_count == 1, "case %d should hide exactly one clue behind the moiré (S8), got %d" % [i, hidden_count])
		_check(c.get_suspect("nonexistent") == null, "get_suspect should return null for missing suspect")
		var room_clues: Array = c.clues_in_room(c.clues[0].room)
		_check(room_clues.size() >= 1, "clues_in_room should return matching clues")
		var room_suspects: Array = c.suspects_in_room(c.suspects[0].room)
		_check(room_suspects.size() >= 1, "suspects_in_room should return matching suspects")
		chapters.append(int(c.get("chapter")))
	for a in range(chapters.size()):
		for b in range(a + 1, chapters.size()):
			_check(chapters[a] != chapters[b], "duplicate case chapter numbers")

	# _load_case resolves the right file, and reports unknown chapters
	gm._load_case(2)
	_check(gm.current_case != null, "_load_case(2) failed")
	_check(gm.current_case.get("chapter") == 2, "_load_case loaded the wrong chapter")
	gm._load_case(99)
	_check(gm.current_case == null, "_load_case should clear current_case for an unknown chapter")
	gm._load_case(1)

	# mod support (S14): a CaseData saved under user://cases is discovered,
	# validated, and loadable by chapter (so mod saves round-trip)
	var mod_res = load("res://resources/cases/case_1.tres").duplicate()
	mod_res.chapter = 42
	mod_res.title = "Mod Test Case"
	DirAccess.make_dir_recursive_absolute("user://cases")
	_check(ResourceSaver.save(mod_res, "user://cases/zz_unit_mod.tres") == OK,
		"test mod case should save under user://cases")
	_check(gm.mod_case_paths().has("user://cases/zz_unit_mod.tres"), "mod_case_paths should find the mod")
	var mod_found := false
	for entry in gm.mod_cases():
		if int(entry["chapter"]) == 42 and str(entry["title"]) == "Mod Test Case":
			mod_found = true
	_check(mod_found, "mod_cases should validate and list the mod case")
	gm._load_case(42)
	_check(gm.current_case != null and str(gm.current_case.get("title")) == "Mod Test Case"
		and gm.current_case_is_mod, "_load_case(42) should fall back to the mod")
	gm._load_case(1)
	_check(not gm.current_case_is_mod, "built-in case should clear the mod flag")
	var mod_dir = DirAccess.open("user://cases")
	if mod_dir != null and mod_dir.file_exists("zz_unit_mod.tres"):
		mod_dir.remove("zz_unit_mod.tres")
	_check(not gm.mod_case_paths().has("user://cases/zz_unit_mod.tres"), "mod cleanup failed")

	# CaseData, ClueData, SuspectData defaults
	var cd = CaseData.new()
	_check(cd.chapter == 1, "CaseData default chapter wrong")
	_check(cd.title == "", "CaseData default title wrong")
	_check(cd.clues.is_empty(), "CaseData default clues wrong")
	_check(cd.get_clue_ids().is_empty(), "CaseData default get_clue_ids wrong")
	var cld = ClueData.new()
	_check(cld.id == "" and cld.room == "office" and not cld.hidden, "ClueData defaults wrong")
	var sd = SuspectData.new()
	_check(sd.name == "" and sd.archetype == "mobster", "SuspectData defaults wrong")
	_check(sd.pressure_seconds == 0, "SuspectData pressure default should be untimed (S7)")
	# chapter 2 is the timed-interrogation chapter (S7, design Ch. 2)
	var case2 = load("res://resources/cases/case_2.tres")
	for s in case2.suspects:
		_check(int(s.get("pressure_seconds")) == 30,
			"case 2 suspect %s should have 30s pressure (got %s)" % [s.name, s.get("pressure_seconds")])


func _test_sprite_library() -> void:
	for arch in SpriteLibrary.ARCHETYPES:
		var frames := SpriteLibrary.character_frames(arch)
		_check(frames != null, "character_frames failed for " + arch)
		if frames != null:
			_check(frames.has_animation("idle") and frames.has_animation("talk") and frames.has_animation("react"),
				"missing animations for " + arch)
			_check(frames.get_frame_count("idle") == 8, "idle frame count wrong for " + arch)
		var bust := SpriteLibrary.bust(arch)
		_check(bust != null, "bust failed for " + arch)
	_check(SpriteLibrary.resolve_archetype("unknown_arch") == SpriteLibrary.DEFAULT_ARCHETYPE,
		"unknown archetype should fall back to default")
	for ic in SpriteLibrary.ICONS:
		var tex := SpriteLibrary.clue_icon(ic)
		_check(tex != null, "clue_icon failed for " + ic)
	_check(SpriteLibrary.resolve_icon("unknown_icon") == SpriteLibrary.DEFAULT_ICON,
		"unknown icon should fall back to default")
	_check(SpriteLibrary.portrait("dick_noire") != null, "dick_noire portrait missing")
	_check(SpriteLibrary.portrait("no_such_portrait") == null, "missing portrait should return null")
	_check(SpriteLibrary.shadow_texture() != null, "shadow_texture failed")
	_check(SpriteLibrary.blinds_texture() != null, "blinds_texture failed")
	_check(SpriteLibrary.character_pixel_size() > 0.0, "character_pixel_size wrong")


# --- art style ----------------------------------------------------------------

# The design calls for pure black and white, high contrast and the Moiré Motif.
# tests/ArtStyle.gd turns that into numbers; tools/art_report.gd prints them for
# a human, and this test stops CI when an asset drifts off style. Re-grade the
# sprites with `godot --path . --script res://tools/apply_art_style.gd`.
func _test_art_style() -> void:
	var paths := ArtStyle.asset_paths()
	_check(not paths.is_empty(), "no sprite assets found to check")
	_check(paths.size() >= EXPECTED_ART_ASSETS,
		"expected at least %d sprite assets, found %d" % [EXPECTED_ART_ASSETS, paths.size()])
	for path in paths:
		var issues := ArtStyle.problems(path)
		for issue in issues:
			_check(false, issue)


# --- world objects -----------------------------------------------------------

func _test_interactables(gm) -> void:
	# base interactable prompt
	var base = Interactable.new()
	_check(base.get_prompt() == "Press E to interact", "default interact prompt wrong")
	base.prompt_text = "Look closer"
	_check(base.get_prompt() == "Look closer", "interact prompt not updated")
	base.free()

	# clue builds its own visuals, collects once, then despawns
	var clue = load("res://scenes/Clue.tscn").instantiate()
	clue.clue_id = "unit_test_clue"
	clue.description = "Collected during unit tests"
	add_child(clue)  # _ready builds the prompt, mesh and collision
	_check(clue.get_prompt() == "Press E to pick up clue", "clue prompt wrong")
	_check(clue.get_child_count() >= 2, "clue should build its mesh and collision in _ready")
	var before: int = gm.clues.size()
	clue.interact(null)
	_check(gm.clues.size() == before + 1, "clue was not collected")
	_check(gm.has_clue("unit_test_clue"), "collected clue id missing")
	_check(gm.get_clue_description("unit_test_clue") == "Collected during unit tests", "clue description missing")
	_check(clue.is_queued_for_deletion(), "collected clue should despawn")

	# hidden clue (S8): E alone cannot collect it until alignment completes
	var hclue = load("res://scenes/Clue.tscn").instantiate()
	hclue.clue_id = "moire_gate_clue"
	hclue.hidden = true
	add_child(hclue)
	_check(is_equal_approx(hclue.sprite.modulate.a, 0.25), "hidden clue should start ghosted behind the moiré")
	hclue.interact(null)
	_check(not gm.has_clue("moire_gate_clue") and not hclue.is_queued_for_deletion(),
		"unaligned hidden clue must not collect")
	hclue.add_alignment(1.0)
	hclue.interact(null)
	_check(gm.has_clue("moire_gate_clue") and hclue.is_queued_for_deletion(),
		"fully aligned hidden clue should collect")

	# a door with no target must be a safe no-op
	var door = load("res://scenes/Door.tscn").instantiate()
	add_child(door)  # _ready builds the prompt, mesh and collision
	_check(door.get_prompt() == "Press E to enter", "door prompt wrong")
	_check(door.get_child_count() >= 2, "door should build its mesh and collision in _ready")
	var pending_room: String = gm.pending_room
	var pending_spawn: String = gm.pending_spawn
	door.target_room = ""
	door.interact(null)
	_check(gm.pending_room == pending_room and gm.pending_spawn == pending_spawn,
		"a door without a target changed the current room")

	# door swing (S13): interact starts the hinge swing, travel is deferred
	door.target_room = "docks"
	door.auto_travel = false
	door.interact(null)
	_check(door.swinging and gm.pending_room == "docks" and gm.current_room == "docks",
		"door interact should start swinging toward its target room")
	door._process(0.225)
	_check(door.pivot.rotation.y < 0.0 and door.swing_progress() > 0.4,
		"door should be mid-swing (rot %s)" % door.pivot.rotation.y)
	door._process(0.3)
	_check(is_equal_approx(door.swing_progress(), 1.0)
		and is_equal_approx(door.pivot.rotation.y, door.SWING_ANGLE),
		"door swing should complete at SWING_ANGLE (rot %s)" % door.pivot.rotation.y)
	_check(not door.travelled, "auto_travel=false door must not change scene")
	door.free()
	gm.current_room = "office"
	gm.pending_room = "office"


func _test_npc_dialogue() -> void:
	var npc = load("res://scenes/NPC.tscn").instantiate()
	add_child(npc)  # _ready builds the prompt and visuals
	_check(npc.get_prompt() == "Press E to talk", "NPC prompt wrong")
	_check(npc.get_child_count() >= 2, "NPC should build its visuals in _ready")
	npc.npc_name = "Detective"
	npc.dialogue = PackedStringArray(["Line one.", "Line two."])
	_check(npc.current_line() == "Line one.", "NPC first line wrong")
	_check(npc.advance(), "NPC should have a second line")
	_check(npc.current_line() == "Line two.", "NPC second line wrong")
	_check(not npc.advance(), "NPC should stop after the last line")
	npc.reset_dialogue()
	_check(npc.current_line() == "Line one.", "NPC should restart after reset")
	_check(npc.advance(), "NPC advance after reset failed")

	# an empty script degrades to "..." instead of crashing
	npc.dialogue = PackedStringArray()
	npc.reset_dialogue()
	_check(npc.current_line() == "...", "empty NPC dialogue should fall back to ...")
	_check(not npc.advance(), "empty NPC dialogue should not advance")
	npc.free()


# --- rooms -------------------------------------------------------------------

func _test_rooms() -> void:
	var spawn_names := {}
	var doors := []
	for rn in ROOMS:
		var path := "res://scenes/rooms/%s.tscn" % rn
		var scene = load(path)
		_check(scene != null, "room scene missing: " + path)
		if scene == null:
			continue
		var inst = scene.instantiate()
		add_child(inst)  # run _ready so doors/clues/NPCs build their visuals
		_check(inst.get_node_or_null("Floor") != null, "%s has no floor" % rn)
		_check(inst.get_node_or_null("Spawns/DefaultSpawn") != null, "%s has no DefaultSpawn" % rn)
		# solid rooms (S1): CSG shells must collide or the player falls through
		# the floor and walks through walls (all use_collision=false on c5c1930)
		for child in inst.get_children():
			if child is CSGBox3D:
				_check(child.use_collision, "%s %s must have use_collision=true" % [rn, String(child.name)])
		# spot markers the active case spawns into (roadmap R2)
		for i in range(4):
			var spot = inst.get_node_or_null("ClueSpots/Spot%d" % i)
			_check(spot != null, "%s missing ClueSpots/Spot%d" % [rn, i])
			if spot != null:
				_check(absf(spot.position.x) <= 6.0 and absf(spot.position.z) <= 6.0 and spot.position.y > 0.0,
					"%s ClueSpots/Spot%d sits outside the room: %s" % [rn, i, spot.position])
		for i in range(2):
			var nspot = inst.get_node_or_null("NPCSpots/Spot%d" % i)
			_check(nspot != null, "%s missing NPCSpots/Spot%d" % [rn, i])
			if nspot != null:
				_check(absf(nspot.position.x) <= 6.0 and absf(nspot.position.z) <= 6.0 and nspot.position.y > 0.0,
					"%s NPCSpots/Spot%d sits outside the room: %s" % [rn, i, nspot.position])
		# no baked-in evidence: the active case provides it (roadmap R2)
		var baked := []
		_find_by_property(inst, "clue_id", baked)
		_check(baked.is_empty(), "%s has baked-in clue instances" % rn)
		baked.clear()
		_find_by_property(inst, "npc_name", baked)
		_check(baked.is_empty(), "%s has baked-in NPC instances" % rn)
		var spawns = inst.get_node_or_null("Spawns")
		var names: Array[String] = []
		if spawns != null:
			for s in spawns.get_children():
				names.append(String(s.name))
		spawn_names[rn] = names
		var found := []
		_collect_doors(inst, found)
		_check(found.size() >= 1, "%s has no doors" % rn)
		for d in found:
			_check(d.get_child_count() >= 2, "%s door '%s' should build its mesh and collision" % [rn, String(d.name)])
			# a door is 1.2 wide along its local X axis, so on a side wall its
			# width must run along Z and on a north/south wall along X
			var dpos: Vector3 = d.position
			var width_axis: Vector3 = d.global_transform.basis.x.normalized()
			if absf(dpos.x) >= 5.0:
				_check(absf(width_axis.z) > 0.9,
					"%s door to '%s' should sit flush in the side wall" % [rn, String(d.get("target_room"))])
			elif absf(dpos.z) >= 5.0:
				_check(absf(width_axis.x) > 0.9,
					"%s door to '%s' should sit flush in the north/south wall" % [rn, String(d.get("target_room"))])
			doors.append({
				"room": rn,
				"target": String(d.get("target_room")),
				"spawn": String(d.get("target_spawn")),
				"pos": d.position,
			})
		inst.free()

	_check(doors.size() >= ROOMS.size(), "expected at least one door per room, found %d" % doors.size())
	# every door must lead to an existing room, to a spawn point inside it, and
	# must sit within the room's 12x12 footprint (walls are at +/-6)
	for info in doors:
		var from: String = info["room"]
		var target: String = info["target"]
		var spawn: String = info["spawn"]
		var pos: Vector3 = info["pos"]
		_check(absf(pos.x) <= 6.0 and absf(pos.z) <= 6.0,
			"%s door to '%s' sits outside the room (at %s)" % [from, target, pos])
		_check(ROOMS.has(target), "%s door targets an unknown room '%s'" % [from, target])
		_check(spawn_names.has(target), "%s door target room '%s' was not scanned" % [from, target])
		if not spawn_names.has(target):
			continue
		_check(spawn_names[target].has(spawn), "%s door spawn '%s' missing in room '%s'" % [from, spawn, target])

	# --- reachability -------------------------------------------------------
	# Build the room graph (room -> rooms its doors lead to) and require that
	# the office hub reaches every room and can be reached back from it, so a
	# door can never lead somewhere with no way in or out.
	var graph := {}
	for info in doors:
		var src: String = info["room"]
		var dst: String = info["target"]
		if not ROOMS.has(dst):
			continue
		var targets: Array = graph.get(src, [])
		if not targets.has(dst):
			targets.append(dst)
		graph[src] = targets

	var forward := _bfs(graph, "office")
	for rn in ROOMS:
		_check(forward.has(rn), "room '%s' is unreachable from the office" % rn)

	var reverse := {}
	for src in graph:
		for dst in graph[src]:
			var sources: Array = reverse.get(dst, [])
			if not sources.has(src):
				sources.append(src)
			reverse[dst] = sources
	var backward := _bfs(reverse, "office")
	for rn in ROOMS:
		_check(backward.has(rn), "room '%s' cannot get back to the office" % rn)


func _bfs(graph: Dictionary, start: String) -> Dictionary:
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for next in graph.get(current, []):
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen


# --- Game scene --------------------------------------------------------------

func _test_game_scene(gm) -> void:
	# --- room loading -------------------------------------------------------
	gm.pending_room = "docks"
	gm.pending_spawn = "DefaultSpawn"
	var game = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	var container = game.get_node("RoomContainer")
	_check(container.get_child_count() == 1, "expected exactly one loaded room, got %d" % container.get_child_count())
	if container.get_child_count() == 1:
		_check(String(container.get_child(0).name) == "docks",
			"requested room was not loaded (got '%s')" % String(container.get_child(0).name))
	var room_spawn = null
	if container.get_child_count() == 1:
		room_spawn = container.get_child(0).get_node_or_null("Spawns/DefaultSpawn")
	_check(room_spawn != null, "loaded room should expose Spawns/DefaultSpawn")
	if room_spawn != null:
		_check(is_equal_approx(game.player.global_position.y, room_spawn.global_position.y)
			and is_equal_approx(game.player.global_position.z, room_spawn.global_position.z),
			"player should start at the room spawn (player %s, spawn %s)" % [game.player.global_position, room_spawn.global_position])

	# --- case-driven spawning (R2) -----------------------------------------
	# case 1 puts the ledger and Eddie Malloy in the docks; both must be built
	# from the case file at their spot markers, with no baked-in copies.
	if container.get_child_count() == 1:
		var room = container.get_child(0)
		var clues := []
		_find_by_property(room, "clue_id", clues)
		_check(clues.size() == 1 and String(clues[0].clue_id) == "ledger",
			"docks should spawn case clue 'ledger', got %d" % clues.size())
		if clues.size() == 1:
			var spot = room.get_node_or_null("ClueSpots/Spot0")
			_check(spot != null and is_equal_approx(clues[0].position.y, spot.position.y),
				"spawned clue should sit on ClueSpots/Spot0 (clue %s, spot %s)" % [clues[0].position, spot.position if spot != null else "<missing>"])
		var npcs := []
		_find_by_property(room, "npc_name", npcs)
		_check(npcs.size() == 1 and String(npcs[0].npc_name) == "Eddie Malloy",
			"docks should spawn suspect 'Eddie Malloy', got %d" % npcs.size())
		_check(npcs.size() == 1 and String(npcs[0].archetype) == "dockworker",
			"suspect should carry its case archetype")

	# collected clues must not respawn (R2)
	gm.collect_clue("ledger", "Already found")
	_stop_audio(game)
	game.free()
	gm.pending_room = "docks"
	gm.pending_spawn = "DefaultSpawn"
	game = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	container = game.get_node("RoomContainer")
	if container.get_child_count() == 1:
		var room2 = container.get_child(0)
		var clues2 := []
		_find_by_property(room2, "clue_id", clues2)
		_check(clues2.is_empty(), "a collected clue must not respawn (got %d)" % clues2.size())
		var npcs2 := []
		_find_by_property(room2, "npc_name", npcs2)
		_check(npcs2.size() == 1, "suspects should still spawn after the clue is taken (got %d)" % npcs2.size())
	_stop_audio(game)
	game.free()

	# unknown rooms fall back to the office
	gm.pending_room = "no_such_room"
	game = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	container = game.get_node("RoomContainer")
	_check(container.get_child_count() == 1 and String(container.get_child(0).name) == "office",
		"unknown room should fall back to the office")

	# --- HUD (S2: title + case-clue progress + reputation) -------------------
	gm.current_chapter = 3
	gm.clues.clear()
	gm.reputation = 0
	game._process(0.0)
	_check(game.hud_label.text == "Chapter 3: The Cigarette Case | Clues: 0/3 | Reputation: 0",
		"HUD text wrong: " + game.hud_label.text)
	gm.collect_clue("hud_a", "Clue A")
	gm.collect_clue("hud_b", "Clue B")
	game._process(0.0)
	# stray non-case clues must not inflate the case progress numerator
	_check(game.hud_label.text == "Chapter 3: The Cigarette Case | Clues: 0/3 | Reputation: 0",
		"HUD should track case clues, got: " + game.hud_label.text)
	gm.collect_clue("cigarette_case", "Case clue")
	gm.reputation = 7
	game._process(0.0)
	_check(game.hud_label.text == "Chapter 3: The Cigarette Case | Clues: 1/3 | Reputation: 7",
		"HUD progress/reputation wrong: " + game.hud_label.text)
	gm.reputation = 0
	# the cigarette_case just collected above would skew the inventory count below
	gm.clues.remove_at(2)

	# --- case briefing (S2) ---------------------------------------------------
	_check(not game.briefing_panel.visible, "briefing should stay hidden without the flag")
	gm.briefing_pending = true
	game._show_briefing_if_pending()
	_check(game.briefing_panel.visible, "briefing should show when pending")
	_check(game.briefing_title.text == "Chapter 1: The Cigarette Case",
		"briefing title wrong: " + game.briefing_title.text)
	_check(game.briefing_summary.text == "A missing cigarette case leads Dick Noire into the docks.",
		"briefing summary wrong: " + game.briefing_summary.text)
	_check(game.narration_player.stream != null
		and game.narration_player.stream.resource_path.contains("assets/audio/vo/case_1.wav"),
		"briefing should start case 1 voice-over (S16)")
	_check(game.play_narration("res://assets/audio/vo/no_such_clip.wav") == false,
		"missing narration clip should be a silent no-op (mod cases)")
	game._process(0.0)
	_check(game.player.frozen, "open briefing should freeze the player")
	var click := InputEventMouseButton.new()
	click.pressed = true
	game._unhandled_input(click)
	_check(not game.briefing_panel.visible, "click should dismiss the briefing")
	_check(not game.narration_player.playing, "dismissing should stop the narration (S16)")
	_check(not gm.briefing_pending, "dismissing should clear briefing_pending")
	_check(not game.player.frozen, "dismissing the briefing should unfreeze the player")

	# --- inventory + deduction board ----------------------------------------
	game._refresh_inventory()
	# Title label + 2 clue rows (S5: title is a static child, skipped on refresh)
	_check(_live_count(game.inventory_vbox) == 3, "inventory should list title + 2 clues, got %d" % _live_count(game.inventory_vbox))
	var item = _live_child(game.inventory_vbox, 1)
	_check(item != null and item.text == "- hud_a: Clue A",
		"inventory item wrong: %s" % (item.text if item != null else "<null>"))

	# the board tracks the active case's clues, not the inventory (roadmap R1)
	game._refresh_deduction()
	_check(_live_count(game.deduction_clues) == 4,
		"deduction board should list 3 case clues + a summary, got %d" % _live_count(game.deduction_clues))
	item = _live_child(game.deduction_clues, 0)
	_check(item != null and item.text == "[ ] Cigarette Case",
		"deduction item wrong: %s" % (item.text if item != null else "<null>"))
	var summary = _live_child(game.deduction_clues, 3)
	_check(summary != null and summary.text == "Found 0 of 3",
		"deduction summary wrong: %s" % (summary.text if summary != null else "<null>"))
	gm.collect_clue("cigarette_case", "Found it")
	game._refresh_deduction()
	item = _live_child(game.deduction_clues, 0)
	_check(item != null and item.text == "[X] Cigarette Case",
		"collected case clue not marked found: %s" % (item.text if item != null else "<null>"))
	var hidden_item = _live_child(game.deduction_clues, 1)
	_check(hidden_item != null and hidden_item.text == "[ ] ???",
		"unfound hidden clue should be masked on the board (S13): %s" % (hidden_item.text if hidden_item != null else "<null>"))
	summary = _live_child(game.deduction_clues, 3)
	_check(summary != null and summary.text == "Found 1 of 3",
		"deduction summary wrong: %s" % (summary.text if summary != null else "<null>"))

	gm.clues.clear()
	game._refresh_inventory()
	_check(_live_count(game.inventory_vbox) == 2, "empty inventory should show title + one placeholder")
	item = _live_child(game.inventory_vbox, 1)
	_check(item != null and item.text == "(no clues collected)",
		"empty inventory placeholder wrong: %s" % (item.text if item != null else "<null>"))

	# with no case file loaded the board falls back to the raw inventory
	var saved_case = gm.current_case
	gm.current_case = null
	game._refresh_deduction()
	_check(_live_count(game.deduction_clues) == 1, "empty deduction board should show one placeholder")
	item = _live_child(game.deduction_clues, 0)
	_check(item != null and item.text == "(collect clues first)",
		"empty deduction placeholder wrong: %s" % (item.text if item != null else "<null>"))
	gm.collect_clue("fallback_a", "Fallback")
	game._refresh_deduction()
	item = _live_child(game.deduction_clues, 0)
	_check(item != null and item.text == "• fallback_a",
		"caseless deduction item wrong: %s" % (item.text if item != null else "<null>"))
	gm.current_case = saved_case
	gm.clues.clear()

	# --- interaction prompt -------------------------------------------------
	var looker = Interactable.new()
	looker.prompt_text = "Look closer"
	game.player.current_interactable = looker
	game._process(0.0)
	_check(game.prompt_label.visible, "prompt should be visible next to an interactable")
	_check(game.prompt_label.text == "Look closer", "prompt text wrong: " + game.prompt_label.text)
	game.dialogue_panel.visible = true
	game._process(0.0)
	_check(not game.prompt_label.visible, "prompt should hide while dialogue is open")
	game.dialogue_panel.visible = false
	game.player.current_interactable = null
	game._process(0.0)
	_check(not game.prompt_label.visible, "prompt should hide with nothing in reach")
	looker.free()

	# --- audio --------------------------------------------------------------
	game.footstep_cooldown = 0.0
	game.play_footstep()
	_check(game.footstep_cooldown > 0.0, "play_footstep should arm its cooldown")
	var armed: float = game.footstep_cooldown
	game.play_footstep()
	_check(is_equal_approx(game.footstep_cooldown, armed), "play_footstep should respect its cooldown")
	game.footstep_cooldown = 0.0
	game.play_footstep()
	_check(is_equal_approx(game.footstep_cooldown, 0.35), "play_footstep should re-arm after the cooldown")
	game.play_clue()

	# --- audio buses, music, rain loop, SFX voices (S6) -------------------------
	_check(AudioServer.get_bus_index("Music") >= 0, "Music bus missing")
	_check(AudioServer.get_bus_index("SFX") >= 0, "SFX bus missing")
	gm._ensure_audio_buses()
	gm._ensure_audio_buses()
	_check(AudioServer.get_bus_index("Music") >= 0, "_ensure_audio_buses must be idempotent")
	_check(game.music_player.stream != null, "gameplay music stream missing")
	_check(game.music_player.bus == "Music", "music should play on the Music bus")
	_check(game.typewriter_player.stream != null and game.stinger_player.stream != null,
		"typewriter/stinger streams missing")
	_check(game.rain_player.stream != null
		and game.rain_player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"rain must loop forward (was loop_mode=0: 2 s then silence)")
	_check(game.music_player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
		and game.music_player.stream.loop_end > 0,
		"music must loop forward over its whole length")
	for n in range(1, 12):
		_check(ResourceLoader.exists("res://assets/audio/vo/case_%d.wav" % n),
			"voice-over clip for case %d missing (S16)" % n)
	game.play_typewriter()
	_check(game.typewriter_player.pitch_scale >= 0.9 and game.typewriter_player.pitch_scale <= 1.12,
		"typewriter pitch should vary in [0.9, 1.12] (got %s)" % game.typewriter_player.pitch_scale)
	game.play_stinger()

	# --- clue toast + scene fade (S3) ------------------------------------------
	_check(not game.toast_panel.visible, "toast should start hidden")
	game.notify_clue_collected("Dock Ledger")
	_check(game.toast_panel.visible, "collecting a clue should show the toast")
	_check(game.toast_label.text == "Clue found: Dock Ledger",
		"toast text wrong: " + game.toast_label.text)
	_check(is_equal_approx(game.fade_rect.color.a, 1.0),
		"scene should start faded-in from black (alpha %s)" % game.fade_rect.color.a)
	game._process(3.0)
	_check(not game.toast_panel.visible, "toast should auto-hide after its timer")
	_check(is_equal_approx(game.fade_rect.color.a, 0.0),
		"fade-in should complete (alpha %s)" % game.fade_rect.color.a)

	# --- moiré alignment drive (S8) ---------------------------------------------
	var hclue2 = load("res://scenes/Clue.tscn").instantiate()
	hclue2.clue_id = "moire_align_clue"
	hclue2.title = "Hidden Negative"
	hclue2.description = "Vera at the vault door, 11:58 PM."
	hclue2.hidden = true
	game.add_child(hclue2)
	game.player.current_interactable = hclue2
	game._process(0.75)
	_check(is_equal_approx(hclue2.alignment, 0.5),
		"aiming should halfway align the moiré (got %s)" % hclue2.alignment)
	_check(game.prompt_label.text == "Aligning the moiré… 50%",
		"alignment prompt wrong: " + game.prompt_label.text)
	_check(not gm.has_clue("moire_align_clue"), "half-aligned clue must not collect yet")
	game.player.current_interactable = null
	game._process(0.0)
	_check(is_equal_approx(hclue2.alignment, 0.0), "looking away should reset alignment")
	game.player.current_interactable = hclue2
	game._process(1.5)
	_check(gm.has_clue("moire_align_clue"), "full alignment should collect the hidden clue")
	_check(game.toast_label.text == "Clue found: Hidden Negative\nHidden text: Vera at the vault door, 11:58 PM.",
		"hidden-text reveal wrong: " + game.toast_label.text)
	game.player.current_interactable = null

	# --- dialogue -----------------------------------------------------------
	var npc = load("res://scenes/NPC.tscn").instantiate()
	npc.npc_name = "Witness"
	npc.dialogue = PackedStringArray(["Hello there.", "Answer the question."])

	game.open_dialogue(npc)
	_check(game.dialogue_panel.visible, "dialogue panel should open")
	_check(game.dialogue_portrait.texture != null, "dialogue should show the speaker bust portrait (S3)")
	_check(game.dialogue_text.text == "Witness: Hello there.", "dialogue text wrong: " + game.dialogue_text.text)
	game._on_dialogue_next()
	_check(game.dialogue_text.text == "Witness: Answer the question.", "dialogue did not advance: " + game.dialogue_text.text)
	game._on_dialogue_next()
	_check(game.current_npc == null, "dialogue should close after the last line")
	_check(not game.dialogue_panel.visible, "dialogue panel should close")
	game._on_dialogue_next()
	game._on_dialogue_present()
	game._on_dialogue_close()
	_check(game.current_npc == null, "dialogue handlers should stay closed with no NPC")

	# presenting evidence goes through the picker, then applies the clue (R1)
	gm.clues.clear()
	gm.collect_clue("present_a", "The ledger")
	npc.contradiction_clue = "present_b"
	game.open_dialogue(npc)
	game._on_dialogue_present()
	_check(game.evidence_box.visible, "present should open the evidence picker")
	_check(_live_count(game.evidence_box) == 1, "picker should offer the one unshown clue, got %d" % _live_count(game.evidence_box))
	var ebtn = _live_child(game.evidence_box, 0)
	_check(ebtn != null and ebtn.text == "The ledger",
		"evidence button should use the clue description: %s" % (ebtn.text if ebtn != null else "<null>"))
	if ebtn != null:
		ebtn.pressed.emit()
	_check(game.dialogue_text.text == "Witness: Hmm, interesting. (The ledger)",
		"present text wrong: " + game.dialogue_text.text)
	_check(not game.evidence_box.visible, "picker should close after presenting")
	# already-presented clues drop out of the picker
	game._on_dialogue_present()
	_check(game.dialogue_text.text == "Witness: You have nothing new to show me.",
		"empty present text wrong: " + game.dialogue_text.text)
	gm.collect_clue("present_b", "The photograph")
	game.open_dialogue(npc)
	game._on_dialogue_present()
	_check(_live_count(game.evidence_box) == 2, "picker should offer both clues, got %d" % _live_count(game.evidence_box))
	game._present_clue("present_a")
	game._present_clue("present_b")
	_check(game.dialogue_text.text == "Witness: ...You got me. That changes everything.",
		"contradiction text wrong: " + game.dialogue_text.text)
	_check(gm.broken_alibis.size() == 1 and gm.broken_alibis[0] == "Witness",
		"contradiction should record the broken alibi: %s" % str(gm.broken_alibis))
	# a confession set on the suspect is shown instead of the generic line
	npc.confession = "I confess."
	game.open_dialogue(npc)
	game._present_clue("present_b")
	_check(game.dialogue_text.text == "Witness: I confess.",
		"confession text wrong: " + game.dialogue_text.text)
	game._on_dialogue_close()

	# --- remembered confession + timed pressure (S7) ---------------------------
	npc.pressure_seconds = 30
	game.open_dialogue(npc)
	_check(game.dialogue_text.text == "Witness: I confess.",
		"broken suspect should replay confession, got: " + game.dialogue_text.text)
	_check(is_equal_approx(game.pressure_remaining, 0.0) and not game.pressure_label.visible,
		"broken suspect should not restart the pressure timer")
	game._on_dialogue_next()
	_check(game.current_npc == null, "Next should close a replayed confession")
	gm.broken_alibis.clear()
	game.open_dialogue(npc)
	_check(is_equal_approx(game.pressure_remaining, 30.0),
		"pressure should start at the suspect allowance (got %s)" % game.pressure_remaining)
	_check(game.pressure_label.visible and game.pressure_label.text == "Composure: 30s",
		"pressure label wrong: '%s'" % game.pressure_label.text)
	game._present_clue("present_a")
	_check(is_equal_approx(game.pressure_remaining, 25.0),
		"wrong evidence should cost 5s composure (got %s)" % game.pressure_remaining)
	game._process(25.0)
	_check(game.current_npc == null and not game.dialogue_panel.visible,
		"running out of composure should close the interrogation")
	_check(game.prompt_label.text == "Witness shuts down. The moment is lost.",
		"shutdown prompt wrong: " + game.prompt_label.text)
	npc.pressure_seconds = 0

	# --- deduction conclusion ------------------------------------------------
	# A case file demands every clue of that case, not just one (R1).
	gm.clues.clear()
	game.deduction_panel.visible = true
	game._on_deduction_conclude()
	_check(game.deduction_panel.visible, "conclusion needs evidence: board should stay open")
	_check(game.prompt_label.text == "Not enough evidence.", "prompt wrong: " + game.prompt_label.text)
	gm.collect_clue("deduce_a", "Proof")
	game._on_deduction_conclude()
	_check(game.deduction_panel.visible,
		"one stray clue is not the case's evidence: board should stay open")
	for id in gm.case_clue_ids():
		gm.collect_clue(id, "Proof")
	game._on_deduction_conclude()
	_check(not game.deduction_panel.visible, "board should close once every case clue is in")
	_check(game.prompt_label.text == "Case concluded!", "prompt wrong: " + game.prompt_label.text)

	# --- accusations (S9 contract: penalty once per suspect, clamped at 0) -----
	gm.clues.clear()
	gm.reputation = 0
	gm.solved_chapters.clear()
	gm.wrong_accusations.clear()
	# the buttons are rebuilt from the case file, not hard-coded (R1)
	game._refresh_accusation()
	_check(_live_count(game.suspect_box) == 2, "case 1 should offer 2 suspects, got %d" % _live_count(game.suspect_box))
	var acc_btn = _live_child(game.suspect_box, 0)
	_check(acc_btn != null and acc_btn.text == "Accuse Mara Voss",
		"accusation button wrong: %s" % (acc_btn.text if acc_btn != null else "<null>"))

	gm.reputation = 12
	game._on_accuse("Mara Voss")
	_check(gm.reputation == 7, "first wrong accusation should cost 5 (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text == "Wrong accusation. The case remains unsolved.",
		"outcome wrong: " + game.accusation_outcome.text)
	# some clues, but not the whole case, is still not enough — and repeating
	# the same wrong accusation must not drain reputation again (S9)
	gm.collect_clue("cigarette_case", "One")
	gm.collect_clue("ledger", "Two")
	game._on_accuse("Mara Voss")
	_check(gm.reputation == 7, "repeat wrong accusation must not pay again (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text == "You already accused Mara Voss in this case.",
		"outcome wrong: " + game.accusation_outcome.text)
	gm.collect_clue("photo", "Three")
	game._on_accuse("Unknown")
	_check(gm.reputation == 2, "a new wrong suspect should cost 5 more (got %d)" % gm.reputation)
	game._on_accuse("Mara Voss")
	_check(gm.reputation == 12, "correct accusation should pay +10 (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text.begins_with("Correct!"),
		"outcome wrong: " + game.accusation_outcome.text)
	_check(gm.is_chapter_solved(1), "chapter 1 should be recorded as solved")
	_check(gm.case_outcome(1) == "convicted",
		"unbroken culprit should take the convicted branch (S12), got '%s'" % gm.case_outcome(1))
	# conviction pays once, so re-accusing cannot farm reputation (R1)
	game._on_accuse("Mara Voss")
	_check(gm.reputation == 12, "re-accusing must not pay again (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text == "Mara Voss is already behind bars.",
		"outcome wrong: " + game.accusation_outcome.text)
	# reputation floor: a first offence at 0 stays at 0, never negative (S9)
	gm.reputation = 3
	gm.wrong_accusations.clear()
	game._on_accuse("Eddie Malloy")
	_check(gm.reputation == 0, "penalty should clamp at 0 (got %d)" % gm.reputation)
	gm.reputation = 0
	game._on_accuse("Eddie Malloy")
	_check(gm.reputation == 0, "repeat offence at 0 should stay 0 (got %d)" % gm.reputation)

	# --- chapter 11 ending beat (S9) -------------------------------------------
	gm._load_case(11)
	gm.clues.clear()
	for cid in gm.case_clue_ids():
		gm.collect_clue(cid, "Proof")
	game._refresh_accusation()
	game._on_accuse("Mara Voss")
	_check(gm.is_chapter_solved(11), "chapter 11 should be recorded as solved")
	_check(game.accusation_outcome.text.contains("case closed"),
		"chapter 11 should show the ending line, got: " + game.accusation_outcome.text)
	_check(game.narration_player.stream != null
		and game.narration_player.stream.resource_path.contains("assets/audio/vo/ending.wav"),
		"chapter 11 should play the ending voice-over (S16)")
	gm._load_case(1)
	game._refresh_accusation()

	# --- branching outcome: confessed branch (S12) ------------------------------
	gm._load_case(2)
	gm.clues.clear()
	for cid in gm.case_clue_ids():
		gm.collect_clue(cid, "Proof")
	gm.break_alibi("Councilman Voss")
	gm.reputation = 0
	game._on_accuse("Councilman Voss")
	_check(gm.reputation == 15, "confessed branch should pay +15 (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text == "Correct! Councilman Voss confessed. Reputation +15.",
		"confessed outcome wrong: " + game.accusation_outcome.text)
	_check(gm.case_outcome(2) == "confessed", "case 2 should record the confessed branch")
	gm._load_case(1)
	game._refresh_accusation()

	# --- panel gating + pause menu (R5) --------------------------------------
	# Headless CI always reports MOUSE_MODE_VISIBLE (the dummy display server
	# has no cursor to capture), so the observable contract is: a panel open =>
	# visible cursor + frozen player; all closed => unfrozen player.
	game.inventory_panel.visible = true
	game._process(0.0)
	_check(game.player.frozen, "an open panel should freeze the player")
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "an open panel should free the mouse")
	_check(game._any_panel_open(), "_any_panel_open should see the inventory")
	game.inventory_panel.visible = false
	game._process(0.0)
	_check(not game.player.frozen, "closing the last panel should unfreeze the player")
	_check(not game._any_panel_open(), "_any_panel_open should be false with no panels")

	game.toggle_pause()
	_check(game.pause_panel.visible, "toggle_pause should open the pause menu")
	_check(game.player.frozen, "the pause menu should freeze the player")
	game.pause_save.pressed.emit()
	_check(not game.pause_panel.visible, "saving should close the pause menu")
	_check(game.prompt_label.text == "Game saved.", "save feedback wrong: " + game.prompt_label.text)
	game.toggle_pause()
	_check(game.pause_panel.visible, "toggle_pause should reopen the pause menu")
	game.pause_resume.pressed.emit()
	_check(not game.pause_panel.visible, "Resume should close the pause menu")
	_check(not game.player.frozen, "resuming should unfreeze the player")
	_check(not game._any_panel_open(), "resume should leave no panel open")

	game._on_dialogue_close()
	npc.free()
	_stop_audio(game)
	game.free()
	_reset_manager(gm)


# --- main menu ---------------------------------------------------------------

func _test_main_menu(gm) -> void:
	# saved progress the menu marks/locks against (S4); clear stale slots (S11)
	for i in range(1, 12):
		gm.delete_slot(i)
	gm.solved_chapters.clear()
	gm.solved_chapters.append(1)
	gm.record_case_outcome(1, "convicted")
	gm.reputation = 25
	gm.current_chapter = 1
	gm.save_game()
	# a mod case for the menu to discover (S14), removed again below
	var menu_mod = load("res://resources/cases/case_1.tres").duplicate()
	menu_mod.chapter = 42
	menu_mod.title = "Mod Menu Case"
	DirAccess.make_dir_recursive_absolute("user://cases")
	ResourceSaver.save(menu_mod, "user://cases/zz_menu_mod.tres")
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	_check(menu.title.text == "DICK NOIRE", "menu title wrong: " + menu.title.text)
	# fade-in (S3): starts opaque black, clears after FADE_SECONDS of _process
	_check(is_equal_approx(menu.fade_rect.color.a, 1.0), "menu should start faded from black")
	menu._process(0.6)
	_check(is_equal_approx(menu.fade_rect.color.a, 0.0), "menu fade-in should complete")
	_check(menu.music_player.stream != null and menu.music_player.bus == "Music",
		"main menu music should stream on the Music bus")

	var labels := []
	var chapter_buttons := 0
	for c in menu.vbox.get_children():
		labels.append(String(c.text))
		if String(c.text).begins_with("Chapter "):
			chapter_buttons += 1
	_check(chapter_buttons == CASE_COUNT, "expected %d chapter buttons, got %d" % [CASE_COUNT, chapter_buttons])
	# S4: sorted 1..11 (not filesystem order), solved marked, frontier locked
	var order: Array[int] = []
	for c in menu.vbox.get_children():
		if String(c.text).begins_with("Chapter "):
			order.append(String(c.text).split(":")[0].replace("Chapter ", "").to_int())
	_check(order == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], "chapter buttons not sorted: %s" % str(order))
	_check(labels.has("Chapter 1: The Cigarette Case ✓ (convicted)"),
		"solved chapter should show its branch (S12): " + str(labels))
	_check(labels.has("Load save: Chapter 1"), "per-case slot button missing for chapter 1 (S11): " + str(labels))
	_check(not labels.has("Load save: Chapter 2"), "slot button should not appear without a slot")
	_check(labels.has("[MOD] Chapter 42: Mod Menu Case"), "mod chapter button missing (S14): " + str(labels))
	for c in menu.vbox.get_children():
		if String(c.text).begins_with("[MOD]"):
			_check(not c.disabled, "mod chapters should never be locked")
	_check(labels.has("Chapter 3: Dead Man's Ledger (locked)"), "chapter past frontier should be locked: " + str(labels))
	_check(menu.reputation_label.visible
		and menu.reputation_label.text == "Solved 1/11 · Reputation: 25",
		"menu progress label wrong: '%s'" % menu.reputation_label.text)
	for c in menu.vbox.get_children():
		if String(c.text).begins_with("Chapter 2:"):
			_check(not c.disabled, "frontier chapter 2 should be unlocked")
		if String(c.text).begins_with("Chapter 3:"):
			_check(c.disabled, "locked chapter 3 button should be disabled")
	_check(labels.has("Settings"), "Settings button missing")
	_check(labels.has("Quit"), "Quit button missing")
	_check(labels.has("Continue") == gm.has_save(), "Continue button should mirror has_save()")

	# settings panel opens and closes
	var settings_btn = null
	for c in menu.vbox.get_children():
		if String(c.text) == "Settings":
			settings_btn = c
	_check(settings_btn != null, "Settings button not found")
	if settings_btn != null:
		settings_btn.pressed.emit()
		_check(menu.settings_panel.visible, "settings panel did not open")
		menu.close_settings.pressed.emit()
		_check(not menu.settings_panel.visible, "settings panel did not close")

	# volume is applied to the Master bus and persisted
	menu._on_volume_changed(0.25)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.25)),
		"master volume not applied (got %s)" % AudioServer.get_bus_volume_db(0))
	var cfg = ConfigFile.new()
	_check(cfg.load("user://settings.cfg") == OK, "settings.cfg was not written")
	_check(is_equal_approx(float(cfg.get_value("audio", "master", -1.0)), 0.25),
		"master volume not persisted")

	# ... and restored on the next load
	menu.volume_slider.value = 0.75
	cfg = ConfigFile.new()
	cfg.set_value("audio", "master", 0.25)
	cfg.save("user://settings.cfg")
	menu._load_settings()
	_check(is_equal_approx(menu.volume_slider.value, 0.25),
		"volume slider not restored from settings.cfg (got %s)" % menu.volume_slider.value)

	# sensitivity + fullscreen settings (S9), persisted without clobbering volume
	gm.set_mouse_sensitivity(1.5)
	cfg = ConfigFile.new()
	_check(cfg.load("user://settings.cfg") == OK
		and is_equal_approx(float(cfg.get_value("input", "sensitivity", -1.0)), 1.5)
		and is_equal_approx(float(cfg.get_value("audio", "master", -1.0)), 0.25),
		"sensitivity not persisted (or volume clobbered)")
	menu.sensitivity_slider.value = 0.5
	_check(is_equal_approx(gm.mouse_sensitivity, 0.5),
		"sensitivity slider should apply (got %s)" % gm.mouse_sensitivity)
	gm.set_fullscreen(true)
	cfg = ConfigFile.new()
	_check(cfg.load("user://settings.cfg") == OK and bool(cfg.get_value("display", "fullscreen", false)),
		"fullscreen not persisted")
	menu._load_settings()
	_check(is_equal_approx(menu.sensitivity_slider.value, 0.5) and menu.fullscreen_btn.button_pressed,
		"settings widgets not restored (sens %s, fs %s)" % [menu.sensitivity_slider.value, menu.fullscreen_btn.button_pressed])
	gm.set_mouse_sensitivity(1.0)
	gm.set_fullscreen(false)

	menu._on_volume_changed(1.0)
	menu.free()
	var menu_mod_dir = DirAccess.open("user://cases")
	if menu_mod_dir != null and menu_mod_dir.file_exists("zz_menu_mod.tres"):
		menu_mod_dir.remove("zz_menu_mod.tres")
	gm.solved_chapters.clear()
	gm.reputation = 0
	gm.save_game()


# --- localization ------------------------------------------------------------

func _test_localization() -> void:
	var f = FileAccess.open("res://locales/en.csv", FileAccess.READ)
	_check(f != null, "locales/en.csv is missing")
	if f == null:
		return
	var rows := []
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line != "":
			rows.append(line)
	f.close()
	if rows.size() < 2:
		_check(false, "en.csv has no translation rows")
		return
	_check(rows[0] == "keys,en", "en.csv header wrong: " + rows[0])

	var expected := {}
	for i in range(1, rows.size()):
		var parts = rows[i].split(",", false, 1)
		_check(parts.size() == 2, "malformed en.csv row: " + rows[i])
		if parts.size() != 2:
			continue
		var key: String = parts[0]
		var value: String = parts[1].strip_edges()
		# quoted CSV values (needed when the value contains a comma)
		if value.length() >= 2 and value.begins_with("\"") and value.ends_with("\""):
			value = value.substr(1, value.length() - 2)
		_check(not expected.has(key), "duplicate translation key: " + key)
		expected[key] = value
		_check(value != "", "empty translation for key: " + key)
	_check(expected.size() >= EXPECTED_TRANSLATIONS,
		"expected at least %d translation keys, got %d" % [EXPECTED_TRANSLATIONS, expected.size()])

	# the compiled translation must match the CSV (needs `godot --headless --import`)
	var compiled_path := "res://locales/en.en.translation"
	if not ResourceLoader.exists(compiled_path):
		print("SKIP: compiled translation not imported yet (run `make coverage`)")
		return
	var compiled = load(compiled_path)
	_check(compiled != null, "compiled translation failed to load")
	if compiled == null:
		return
	for key in expected:
		_check(compiled.get_message(key) == expected[key],
			"translation mismatch for '%s' (got '%s', want '%s')" % [key, compiled.get_message(key), expected[key]])


# --- player (async: needs real physics frames) --------------------------------

func _test_player_movement(gm) -> void:
	gm.pending_room = "office"
	gm.pending_spawn = "DefaultSpawn"
	var game = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	var player = game.player
	game.footstep_cooldown = 0.0

	# solid rooms (S1): gravity must settle the player on the floor, not let
	# them fall through it forever (the old 2-frame test never saw this)
	for i in 60:
		await get_tree().physics_frame
	_check(player.global_position.y > 0.9 and player.global_position.y < 1.3,
		"player should rest on the office floor (got y %s)" % player.global_position.y)
	_check(player.is_on_floor(), "player should be on the floor after settling")

	var start_z: float = player.global_position.z

	# hold "forward" for two physics frames
	Input.action_press("move_forward")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player.global_position.z < start_z - 0.05,
		"player did not move forward (z %s -> %s)" % [start_z, player.global_position.z])
	_check(is_equal_approx(player.velocity.z, -5.0),
		"forward input should drive -Z velocity (got %s)" % player.velocity.z)
	_check(game.footstep_cooldown > 0.0, "walking should trigger footstep audio")

	# releasing the key stops the player
	Input.action_release("move_forward")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(absf(player.velocity.x) < 0.05 and absf(player.velocity.z) < 0.05,
		"player should stop when input is released (vel %s)" % player.velocity)

	# solid rooms (S1): walking into the north wall must not leave the room
	# (wall inner face z=-5.9, capsule radius keeps the centre well inside)
	Input.action_press("move_forward")
	for i in 120:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(player.global_position.z > -5.7,
		"player walked through the north wall (z %s)" % player.global_position.z)
	_check(player.global_position.y > 0.9, "player fell through the floor while walking (y %s)" % player.global_position.y)

	# mouse look clamps pitch; ESC releases the cursor
	gm.set_mouse_sensitivity(1.0)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(120.0, 5000.0)
	player._unhandled_input(motion)
	_check(is_equal_approx(player.camera.rotation.x, -1.2),
		"camera pitch should clamp (got %s)" % player.camera.rotation.x)
	_check(is_equal_approx(player.rotation.y, -0.24),
		"camera yaw should follow the mouse (got %s)" % player.rotation.y)
	# sensitivity multiplier scales look input (S9); reset for later tests
	gm.set_mouse_sensitivity(2.0)
	var motion2 := InputEventMouseMotion.new()
	motion2.relative = Vector2(60.0, 0.0)
	player._unhandled_input(motion2)
	_check(is_equal_approx(player.rotation.y, -0.48),
		"2x sensitivity should double yaw delta (got %s)" % player.rotation.y)
	gm.set_mouse_sensitivity(1.0)
	# gamepad Start toggles pause through the pause action (S5)
	var joy_pause := InputEventJoypadButton.new()
	joy_pause.button_index = JOY_BUTTON_START
	joy_pause.pressed = true
	player._unhandled_input(joy_pause)
	_check(game.pause_panel.visible, "gamepad Start should open the pause menu")
	player._unhandled_input(joy_pause)
	_check(not game.pause_panel.visible, "gamepad Start should toggle the pause menu closed")

	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	player._unhandled_input(esc)
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "ESC should release the mouse cursor")
	_check(game.pause_panel.visible, "ESC should open the pause menu")
	_check(player.frozen, "the pause menu should freeze the player")

	# a paused player ignores movement and mouse look (R5)
	var frozen_yaw: float = player.rotation.y
	Input.action_press("move_forward")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(absf(player.velocity.z) < 0.05, "a paused player must not move (vel %s)" % player.velocity)
	var look := InputEventMouseMotion.new()
	look.relative = Vector2(500.0, 0.0)
	player._unhandled_input(look)
	_check(is_equal_approx(player.rotation.y, frozen_yaw), "a paused player must not turn")
	Input.action_release("move_forward")

	# resuming restores control (the cursor is recaptured, which headless CI
	# cannot observe -- see the note in _test_game_scene)
	game.close_pause()
	_check(not player.frozen, "resuming should unfreeze the player")

	# --- co-op partner (S15) -----------------------------------------------------
	var player2 = game.player2
	_check(player2 != null and not player2.active and not player2.visible,
		"partner should start inactive and hidden")
	_check(player2.get_node_or_null("PartnerSprite") != null,
		"partner should have a visible detective sprite")
	var p2_start_z: float = player2.global_position.z
	Input.action_press("p2_move_forward")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player2.active and player2.visible, "first partner input should join the partner")
	_check(player2.global_position.z < p2_start_z - 0.05,
		"partner should walk forward on arrow keys (z %s -> %s)" % [p2_start_z, player2.global_position.z])
	Input.action_release("p2_move_forward")
	game.inventory_panel.visible = true
	game._process(0.0)
	_check(player2.frozen, "open panels should freeze the partner too")
	game.inventory_panel.visible = false
	game._process(0.0)
	_check(not player2.frozen, "closing panels should unfreeze the partner")

	_stop_audio(game)
	game.free()
	_reset_manager(gm)
