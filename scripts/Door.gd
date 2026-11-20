extends "res://scripts/Interactable.gd"

@export var target_room: String = ""
@export var target_spawn: String = "DefaultSpawn"

func _ready() -> void:
	prompt_text = "Press E to enter"
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 2.2, 0.2)
	mesh_instance.mesh = box
	add_child(mesh_instance)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.2, 0.2)
	col.shape = shape
	add_child(col)

func interact(_player: Node3D) -> void:
	if target_room == "":
		return
	GameManager.pending_room = target_room
	GameManager.pending_spawn = target_spawn
	GameManager.current_room = target_room
	get_tree().change_scene_to_file("res://scenes/Game.tscn")
