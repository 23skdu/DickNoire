extends SceneTree

## Generates film-noir B&W 256x256 RGBA icons for the clue items that have no
## hand-illustrated source art. The illustrated set (cigarette_case, ledger,
## letter, photo) is produced by tools/build_sprites.gd and is never touched
## here.
##
##   godot --headless --path . --script res://tools/build_fallback_icons.gd -- [--force]
##
## --force rewrites icons that already exist; without it only missing files are
## generated. The result is checked by tests/ArtStyle.gd (contrast, highlights,
## fine line work) and the moiré pass in tools/apply_art_style.gd.

const SIZE := 256
const OUT_DIR := "res://assets/sprites/icons"

## Icons drawn from signed distance fields rather than illustrations.
const PROCEDURAL: Array[String] = [
	"bottle", "film", "key", "knife", "locket", "matchbook", "money",
	"revolver", "ring", "ticket",
]


func _init() -> void:
	var force := OS.get_cmdline_user_args().has("--force")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for k in PROCEDURAL:
		var path := "%s/%s.png" % [OUT_DIR, k]
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path) and not force:
			continue
		var img := _render_icon(k)
		var err := img.save_png(abs_path)
		print("%s -> %s" % [path, error_string(err)])
	quit()


func _render_icon(kind: String) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		var ny := (float(y) / float(SIZE) - 0.5) * 2.0
		for x in SIZE:
			var nx := (float(x) / float(SIZE) - 0.5) * 2.0
			var p := Vector2(nx, ny)
			var d := _sdf(kind, p)
			if d < 0.02:
				var alpha := clampf((0.02 - d) / 0.02, 0.0, 1.0)
				var eps := 0.015
				var gx := _sdf(kind, p + Vector2(eps, 0.0)) - _sdf(kind, p - Vector2(eps, 0.0))
				var gy := _sdf(kind, p + Vector2(0.0, eps)) - _sdf(kind, p - Vector2(0.0, eps))
				var n2 := Vector2(gx, gy)
				var nz := sqrt(maxf(0.0, 1.0 - minf(1.0, n2.length_squared() * 18.0)))
				var normal := Vector3(n2.x * 3.0, n2.y * 3.0, nz).normalized()
				# Low-key noir lighting: one hard key from the upper left, a weak
				# cold fill from the right, a hot rim from behind and a tight
				# specular that blows out to paper white.
				var diff := maxf(0.0, normal.dot(Vector3(-0.5, -0.72, 0.48).normalized()))
				var fill := maxf(0.0, normal.dot(Vector3(0.72, -0.1, 0.42).normalized())) * 0.16
				var rim := pow(1.0 - nz, 2.6) * 1.15
				var spec := pow(maxf(0.0, normal.dot(Vector3(-0.3, -0.4, 0.87).normalized())), 30.0) * 3.2
				# Ambient occlusion toward the silhouette keeps the form from flattening
				# out, but stays shallow so thin shapes (key shafts, blades) keep a
				# lit core instead of being swallowed by their own outline.
				var ao := 0.30 + 0.70 * clampf(-d * 30.0, 0.0, 1.0)
				var lum := (0.03 + 1.15 * diff + fill + rim + spec) * ao
				# Directional falloff from the key light: the upper-left of the
				# object burns out while the lower-right sinks into black.
				var key_pool := clampf(0.55 - (nx * 0.42 + ny * 0.58), 0.0, 1.2)
				lum *= lerp(0.26, 1.85, key_pool)
				# Ink outline: a ~3px drawn line around the silhouette
				var outline := smoothstep(-0.026, -0.007, d)
				lum = clampf(lum, 0.0, 1.0) * lerp(1.0, 0.12, outline)
				# Filmic shoulder - crush the shadows, let the highlights blow out
				lum = smoothstep(0.0, 1.0, lum)
				lum = clampf(pow(lum, 0.78), 0.0, 1.0)
				img.set_pixel(x, y, Color(lum, lum, lum, alpha))
	return img


func _sd_box(p: Vector2, b: Vector2, r: float = 0.0) -> float:
	var q := p.abs() - b + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


func _sd_seg(p: Vector2, a: Vector2, b: Vector2, r: float) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / maxf(ba.length_squared(), 0.0001), 0.0, 1.0)
	return (pa - ba * h).length() - r


func _rot(p: Vector2, ang: float) -> Vector2:
	var c := cos(ang)
	var s := sin(ang)
	return Vector2(c * p.x - s * p.y, s * p.x + c * p.y)


func _sdf(kind: String, p: Vector2) -> float:
	match kind:
		"locket":
			var q := Vector2(absf(p.x), p.y + 0.1)
			var c1 := (q - Vector2(0.22, -0.15)).length() - 0.28
			var cone := (q.x * 0.85 + q.y * 0.65) - 0.32
			var heart := maxf(minf(c1, (q - Vector2(0.0, 0.1)).length() - 0.36), cone)
			if p.y < -0.25:
				heart = c1
			var chain := absf((p - Vector2(0.0, -0.55)).length() - 0.22) - 0.03
			return minf(heart, chain)
		"key":
			var rp := _rot(p, -0.55)
			var bow := absf((rp - Vector2(-0.38, 0.0)).length() - 0.22) - 0.06
			var shaft := _sd_seg(rp, Vector2(-0.16, 0.0), Vector2(0.55, 0.0), 0.045)
			var t1 := _sd_box(rp - Vector2(0.42, 0.12), Vector2(0.04, 0.10), 0.01)
			var t2 := _sd_box(rp - Vector2(0.52, 0.09), Vector2(0.035, 0.07), 0.01)
			return minf(minf(bow, shaft), minf(t1, t2))
		"revolver":
			var rp := _rot(p, -0.25)
			var barrel := _sd_box(rp - Vector2(-0.22, -0.16), Vector2(0.36, 0.075), 0.02)
			var cyl := _sd_box(rp - Vector2(0.05, -0.08), Vector2(0.16, 0.13), 0.04)
			var grip := _sd_box(_rot(rp - Vector2(0.28, 0.22), 0.55), Vector2(0.11, 0.26), 0.04)
			var guard := absf((rp - Vector2(0.08, 0.10)).length() - 0.11) - 0.025
			return minf(minf(barrel, cyl), minf(grip, guard))
		"matchbook":
			var rp := _rot(p, -0.2)
			var body := _sd_box(rp - Vector2(0.0, 0.05), Vector2(0.42, 0.52), 0.04)
			var flap := _sd_box(rp - Vector2(0.0, -0.25), Vector2(0.43, 0.22), 0.03)
			return minf(body, flap)
		"ticket":
			var rp := _rot(p, -0.35)
			var box := _sd_box(rp, Vector2(0.58, 0.30), 0.03)
			var n1 := (rp - Vector2(-0.58, 0.0)).length() - 0.11
			var n2 := (rp - Vector2(0.58, 0.0)).length() - 0.11
			return maxf(box, -minf(n1, n2))
		"film":
			var outer := p.length() - 0.56
			var hole := p.length() - 0.10
			var d := maxf(outer, -hole)
			for i in 6:
				var a := float(i) * TAU / 6.0
				var sp := Vector2(cos(a), sin(a)) * 0.32
				d = maxf(d, -((p - sp).length() - 0.10))
			var strip := _sd_box(_rot(p - Vector2(0.42, 0.38), 0.4), Vector2(0.32, 0.11), 0.01)
			return minf(d, strip)
		"bottle":
			var body := _sd_box(p - Vector2(0.0, 0.16), Vector2(0.32, 0.38), 0.08)
			var neck := _sd_box(p - Vector2(0.0, -0.30), Vector2(0.11, 0.14), 0.02)
			var cork := _sd_box(p - Vector2(0.0, -0.48), Vector2(0.09, 0.08), 0.02)
			return minf(minf(body, neck), cork)
		"knife":
			var rp := _rot(p, -0.6)
			var handle := _sd_box(rp - Vector2(0.30, 0.0), Vector2(0.32, 0.085), 0.03)
			var blade := _sd_box(rp - Vector2(-0.30, -0.01), Vector2(0.32, 0.055), 0.01)
			var guard := _sd_box(rp - Vector2(0.0, 0.0), Vector2(0.03, 0.14), 0.01)
			return minf(minf(handle, blade), guard)
		"money":
			var rp := _rot(p, -0.25)
			var stack := _sd_box(rp, Vector2(0.56, 0.30), 0.03)
			var stack2 := _sd_box(rp - Vector2(0.04, 0.06), Vector2(0.56, 0.30), 0.03)
			return minf(stack, stack2)
		"ring":
			var band := absf((p - Vector2(0.0, 0.10)).length() - 0.38) - 0.075
			var gem := _sd_box(_rot(p - Vector2(0.0, -0.38), PI * 0.25), Vector2(0.14, 0.14), 0.01)
			return minf(band, gem)
	return _sd_box(p, Vector2(0.45, 0.45), 0.05)
