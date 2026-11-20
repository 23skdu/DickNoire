extends Area3D

@export var clue_id: String = ""
@export var description: String = ""

signal collected(clue_id: String)

func _ready() -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = SphereMesh.new()
	add_child(mesh_instance)

	var col := CollisionShape3D.new()
	col.shape = SphereShape3D.new()
	add_child(col)

	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		if not GameManager.has_clue(clue_id):
			GameManager.collect_clue(clue_id)
			collected.emit(clue_id)
			queue_free()
