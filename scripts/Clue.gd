extends "res://scripts/Interactable.gd"

const SpriteLibraryScript := preload("res://scripts/SpriteLibrary.gd")

@export var clue_id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var icon: String = "letter"
## Hidden clue (S8): starts ghosted behind the moiré pattern and must be
## aligned (crosshair held on it) before it can be collected.
@export var hidden: bool = false

signal collected(clue_id: String)

const ALIGN_SECONDS := 1.5

var sprite: Sprite3D
var shadow: Sprite3D
var alignment: float = 0.0
var _bob_phase: float = 0.0
var _base_y: float = 0.0

func _ready() -> void:
	prompt_text = tr("ui.prompt_clue")
	_base_y = position.y

	sprite = Sprite3D.new()
	sprite.name = "IconSprite"
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.0028
	sprite.texture = SpriteLibraryScript.clue_icon(icon)
	add_child(sprite)
	_apply_alignment_visual()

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

## Alignment only sharpens while aimed at; the visual is the reveal: ghosted
## at 0, solid and slightly enlarged once the fringes lock (S8).
func _apply_alignment_visual() -> void:
	if sprite == null:
		return
	if hidden:
		sprite.modulate = Color(1, 1, 1, 0.25 + 0.75 * alignment)
		sprite.scale = Vector3.ONE * (1.0 + 0.25 * alignment)
	else:
		sprite.modulate = Color(1, 1, 1, 1)
		sprite.scale = Vector3.ONE


func add_alignment(amount: float) -> float:
	alignment = clampf(alignment + amount, 0.0, 1.0)
	_apply_alignment_visual()
	return alignment


func reset_alignment() -> void:
	if alignment != 0.0:
		alignment = 0.0
		_apply_alignment_visual()


func interact(_player: Node3D) -> void:
	if hidden and alignment < 1.0:
		return
	if not GameManager.has_clue(clue_id):
		GameManager.collect_clue(clue_id, description)
		collected.emit(clue_id)
		var game = get_tree().get_first_node_in_group("game")
		if game and game.has_method("notify_clue_collected"):
			# Hidden clues reveal their text on alignment (S13).
			game.notify_clue_collected(title if title != "" else clue_id,
				description if hidden else "")
		elif game and game.has_method("play_clue"):
			game.play_clue()
	queue_free()
