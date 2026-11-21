extends Node3D

@onready var hud_label: Label = $HUD/Label
@onready var prompt_label: Label = $HUD/Prompt
@onready var player: CharacterBody3D = $Player
@onready var inventory_panel: PanelContainer = $HUD/Inventory
@onready var inventory_vbox: VBoxContainer = $HUD/Inventory/VBox
@onready var dialogue_panel: PanelContainer = $HUD/Dialogue
@onready var dialogue_text: Label = $HUD/Dialogue/VBox/Text
@onready var dialogue_next: Button = $HUD/Dialogue/VBox/Buttons/Next
@onready var dialogue_present: Button = $HUD/Dialogue/VBox/Buttons/Present
@onready var dialogue_close: Button = $HUD/Dialogue/VBox/Buttons/Close
@onready var deduction_panel: PanelContainer = $HUD/Deduction
@onready var deduction_clues: VBoxContainer = $HUD/Deduction/VBox/Clues
@onready var deduction_conclude: Button = $HUD/Deduction/VBox/Conclude
@onready var accusation_panel: PanelContainer = $HUD/Accusation
@onready var accusation_outcome: Label = $HUD/Accusation/VBox/Outcome
@onready var accuse_mara: Button = $HUD/Accusation/VBox/Suspect1
@onready var accuse_unknown: Button = $HUD/Accusation/VBox/Suspect2
@onready var footstep_player: AudioStreamPlayer = $Audio/FootstepPlayer
@onready var clue_player: AudioStreamPlayer = $Audio/CluePlayer

var current_npc = null
var footstep_cooldown: float = 0.0
var presented_clues: Array[String] = []

func _ready() -> void:
	add_to_group("game")
	var room_name = GameManager.pending_room
	# Room scene files are lowercase_snake_case (blue_parrot.tscn, ...), so the
	# name is used as-is; unknown rooms fall back to the office.
	var room_path := "res://scenes/rooms/%s.tscn" % room_name
	if not ResourceLoader.exists(room_path):
		room_path = "res://scenes/rooms/office.tscn"
	var room_scene = load(room_path)
	var room_node: Node = null
	if room_scene:
		room_node = room_scene.instantiate()
		$RoomContainer.add_child(room_node)
	# Prefer the spawn point of the room that was just loaded, then fall back to
	# the scene's own default spawn.
	var sp: Node = null
	if room_node != null:
		sp = room_node.get_node_or_null("Spawns/" + GameManager.pending_spawn)
	if sp == null:
		sp = get_node_or_null("Spawns/" + GameManager.pending_spawn)
	if sp != null:
		player.global_position = sp.global_position
	GameManager.pending_spawn = "DefaultSpawn"
	GameManager.pending_room = GameManager.current_room
	dialogue_next.pressed.connect(_on_dialogue_next)
	dialogue_present.pressed.connect(_on_dialogue_present)
	dialogue_close.pressed.connect(_on_dialogue_close)
	deduction_conclude.pressed.connect(_on_deduction_conclude)
	accuse_mara.pressed.connect(func(): _on_accuse("Mara Voss"))
	accuse_unknown.pressed.connect(func(): _on_accuse("Unknown"))
	set_process(true)

func _process(delta: float) -> void:
	footstep_cooldown = max(0.0, footstep_cooldown - delta)
	hud_label.text = "Chapter %d | Clues: %d" % [GameManager.current_chapter, GameManager.clues.size()]
	if player.current_interactable != null and not dialogue_panel.visible and not deduction_panel.visible:
		var it = player.current_interactable
		prompt_label.text = it.get_prompt() if it.has_method("get_prompt") else "Interact"
		prompt_label.visible = true
	else:
		prompt_label.visible = false

	if Input.is_action_just_pressed("inventory"):
		inventory_panel.visible = not inventory_panel.visible
		_refresh_inventory()
	if Input.is_action_just_pressed("deduction"):
		deduction_panel.visible = not deduction_panel.visible
		_refresh_deduction()
	if Input.is_action_just_pressed("accusation"):
		accusation_panel.visible = not accusation_panel.visible

func play_footstep() -> void:
	if footstep_cooldown <= 0.0:
		footstep_player.play()
		footstep_cooldown = 0.35

func play_clue() -> void:
	clue_player.play()

func open_dialogue(npc) -> void:
	current_npc = npc
	current_npc.reset_dialogue()
	if current_npc.has_method("set_animation"):
		current_npc.set_animation("talk")
	dialogue_panel.visible = true
	presented_clues.clear()
	_update_dialogue_text()

func _update_dialogue_text() -> void:
	if current_npc == null:
		return
	dialogue_text.text = "%s: %s" % [current_npc.npc_name, current_npc.current_line()]

func _on_dialogue_next() -> void:
	if current_npc == null:
		return
	if not current_npc.advance():
		if current_npc.has_method("set_animation"):
			current_npc.set_animation("idle")
		dialogue_panel.visible = false
		current_npc = null
	else:
		_update_dialogue_text()

func _on_dialogue_present() -> void:
	if current_npc == null:
		return
	# Present first un-presented clue
	var to_present := ""
	for c in GameManager.clues:
		var id = c.get("id", "")
		if not presented_clues.has(id):
			to_present = id
			break
	if to_present == "":
		dialogue_text.text = "%s: You have nothing new to show me." % current_npc.npc_name
		return
	presented_clues.append(to_present)
	var desc = GameManager.get_clue_description(to_present)
	if current_npc.contradiction_clue == to_present:
		if current_npc.has_method("set_animation"):
			current_npc.set_animation("react")
		dialogue_text.text = "%s: ...You got me. That changes everything." % current_npc.npc_name
	else:
		dialogue_text.text = "%s: Hmm, interesting. (%s)" % [current_npc.npc_name, desc]

func _on_dialogue_close() -> void:
	if current_npc != null and current_npc.has_method("set_animation"):
		current_npc.set_animation("idle")
	dialogue_panel.visible = false
	current_npc = null

func _on_accuse(suspect: String) -> void:
	var has_all = GameManager.clues.size() >= 3
	if suspect == "Mara Voss" and has_all:
		accusation_outcome.text = "Correct! Mara Voss is guilty. Reputation +10."
		GameManager.reputation += 10
		GameManager.save_game()
	else:
		accusation_outcome.text = "Wrong accusation. The case remains unsolved."
		GameManager.reputation -= 5
		GameManager.save_game()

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

func _refresh_deduction() -> void:
	for child in deduction_clues.get_children():
		child.queue_free()
	for c in GameManager.clues:
		var lbl := Label.new()
		lbl.text = "• %s" % c.get("id", "")
		deduction_clues.add_child(lbl)
	if GameManager.clues.is_empty():
		var lbl := Label.new()
		lbl.text = "(collect clues first)"
		deduction_clues.add_child(lbl)

func _on_deduction_conclude() -> void:
	if GameManager.clues.size() >= 1:
		deduction_panel.visible = false
		# Simple success feedback
		prompt_label.text = "Case concluded!"
		prompt_label.visible = true
	else:
		prompt_label.text = "Not enough evidence."
		prompt_label.visible = true
