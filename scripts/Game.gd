extends Node3D

@onready var hud_label: Label = $HUD/Label
@onready var prompt_label: Label = $HUD/Prompt
@onready var player: CharacterBody3D = $Player

func _ready() -> void:
	var sp = get_node_or_null("Spawns/" + GameManager.pending_spawn)
	if sp != null:
		player.global_position = sp.global_position
	GameManager.pending_spawn = "DefaultSpawn"
	set_process(true)

func _process(_delta: float) -> void:
	hud_label.text = "Chapter %d | Clues: %d" % [GameManager.current_chapter, GameManager.clues_found.size()]
	if player.current_interactable != null:
		prompt_label.text = player.current_interactable.get_prompt()
		prompt_label.visible = true
	else:
		prompt_label.visible = false
