extends Control

@onready var vbox: VBoxContainer = $ChapterScroll/VBoxContainer
@onready var title: Label = $Title
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var volume_slider: HSlider = $SettingsPanel/VBox/Volume
@onready var sensitivity_label: Label = $SettingsPanel/VBox/SensitivityLabel
@onready var sensitivity_slider: HSlider = $SettingsPanel/VBox/Sensitivity
@onready var fullscreen_btn: CheckButton = $SettingsPanel/VBox/Fullscreen
@onready var close_settings: Button = $SettingsPanel/VBox/CloseSettings
@onready var fade_rect: ColorRect = $FadeRect
@onready var reputation_label: Label = $ReputationLabel
@onready var settings_label: Label = $SettingsPanel/VBox/Label
@onready var music_player: AudioStreamPlayer = $MusicPlayer

const FADE_SECONDS := 0.6
var fade_elapsed: float = 0.0


func _process(delta: float) -> void:
	# Fade-in (S3), stepped from elapsed time so tests stay deterministic.
	if fade_elapsed < FADE_SECONDS and fade_rect != null:
		fade_elapsed += delta
		var c := fade_rect.color
		c.a = clampf(1.0 - fade_elapsed / FADE_SECONDS, 0.0, 1.0)
		fade_rect.color = c

func _ready() -> void:
	GameManager.enable_loop(music_player.stream)
	music_player.play()
	theme = load("res://themes/noir_theme.tres")
	title.text = tr("ui.title")
	settings_label.text = tr("ui.master_volume")
	sensitivity_label.text = tr("ui.mouse_sensitivity")
	fullscreen_btn.text = tr("ui.fullscreen")
	close_settings.text = tr("ui.close")
	_load_settings()
	# case discovery, sorted by chapter number (S4): filesystem order lists
	# case_10/case_11 before case_2, so the raw DirAccess order must not reach
	# the player. Solved chapters are marked, and chapters past the unlock
	# frontier (first unsolved chapter, or the saved chapter) are locked.
	var cases := []
	var dir := DirAccess.open("res://resources/cases")
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var case_res = load("res://resources/cases/" + file_name)
				if case_res != null:
					cases.append({"chapter": int(case_res.get("chapter")), "title": str(case_res.get("title"))})
			file_name = dir.get_next()
		dir.list_dir_end()
	cases.sort_custom(func(a, b): return int(a["chapter"]) < int(b["chapter"]))
	var solved_saved := GameManager.saved_solved_chapters()
	var outcomes_saved := GameManager.saved_case_outcomes()
	var frontier := 1
	for ch in solved_saved:
		frontier = maxi(frontier, ch + 1)
	frontier = maxi(frontier, GameManager.saved_chapter())
	for entry in cases:
		var ch := int(entry["chapter"])
		var btn := Button.new()
		btn.text = tr("ui.chapter_button").format({"chapter": ch, "title": str(entry["title"])})
		if solved_saved.has(ch):
			btn.text += tr("ui.solved_suffix")
			# Branching ending the player earned in this case (S12).
			var outcome := str(outcomes_saved.get(ch, ""))
			if outcome == "confessed":
				btn.text += tr("ui.branch_confessed")
			elif outcome == "convicted":
				btn.text += tr("ui.branch_convicted")
		elif ch > frontier:
			btn.text += tr("ui.locked_suffix")
			btn.disabled = true
		btn.custom_minimum_size = Vector2(280, 40)
		var chapter := ch
		btn.pressed.connect(func(): GameManager.start_chapter(chapter))
		vbox.add_child(btn)
		# Per-case save slot (S11): resume this chapter's autosave directly.
		if GameManager.has_slot(ch):
			var load_btn := Button.new()
			load_btn.text = tr("ui.load_slot").format({"chapter": ch})
			load_btn.custom_minimum_size = Vector2(280, 40)
			load_btn.pressed.connect(func():
				if GameManager.load_slot(chapter):
					GameManager.goto_scene("res://scenes/Game.tscn"))
			vbox.add_child(load_btn)
	# Mod cases (S14): extra CaseData from user://cases, always unlocked,
	# listed after the built-in chapters and marked [MOD].
	for entry in GameManager.mod_cases():
		var mod_btn := Button.new()
		mod_btn.text = tr("ui.mod_prefix") + tr("ui.chapter_button").format({
			"chapter": int(entry["chapter"]), "title": str(entry["title"])})
		mod_btn.custom_minimum_size = Vector2(280, 40)
		var mod_path := str(entry["path"])
		mod_btn.pressed.connect(func(): GameManager.start_mod_case(mod_path))
		vbox.add_child(mod_btn)
	if GameManager.has_save():
		reputation_label.text = tr("ui.menu_progress").format({
			"solved": solved_saved.size(), "total": cases.size(),
			"rep": GameManager.saved_reputation()})
		reputation_label.visible = true

	if GameManager.has_save():
		var cont_btn := Button.new()
		cont_btn.text = tr("ui.continue")
		cont_btn.custom_minimum_size = Vector2(260, 40)
		cont_btn.pressed.connect(func():
			if GameManager.load_game():
				GameManager.goto_scene("res://scenes/Game.tscn")
		)
		vbox.add_child(cont_btn)

	var settings_btn := Button.new()
	settings_btn.text = tr("ui.settings")
	settings_btn.custom_minimum_size = Vector2(260, 40)
	settings_btn.pressed.connect(func(): settings_panel.visible = true)
	vbox.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.text = tr("ui.quit")
	quit_btn.pressed.connect(func(): GameManager.quit_game())
	vbox.add_child(quit_btn)

	close_settings.pressed.connect(func(): settings_panel.visible = false)
	volume_slider.value_changed.connect(_on_volume_changed)
	sensitivity_slider.value_changed.connect(func(v): GameManager.set_mouse_sensitivity(v))
	fullscreen_btn.toggled.connect(func(on): GameManager.set_fullscreen(on))

func _load_settings() -> void:
	GameManager.load_settings()
	sensitivity_slider.value = GameManager.mouse_sensitivity
	fullscreen_btn.set_pressed_no_signal(GameManager.fullscreen)
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		var vol = float(cfg.get_value("audio", "master", 1.0))
		volume_slider.value = vol
		_apply_volume(vol)

func _on_volume_changed(v: float) -> void:
	_apply_volume(v)
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", v)
	cfg.save("user://settings.cfg")

func _apply_volume(v: float) -> void:
	var idx = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(idx, linear_to_db(v))
