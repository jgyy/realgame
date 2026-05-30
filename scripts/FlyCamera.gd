extends Camera3D
## Free-fly camera: WASD to move, Q/E down/up, mouse to look, Shift to sprint.
## Press Escape to release the mouse, click to recapture.

@export var move_speed: float = 40.0
@export var sprint_multiplier: float = 4.0
@export var mouse_sensitivity: float = 0.0025

var _yaw: float = 0.0
var _pitch: float = 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_yaw = rotation.y
	_pitch = rotation.x

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch -= event.relative.y * mouse_sensitivity
		# Clamp pitch so we can't flip over the poles.
		_pitch = clampf(_pitch, -1.5, 1.5)
		rotation = Vector3(_pitch, _yaw, 0.0)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_action_pressed("move_forward"): dir -= transform.basis.z
	if Input.is_action_pressed("move_back"):    dir += transform.basis.z
	if Input.is_action_pressed("move_left"):     dir -= transform.basis.x
	if Input.is_action_pressed("move_right"):    dir += transform.basis.x
	if Input.is_action_pressed("move_up"):       dir += Vector3.UP
	if Input.is_action_pressed("move_down"):     dir -= Vector3.UP

	var speed := move_speed
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= sprint_multiplier
	if dir != Vector3.ZERO:
		position += dir.normalized() * speed * delta
