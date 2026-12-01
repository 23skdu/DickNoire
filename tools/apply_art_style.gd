extends SceneTree

## Applies the Dick Noire house style to every sprite asset:
##
##   1. forces pure greyscale (the design calls for "pure black and white"),
##   2. grades for film-noir contrast (crushed blacks, blown highlights),
##   3. stamps the Moiré Motif - two fine interference gratings at slightly
##      different angles, which beat against each other into visible fringes.
##
##   godot --path . --script res://tools/apply_art_style.gd -- [--out <dir>]
##
## --out <dir> writes the result elsewhere instead of overwriting the assets,
## which is handy for eyeballing a change before committing to it. The result
## is enforced by tests/ArtStyle.gd from tests/UnitTests.gd.
##
## The grade is a one-shot pipeline step: re-running it compounds the contrast.
## Restore the originals with `git checkout -- assets/sprites` first.

const ArtStyle := preload("res://tests/ArtStyle.gd")

## Black and white points of the noir grade.
const BLACK_POINT := 0.05
const WHITE_POINT := 0.95
## How far to push the midtones toward a filmic S-curve.
const GRADE_STRENGTH := 0.40


func _init() -> void:
	var out_dir := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		out_dir = args[i + 1]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var count := 0
	for path in ArtStyle.asset_paths():
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			push_error("could not load " + path)
			continue
		_style(img)
		var dest := path
		if out_dir != "":
			dest = out_dir.path_join(path.get_file())
		var err := img.save_png(ProjectSettings.globalize_path(dest))
		if err != OK:
			push_error("could not save %s (%s)" % [dest, error_string(err)])
			continue
		count += 1
		print("%s -> %s" % [path, dest])
	print("styled %d asset(s)" % count)
	quit(0 if count > 0 else 1)


func _style(img: Image) -> void:
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in h:
		var fy := float(y)
		var u1 := fy * sin(ArtStyle.MOIRE_A_ANGLE)
		var u2 := fy * sin(ArtStyle.MOIRE_B_ANGLE)
		for x in w:
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			# 1. pure greyscale
			var lum := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			# 2. noir grade: stretch the range, then lean into an S-curve
			lum = clampf((lum - BLACK_POINT) / (WHITE_POINT - BLACK_POINT), 0.0, 1.0)
			lum = lerp(lum, smoothstep(0.0, 1.0, lum), GRADE_STRENGTH)
			# 3. moiré interference, kept out of the deepest shadows
			var fx := float(x)
			var g1 := sin(TAU * (fx * cos(ArtStyle.MOIRE_A_ANGLE) + u1) / ArtStyle.MOIRE_A_PERIOD)
			var g2 := sin(TAU * (fx * cos(ArtStyle.MOIRE_B_ANGLE) + u2) / ArtStyle.MOIRE_B_PERIOD)
			var hold := smoothstep(0.0, ArtStyle.MOIRE_FLOOR, lum)
			lum = clampf(lum + (g1 + g2) * ArtStyle.MOIRE_AMPLITUDE * hold, 0.0, 1.0)
			img.set_pixel(x, y, Color(lum, lum, lum, c.a))
