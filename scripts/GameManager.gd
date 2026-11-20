extends Node

var current_chapter := 1
var clues_found: Array[String] = []
var pending_spawn: String = "DefaultSpawn"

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
		"pause": KEY_ESCAPE,
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = bindings[action]
		# avoid duplicate events
		var exists := false
		for e in InputMap.action_get_events(action):
			if e is InputEventKey and e.physical_keycode == bindings[action]:
				exists = true
		if not exists:
			InputMap.action_add_event(action, ev)

func start_chapter(n: int) -> void:
	current_chapter = n
	clues_found.clear()
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func collect_clue(id: String) -> void:
	if not clues_found.has(id):
		clues_found.append(id)

func has_clue(id: String) -> bool:
	return clues_found.has(id)
