extends Control

@onready var vbox: VBoxContainer = $VBoxContainer
@onready var title: Label = $Title
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var volume_slider: HSlider = $SettingsPanel/VBox/Volume
@onready var close_settings: Button = $SettingsPanel/VBox/CloseSettings

func _ready() -> void:
	title.text = "DICK NOIRE"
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
		cont_btn.text = "Continue"
		cont_btn.custom_minimum_size = Vector2(260, 40)
		cont_btn.pressed.connect(func():
			if GameManager.load_game():
				get_tree().change_scene_to_file("res://scenes/Game.tscn")
		)
		vbox.add_child(cont_btn)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.custom_minimum_size = Vector2(260, 40)
	settings_btn.pressed.connect(func(): settings_panel.visible = true)
	vbox.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.pressed.connect(func(): get_tree().quit())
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
