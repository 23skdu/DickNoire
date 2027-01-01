extends "res://scripts/Interactable.gd"

@export var target_room: String = ""
@export var target_spawn: String = "DefaultSpawn"
## When false the door swings but never travels (test hook, S13).
@export var auto_travel: bool = true

const SWING_SECONDS := 0.45
const SWING_ANGLE := -1.9

var pivot: Node3D
var swinging: bool = false
var swing_time: float = 0.0
var travelled: bool = false

func _ready() -> void:
	prompt_text = tr("ui.prompt_door")
	# Hinge pivot at the door's left edge so the slab swings like a door (S13),
	# instead of the static centred box it used to be.
	pivot = Node3D.new()
	pivot.name = "DoorPivot"
	pivot.position = Vector3(-0.6, 0, 0)
	add_child(pivot)
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 2.2, 0.2)
	mesh_instance.mesh = box
	mesh_instance.position = Vector3(0.6, 0, 0)
	pivot.add_child(mesh_instance)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.2, 0.2)
	col.shape = shape
	add_child(col)


func swing_progress() -> float:
	return clampf(swing_time / SWING_SECONDS, 0.0, 1.0)


func _process(delta: float) -> void:
	if not swinging or travelled:
		return
	swing_time += delta
	var t := swing_progress()
	pivot.rotation.y = SWING_ANGLE * t * t * (3.0 - 2.0 * t)
	if t >= 1.0 and auto_travel:
		travelled = true
		_travel()


func _travel() -> void:
	GameManager.goto_scene("res://scenes/Game.tscn")


func interact(_player: Node3D) -> void:
	if target_room == "" or swinging or travelled:
		return
	GameManager.pending_room = target_room
	GameManager.pending_spawn = target_spawn
	GameManager.current_room = target_room
	# Swing first, travel when the swing completes (S13) — scene changes are
	# no longer hard cuts through a closed door.
	swinging = true
