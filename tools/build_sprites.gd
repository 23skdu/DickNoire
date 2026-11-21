extends SceneTree

## Turns the illustrated source art into game-ready sprites.
##
##   godot --headless --script res://tools/build_sprites.gd -- <source_art_dir>
##
## Source files (in <source_art_dir>):
##   char_<archetype>.(png|jpg)  full-body character on a flat chroma-green
##                               background (or transparent PNG)
##   icon_<key>.(png|jpg)        clue item
##   portrait_<key>.(png|jpg)    head-and-shoulders portrait
##
## Output:
##   res://assets/sprites/characters/<archetype>.png
##       sprite sheet, FRAME_W x FRAME_H cells; one row per animation in
##       SpriteLibrary.ANIMATIONS order (idle, talk, react).
##   res://assets/sprites/icons/<key>.png       ICON_SIZE square
##   res://assets/sprites/portraits/<key>.png   PORTRAIT_SIZE square
##
## Animations are produced by re-sampling the illustration row by row at 2x
## resolution (breathing, sway, head bob, flinch) and Lanczos-downsampling the
## result, so the painted line work stays crisp.

const SpriteLibraryScript := preload("res://scripts/SpriteLibrary.gd")

const SS := 2  # supersampling factor for frame synthesis
const OUT_CHAR := "res://assets/sprites/characters"
const OUT_ICON := "res://assets/sprites/icons"
const OUT_PORTRAIT := "res://assets/sprites/portraits"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: godot --headless --script res://tools/build_sprites.gd -- <source_art_dir>")
		quit(1)
		return
	var src_dir: String = args[0]
	for d in [OUT_CHAR, OUT_ICON, OUT_PORTRAIT]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))

	var dir := DirAccess.open(src_dir)
	if dir == null:
		push_error("cannot open " + src_dir)
		quit(1)
		return
	var files := dir.get_files()
	files.sort()
	for f in files:
		var ext := f.get_extension().to_lower()
		if ext != "png" and ext != "jpg":
			continue
		var base := f.get_basename()
		var img := Image.load_from_file(src_dir.path_join(f))
		if img == null:
			push_error("cannot load " + f)
			continue
		var cut := _trim(_chroma_key(img))
		if base.begins_with("char_"):
			_build_character(base.trim_prefix("char_"), cut)
		elif base.begins_with("icon_"):
			_save(_fit(cut, SpriteLibraryScript.ICON_SIZE, 0.08), OUT_ICON, base.trim_prefix("icon_"))
		elif base.begins_with("portrait_"):
			_save(_fit(cut, SpriteLibraryScript.PORTRAIT_SIZE, 0.02), OUT_PORTRAIT, base.trim_prefix("portrait_"))
	quit()


func _save(img: Image, dir: String, key: String) -> void:
	var path := "%s/%s.png" % [dir, key]
	var err := img.save_png(ProjectSettings.globalize_path(path))
	print("%s (%dx%d) -> %s" % [path, img.get_width(), img.get_height(), error_string(err)])


# --- keying -------------------------------------------------------------------

## Removes a flat green background and returns a greyscale RGBA image. The art
## is pure black-and-white, so "greenness" (g - max(r, b)) cleanly separates
## subject from backdrop, and despilling to luminance kills green fringes.
func _chroma_key(src: Image) -> Image:
	var img: Image = src.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var had_alpha := src.detect_alpha() != Image.ALPHA_NONE
	var data := img.get_data()
	var n := data.size()
	var i := 0
	while i < n:
		var r: int = data[i]
		var g: int = data[i + 1]
		var b: int = data[i + 2]
		var a: int = data[i + 3]
		var rb := maxi(r, b)
		var green := g - rb
		var alpha := a
		if not had_alpha:
			# soft key: fully opaque below 20, fully clear above 70
			var k := clampf((green - 20.0) / 50.0, 0.0, 1.0)
			alpha = int(round((1.0 - k) * 255.0))
		var gd := mini(g, rb)  # despill
		var lum := int(round(0.299 * r + 0.587 * gd + 0.114 * b))
		data[i] = lum
		data[i + 1] = lum
		data[i + 2] = lum
		data[i + 3] = alpha
		i += 4
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


func _trim(img: Image) -> Image:
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return img
	return img.get_region(used)


## Scales an image to fit a square canvas with a relative margin, centred.
func _fit(img: Image, size: int, margin: float) -> Image:
	var inner := int(size * (1.0 - 2.0 * margin))
	var s := float(inner) / maxf(img.get_width(), img.get_height())
	var scaled: Image = img.duplicate()
	scaled.resize(maxi(1, int(img.get_width() * s)), maxi(1, int(img.get_height() * s)), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var ox := int((size - scaled.get_width()) * 0.5)
	var oy := int((size - scaled.get_height()) * 0.5)
	out.blit_rect(scaled, Rect2i(Vector2i.ZERO, scaled.get_size()), Vector2i(ox, oy))
	return out


# --- characters -----------------------------------------------------------------

func _build_character(archetype: String, cut: Image) -> void:
	var fw: int = SpriteLibraryScript.FRAME_SIZE.x
	var fh: int = SpriteLibraryScript.FRAME_SIZE.y
	var anims: Array = SpriteLibraryScript.ANIMATIONS
	var cols := 0
	for a in anims:
		cols = maxi(cols, int(a["frames"]))

	# Base pose at SS x resolution, feet on the bottom margin, centred.
	var W := fw * SS
	var H := fh * SS
	var margin_top := int(H * 0.035)
	var margin_bottom := int(H * 0.01)
	var target_h := H - margin_top - margin_bottom
	var s := float(target_h) / cut.get_height()
	if cut.get_width() * s > W * 0.94:
		s = W * 0.94 / cut.get_width()
	var body: Image = cut.duplicate()
	body.resize(int(cut.get_width() * s), int(cut.get_height() * s), Image.INTERPOLATE_LANCZOS)
	var base := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var bx := int((W - body.get_width()) * 0.5)
	base.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()),
		Vector2i(bx, H - margin_bottom - body.get_height()))
	var top := H - margin_bottom - body.get_height()
	var feet := H - margin_bottom

	var sheet := Image.create(fw * cols, fh * anims.size(), false, Image.FORMAT_RGBA8)
	for row in anims.size():
		var anim: Dictionary = anims[row]
		var frames := int(anim["frames"])
		for f in frames:
			var t := float(f) / frames
			var frame := _pose(base, String(anim["name"]), t, top, feet)
			frame.resize(fw, fh, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(frame, Rect2i(0, 0, fw, fh), Vector2i(f * fw, row * fh))
	_save(sheet, OUT_CHAR, archetype)


## Synthesises one animation frame. Every destination row y samples source
## row src_y(y) shifted horizontally by dx(y); h runs 0 at the feet to 1 at
## the top of the head, so deformation is anchored on the ground.
func _pose(base: Image, anim: String, t: float, top: int, feet: int) -> Image:
	var W := base.get_width()
	var H := base.get_height()
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var height := float(feet - top)
	var ph := t * TAU
	for y in H:
		var h := clampf(float(feet - y) / height, 0.0, 1.0)
		var stretch := 0.0  # vertical scale about the feet
		var dx := 0.0
		var dy := 0.0
		match anim:
			"idle":
				# slow breath (chest/shoulders rise) + gentle weight shift
				stretch = 0.010 * sin(ph) * smoothstep(0.35, 0.8, h)
				dx = 3.0 * SS * sin(ph) * h * h
			"talk":
				# breathing + emphatic head bob / nod twice per cycle
				stretch = 0.008 * sin(ph) * smoothstep(0.35, 0.8, h)
				var head := smoothstep(0.78, 0.88, h)
				dy = -2.5 * SS * absf(sin(ph * 2.0)) * head
				dx = 2.0 * SS * sin(ph) * h * h + 2.0 * SS * sin(ph * 2.0) * head
			"react":
				# caught in a lie: recoil back, shudder, settle
				var k := sin(minf(t * 1.6, 1.0) * PI) * (1.0 - t * 0.5)
				var shake := sin(t * TAU * 3.0) * (1.0 - t) * 3.0 * SS
				dx = -(14.0 * SS * k) * h * h + shake * h
				stretch = -0.02 * k * smoothstep(0.2, 0.9, h)
		var src_y := feet - (feet - y) / (1.0 + stretch) + dy
		var sy := int(round(src_y))
		if sy < 0 or sy >= H:
			continue
		var ix := int(round(dx))
		var src_x := maxi(0, -ix)
		var dst_x := maxi(0, ix)
		var w := W - absi(ix)
		if w <= 0:
			continue
		out.blit_rect(base, Rect2i(src_x, sy, w, 1), Vector2i(dst_x, y))
	return out
