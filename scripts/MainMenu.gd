extends Control

@onready var vbox: VBoxContainer = $VBoxContainer
@onready var title: Label = $Title

func _ready() -> void:
	title.text = "DICK NOIRE"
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

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.pressed.connect(func(): get_tree().quit())
	vbox.add_child(quit_btn)
