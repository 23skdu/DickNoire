extends "res://scripts/Interactable.gd"

@export var npc_name: String = "Suspect"
@export var dialogue: PackedStringArray = PackedStringArray(["..."])
@export var contradiction_clue: String = ""

var dialogue_index := 0

func _ready() -> void:
	prompt_text = "Press E to talk"

	var mesh_instance := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	mesh_instance.mesh = cap
	add_child(mesh_instance)

	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	add_child(col)

func interact(_player: Node3D) -> void:
	dialogue_index = 0
	# Delegate to game via group
	var game = get_tree().get_first_node_in_group("game")
	if game and game.has_method("open_dialogue"):
		game.open_dialogue(self)

func current_line() -> String:
	if dialogue.is_empty():
		return "..."
	return dialogue[dialogue_index]

func advance() -> bool:
	dialogue_index += 1
	if dialogue_index >= dialogue.size():
		dialogue_index = dialogue.size() - 1
		return false
	return true

func reset_dialogue() -> void:
	dialogue_index = 0
