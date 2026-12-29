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


func _cross_puddle(van: CharacterBody3D, valley: Node3D) -> void:
	var body := van.get_node("Model/Camper") as Node3D
	var wheel := van.get_node("Model/WheelFR") as Node3D
	var rest := body.transform
	var wheel_y := wheel.position.y
	var center := Vector3(0.9, 0, -12)
	var depth: float = valley.puddle_depth(center)
	_check(depth > 0.05 and depth <= 0.12 and is_zero_approx(valley.puddle_depth(Vector3.ZERO)),
		"Expected a shallow basin and a dry spawn")
	var drop := 0.0
	var tilt := 0.0
	var travel := 0.0
	Input.action_press("drive_forward")
	for tick in 180:
		await physics_frame
		drop = maxf(drop, rest.origin.y - body.position.y)
		tilt = maxf(tilt, absf(body.rotation.z))
		travel = maxf(travel, wheel_y - wheel.position.y)
	Input.action_release("drive_forward")
	_check(van.position.z < -17 and van.is_on_floor(), "Lost road contact crossing the puddle")
	_check(absf(travel - depth) < 0.01, "Front wheel missed the submerged profile")
	_check(drop > 0.005 and drop < depth and tilt > 0.002 and tilt < 0.08,
		"Expected a small vertical and lateral suspension response")
	await _hold("drive_brake", 150)
	_check(body.transform.is_equal_approx(rest) and is_equal_approx(wheel.position.y, wheel_y),
		"Suspension did not settle on dry ground")
	# Reset while the right front wheel is submerged, including residual spring motion.
	van.position.z = center.z - wheel.position.z
	await physics_frame
	await physics_frame
	_check(wheel.position.y < wheel_y - 0.05, "Wheel did not enter basin")
	await _hold("drive_reset", 2)
	await physics_frame
	_check(body.transform.is_equal_approx(rest) and is_equal_approx(wheel.position.y, wheel_y),
		"Reset left suspension movement")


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
	await _cross_puddle(van, scene.get_node("Valley"))
	# Face the roadside snowbank and drive into it.
	van.rotation.y = -PI / 2
	await _hold("drive_forward", 120)
	_check(van.position.x > 1.5 and van.position.x < 4.0 and van.is_on_wall()
		and van.is_on_floor(), "Snowbank did not contain the van")
	if not failed:
		print("PASS: drive, wheels, steering, camera, braking, reverse, reset, puddle suspension and collisions")
	quit(1 if failed else 0)
