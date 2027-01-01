extends CharacterBody3D

const SPEED := 5.0
const MOUSE_SENSITIVITY := 0.002
const INTERACT_RANGE := 2.5

var yaw := 0.0
var pitch := 0.0
var current_interactable: Node = null
## Set by Game while a panel is open: the player must not walk or look around
## behind a dialogue, inventory, deduction, accusation or pause panel.
var frozen := false
## Co-op (S15): scheme 0 = Player 1 (WASD + mouse); scheme 1 = partner
## detective (arrow keys / KP keys, or gamepad device 1 polled directly).
@export var control_scheme: int = 0
## Partner starts inactive (hidden, no physics) until their first input.
@export var active: bool = true

@onready var camera: Camera3D = $Camera3D
var interact_ray: RayCast3D
var _p2_pad_interact_was: bool = false

func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	$CollisionShape3D.shape = CapsuleShape3D.new()

	interact_ray = RayCast3D.new()
	interact_ray.target_position = Vector3(0, 0, -INTERACT_RANGE)
	interact_ray.collide_with_areas = true
	interact_ray.collide_with_bodies = true
	camera.add_child(interact_ray)

	if control_scheme == 1:
		# Visible partner detective (S15): Player 1 is first-person, so the
		# co-op partner needs a body the camera can actually see.
		var partner := AnimatedSprite3D.new()
		partner.name = "PartnerSprite"
		partner.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		partner.pixel_size = SpriteLibrary.character_pixel_size()
		partner.sprite_frames = SpriteLibrary.character_frames("cop")
		partner.position = Vector3(0, -0.1, 0)
		partner.play("idle")
		add_child(partner)
		if not active:
			visible = false


func _action_name(base: String) -> String:
	return ("p2_" + base) if control_scheme == 1 else base


func join_coop() -> void:
	active = true
	visible = true

func _unhandled_input(event: InputEvent) -> void:
	if control_scheme == 1:
		return  # partner look is polled in _physics_process (S15)
	# The pause *action* (ESC key or gamepad Start, S5), not a raw keycode, so
	# gamepads can pause too. The keycode fallback covers synthesized events
	# whose physical_keycode is unset.
	var pause_pressed := event.is_action_pressed("pause")
	if not pause_pressed and event is InputEventKey:
		var k := event as InputEventKey
		pause_pressed = k.pressed and (k.keycode == KEY_ESCAPE or k.physical_keycode == KEY_ESCAPE)
	if pause_pressed:
		# ESC toggles the pause menu, which owns the cursor for everything else.
		var game = get_tree().get_first_node_in_group("game")
		if game != null and game.has_method("toggle_pause"):
			game.toggle_pause()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if frozen:
		return
	if event is InputEventMouseMotion:
		var sens := GameManager.mouse_sensitivity
		yaw -= event.relative.x * MOUSE_SENSITIVITY * sens
		pitch -= event.relative.y * MOUSE_SENSITIVITY * sens
		pitch = clamp(pitch, -1.2, 1.2)
		rotation.y = yaw
		camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not active:
		velocity = Vector3.ZERO
		return
	if frozen:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)
	else:
		var input_dir := Input.get_vector(_action_name("move_left"), _action_name("move_right"),
			_action_name("move_forward"), _action_name("move_back"))
		if control_scheme == 1:
			# Partner look (S15): KP turn keys + gamepad 1 right stick, and
			# gamepad 1 left stick overrides the keyboard vector when deflected.
			var look_x := 0.0
			var look_y := 0.0
			if Input.is_action_pressed("p2_turn_left"):
				look_x -= 1.0
			if Input.is_action_pressed("p2_turn_right"):
				look_x += 1.0
			if Input.get_connected_joypads().has(1):
				var jx := Input.get_joy_axis(1, JOY_AXIS_LEFT_X)
				var jy := Input.get_joy_axis(1, JOY_AXIS_LEFT_Y)
				if absf(jx) > 0.2 or absf(jy) > 0.2:
					input_dir = Vector2(jx, jy)
				look_x += Input.get_joy_axis(1, JOY_AXIS_RIGHT_X)
				look_y += Input.get_joy_axis(1, JOY_AXIS_RIGHT_Y)
			yaw -= look_x * delta * 2.4
			pitch = clampf(pitch - look_y * delta * 2.4, -1.2, 1.2)
			rotation.y = yaw
			camera.rotation.x = pitch
		var dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y))
		if dir.length() > 0.0:
			dir = dir.normalized()
			velocity.x = dir.x * SPEED
			velocity.z = dir.z * SPEED
			var game = get_tree().get_first_node_in_group("game")
			if game and game.has_method("play_footstep"):
				game.play_footstep()
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED)
			velocity.z = move_toward(velocity.z, 0.0, SPEED)

	velocity.y -= 9.8 * delta
	move_and_slide()

func _process(_delta: float) -> void:
	if not active:
		current_interactable = null
		return
	current_interactable = null
	if not frozen and interact_ray.is_colliding():
		var collider := interact_ray.get_collider()
		if collider != null and collider.has_method("interact"):
			current_interactable = collider
		elif collider != null and collider.get_parent() != null and collider.get_parent().has_method("interact"):
			current_interactable = collider.get_parent()

	var interact_pressed := Input.is_action_just_pressed(_action_name("interact"))
	if control_scheme == 1:
		var pad_pressed := Input.get_connected_joypads().has(1) \
			and Input.is_joy_button_pressed(1, JOY_BUTTON_A)
		interact_pressed = interact_pressed or (pad_pressed and not _p2_pad_interact_was)
		_p2_pad_interact_was = pad_pressed
	if not frozen and interact_pressed and current_interactable != null:
		current_interactable.interact(self)
