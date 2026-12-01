extends SceneTree

## Prints the noir/moiré style metrics for every sprite asset.
##
##   godot --path . --script res://tools/art_report.gd

const ArtStyle := preload("res://tests/ArtStyle.gd")


func _init() -> void:
	print("%-34s %7s %7s %7s %7s %7s %7s" % [
		"ASSET", "spread", "sd", "hi", "lo", "detail", "moire"])
	var bad := 0
	var paths := ArtStyle.asset_paths()
	# `--from <dir>` swaps in a different set of PNGs (used to prove the gate
	# still rejects art that has not been through the style pass).
	var args := OS.get_cmdline_user_args()
	var i := args.find("--from")
	if i >= 0 and i + 1 < args.size():
		paths = []
		var d := DirAccess.open(args[i + 1])
		if d != null:
			d.list_dir_begin()
			var f := d.get_next()
			while f != "":
				if not d.current_is_dir() and f.ends_with(".png"):
					paths.append(args[i + 1].path_join(f))
				f = d.get_next()
			d.list_dir_end()
		paths.sort()
	for path in paths:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			print("%-34s LOAD FAILED" % path.get_file())
			bad += 1
			continue
		var m := ArtStyle.analyse(img)
		print("%-34s %7d %7.3f %7.3f %7.3f %7.4f %7.3f" % [
			path.get_file(), m["spread"], m["sd"], m["hi_frac"],
			m["lo_frac"], m["detail"], m["moire"]])
		var problems := ArtStyle.problems(path)
		if not problems.is_empty():
			bad += 1
			for p in problems:
				print("    FAIL " + p)
	print("---")
	print("%d asset(s) failing the art-style gate" % bad)
	quit(1 if bad > 0 else 0)
