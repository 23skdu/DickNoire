class_name SpriteLibrary
extends RefCounted

## Central access to the game's sprite art (built by tools/build_sprites.gd).

const FRAME_SIZE := Vector2i(256, 384)
const ICON_SIZE := 256
const PORTRAIT_SIZE := 512
## Rows of every character sheet, top to bottom.
const ANIMATIONS: Array[Dictionary] = [
	{"name": "idle", "frames": 8, "fps": 6.0, "loop": true},
	{"name": "talk", "frames": 8, "fps": 9.0, "loop": true},
	{"name": "react", "frames": 6, "fps": 10.0, "loop": false},
]
const ARCHETYPES: Array[String] = [
	"aristocrat", "bartender", "cop", "doctor",
	"dockworker", "femme_fatale", "mobster", "socialite",
]
const DEFAULT_ARCHETYPE := "mobster"
const ICONS: Array[String] = [
	"bottle", "cigarette_case", "film", "key", "knife", "ledger", "letter",
	"locket", "matchbook", "money", "photo", "revolver", "ring", "ticket",
]
const DEFAULT_ICON := "letter"
const CHARACTER_PATH := "res://assets/sprites/characters/%s.png"
const ICON_PATH := "res://assets/sprites/icons/%s.png"
const PORTRAIT_PATH := "res://assets/sprites/portraits/%s.png"
## Height in metres a character sheet cell maps to in the world.
const CHARACTER_HEIGHT := 1.85

static var _frames_cache: Dictionary = {}
static var _shadow: Texture2D = null
static var _blinds: Texture2D = null


static func resolve_archetype(archetype: String) -> String:
	return archetype if ARCHETYPES.has(archetype) else DEFAULT_ARCHETYPE


static func resolve_icon(icon: String) -> String:
	return icon if ICONS.has(icon) else DEFAULT_ICON


## Animated frames (idle / talk / react) for a character archetype. Unknown
## archetypes fall back to DEFAULT_ARCHETYPE. Results are cached.
static func character_frames(archetype: String) -> SpriteFrames:
	var key := resolve_archetype(archetype)
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sheet: Texture2D = load(CHARACTER_PATH % key)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in ANIMATIONS.size():
		var anim: Dictionary = ANIMATIONS[row]
		var anim_name: StringName = anim["name"]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, anim["fps"])
		frames.set_animation_loop(anim_name, anim["loop"])
		for f in int(anim["frames"]):
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(f * FRAME_SIZE.x, row * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)
			frames.add_frame(anim_name, cell)
	_frames_cache[key] = frames
	return frames


## Head-and-shoulders crop of a character's first idle frame, for dialogue.
static func bust(archetype: String) -> Texture2D:
	var cell := AtlasTexture.new()
	cell.atlas = load(CHARACTER_PATH % resolve_archetype(archetype))
	cell.region = Rect2(FRAME_SIZE.x * 0.15, 0, FRAME_SIZE.x * 0.7, FRAME_SIZE.y * 0.45)
	return cell


static func clue_icon(icon: String) -> Texture2D:
	return load(ICON_PATH % resolve_icon(icon))


static func portrait(key: String) -> Texture2D:
	var path := PORTRAIT_PATH % key
	if not ResourceLoader.exists(path):
		return null
	return load(path)


## World-space size of one character pixel.
static func character_pixel_size() -> float:
	return CHARACTER_HEIGHT / FRAME_SIZE.y


## Soft radial contact shadow for characters and props.
static func shadow_texture() -> Texture2D:
	if _shadow == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.75))
		g.set_color(1, Color(0, 0, 0, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		_shadow = tex
	return _shadow


## Venetian-blind slats used as a light projector (the noir signature shot).
static func blinds_texture() -> Texture2D:
	if _blinds == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			# 8 slats; each slat is lit for 60% of its period with soft edges
			var p := fmod(y / 16.0, 1.0)
			var v := smoothstep(0.0, 0.08, p) * (1.0 - smoothstep(0.52, 0.6, p))
			for x in 128:
				var edge := smoothstep(0.0, 0.12, x / 128.0) * smoothstep(0.0, 0.12, 1.0 - x / 128.0)
				img.set_pixel(x, y, Color(v * edge, v * edge, v * edge, 1.0))
		_blinds = ImageTexture.create_from_image(img)
	return _blinds
