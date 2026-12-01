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
	"interact", "inventory", "deduction", "accusation",
]
const EXPECTED_TRANSLATIONS: int = 6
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


# Game.tscn autoplays rain; stop every player before freeing so the dummy
# headless audio driver does not keep the playbacks alive until exit.
func _stop_audio(game) -> void:
	for path in ["Audio/RainPlayer", "Audio/FootstepPlayer", "Audio/CluePlayer"]:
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


func _test_save_file(gm) -> void:
	var dir := DirAccess.open("user://")
	if dir != null and FileAccess.file_exists("user://save.cfg"):
		dir.remove("save.cfg")
	_check(not gm.has_save(), "has_save() should be false without a save file")
	_check(gm.load_game() == false, "load_game() should fail without a save file")

	# full round trip: chapter + clues + reputation
	gm.current_chapter = 4
	gm.reputation = 30
	gm.clues.clear()
	gm.collect_clue("save_a", "Alpha")
	gm.collect_clue("save_b", "Beta")
	gm.save_game()
	_check(gm.has_save(), "has_save() should be true after save_game()")
	gm.current_chapter = 1
	gm.reputation = 0
	gm.clues.clear()
	gm.current_case = null
	_check(gm.load_game(), "load_game() failed on an existing save")
	_check(gm.current_chapter == 4, "chapter not restored (got %s)" % gm.current_chapter)
	_check(gm.reputation == 30, "reputation not restored (got %s)" % gm.reputation)
	_check(gm.clues.size() == 2, "clue count not restored (got %d)" % gm.clues.size())
	_check(gm.has_clue("save_a") and gm.has_clue("save_b"), "clue ids not restored")
	_check(gm.current_case != null and gm.current_case.get("chapter") == 4,
		"case for the saved chapter was not loaded")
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

	# CaseData, ClueData, SuspectData defaults
	var cd = CaseData.new()
	_check(cd.chapter == 1, "CaseData default chapter wrong")
	_check(cd.title == "", "CaseData default title wrong")
	_check(cd.clues.is_empty(), "CaseData default clues wrong")
	_check(cd.get_clue_ids().is_empty(), "CaseData default get_clue_ids wrong")
	var cld = ClueData.new()
	_check(cld.id == "" and cld.room == "office", "ClueData defaults wrong")
	var sd = SuspectData.new()
	_check(sd.name == "" and sd.archetype == "mobster", "SuspectData defaults wrong")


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
	door.free()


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
	_stop_audio(game)
	game.free()

	# unknown rooms fall back to the office
	gm.pending_room = "no_such_room"
	game = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	container = game.get_node("RoomContainer")
	_check(container.get_child_count() == 1 and String(container.get_child(0).name) == "office",
		"unknown room should fall back to the office")

	# --- HUD ----------------------------------------------------------------
	gm.current_chapter = 3
	gm.clues.clear()
	game._process(0.0)
	_check(game.hud_label.text == "Chapter 3 | Clues: 0", "HUD text wrong: " + game.hud_label.text)
	gm.collect_clue("hud_a", "Clue A")
	gm.collect_clue("hud_b", "Clue B")
	game._process(0.0)
	_check(game.hud_label.text == "Chapter 3 | Clues: 2", "HUD text wrong: " + game.hud_label.text)

	# --- inventory + deduction board ----------------------------------------
	game._refresh_inventory()
	_check(_live_count(game.inventory_vbox) == 2, "inventory should list 2 clues, got %d" % _live_count(game.inventory_vbox))
	var item = _live_child(game.inventory_vbox, 0)
	_check(item != null and item.text == "- hud_a: Clue A",
		"inventory item wrong: %s" % (item.text if item != null else "<null>"))
	game._refresh_deduction()
	_check(_live_count(game.deduction_clues) == 2, "deduction board should list 2 clues, got %d" % _live_count(game.deduction_clues))
	item = _live_child(game.deduction_clues, 0)
	_check(item != null and item.text == "• hud_a",
		"deduction item wrong: %s" % (item.text if item != null else "<null>"))

	gm.clues.clear()
	game._refresh_inventory()
	_check(_live_count(game.inventory_vbox) == 1, "empty inventory should show one placeholder")
	item = _live_child(game.inventory_vbox, 0)
	_check(item != null and item.text == "(no clues collected)",
		"empty inventory placeholder wrong: %s" % (item.text if item != null else "<null>"))
	game._refresh_deduction()
	_check(_live_count(game.deduction_clues) == 1, "empty deduction board should show one placeholder")
	item = _live_child(game.deduction_clues, 0)
	_check(item != null and item.text == "(collect clues first)",
		"empty deduction placeholder wrong: %s" % (item.text if item != null else "<null>"))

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

	# --- dialogue -----------------------------------------------------------
	var npc = load("res://scenes/NPC.tscn").instantiate()
	npc.npc_name = "Witness"
	npc.dialogue = PackedStringArray(["Hello there.", "Answer the question."])

	game.open_dialogue(npc)
	_check(game.dialogue_panel.visible, "dialogue panel should open")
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

	# presenting evidence, including the contradiction line
	gm.clues.clear()
	gm.collect_clue("present_a", "The ledger")
	npc.contradiction_clue = "present_b"
	game.open_dialogue(npc)
	game._on_dialogue_present()
	_check(game.dialogue_text.text == "Witness: Hmm, interesting. (The ledger)",
		"present text wrong: " + game.dialogue_text.text)
	game._on_dialogue_present()
	_check(game.dialogue_text.text == "Witness: You have nothing new to show me.",
		"empty present text wrong: " + game.dialogue_text.text)
	gm.collect_clue("present_b", "The photograph")
	game.open_dialogue(npc)
	game._on_dialogue_present()
	game._on_dialogue_present()
	_check(game.dialogue_text.text == "Witness: ...You got me. That changes everything.",
		"contradiction text wrong: " + game.dialogue_text.text)
	game._on_dialogue_close()

	# --- deduction conclusion ------------------------------------------------
	gm.clues.clear()
	game.deduction_panel.visible = true
	game._on_deduction_conclude()
	_check(game.deduction_panel.visible, "conclusion needs evidence: board should stay open")
	_check(game.prompt_label.text == "Not enough evidence.", "prompt wrong: " + game.prompt_label.text)
	gm.collect_clue("deduce_a", "Proof")
	game._on_deduction_conclude()
	_check(not game.deduction_panel.visible, "board should close once there is evidence")
	_check(game.prompt_label.text == "Case concluded!", "prompt wrong: " + game.prompt_label.text)

	# --- accusations ---------------------------------------------------------
	gm.clues.clear()
	gm.reputation = 0
	game._on_accuse("Mara Voss")
	_check(gm.reputation == -5, "accusing without evidence should cost reputation (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text == "Wrong accusation. The case remains unsolved.",
		"outcome wrong: " + game.accusation_outcome.text)
	gm.collect_clue("acc_1", "One")
	gm.collect_clue("acc_2", "Two")
	gm.collect_clue("acc_3", "Three")
	game._on_accuse("Unknown")
	_check(gm.reputation == -10, "wrong suspect should cost reputation (got %d)" % gm.reputation)
	game._on_accuse("Mara Voss")
	_check(gm.reputation == 0, "correct accusation should pay +10 (got %d)" % gm.reputation)
	_check(game.accusation_outcome.text.begins_with("Correct!"),
		"outcome wrong: " + game.accusation_outcome.text)

	game._on_dialogue_close()
	npc.free()
	_stop_audio(game)
	game.free()
	_reset_manager(gm)


# --- main menu ---------------------------------------------------------------

func _test_main_menu(gm) -> void:
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	_check(menu.title.text == "DICK NOIRE", "menu title wrong: " + menu.title.text)

	var labels := []
	var chapter_buttons := 0
	for c in menu.vbox.get_children():
		labels.append(String(c.text))
		if String(c.text).begins_with("Chapter "):
			chapter_buttons += 1
	_check(chapter_buttons == CASE_COUNT, "expected %d chapter buttons, got %d" % [CASE_COUNT, chapter_buttons])
	_check(labels.has("Chapter 1: The Cigarette Case"), "chapter 1 button label wrong: " + str(labels))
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

	menu._on_volume_changed(1.0)
	menu.free()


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

	# mouse look clamps pitch; ESC releases the cursor
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(120.0, 5000.0)
	player._unhandled_input(motion)
	_check(is_equal_approx(player.camera.rotation.x, -1.2),
		"camera pitch should clamp (got %s)" % player.camera.rotation.x)
	_check(is_equal_approx(player.rotation.y, -0.24),
		"camera yaw should follow the mouse (got %s)" % player.rotation.y)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	player._unhandled_input(esc)
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "ESC should release the mouse cursor")

	_stop_audio(game)
	game.free()
	_reset_manager(gm)
