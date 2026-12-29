extends CharacterBody3D

const WHEELBASE := 2.9
const TRACK_WIDTH := 1.78
const WHEEL_RADIUS := 0.36
const SPRING := 225.0 # Stiffness per unit mass, s^-2.
const DAMPING := 17.0 # Damping per unit mass, s^-1.
const MAX_SPEED := 16.0
const REVERSE_SPEED := 5.0

var speed := 0.0 # Signed metres per second.
var _spawn: Transform3D
var _steering := 0.0
var _spin := 0.0
var _camera_yaw := 0.0
var _wheels: Array[Node3D] = []
# Sprung corner heights relative to the road, in FL, FR, RL, RR order.
var _heights := Vector4.ZERO
var _vertical_speeds := Vector4.ZERO

@onready var _camera: Camera3D = $"../Camera"
@onready var _valley := $"../Valley"
@onready var _body: Node3D = $Model/Camper


func _ready() -> void:
	_bind("drive_forward", [KEY_W, KEY_UP])
	_bind("drive_back", [KEY_S, KEY_DOWN])
	_bind("drive_left", [KEY_A, KEY_LEFT])
	_bind("drive_right", [KEY_D, KEY_RIGHT])
	_bind("drive_brake", [KEY_SPACE])
	_bind("drive_reset", [KEY_R])
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		_wheels.append($Model.find_child(wheel_name, true, false))
	_spawn = global_transform
	reset_drive()


func _bind(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


func reset_drive() -> void:
	global_transform = _spawn
	velocity = Vector3.ZERO
	speed = 0.0
	_steering = 0.0
	_spin = 0.0
	_camera_yaw = global_rotation.y
	_heights = Vector4.ZERO
	_vertical_speeds = Vector4.ZERO
	_update_wheels(0.0, 0.0)
	_update_camera(0.0)
	reset_physics_interpolation()
	_camera.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("drive_reset"):
		reset_drive()
		return

	var throttle := Input.get_axis("drive_back", "drive_forward")
	if Input.is_action_pressed("drive_brake"):
		speed = move_toward(speed, 0.0, 12.0 * delta)
	elif speed * throttle < 0.0:
		speed = move_toward(speed, 0.0, 8.0 * delta)
	elif throttle == 0.0:
		speed = move_toward(speed, 0.0, 2.5 * delta)
	else:
		var limit := MAX_SPEED if throttle > 0.0 else REVERSE_SPEED
		speed = move_toward(speed, throttle * limit, 4.5 * delta)

	# The bicycle model reverses steering naturally when backing up.
	var axis := Input.get_axis("drive_right", "drive_left")
	var rate := 5.0 if axis == 0.0 else 3.0
	_steering = move_toward(_steering, axis, rate * delta)
	var fraction := absf(speed) / MAX_SPEED
	var angle := _steering * deg_to_rad(30.0 / (1.0 + 3.0 * fraction * fraction))
	rotate_y(speed * tan(angle) / WHEELBASE * delta)

	var forward := -global_basis.z
	var vertical := -0.5 if is_on_floor() else velocity.y - 9.81 * delta
	velocity = forward * speed + Vector3.UP * vertical
	move_and_slide()
	if is_on_wall():
		speed = velocity.dot(forward)
	_spin = fmod(_spin - get_position_delta().dot(forward) / WHEEL_RADIUS, TAU)
	_update_wheels(angle, delta)
	_update_camera(delta)


func _update_wheels(angle: float, delta: float) -> void:
	var roll := Basis(Vector3.RIGHT, _spin)
	var contacts := Vector4.ZERO
	for i in _wheels.size():
		var wheel := _wheels[i]
		wheel.basis = Basis(Vector3.UP, angle) * roll if i < 2 else roll
		contacts[i] = -_valley.puddle_depth(wheel.global_position)
		wheel.position.y = WHEEL_RADIUS + contacts[i]

	# Wheels follow the submerged profile. The chassis responds through damped springs
	# while the driving collider and chase camera keep their flat-road reference.
	_vertical_speeds += ((contacts - _heights) * SPRING - _vertical_speeds * DAMPING) * delta
	_heights += _vertical_speeds * delta
	var front := (_heights.x + _heights.y) * 0.5
	var rear := (_heights.z + _heights.w) * 0.5
	var right_minus_left := (_heights.y + _heights.w - _heights.x - _heights.z) * 0.5
	_body.position.y = (front + rear) * 0.5
	_body.rotation.x = atan2(front - rear, WHEELBASE)
	_body.rotation.z = atan2(right_minus_left, TRACK_WIDTH)


func _update_camera(delta: float) -> void:
	_camera_yaw = lerp_angle(_camera_yaw, global_rotation.y, 1.0 - exp(-6.0 * delta))
	var behind := Vector3.BACK.rotated(Vector3.UP, _camera_yaw)
	_camera.global_position = global_position + Vector3.UP * 3.95 + behind * 8.0
	_camera.look_at(global_position + Vector3.UP * 0.9 - behind * 4.8)
