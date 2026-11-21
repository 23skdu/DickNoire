extends Node

var current_chapter := 1
var current_room: String = "office"
var clues: Array[Dictionary] = []
var pending_spawn: String = "DefaultSpawn"
var pending_room: String = "office"
var current_case: Resource = null
var reputation: int = 0

func _ready() -> void:
	_setup_input()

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
	_load_case(n)
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _load_case(n: int) -> void:
	var path := "res://resources/cases/case_%d.tres" % n
	if ResourceLoader.exists(path):
		current_case = load(path)
	else:
		current_case = null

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

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "chapter", current_chapter)
	var ids: PackedStringArray = PackedStringArray()
	for c in clues:
		ids.append(str(c.get("id", "")))
	cfg.set_value("game", "clues", ids)
	cfg.set_value("game", "reputation", reputation)
	cfg.save("user://save.cfg")

func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://save.cfg") != OK:
		return false
	current_chapter = int(cfg.get_value("game", "chapter", 1))
	reputation = int(cfg.get_value("game", "reputation", 0))
	clues.clear()
	var ids = cfg.get_value("game", "clues", PackedStringArray())
	for id in ids:
		clues.append({"id": str(id), "description": ""})
	_load_case(current_chapter)
	return true

func has_save() -> bool:
	return FileAccess.file_exists("user://save.cfg")