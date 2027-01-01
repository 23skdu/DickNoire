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

@onready var camera: Camera3D = $Camera3D
var interact_ray: RayCast3D

func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	$CollisionShape3D.shape = CapsuleShape3D.new()

	interact_ray = RayCast3D.new()
	interact_ray.target_position = Vector3(0, 0, -INTERACT_RANGE)
	interact_ray.collide_with_areas = true
	interact_ray.collide_with_bodies = true
	camera.add_child(interact_ray)

func _unhandled_input(event: InputEvent) -> void:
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
	if frozen:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)
	else:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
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
	current_interactable = null
	if not frozen and interact_ray.is_colliding():
		var collider := interact_ray.get_collider()
		if collider != null and collider.has_method("interact"):
			current_interactable = collider
		elif collider != null and collider.get_parent() != null and collider.get_parent().has_method("interact"):
			current_interactable = collider.get_parent()

	if not frozen and Input.is_action_just_pressed("interact") and current_interactable != null:
		current_interactable.interact(self)
