extends "res://scripts/Interactable.gd"

const SpriteLibraryScript := preload("res://scripts/SpriteLibrary.gd")

@export var npc_name: String = "Suspect"
@export var archetype: String = "mobster"
@export var dialogue: PackedStringArray = PackedStringArray(["..."])
@export var contradiction_clue: String = ""
@export var confession: String = ""
## Seconds of composure before this suspect shuts down (S7); 0 = untimed.
@export var pressure_seconds: int = 0

var dialogue_index := 0
var anim_sprite: AnimatedSprite3D
var shadow: Sprite3D
var name_label: Label3D

func _ready() -> void:
	prompt_text = tr("ui.prompt_talk")

	anim_sprite = AnimatedSprite3D.new()
	anim_sprite.name = "AnimatedSprite3D"
	anim_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	anim_sprite.pixel_size = SpriteLibraryScript.character_pixel_size()
	anim_sprite.sprite_frames = SpriteLibraryScript.character_frames(archetype)
	anim_sprite.play("idle")
	add_child(anim_sprite)

	shadow = Sprite3D.new()
	shadow.name = "Shadow"
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = 0.018
	shadow.position = Vector3(0.0, -0.9, 0.0)
	shadow.texture = SpriteLibraryScript.shadow_texture()
	add_child(shadow)

	name_label = Label3D.new()
	name_label.name = "NameLabel"
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.position = Vector3(0.0, 1.1, 0.0)
	name_label.text = npc_name
	name_label.font_size = 28
	add_child(name_label)

	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	add_child(col)

func set_animation(anim_name: String) -> void:
	if anim_sprite != null and anim_sprite.sprite_frames != null and anim_sprite.sprite_frames.has_animation(anim_name):
		anim_sprite.play(anim_name)

func interact(_player: Node3D) -> void:
	dialogue_index = 0
	set_animation("talk")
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
