extends SceneTree

var failed := false


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	var scene := (load("res://Scenes/main.tscn") as PackedScene).instantiate()
	scene.get_node("HUD/Options").settings_path = ""
	root.add_child(scene)
	scene.get_node("Van").set_physics_process(false)
	var valley := scene.get_node("Valley")
	var lakes := scene.get_node("Lakes")
	var camera := scene.get_node("Camera") as Camera3D
	var mirror := lakes.get_node("Mirror") as SubViewport
	var reflected := mirror.get_node("Camera") as Camera3D
	var water := lakes.get_node("Lake1") as MeshInstance3D
	var material := water.material_override as ShaderMaterial
	await process_frame
	_check(valley.lakes.size() == 2, "Expected two lakes")
	for lake in valley.lakes:
		for point in valley.route:
			_check(lake.clearance(Vector3(point.x, 0, point.y)) > 5.2, "Water crosses the road")
		for spot in valley.snow_contacts:
			_check(not Geometry2D.is_point_in_polygon(Vector2(spot.x, spot.y), lake.shoreline),
				"Tree or marker in the lake")

	_check(not (water.layers & reflected.cull_mask), "Mirror can see its own surface")
	for probe: ReflectionProbe in lakes.find_children("*", "ReflectionProbe", false, false):
		_check(not (water.layers & probe.cull_mask) and probe.reflection_mask == water.layers,
			"Probe must exclude water and apply only to water")
	_check(lakes.lake_on_left(), "First lake should be visible on the left")
	var view := root.get_visible_rect().size
	_check(mirror.size == Vector2i(view * 0.5) and mirror.size.x <= 960, "Mirror resolution")
	for position in [Vector3(-6, 2.8, -32), Vector3(163, 3.8, -57)]:
		camera.position = position
		camera.look_at(Vector3(-34, 0.8, -52) if position.x < 0 else Vector3(132, 1.8, -21))
		camera.reset_physics_interpolation()
		await process_frame
		await process_frame
		_check(mirror.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Missing planar pass")
		_check(reflected.global_position.is_equal_approx(position.bounce(Vector3.UP))
			and reflected.global_basis.z.is_equal_approx(camera.global_basis.z.bounce(Vector3.UP))
			and is_equal_approx(reflected.global_basis.determinant(), 1.0), "Mirror camera pose")
		_check(material.get_shader_parameter("planar_weight") > 0.99, "Planar reflection absent")

	paused = true
	var phase: float = material.get_shader_parameter("phase")
	await process_frame
	_check(material.get_shader_parameter("phase") == phase, "Water moved while paused")
	paused = false
	camera.look_at(camera.position + Vector3.RIGHT)
	camera.reset_physics_interpolation()
	await process_frame
	await process_frame
	_check(mirror.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Offscreen mirror active")
	camera.position = Vector3(80, 4, -259)
	camera.look_at(Vector3(-43, 0, -50))
	camera.reset_physics_interpolation()
	await process_frame
	await process_frame
	_check(mirror.render_target_update_mode == SubViewport.UPDATE_DISABLED
		and material.get_shader_parameter("planar_weight") == 0.0, "Distant mirror active")
	lakes.mode = lakes.Mode.LOCAL
	_check(not scene.get_node("Environment").environment.ssr_enabled, "Distant SSR active")
	scene.free()
	if not failed:
		print("PASS: shores, layers, mirrored cameras, pause and culling")
	quit(1 if failed else 0)
