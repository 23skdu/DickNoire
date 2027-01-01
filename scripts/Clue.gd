extends "res://scripts/Interactable.gd"

const SpriteLibraryScript := preload("res://scripts/SpriteLibrary.gd")

@export var clue_id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var icon: String = "letter"

signal collected(clue_id: String)

var sprite: Sprite3D
var shadow: Sprite3D
var _bob_phase: float = 0.0
var _base_y: float = 0.0

func _ready() -> void:
	prompt_text = "Press E to pick up clue"
	_base_y = position.y

	sprite = Sprite3D.new()
	sprite.name = "IconSprite"
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.0028
	sprite.texture = SpriteLibraryScript.clue_icon(icon)
	add_child(sprite)

	shadow = Sprite3D.new()
	shadow.name = "Shadow"
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = 0.012
	shadow.position = Vector3(0.0, -0.45, 0.0)
	shadow.texture = SpriteLibraryScript.shadow_texture()
	add_child(shadow)

	var col := CollisionShape3D.new()
	col.shape = SphereShape3D.new()
	add_child(col)
	set_process(true)

func _process(delta: float) -> void:
	_bob_phase += delta * 2.5
	if sprite != null:
		sprite.position.y = sin(_bob_phase) * 0.08

func interact(_player: Node3D) -> void:
	if not GameManager.has_clue(clue_id):
		GameManager.collect_clue(clue_id, description)
		collected.emit(clue_id)
		var game = get_tree().get_first_node_in_group("game")
		if game and game.has_method("notify_clue_collected"):
			game.notify_clue_collected(title if title != "" else clue_id)
		elif game and game.has_method("play_clue"):
			game.play_clue()
	queue_free()
