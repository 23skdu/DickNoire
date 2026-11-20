extends Node

func _ready() -> void:
	var scripts := [
		"res://scripts/GameManager.gd",
		"res://scripts/Interactable.gd",
		"res://scripts/Clue.gd",
		"res://scripts/Door.gd",
		"res://scripts/Player.gd",
		"res://scripts/Game.gd",
		"res://scripts/MainMenu.gd",
	]
	var scenes := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/Game.tscn",
		"res://scenes/Room.tscn",
		"res://scenes/Clue.tscn",
	]
	for s in scripts:
		var r = load(s)
		if r == null:
			push_error("Failed to load script: " + s)
			get_tree().quit(1)
			return
	for sc in scenes:
		var r = load(sc)
		if r == null:
			push_error("Failed to load scene: " + sc)
			get_tree().quit(1)
			return
	print("All scripts and scenes loaded successfully.")
	get_tree().quit(0)
