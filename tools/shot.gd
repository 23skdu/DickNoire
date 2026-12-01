extends Node

## Screenshot helper: renders a scene for a few frames and writes a PNG.
##
##   godot --path . res://tools/shot.tscn -- <scene> <out.png> [frames]
##
## Runs as a normal scene so autoloads (GameManager) register.

var _out := "res://shot.png"
var _frames_left := 30


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := "res://scenes/MainMenu.tscn"
	if args.size() > 0:
		scene_path = args[0]
	if args.size() > 1:
		_out = args[1]
	if args.size() > 2:
		_frames_left = int(args[2])
	var target: Node = load(scene_path).instantiate()
	target.name = "Target"
	add_child(target)


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left > 0:
		return
	set_process(false)
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(_out)
	print("%s (%dx%d) -> %s" % [_out, img.get_width(), img.get_height(), error_string(err)])
	get_tree().quit()
