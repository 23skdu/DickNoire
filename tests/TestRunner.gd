extends Node

func _ready() -> void:
	var scripts := [
		"res://scripts/GameManager.gd",
		"res://scripts/Interactable.gd",
		"res://scripts/Clue.gd",
		"res://scripts/ClueData.gd",
		"res://scripts/Door.gd",
		"res://scripts/Player.gd",
		"res://scripts/Game.gd",
		"res://scripts/MainMenu.gd",
		"res://scripts/CaseData.gd",
		"res://scripts/SuspectData.gd",
		"res://scripts/SpriteLibrary.gd",
		"res://scripts/NPC.gd",
	]
	var scenes := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/Game.tscn",
		"res://scenes/Clue.tscn",
		"res://scenes/Door.tscn",
		"res://scenes/NPC.tscn",
		"res://scenes/rooms/office.tscn",
		"res://scenes/rooms/docks.tscn",
		"res://scenes/rooms/warehouse.tscn",
		"res://scenes/rooms/blue_parrot.tscn",
		"res://scenes/rooms/mansion.tscn",
		"res://scenes/rooms/precinct.tscn",
		"res://tests/UnitTests.tscn",
	]
	var resources := [
		"res://shaders/main_menu.gdshader",
		"res://shaders/main_menu_3d.gdshader",
		"res://shaders/noir_screen.gdshader",
		"res://resources/cases/case_1.tres",
		"res://resources/cases/case_2.tres",
		"res://resources/cases/case_3.tres",
		"res://resources/cases/case_4.tres",
		"res://resources/cases/case_5.tres",
		"res://resources/cases/case_6.tres",
		"res://resources/cases/case_7.tres",
		"res://resources/cases/case_8.tres",
		"res://resources/cases/case_9.tres",
		"res://resources/cases/case_10.tres",
		"res://resources/cases/case_11.tres",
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
	for res in resources:
		var r = load(res)
		if r == null:
			push_error("Failed to load resource: " + res)
			get_tree().quit(1)
			return
	print("All scripts, scenes, and resources loaded successfully.")
	get_tree().quit(0)
