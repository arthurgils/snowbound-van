extends SceneTree

# After importing project.godot, run from the repository root:
# godot --headless --path . --script tests/drive_test.gd
var failed := false


func _initialize() -> void:
	# Keep a script error from leaving a headless job running forever.
	create_timer(20.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _hold(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	for tick in ticks:
		await physics_frame
	Input.action_release(action)


func _run() -> void:
	var main: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	if not main:
		quit(1)
		return
	var scene := main.instantiate()
	root.add_child(scene)
	var van := scene.get_node("Van") as CharacterBody3D
	var camera := scene.get_node("Camera") as Camera3D
	var spawn := van.transform
	var view := camera.transform
	await physics_frame
	await _hold("drive_forward", 90)
	_check(van.position.z < -3 and van.speed > 4, "Van did not accelerate forward")
	_check(van.is_on_floor() and absf(van.position.y) < 0.02, "Lost road contact")
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wheel := van.find_child(wheel_name, true, false) as Node3D
		_check(wheel != null and not wheel.basis.is_equal_approx(Basis.IDENTITY),
			"Missing or stationary wheel: " + wheel_name)
	await _hold("drive_right", 30)
	_check(van.position.x > 0.1 and van.rotation.y < -0.1, "Right turn failed")
	_check(camera.is_current() and camera.position.z < view.origin.z - 3
		and camera.rotation.y < -0.02 and camera.is_position_in_frustum(van.position),
		"Camera did not track the turn")
	await _hold("drive_brake", 40)
	_check(is_zero_approx(van.speed), "Brake did not stop the van")
	var stopped := van.position
	await _hold("drive_back", 30)
	_check(van.speed < 0 and van.position.z > stopped.z, "Reverse failed")
	await _hold("drive_reset", 2)
	_check(van.transform.is_equal_approx(spawn) and is_zero_approx(van.speed)
		and camera.transform.is_equal_approx(view), "Reset failed")
	# Face the roadside snowbank and drive into it.
	van.rotation.y = -PI / 2
	await _hold("drive_forward", 120)
	_check(van.position.x > 1.5 and van.position.x < 4.0 and van.is_on_wall()
		and van.is_on_floor(), "Snowbank did not contain the van")
	if not failed:
		print("PASS: drive, wheels, steering, camera, braking, reverse, reset and collisions")
	quit(1 if failed else 0)
