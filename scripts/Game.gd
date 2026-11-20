extends Node3D

@onready var hud_label: Label = $HUD/Label

func _ready() -> void:
	GameManager.clues_found.clear()
	_update_hud()
	# Listen for clue collection via group? Simpler: poll.
	set_process(true)

func _process(_delta: float) -> void:
	_update_hud()

func _update_hud() -> void:
	hud_label.text = "Chapter %d | Clues: %d" % [GameManager.current_chapter, GameManager.clues_found.size()]
