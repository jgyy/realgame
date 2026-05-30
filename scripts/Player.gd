extends CharacterBody3D
## First-person walker: a "person" that stands on the terrain under gravity.
## WASD to walk, mouse to look, Space to jump, Shift to run. Esc frees the mouse.

@export var walk_speed: float = 6.0
@export var run_multiplier: float = 2.2
@export var jump_velocity: float = 6.0
@export var mouse_sensitivity: float = 0.0025

@onready var _camera: Camera3D = $Camera3D

var _yaw: float = 0.0
var _pitch: float = 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Snap to ground within this distance each frame so the walker keeps floor
	# contact on slopes and downhill, instead of hovering / bouncing.
	floor_snap_length = 0.5

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -1.4, 1.4)
		# Yaw rotates the whole body (so movement follows look); pitch only the camera.
		rotation.y = _yaw
		_camera.rotation.x = _pitch
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	# Gravity keeps the person on the ground.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("move_up") and is_on_floor():
		velocity.y = jump_velocity

	# Horizontal movement relative to where we're facing (XZ plane only).
	var input := Vector3.ZERO
	if Input.is_action_pressed("move_forward"): input -= transform.basis.z
	if Input.is_action_pressed("move_back"):    input += transform.basis.z
	if Input.is_action_pressed("move_left"):    input -= transform.basis.x
	if Input.is_action_pressed("move_right"):   input += transform.basis.x
	input.y = 0.0

	var speed := walk_speed
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= run_multiplier

	if input != Vector3.ZERO:
		input = input.normalized() * speed
		velocity.x = input.x
		velocity.z = input.z
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
