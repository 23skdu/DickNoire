extends RefCounted

## Film-noir / moiré art-style metrics for every PNG under assets/sprites.
##
## The design doc calls for "pure black and white", "high contrast" and a
## "Moiré Motif ... interference patterns appear on surfaces". These helpers
## turn that art direction into numbers so `tests/UnitTests.gd` can fail CI when
## an asset drifts away from the style.
##
## Every metric is computed over *opaque* pixels only (alpha >= 0.5), so the
## transparent padding around a sprite cannot dilute the result.

const OPAQUE := 0.5
## Luminance at or above this counts as a hot highlight.
const HI_CUT := 0.80
## Luminance at or below this counts as a crushed black.
const LO_CUT := 0.12
## The interference gratings stamped by tools/apply_art_style.gd. They live
## here so the checker and the tool cannot drift apart: period in pixels,
## rotation in radians, amplitude in luminance units.
const MOIRE_A_PERIOD := 6.0
const MOIRE_A_ANGLE := 0.14
const MOIRE_B_PERIOD := 7.0
const MOIRE_B_ANGLE := -0.14
const MOIRE_AMPLITUDE := 0.14
## Pixels at or below this luminance are left untouched by the stamp.
const MOIRE_FLOOR := 0.12
## Sub-sampling step for the matched filter (keeps the pattern above Nyquist).
const MOIRE_STEP := 2
## High-pass tap distance in pixels. A 4px difference passes the 6px and 7px
## gratings at full gain while cancelling anything broader than a few pixels.
const MOIRE_HP_LAG := 4
## Pearson correlation required between the artwork and the reference grating.
## Measured on the current corpus: unstyled art tops out at 0.010, styled art
## starts at 0.124, so 0.06 sits in the middle of a wide gap.
const MOIRE_MIN_CORRELATION := 0.06


## Analyses one image and returns its style metrics.
static func analyse(img: Image) -> Dictionary:
	var rgba: Image = img.duplicate()
	if rgba.get_format() != Image.FORMAT_RGBA8:
		rgba.convert(Image.FORMAT_RGBA8)
	var w: int = rgba.get_width()
	var h: int = rgba.get_height()

	var spread := 0
	var count := 0
	var sum := 0.0
	var sum_sq := 0.0
	var hi := 0
	var lo := 0
	# per-row luminance of opaque pixels, kept for the moiré pass
	var rows: Array = []

	for y in h:
		var row: Array[float] = []
		for x in w:
			var c: Color = rgba.get_pixel(x, y)
			if c.a < OPAQUE:
				continue
			var r: int = int(c.r * 255.0)
			var g: int = int(c.g * 255.0)
			var b: int = int(c.b * 255.0)
			spread = maxi(spread, maxi(r, maxi(g, b)) - mini(r, mini(g, b)))
			var lum: float = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			row.append(lum)
			count += 1
			sum += lum
			sum_sq += lum * lum
			if lum >= HI_CUT:
				hi += 1
			elif lum <= LO_CUT:
				lo += 1
		rows.append(row)

	var mean := sum / float(maxi(count, 1))
	var variance := maxf(0.0, sum_sq / float(maxi(count, 1)) - mean * mean)

	# high-frequency energy: mean absolute horizontal luminance step
	var steps := 0
	var step_sum := 0.0
	for row in rows:
		for i in row.size() - 1:
			step_sum += absf(row[i] - row[i + 1])
			steps += 1

	return {
		"pixels": count,
		"spread": spread,
		"mean": mean,
		"sd": sqrt(variance),
		"hi_frac": float(hi) / float(maxi(count, 1)),
		"lo_frac": float(lo) / float(maxi(count, 1)),
		"detail": step_sum / float(maxi(steps, 1)),
		"moire": moire_match(rgba),
	}


## Pearson correlation between a high-passed version of the artwork and the
## reference moiré grating.
##
## High-passing matters: faces, fabric and hand-drawn detail carry far more
## variance than the stamp does, and would otherwise drown it. A 4px difference
## tap kills the low frequencies while passing the 6px and 7px gratings at full
## strength, so what is left is compared like for like. Art without the motif
## scores near 0; art carrying it clears MOIRE_MIN_CORRELATION.
static func moire_match(img: Image) -> float:
	var rgba: Image = img.duplicate()
	if rgba.get_format() != Image.FORMAT_RGBA8:
		rgba.convert(Image.FORMAT_RGBA8)
	var w: int = rgba.get_width()
	var h: int = rgba.get_height()
	var n := 0
	var sr := 0.0
	var sl := 0.0
	var srr := 0.0
	var sll := 0.0
	var srl := 0.0
	for y in range(0, h, MOIRE_STEP):
		var fy := float(y)
		var pa := fy * sin(MOIRE_A_ANGLE)
		var pb := fy * sin(MOIRE_B_ANGLE)
		# luminance of every opaque pixel in this row, 0 where transparent
		var lum_row := PackedFloat32Array()
		lum_row.resize(w)
		var opaque := PackedByteArray()
		opaque.resize(w)
		for x in w:
			var c: Color = rgba.get_pixel(x, y)
			if c.a >= OPAQUE:
				opaque[x] = 1
				lum_row[x] = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
		for x in range(MOIRE_HP_LAG, w, MOIRE_STEP):
			if opaque[x] == 0 or opaque[x - MOIRE_HP_LAG] == 0:
				continue
			var lum := lum_row[x]
			if lum <= MOIRE_FLOOR:
				continue
			var hp: float = lum - lum_row[x - MOIRE_HP_LAG]
			var fx := float(x)
			var ref: float = sin(TAU * (fx * cos(MOIRE_A_ANGLE) + pa) / MOIRE_A_PERIOD) \
				+ sin(TAU * (fx * cos(MOIRE_B_ANGLE) + pb) / MOIRE_B_PERIOD)
			n += 1
			sr += ref
			sl += hp
			srr += ref * ref
			sll += hp * hp
			srl += ref * hp
	if n < 32:
		return 0.0
	var fn := float(n)
	var cov := fn * srl - sr * sl
	var vr := fn * srr - sr * sr
	var vl := fn * sll - sl * sl
	if vr <= 0.0 or vl <= 0.0:
		return 0.0
	return cov / sqrt(vr * vl)


## Style problems for one file; an empty array means the asset conforms.
static func problems(path: String) -> Array[String]:
	var out: Array[String] = []
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return ["could not load " + path]
	var m := analyse(img)
	var name := path.get_file()

	if m["spread"] > 2:
		out.append("%s is not greyscale (channel spread %d)" % [name, m["spread"]])
	if m["pixels"] == 0:
		out.append("%s has no opaque pixels" % name)
		return out
	if m["sd"] < 0.25:
		out.append("%s is too flat for noir (luminance sd %.3f, want >= 0.25)" % [name, m["sd"]])
	if m["hi_frac"] < 0.01:
		out.append("%s has no hot highlights (hi_frac %.4f, want >= 0.01)" % [name, m["hi_frac"]])
	if m["lo_frac"] < 0.10:
		out.append("%s has no crushed blacks (lo_frac %.4f, want >= 0.10)" % [name, m["lo_frac"]])
	if m["detail"] < 0.02:
		out.append("%s lacks fine line work (detail %.4f, want >= 0.02)" % [name, m["detail"]])
	if m["moire"] < MOIRE_MIN_CORRELATION:
		out.append("%s lacks the moiré interference motif (correlation %.3f, want >= %.2f)" % [name, m["moire"], MOIRE_MIN_CORRELATION])
	return out


## Every styleable asset in the project, sorted for stable reporting.
static func asset_paths() -> Array[String]:
	var out: Array[String] = []
	for dir in ["icons", "characters", "portraits"]:
		var base: String = "res://assets/sprites/" + dir
		var d := DirAccess.open(base)
		if d == null:
			continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if not d.current_is_dir() and f.ends_with(".png"):
				out.append(base + "/" + f)
			f = d.get_next()
		d.list_dir_end()
	out.sort()
	return out
