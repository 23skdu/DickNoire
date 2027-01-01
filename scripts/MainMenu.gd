extends Control

@onready var vbox: VBoxContainer = $VBoxContainer
@onready var title: Label = $Title
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var volume_slider: HSlider = $SettingsPanel/VBox/Volume
@onready var close_settings: Button = $SettingsPanel/VBox/CloseSettings
@onready var fade_rect: ColorRect = $FadeRect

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
	theme = load("res://themes/noir_theme.tres")
	title.text = tr("ui.title")
	_load_settings()
	# case discovery
	var dir := DirAccess.open("res://resources/cases")
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var case_res = load("res://resources/cases/" + file_name)
				if case_res != null:
					var btn := Button.new()
					var ch := int(case_res.get("chapter"))
					var ttl := str(case_res.get("title"))
					btn.text = "Chapter %d: %s" % [ch, ttl]
					btn.custom_minimum_size = Vector2(260, 40)
					var chapter := ch
					btn.pressed.connect(func(): GameManager.start_chapter(chapter))
					vbox.add_child(btn)
			file_name = dir.get_next()
		dir.list_dir_end()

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

func _load_settings() -> void:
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
