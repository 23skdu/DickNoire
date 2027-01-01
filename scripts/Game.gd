extends Node3D

const SpriteLibraryScript := preload("res://scripts/SpriteLibrary.gd")

@onready var hud_label: Label = $HUD/Label
@onready var prompt_label: Label = $HUD/Prompt
@onready var player: CharacterBody3D = $Player
@onready var player2: CharacterBody3D = $Player2
@onready var inventory_panel: PanelContainer = $HUD/Inventory
@onready var inventory_vbox: VBoxContainer = $HUD/Inventory/VBox
@onready var dialogue_panel: PanelContainer = $HUD/Dialogue
@onready var dialogue_text: Label = $HUD/Dialogue/VBox/Text
@onready var evidence_box: VBoxContainer = $HUD/Dialogue/VBox/Evidence
@onready var dialogue_next: Button = $HUD/Dialogue/VBox/Buttons/Next
@onready var dialogue_present: Button = $HUD/Dialogue/VBox/Buttons/Present
@onready var dialogue_close: Button = $HUD/Dialogue/VBox/Buttons/Close
@onready var deduction_panel: PanelContainer = $HUD/Deduction
@onready var deduction_clues: VBoxContainer = $HUD/Deduction/VBox/Clues
@onready var deduction_conclude: Button = $HUD/Deduction/VBox/Conclude
@onready var accusation_panel: PanelContainer = $HUD/Accusation
@onready var suspect_box: VBoxContainer = $HUD/Accusation/VBox/Suspects
@onready var accusation_outcome: Label = $HUD/Accusation/VBox/Outcome
@onready var pause_panel: PanelContainer = $HUD/Pause
@onready var pause_resume: Button = $HUD/Pause/VBox/Resume
@onready var pause_save: Button = $HUD/Pause/VBox/Save
@onready var pause_menu: Button = $HUD/Pause/VBox/MainMenu
@onready var briefing_panel: PanelContainer = $HUD/Briefing
@onready var briefing_title: Label = $HUD/Briefing/VBox/Title
@onready var briefing_summary: Label = $HUD/Briefing/VBox/Summary
@onready var briefing_hint: Label = $HUD/Briefing/VBox/Hint
@onready var footstep_player: AudioStreamPlayer = $Audio/FootstepPlayer
@onready var clue_player: AudioStreamPlayer = $Audio/CluePlayer
@onready var music_player: AudioStreamPlayer = $Audio/MusicPlayer
@onready var typewriter_player: AudioStreamPlayer = $Audio/TypewriterPlayer
@onready var stinger_player: AudioStreamPlayer = $Audio/StingerPlayer
@onready var narration_player: AudioStreamPlayer = $Audio/NarrationPlayer
@onready var rain_player: AudioStreamPlayer = $Audio/RainPlayer
@onready var fade_rect: ColorRect = $FadeLayer/FadeRect
@onready var toast_panel: PanelContainer = $HUD/Toast
@onready var toast_label: Label = $HUD/Toast/ToastLabel
@onready var dialogue_portrait: TextureRect = $HUD/Dialogue/VBox/Portrait
@onready var pressure_label: Label = $HUD/Dialogue/VBox/Pressure

const FADE_SECONDS := 0.6
const TOAST_SECONDS := 2.5

var current_npc = null
var footstep_cooldown: float = 0.0
var presented_clues: Array[String] = []
var fade_elapsed: float = 0.0
var toast_timer: float = 0.0
## Timed interrogation (S7): seconds of composure left with the current
## suspect; 0 = untimed conversation.
var pressure_remaining: float = 0.0
const PRESSURE_PRESENT_COST := 5.0
## Hidden clue currently being aligned by the crosshair (S8), or null.
var aligning_clue = null

func _ready() -> void:
	add_to_group("game")
	# Looping ambience/score (S6): configure before play() below.
	GameManager.enable_loop(rain_player.stream)
	GameManager.enable_loop(music_player.stream)
	rain_player.play()
	music_player.play()
	# Noir UI theme (roadmap R7) applied to every HUD control.
	var _theme = load("res://themes/noir_theme.tres")
	if _theme != null:
		for child in $HUD.get_children():
			if child is Control:
				child.theme = _theme
	# Accent colour for this case (roadmap R6) feeds the noir shader.
	var _noir_mat = $NoirFX/ColorRect.material
	if _noir_mat is ShaderMaterial:
		var _case = GameManager.current_case
		if _case != null:
			(_noir_mat as ShaderMaterial).set_shader_parameter("accent_color", _case.accent_color)
	# Localise panel titles and dialogue buttons (roadmap R7, S5).
	$HUD/Inventory/VBox/Title.text = tr("ui.inventory")
	dialogue_next.text = tr("ui.next")
	dialogue_present.text = tr("ui.present_evidence")
	dialogue_close.text = tr("ui.close")
	deduction_conclude.text = tr("ui.conclude")
	$HUD/Deduction/VBox/Title.text = tr("ui.deduction")
	$HUD/Accusation/VBox/Title.text = tr("ui.accusation")
	$HUD/Pause/VBox/Title.text = tr("ui.paused")
	$HUD/Pause/VBox/Resume.text = tr("ui.resume")
	$HUD/Pause/VBox/Save.text = tr("ui.save")
	$HUD/Pause/VBox/MainMenu.text = tr("ui.main_menu")
	briefing_hint.text = tr("ui.briefing_hint")
	_show_briefing_if_pending()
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
	# Co-op partner spawns beside Player 1, inactive until their first input (S15).
	player2.global_position = player.global_position + Vector3(1.2, 0, 0.8)
	GameManager.pending_spawn = "DefaultSpawn"
	GameManager.pending_room = GameManager.current_room
	# Only the active case's evidence and suspects exist in this room (R2).
	_populate_room(String(room_node.name) if room_node != null else "office", room_node)
	_apply_room_materials(room_node)
	_add_room_lighting(room_node)

	dialogue_next.pressed.connect(_on_dialogue_next)
	dialogue_present.pressed.connect(_on_dialogue_present)
	dialogue_close.pressed.connect(_on_dialogue_close)
	deduction_conclude.pressed.connect(_on_deduction_conclude)
	pause_resume.pressed.connect(close_pause)
	pause_save.pressed.connect(_on_pause_save)
	pause_menu.pressed.connect(_on_pause_main_menu)
	_refresh_accusation()
	set_process(true)
	_sync_input()


# --- case-driven room population (R2) ---------------------------------------

## Spawns the active case's uncollected clues and suspects at the room's spot
## markers. Collected clues are filtered out here, so they never respawn.
func _populate_room(room_name: String, room_node: Node) -> void:
	if room_node == null:
		return
	var case = GameManager.current_case
	if case == null:
		return
	var clue_scene = load("res://scenes/Clue.tscn")
	var npc_scene = load("res://scenes/NPC.tscn")
	for cd in case.clues_in_room(room_name):
		if GameManager.has_clue(cd.id):
			continue
		var spot := room_node.get_node_or_null("ClueSpots/Spot%d" % cd.spot)
		if spot == null:
			push_warning("%s: no ClueSpots/Spot%d for clue %s" % [room_name, cd.spot, cd.id])
			continue
		var clue = clue_scene.instantiate()
		clue.clue_id = cd.id
		clue.title = cd.title
		clue.description = cd.description
		clue.icon = cd.icon
		clue.hidden = bool(cd.get("hidden"))
		clue.position = spot.position
		room_node.add_child(clue)
	for sd in case.suspects_in_room(room_name):
		var spot := room_node.get_node_or_null("NPCSpots/Spot%d" % sd.spot)
		if spot == null:
			push_warning("%s: no NPCSpots/Spot%d for suspect %s" % [room_name, sd.spot, sd.name])
			continue
		var npc = npc_scene.instantiate()
		npc.npc_name = sd.name
		npc.archetype = sd.archetype
		npc.dialogue = sd.dialogue
		npc.contradiction_clue = sd.contradiction_clue
		npc.confession = sd.confession
		npc.pressure_seconds = int(sd.get("pressure_seconds"))
		npc.position = spot.position
		room_node.add_child(npc)


# --- room dressing (roadmap R6) ---------------------------------------------

## Gives the bare CSG rooms a noir material: dark floor, charcoal walls.
func _apply_room_materials(room_node: Node) -> void:
	if room_node == null:
		return
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.05, 0.05, 0.07, 1)
	floor_mat.roughness = 0.85
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.12, 0.12, 0.15, 1)
	wall_mat.roughness = 0.9
	for child in room_node.get_children():
		if not (child is CSGBox3D):
			continue
		if String(child.name).begins_with("Floor"):
			child.material_override = floor_mat
		elif String(child.name).begins_with("Wall"):
			child.material_override = wall_mat


## Adds a practical lamp and a venetian-blind window so the rooms read as noir.
func _add_room_lighting(room_node: Node) -> void:
	if room_node == null:
		return
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color(0.95, 0.85, 0.6, 1)
	lamp.light_energy = 1.6
	lamp.omni_range = 7.0
	lamp.position = Vector3(0.0, 2.6, 0.0)
	room_node.add_child(lamp)
	var blinds := MeshInstance3D.new()
	blinds.name = "Blinds"
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 2.0)
	blinds.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = SpriteLibraryScript.blinds_texture()
	blinds.material_override = mat
	blinds.position = Vector3(0.0, 2.0, -5.8)
	room_node.add_child(blinds)


# --- input & UI flow (R5) ---------------------------------------------------

## Shows the active case's title + summary when start_chapter asked for a
## briefing (S2); a no-op for Continue and for tests that never set the flag.
func _show_briefing_if_pending() -> void:
	if not GameManager.briefing_pending:
		return
	var case = GameManager.current_case
	if case == null:
		GameManager.briefing_pending = false
		return
	briefing_title.text = tr("ui.briefing_title").format({
		"chapter": int(case.get("chapter")), "title": str(case.get("title"))})
	briefing_summary.text = str(case.get("summary"))
	briefing_panel.visible = true
	# Voice-over narration of the case briefing (S16), when audio exists.
	play_narration("res://assets/audio/vo/case_%d.wav" % int(case.get("chapter")))


func dismiss_briefing() -> void:
	if briefing_panel.visible:
		briefing_panel.visible = false
		GameManager.briefing_pending = false
		narration_player.stop()
		_sync_input()


## Plays a voice-over clip if one exists (S16); mod cases without recorded
## narration simply stay silent. Returns whether anything played.
func play_narration(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	narration_player.stream = load(path)
	narration_player.play()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not briefing_panel.visible:
		return
	var clicked := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if clicked or event.is_action_pressed("interact"):
		dismiss_briefing()
		get_viewport().set_input_as_handled()


func _any_panel_open() -> bool:
	return (inventory_panel.visible or dialogue_panel.visible
		or deduction_panel.visible or accusation_panel.visible
		or pause_panel.visible or briefing_panel.visible)


## Any open panel frees the mouse and freezes the player; closing them all
## recaptures the cursor.
func _sync_input() -> void:
	var open := _any_panel_open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	player.frozen = open
	player2.frozen = open


func toggle_pause() -> void:
	if pause_panel.visible:
		close_pause()
	else:
		pause_panel.visible = true
		_sync_input()


func close_pause() -> void:
	pause_panel.visible = false
	_sync_input()


func _on_pause_save() -> void:
	GameManager.save_game()
	prompt_label.text = tr("ui.game_saved")
	prompt_label.visible = true
	close_pause()


func _on_pause_main_menu() -> void:
	_stop_all_audio()
	GameManager.goto_scene("res://scenes/MainMenu.tscn")


func _stop_all_audio() -> void:
	for path in ["Audio/RainPlayer", "Audio/FootstepPlayer", "Audio/CluePlayer", "Audio/MusicPlayer", "Audio/TypewriterPlayer", "Audio/StingerPlayer", "Audio/NarrationPlayer"]:
		var p = get_node_or_null(path)
		if p != null:
			p.stop()


## Moiré alignment (S8): holding the crosshair on a hidden clue aligns its
## interference fringes; looking away resets the reveal. At full alignment the
## clue collects through its normal interact path.
func _advance_alignment(delta: float) -> void:
	var target = player.current_interactable
	if target == null and player2.active:
		target = player2.current_interactable
	var aimed_hidden: bool = target != null and "hidden" in target and bool(target.get("hidden")) and not _any_panel_open()
	if not aimed_hidden:
		if aligning_clue != null and is_instance_valid(aligning_clue):
			aligning_clue.reset_alignment()
		aligning_clue = null
		return
	if aligning_clue != target:
		if aligning_clue != null and is_instance_valid(aligning_clue):
			aligning_clue.reset_alignment()
		aligning_clue = target
	if aligning_clue.add_alignment(delta / float(aligning_clue.ALIGN_SECONDS)) >= 1.0:
		var clue = aligning_clue
		aligning_clue = null
		clue.interact(player)


## Co-op partner auto-join (S15): the first partner movement input (arrows or
## a deflected gamepad-1 stick/button) brings the second detective in.
func _check_coop_join() -> void:
	if player2.active:
		return
	for a in ["p2_move_forward", "p2_move_back", "p2_move_left", "p2_move_right"]:
		if Input.is_action_just_pressed(a):
			player2.join_coop()
			toast_label.text = tr("ui.partner_joined")
			toast_panel.visible = true
			toast_timer = TOAST_SECONDS
			return
	if Input.get_connected_joypads().has(1) and (
			absf(Input.get_joy_axis(1, JOY_AXIS_LEFT_X)) > 0.5
			or absf(Input.get_joy_axis(1, JOY_AXIS_LEFT_Y)) > 0.5
			or Input.is_joy_button_pressed(1, JOY_BUTTON_A)):
		player2.join_coop()
		toast_label.text = tr("ui.partner_joined")
		toast_panel.visible = true
		toast_timer = TOAST_SECONDS


func _hud_text() -> String:
	## Chapter title, *case* clue progress and reputation (S2) — stray
	## non-case clues collected by tests/tools do not inflate case progress.
	var case = GameManager.current_case
	var title := str(case.get("title")) if case != null else ""
	var progress := GameManager.case_clue_progress()
	return "%s | %s | %s" % [
		tr("ui.hud_chapter").format({"chapter": GameManager.current_chapter, "title": title}),
		tr("ui.hud_clues").format({"count": "%d/%d" % [progress[0], progress[1]]}),
		tr("ui.reputation").format({"value": GameManager.reputation}),
	]


func _process(delta: float) -> void:
	footstep_cooldown = max(0.0, footstep_cooldown - delta)
	_advance_fade(delta)
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false
	_advance_pressure(delta)
	_advance_alignment(delta)
	_check_coop_join()
	hud_label.text = _hud_text()
	if aligning_clue != null and is_instance_valid(aligning_clue) and not _any_panel_open():
		prompt_label.text = tr("ui.moire_aligning").format({"percent": int(aligning_clue.alignment * 100.0)})
		prompt_label.visible = true
	elif not _any_panel_open() and (player.current_interactable != null
			or (player2.active and player2.current_interactable != null)):
		# Partner prompt fallback (S15) when Player 1 is aiming at nothing.
		var it = player.current_interactable if player.current_interactable != null else player2.current_interactable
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
		if accusation_panel.visible:
			_refresh_accusation()
	_sync_input()

func play_footstep() -> void:
	if footstep_cooldown <= 0.0:
		footstep_player.play()
		footstep_cooldown = 0.35

func play_clue() -> void:
	clue_player.play()


## Typewriter tick with slight pitch variation so dialogue advances do not
## sound like the same sample on a loop (S6).
func play_typewriter() -> void:
	typewriter_player.pitch_scale = randf_range(0.9, 1.12)
	typewriter_player.play()


## Confession / correct-accusation sting (S6).
func play_stinger() -> void:
	stinger_player.play()


## Clue-found toast (S3): the pickup was previously only a sound, so the
## player had to open the inventory to learn what they had taken.
func notify_clue_collected(title: String, description: String = "") -> void:
	toast_label.text = tr("ui.clue_found").format({"title": title})
	if description != "":
		# Moiré hidden-text reveal (S13): the text only becomes readable once
		# the interference pattern has been aligned.
		toast_label.text += "\n" + tr("ui.hidden_text_revealed").format({"desc": description})
	toast_panel.visible = true
	toast_timer = TOAST_SECONDS
	play_clue()


## Scene fade-in (S3): alpha is derived from elapsed time in _process so
## room changes are no longer hard cuts, and tests can step it deterministically.
func _advance_fade(delta: float) -> void:
	if fade_elapsed >= FADE_SECONDS or fade_rect == null:
		return
	fade_elapsed += delta
	var c := fade_rect.color
	c.a = clampf(1.0 - fade_elapsed / FADE_SECONDS, 0.0, 1.0)
	fade_rect.color = c

func _is_broken(npc) -> bool:
	return npc != null and GameManager.has_broken_alibi(str(npc.get("npc_name")))


## Timed interrogation tick (S7): composure drains while dialogue is open;
## running out closes the conversation with no penalty beyond the lost chance.
func _advance_pressure(delta: float) -> void:
	if not dialogue_panel.visible or current_npc == null or pressure_remaining <= 0.0:
		return
	pressure_remaining -= delta
	if pressure_remaining <= 0.0:
		pressure_remaining = 0.0
		var suspect_name := str(current_npc.npc_name)
		_finish_dialogue()
		prompt_label.text = tr("ui.suspect_shut_down").format({"name": suspect_name})
		prompt_label.visible = true
		return
	pressure_label.visible = true
	pressure_label.text = tr("ui.pressure_remaining").format({"seconds": int(ceil(pressure_remaining))})


func open_dialogue(npc) -> void:
	current_npc = npc
	current_npc.reset_dialogue()
	if current_npc.has_method("set_animation"):
		current_npc.set_animation("talk")
	dialogue_panel.visible = true
	# Speaker bust portrait (S3) — bust() existed and was tested but unused.
	if dialogue_portrait != null:
		dialogue_portrait.texture = SpriteLibraryScript.bust(str(current_npc.get("archetype")))
	presented_clues.clear()
	evidence_box.visible = false
	if _is_broken(current_npc):
		# Remembered confession (S7): a broken suspect replays the confession
		# and reacts, instead of restarting the generic script untimed.
		pressure_remaining = 0.0
		pressure_label.visible = false
		if current_npc.has_method("set_animation"):
			current_npc.set_animation("react")
		var confession := str(current_npc.get("confession"))
		if confession != "":
			dialogue_text.text = tr("ui.confession").format({"name": current_npc.npc_name, "text": confession})
		else:
			dialogue_text.text = tr("ui.you_got_me").format({"name": current_npc.npc_name})
		play_typewriter()
	else:
		pressure_remaining = float(int(current_npc.get("pressure_seconds")))
		pressure_label.visible = pressure_remaining > 0.0
		if pressure_label.visible:
			pressure_label.text = tr("ui.pressure_remaining").format({"seconds": int(pressure_remaining)})
		_update_dialogue_text()
	_sync_input()


func _finish_dialogue() -> void:
	if current_npc != null and current_npc.has_method("set_animation"):
		current_npc.set_animation("idle")
	dialogue_panel.visible = false
	evidence_box.visible = false
	pressure_remaining = 0.0
	pressure_label.visible = false
	current_npc = null
	_sync_input()

func _update_dialogue_text() -> void:
	if current_npc == null:
		return
	dialogue_text.text = "%s: %s" % [current_npc.npc_name, current_npc.current_line()]
	play_typewriter()

func _on_dialogue_next() -> void:
	if current_npc == null:
		return
	if _is_broken(current_npc):
		_finish_dialogue()
		return
	if not current_npc.advance():
		_finish_dialogue()
	else:
		_update_dialogue_text()

# --- interrogation (R1) ------------------------------------------------------

## Clues still worth showing to the current suspect.
func _presentable_clues() -> Array:
	var out := []
	for c in GameManager.clues:
		var id = str(c.get("id", ""))
		if id != "" and not presented_clues.has(id):
			out.append(id)
	return out


## Opens an evidence picker so the player chooses what to present instead of
## the game silently offering the first unshown clue.
func _on_dialogue_present() -> void:
	if current_npc == null:
		return
	var options := _presentable_clues()
	if options.is_empty():
		evidence_box.visible = false
		dialogue_text.text = tr("ui.nothing_new").format({"name": current_npc.npc_name})
		return
	for child in evidence_box.get_children():
		child.queue_free()
	for id in options:
		var btn := Button.new()
		var desc = GameManager.get_clue_description(id)
		btn.text = str(desc) if str(desc) != "" else str(id)
		var clue_id := str(id)
		btn.pressed.connect(func(): _present_clue(clue_id))
		evidence_box.add_child(btn)
	evidence_box.visible = true
	dialogue_text.text = tr("ui.show_me_what_you_got").format({"name": current_npc.npc_name})
	_sync_input()


## Presents one clue to the current suspect.
func _present_clue(clue_id: String) -> void:
	if current_npc == null or presented_clues.has(clue_id):
		return
	presented_clues.append(clue_id)
	evidence_box.visible = false
	var desc = GameManager.get_clue_description(clue_id)
	if current_npc.contradiction_clue == clue_id:
		# Broken: the pressure timer stops with the confession (S7).
		pressure_remaining = 0.0
		pressure_label.visible = false
		play_stinger()
		if current_npc.has_method("set_animation"):
			current_npc.set_animation("react")
		GameManager.break_alibi(str(current_npc.npc_name))
		GameManager.save_game()
		var confession := str(current_npc.get("confession"))
		if confession != "":
			dialogue_text.text = tr("ui.confession").format({"name": current_npc.npc_name, "text": confession})
		else:
			dialogue_text.text = tr("ui.you_got_me").format({"name": current_npc.npc_name})
	else:
		# Wrong evidence under pressure costs composure (S7).
		if pressure_remaining > 0.0:
			pressure_remaining = maxf(0.0, pressure_remaining - PRESSURE_PRESENT_COST)
		dialogue_text.text = tr("ui.hmm_interesting").format({"name": current_npc.npc_name, "desc": desc})
	_sync_input()

func _on_dialogue_close() -> void:
	_finish_dialogue()

# --- accusation (R1) ---------------------------------------------------------

## Rebuilds the accusation buttons from the active case's suspects.
func _refresh_accusation() -> void:
	for child in suspect_box.get_children():
		child.queue_free()
	var case = GameManager.current_case
	if case == null:
		return
	for s in case.suspects:
		var btn := Button.new()
		btn.text = tr("ui.accuse").format({"name": s.name})
		var suspect_name := str(s.name)
		btn.pressed.connect(func(): _on_accuse(suspect_name))
		suspect_box.add_child(btn)


## A correct accusation needs the culprit AND every clue of the active case.
## Solving pays reputation exactly once (R1).
func _on_accuse(suspect: String) -> void:
	var case = GameManager.current_case
	if case == null:
		accusation_outcome.text = tr("ui.no_case_loaded")
		return
	var culprit := str(case.get("culprit"))
	var chapter := int(case.get("chapter"))
	if suspect == culprit and GameManager.has_all_case_clues():
		play_stinger()
		if GameManager.mark_chapter_solved(chapter):
			# Branching outcome (S12): breaking the culprit's alibi first earns
			# the confession ending (+15); convicting them silent pays +10.
			if GameManager.has_broken_alibi(culprit):
				GameManager.record_case_outcome(chapter, "confessed")
				GameManager.reputation += 15
				accusation_outcome.text = tr("ui.correct_confessed").format({"name": culprit})
			else:
				GameManager.record_case_outcome(chapter, "convicted")
				GameManager.reputation += 10
				accusation_outcome.text = tr("ui.correct_accusation").format({"name": culprit})
			if chapter == 11:
				# Ending beat (S9): the thread through every case resolves here.
				accusation_outcome.text += " " + tr("ui.case_closed_ending")
				play_narration("res://assets/audio/vo/ending.wav")
		else:
			accusation_outcome.text = tr("ui.already_behind_bars").format({"name": culprit})
		GameManager.save_game()
	elif GameManager.record_wrong_accusation(chapter, suspect):
		# Once per suspect per chapter, clamped at 0 (S9): no spam-draining.
		accusation_outcome.text = tr("ui.wrong_accusation")
		GameManager.reputation = maxi(0, GameManager.reputation - 5)
		GameManager.save_game()
	else:
		accusation_outcome.text = tr("ui.already_accused").format({"name": suspect})
		GameManager.save_game()

func _refresh_inventory() -> void:
	for child in inventory_vbox.get_children():
		if String(child.name) == "Title":
			continue
		child.queue_free()
	for c in GameManager.clues:
		var lbl := Label.new()
		lbl.text = tr("ui.inventory_item").format({"id": str(c.get("id", "")), "desc": str(c.get("description", ""))})
		inventory_vbox.add_child(lbl)
	if GameManager.clues.is_empty():
		var lbl := Label.new()
		lbl.text = tr("ui.empty_inventory")
		inventory_vbox.add_child(lbl)

## The deduction board lists each case clue as found/missing and reports
## progress, instead of echoing whatever happens to be in the inventory.
func _refresh_deduction() -> void:
	for child in deduction_clues.get_children():
		child.queue_free()
	var case = GameManager.current_case
	if case != null:
		for id in GameManager.case_clue_ids():
			var have := GameManager.has_clue(id)
			var cd = case.get_clue(id)
			var title := str(cd.get("title")) if cd != null else str(id)
			if cd != null and bool(cd.get("hidden")) and not have:
				# Unfound moiré-hidden clues stay masked on the board (S13).
				title = tr("ui.hidden_clue")
			var lbl := Label.new()
			lbl.text = "%s %s" % ["[X]" if have else "[ ]", title]
			deduction_clues.add_child(lbl)
		var progress := GameManager.case_clue_progress()
		var summary := Label.new()
		summary.text = tr("ui.deduction_progress").format({"found": progress[0], "total": progress[1]})
		deduction_clues.add_child(summary)
		return
	for c in GameManager.clues:
		var lbl := Label.new()
		lbl.text = tr("ui.deduction_item").format({"id": str(c.get("id", ""))})
		deduction_clues.add_child(lbl)
	if GameManager.clues.is_empty():
		var lbl := Label.new()
		lbl.text = tr("ui.empty_deduction")
		deduction_clues.add_child(lbl)


## Enough evidence means every clue of the active case, not "at least one".
func _has_enough_evidence() -> bool:
	if GameManager.current_case == null:
		return not GameManager.clues.is_empty()
	return GameManager.has_all_case_clues()


func _on_deduction_conclude() -> void:
	if _has_enough_evidence():
		deduction_panel.visible = false
		prompt_label.text = tr("ui.case_concluded")
		prompt_label.visible = true
	else:
		prompt_label.text = tr("ui.not_enough_evidence")
		prompt_label.visible = true
	_sync_input()
