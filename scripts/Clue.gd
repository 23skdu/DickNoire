extends "res://scripts/Interactable.gd"

@export var clue_id: String = ""
@export var description: String = ""

signal collected(clue_id: String)

func _ready() -> void:
	prompt_text = "Press E to pick up clue"
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = SphereMesh.new()
	add_child(mesh_instance)

	var col := CollisionShape3D.new()
	col.shape = SphereShape3D.new()
	add_child(col)

func interact(_player: Node3D) -> void:
	if not GameManager.has_clue(clue_id):
		GameManager.collect_clue(clue_id, description)
		collected.emit(clue_id)
		var game = get_tree().get_first_node_in_group("game")
		if game and game.has_method("play_clue"):
			game.play_clue()
	queue_free()
