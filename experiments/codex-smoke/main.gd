extends CharacterBody3D

@export var speed: float = 4.0
var spawn_position: Vector3


func _ready() -> void:
	spawn_position = global_position
	_bind_action("smoke_left", [KEY_A, KEY_LEFT])
	_bind_action("smoke_right", [KEY_D, KEY_RIGHT])
	_bind_action("smoke_forward", [KEY_W, KEY_UP])
	_bind_action("smoke_back", [KEY_S, KEY_DOWN])
	_bind_action("smoke_reset", [KEY_R])


func _bind_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("smoke_reset"):
		global_position = spawn_position
		velocity = Vector3.ZERO
	var direction := Input.get_vector("smoke_left", "smoke_right", "smoke_forward", "smoke_back")
	velocity.x = direction.x * speed
	velocity.z = direction.y * speed
	if not is_on_floor():
		velocity.y -= 9.8 * _delta
	else:
		velocity.y = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, -11.5, 11.5)
	global_position.z = clampf(global_position.z, -11.5, 11.5)
