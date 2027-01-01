extends Node

var current_chapter := 1
var current_room: String = "office"
var clues: Array[Dictionary] = []
var pending_spawn: String = "DefaultSpawn"
var pending_room: String = "office"
var current_case: Resource = null
## True when the active case came from user://cases (mod support, S14):
## mod progress autosaves to the Continue slot but never to a per-case slot,
## whose numbering belongs to the built-in chapters.
var current_case_is_mod: bool = false
## Set by start_chapter so Game shows the case briefing (title + summary)
## before play begins; Continue does not re-show it (S2).
var briefing_pending := false
var reputation: int = 0
## Chapters already convicted. A correct accusation pays reputation once, so
## re-accusing the same culprit cannot farm it (roadmap R1).
var solved_chapters: Array[int] = []
## Suspects whose story has been broken by evidence. Tracked and saved so a
## confession survives Continue (roadmap R1).
var broken_alibis: Array[String] = []
## Wrong accusations already penalised this chapter, as "chapter:suspect"
## (S9): the reputation hit applies once per suspect, so spam-clicking an
## accusation button cannot drain reputation without limit.
var wrong_accusations: Array[String] = []
## Branching case outcomes (S12): chapter -> "confessed" (culprit broken by
## evidence before accusation) or "convicted" (convicted unbroken). Persisted
## so the main menu can show how each case ended.
var case_outcomes: Dictionary = {}
## Settings (S9), persisted in user://settings.cfg alongside the volume.
var mouse_sensitivity: float = 1.0
var fullscreen: bool = false

func _ready() -> void:
	_ensure_audio_buses()
	_setup_input()
	load_settings()


## Music/SFX buses (S6). Ensured at runtime because bus layouts are not
## persisted in the project; idempotent across repeated calls.
## Forward-loops a WAV stream for its whole length. The WAV importer does not
## reliably honour edit/loop_mode from the .import file (rain stayed
## loop_mode=0 with loop_mode=1 committed), so looping is set at runtime —
## which also guarantees it in exported builds (S6).
func enable_loop(stream: Resource) -> void:
	if stream is AudioStreamWAV:
		var w := stream as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)


func _ensure_audio_buses() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -8.0)

func _setup_input() -> void:
	var bindings := {
		"move_forward": KEY_W,
		"move_back": KEY_S,
		"move_left": KEY_A,
		"move_right": KEY_D,
		"interact": KEY_E,
		"inventory": KEY_I,
		"deduction": KEY_TAB,
		"accusation": KEY_F,
		"pause": KEY_ESCAPE,
		# Co-op partner (S15): arrows + KP keys (gamepad 1 is polled directly).
		"p2_move_forward": KEY_UP,
		"p2_move_back": KEY_DOWN,
		"p2_move_left": KEY_LEFT,
		"p2_move_right": KEY_RIGHT,
		"p2_interact": KEY_KP_ENTER,
		"p2_turn_left": KEY_KP_4,
		"p2_turn_right": KEY_KP_6,
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = bindings[action]
		var exists := false
		for e in InputMap.action_get_events(action):
			if e is InputEventKey and e.physical_keycode == bindings[action]:
				exists = true
		if not exists:
			InputMap.action_add_event(action, ev)

		# Basic gamepad support. The helpers skip bindings that already exist so
		# _setup_input() can safely be called more than once.
		match action:
			"move_forward":
				_add_joy_axis(action, JOY_AXIS_LEFT_Y, -1.0)
			"move_back":
				_add_joy_axis(action, JOY_AXIS_LEFT_Y, 1.0)
			"move_left":
				_add_joy_axis(action, JOY_AXIS_LEFT_X, -1.0)
			"move_right":
				_add_joy_axis(action, JOY_AXIS_LEFT_X, 1.0)
			"interact":
				_add_joy_button(action, JOY_BUTTON_A)
			"inventory":
				_add_joy_button(action, JOY_BUTTON_Y)
			"deduction":
				_add_joy_button(action, JOY_BUTTON_X)
			"accusation":
				_add_joy_button(action, JOY_BUTTON_B)
			"pause":
				_add_joy_button(action, JOY_BUTTON_START)

func _add_joy_axis(action: String, axis: JoyAxis, value: float) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadMotion and e.axis == axis and is_equal_approx(e.axis_value, value):
			return
	var a := InputEventJoypadMotion.new()
	a.axis = axis
	a.axis_value = value
	InputMap.action_add_event(action, a)

func _add_joy_button(action: String, button: JoyButton) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and e.button_index == button:
			return
	var b := InputEventJoypadButton.new()
	b.button_index = button
	InputMap.action_add_event(action, b)

func start_chapter(n: int) -> void:
	current_chapter = n
	current_room = "office"
	pending_room = "office"
	pending_spawn = "DefaultSpawn"
	clues.clear()
	# Broken alibis belong to the previous case's suspects.
	broken_alibis.clear()
	wrong_accusations.clear()
	briefing_pending = true
	_load_case(n)
	GameManager.goto_scene("res://scenes/Game.tscn")

func _load_case(n: int) -> void:
	var path := "res://resources/cases/case_%d.tres" % n
	if ResourceLoader.exists(path):
		current_case = load(path)
		current_case_is_mod = false
		return
	# Mod fallback (S14): a saved mod chapter reloads from user://cases.
	for entry in mod_cases():
		if int(entry["chapter"]) == n:
			current_case = load(str(entry["path"]))
			current_case_is_mod = true
			return
	current_case = null
	current_case_is_mod = false


# --- mod support (S14): extra CaseData resources under user://cases ---------

func mod_case_paths() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open("user://cases")
	if dir == null:
		return out
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			out.append("user://cases/" + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out


## Validated mod cases as {path, chapter, title} dicts. Anything that loads
## but is not a well-formed CaseData is skipped rather than crashing the menu.
func mod_cases() -> Array:
	var out := []
	for path in mod_case_paths():
		var res = load(path)
		if res is CaseData and int(res.get("chapter")) > 0 and str(res.get("title")) != "":
			out.append({"path": path, "chapter": int(res.get("chapter")), "title": str(res.get("title"))})
	return out


func start_mod_case(path: String) -> void:
	var res = load(path)
	if not (res is CaseData):
		return
	current_case = res
	current_case_is_mod = true
	current_chapter = int(res.get("chapter"))
	current_room = "office"
	pending_room = "office"
	pending_spawn = "DefaultSpawn"
	clues.clear()
	broken_alibis.clear()
	wrong_accusations.clear()
	briefing_pending = true
	goto_scene("res://scenes/Game.tscn")

func collect_clue(id: String, description: String = "") -> void:
	if not has_clue(id):
		clues.append({"id": id, "description": description})
		save_game()

func has_clue(id: String) -> bool:
	for c in clues:
		if c.get("id") == id:
			return true
	return false

func get_clue_description(id: String) -> String:
	for c in clues:
		if c.get("id") == id:
			return c.get("description", "")
	return ""


# --- case progress (roadmap R1) ---------------------------------------------

## Every clue id the active case requires, or [] when no case is loaded.
func case_clue_ids() -> Array:
	if current_case == null:
		return []
	var out := []
	for id in current_case.get_clue_ids():
		out.append(str(id))
	return out


## True once every clue of the active case has been collected.
func has_all_case_clues() -> bool:
	var ids := case_clue_ids()
	if ids.is_empty():
		return false
	for id in ids:
		if not has_clue(id):
			return false
	return true


## How many of the active case's clues have been found, for the deduction board.
func case_clue_progress() -> Array[int]:
	var out: Array[int] = [0, case_clue_ids().size()]
	for id in case_clue_ids():
		if has_clue(id):
			out[0] += 1
	return out


func is_chapter_solved(chapter: int) -> bool:
	return solved_chapters.has(chapter)


## Records a conviction. Returns true only the first time, so reputation is
## paid exactly once per chapter.
func mark_chapter_solved(chapter: int) -> bool:
	if solved_chapters.has(chapter):
		return false
	solved_chapters.append(chapter)
	return true


func break_alibi(suspect: String) -> void:
	if suspect != "" and not broken_alibis.has(suspect):
		broken_alibis.append(suspect)


## True once this suspect's story has been broken by evidence (S7) — dialogue
## replays the confession instead of the generic script.
func has_broken_alibi(suspect: String) -> bool:
	return broken_alibis.has(suspect)


func _wrong_key(chapter: int, suspect: String) -> String:
	return "%d:%s" % [chapter, suspect]


## Records a wrong accusation; returns true only the first time per
## suspect-per-chapter, mirroring mark_chapter_solved's pay-once rule (S9).
func record_wrong_accusation(chapter: int, suspect: String) -> bool:
	var key := _wrong_key(chapter, suspect)
	if wrong_accusations.has(key):
		return false
	wrong_accusations.append(key)
	return true


func has_wrong_accusation(chapter: int, suspect: String) -> bool:
	return wrong_accusations.has(_wrong_key(chapter, suspect))


func record_case_outcome(chapter: int, branch: String) -> void:
	case_outcomes[chapter] = branch


func case_outcome(chapter: int) -> String:
	return str(case_outcomes.get(chapter, ""))


## Saved outcomes peek for the main menu (S12), like saved_solved_chapters.
func saved_case_outcomes() -> Dictionary:
	var out: Dictionary = {}
	var cfg := _peek_cfg()
	if cfg == null:
		return out
	var saved = cfg.get_value("game", "case_outcomes", {})
	if saved is Dictionary:
		for k in saved:
			out[int(k)] = str(saved[k])
	return out


# --- settings (S9) -------------------------------------------------------------

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return
	mouse_sensitivity = float(cfg.get_value("input", "sensitivity", 1.0))
	fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	_apply_fullscreen()


func _persist_settings() -> void:
	# Load-modify-save so the volume key written by MainMenu survives.
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	cfg.set_value("input", "sensitivity", mouse_sensitivity)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save("user://settings.cfg")


func set_mouse_sensitivity(v: float) -> void:
	mouse_sensitivity = v
	_persist_settings()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_fullscreen()
	_persist_settings()


func _apply_fullscreen() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


## Scene changes and quitting go through the manager so they are testable
## (roadmap R8).
func goto_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)


func quit_game() -> void:
	get_tree().quit()

func _save_to(path: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "chapter", current_chapter)
	cfg.set_value("game", "room", current_room)
	var ids: PackedStringArray = PackedStringArray()
	var descs: PackedStringArray = PackedStringArray()
	for c in clues:
		ids.append(str(c.get("id", "")))
		# descriptions must round-trip or the inventory and evidence picker are
		# empty after Continue
		descs.append(str(c.get("description", "")))
	cfg.set_value("game", "clue_descriptions", descs)
	cfg.set_value("game", "clues", ids)
	cfg.set_value("game", "reputation", reputation)
	cfg.set_value("game", "solved_chapters", solved_chapters.duplicate())
	cfg.set_value("game", "broken_alibis", broken_alibis.duplicate())
	cfg.set_value("game", "wrong_accusations", wrong_accusations.duplicate())
	cfg.set_value("game", "case_outcomes", case_outcomes.duplicate())
	cfg.save(path)


## Autosave (S11): the Continue slot (user://save.cfg) plus a per-case slot
## for the current chapter, so any case can be resumed from the main menu
## without replaying it just because a later chapter was started.
func save_game() -> void:
	_save_to("user://save.cfg")
	if current_chapter > 0 and not current_case_is_mod:
		DirAccess.make_dir_recursive_absolute("user://slots")
		_save_to(slot_path(current_chapter))


func slot_path(chapter: int) -> String:
	return "user://slots/slot_%d.cfg" % chapter


func has_slot(chapter: int) -> bool:
	return FileAccess.file_exists(slot_path(chapter))


func delete_slot(chapter: int) -> void:
	var dir := DirAccess.open("user://slots")
	if dir != null and dir.file_exists("slot_%d.cfg" % chapter):
		dir.remove("slot_%d.cfg" % chapter)


func load_slot(chapter: int) -> bool:
	return _load_from(slot_path(chapter))


func load_game() -> bool:
	return _load_from("user://save.cfg")


func _load_from(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	current_chapter = int(cfg.get_value("game", "chapter", 1))
	briefing_pending = false
	current_room = str(cfg.get_value("game", "room", "office"))
	pending_room = current_room
	reputation = int(cfg.get_value("game", "reputation", 0))
	clues.clear()
	var ids = cfg.get_value("game", "clues", PackedStringArray())
	var descs = cfg.get_value("game", "clue_descriptions", PackedStringArray())
	for i in ids.size():
		var desc := ""
		if i < descs.size():
			desc = str(descs[i])
		clues.append({"id": str(ids[i]), "description": desc})
	solved_chapters.clear()
	for ch in cfg.get_value("game", "solved_chapters", []):
		solved_chapters.append(int(ch))
	broken_alibis.clear()
	for s in cfg.get_value("game", "broken_alibis", []):
		broken_alibis.append(str(s))
	wrong_accusations.clear()
	for s in cfg.get_value("game", "wrong_accusations", []):
		wrong_accusations.append(str(s))
	case_outcomes.clear()
	var saved_outcomes = cfg.get_value("game", "case_outcomes", {})
	if saved_outcomes is Dictionary:
		for k in saved_outcomes:
			case_outcomes[int(k)] = str(saved_outcomes[k])
	_load_case(current_chapter)
	return true

func has_save() -> bool:
	return FileAccess.file_exists("user://save.cfg")


# --- save peeks (S4): read progress for the main menu without loading a game
# into the manager (which would clobber the state Continue relies on).

func _peek_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	if cfg.load("user://save.cfg") != OK:
		return null
	return cfg


func saved_chapter() -> int:
	var cfg := _peek_cfg()
	return int(cfg.get_value("game", "chapter", 1)) if cfg != null else 1


func saved_reputation() -> int:
	var cfg := _peek_cfg()
	return int(cfg.get_value("game", "reputation", 0)) if cfg != null else 0


func saved_solved_chapters() -> Array[int]:
	var out: Array[int] = []
	var cfg := _peek_cfg()
	if cfg == null:
		return out
	for ch in cfg.get_value("game", "solved_chapters", []):
		out.append(int(ch))
	return out