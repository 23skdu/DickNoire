extends Control

@onready var vbox: VBoxContainer = $VBoxContainer
@onready var title: Label = $Title

func _ready() -> void:
	title.text = "DICK NOIRE"
	for i in range(1, 4):
		var btn := Button.new()
		btn.text = "Chapter %d" % i
		btn.custom_minimum_size = Vector2(200, 40)
		var chapter := i
		btn.pressed.connect(func(): GameManager.start_chapter(chapter))
		vbox.add_child(btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.pressed.connect(func(): get_tree().quit())
	vbox.add_child(quit_btn)
