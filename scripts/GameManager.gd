extends Node

var current_chapter := 1
var clues: Array[Dictionary] = []
var pending_spawn: String = "DefaultSpawn"
var current_case: Resource = null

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

func start_chapter(n: int) -> void:
	current_chapter = n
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
