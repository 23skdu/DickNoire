extends Node3D

@onready var hud_label: Label = $HUD/Label
@onready var prompt_label: Label = $HUD/Prompt
@onready var player: CharacterBody3D = $Player
@onready var inventory_panel: PanelContainer = $HUD/Inventory
@onready var inventory_vbox: VBoxContainer = $HUD/Inventory/VBox

func _ready() -> void:
	var sp = get_node_or_null("Spawns/" + GameManager.pending_spawn)
	if sp != null:
		player.global_position = sp.global_position
	GameManager.pending_spawn = "DefaultSpawn"
	set_process(true)

func _process(_delta: float) -> void:
	hud_label.text = "Chapter %d | Clues: %d" % [GameManager.current_chapter, GameManager.clues.size()]
	if player.current_interactable != null:
		prompt_label.text = player.current_interactable.get_prompt() if player.current_interactable.has_method("get_prompt") else "Interact"
		prompt_label.visible = true
	else:
		prompt_label.visible = false

	if Input.is_action_just_pressed("inventory"):
		inventory_panel.visible = not inventory_panel.visible
		_refresh_inventory()

func _refresh_inventory() -> void:
	for child in inventory_vbox.get_children():
		child.queue_free()
	for c in GameManager.clues:
		var lbl := Label.new()
		lbl.text = "- %s: %s" % [c.get("id", ""), c.get("description", "")]
		inventory_vbox.add_child(lbl)
	if GameManager.clues.is_empty():
		var lbl := Label.new()
		lbl.text = "(no clues collected)"
		inventory_vbox.add_child(lbl)
