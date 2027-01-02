extends SceneTree

var failed := false
var settings: String


func _initialize() -> void:
	settings = "user://test-graphics-%d.cfg" % Time.get_ticks_usec()
	create_timer(20.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _start() -> Node:
	var scene := (load("res://Scenes/main.tscn") as PackedScene).instantiate()
	scene.get_node("HUD/Options").settings_path = settings
	root.add_child(scene)
	return scene


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _click(control: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = control.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _run() -> void:
	var scene := _start()
	var menu := scene.get_node("HUD/Options")
	var van := scene.get_node("Van") as CharacterBody3D
	var tabs := menu.get_node("%Tabs") as TabContainer
	await process_frame
	_key(KEY_N)
	_key(KEY_M)
	_check(scene.noise_enabled and scene.normals_enabled, "Old shortcuts are still active")
	Input.action_press("drive_forward")
	for i in 12:
		await physics_frame
	_key(KEY_ESCAPE)
	var stopped := van.transform
	for i in 8:
		await physics_frame
	_check(paused and tabs.is_visible_in_tree() and van.transform == stopped, "Pause failed")
	_key(KEY_RIGHT)
	await process_frame
	_check(tabs.current_tab == 1 and menu.get_node("%Controles").get_child_count() == 6,
		"Missing driving controls or keyboard navigation")
	var keys := PackedStringArray()
	for row in menu.get_node("%Controles").get_children():
		for key in row.get_children().slice(1):
			keys.append(key.text)
	_check(" ".join(keys) == "W ↑ S ↓ A ← D → Espaço R", "Incorrect driving keys")
	_key(KEY_LEFT)
	await process_frame
	_key(KEY_TAB)
	_key(KEY_ENTER)
	_check(not scene.noise_enabled and scene.normals_enabled, "Keyboard switch failed")
	_click(menu.get_node("%Normals"))
	_check(not scene.noise_enabled and not scene.normals_enabled, "Normals switch failed")
	_click(menu.get_node("%Noise"))
	_check(scene.roughness_enabled and menu.get_node("%Roughness").button_pressed,
		"Roughness should be on by default")
	_click(menu.get_node("%Roughness"))
	_check(not scene.roughness_enabled and scene.noise_enabled and not scene.normals_enabled,
		"Roughness switch affected another setting")
	_check(scene.get_node("Occlusion").enabled and menu.get_node("%Occlusion").button_pressed,
		"Occlusion should be on by default")
	_click(menu.get_node("%Occlusion"))
	_check(not scene.get_node("Occlusion").enabled and not scene.roughness_enabled
		and scene.noise_enabled and not scene.normals_enabled, "Occlusion switch failed")
	var world := scene.get_node("Environment")
	_check(world.hdri_enabled and menu.get_node("%HDRI").button_pressed, "HDRI should be on by default")
	_click(menu.get_node("%HDRI"))
	_check(not world.hdri_enabled and world.environment.sky.sky_material is ProceduralSkyMaterial
		and not scene.get_node("Occlusion").enabled and not scene.roughness_enabled
		and scene.noise_enabled and not scene.normals_enabled, "HDRI switch failed")
	var sun := scene.get_node("WinterSun")
	var shadows := menu.get_node("%SoftShadows") as Button
	_check(sun.soft_shadows_enabled and shadows.button_pressed, "Soft shadows should be on by default")
	_check(root.get_visible_rect().encloses(menu.get_node("Panel").get_global_rect()),
		"Graphics panel extends outside the viewport")
	_click(shadows)
	_check(not sun.soft_shadows_enabled and sun.shadow_enabled and not world.hdri_enabled
		and not scene.get_node("Occlusion").enabled and not scene.roughness_enabled
		and scene.noise_enabled and not scene.normals_enabled, "Soft shadows switch failed")
	var lakes := scene.get_node("Lakes")
	var reflections := menu.get_node("%Reflections")
	_check(lakes.mode == lakes.Mode.PLANAR, "Expected planar reflections at startup")
	_click(reflections)
	_check(lakes.mode == lakes.Mode.SKY, "Sky mode unavailable")
	_click(reflections)
	_check(lakes.mode == lakes.Mode.LOCAL and not sun.soft_shadows_enabled
		and not world.hdri_enabled, "Local reflections changed another preference")
	_click(menu.get_node("%Resume"))
	for i in 6:
		await physics_frame
	Input.action_release("drive_forward")
	_check(not paused and van.transform != stopped, "Resume failed")
	_click(menu.get_node("Open"))
	_check(paused and tabs.is_visible_in_tree(), "HUD button failed")
	_key(KEY_ESCAPE)
	_check(not paused and not tabs.is_visible_in_tree(), "Escape did not resume")
	scene.free()
	scene = _start()
	_check(scene.noise_enabled and not scene.normals_enabled and not scene.roughness_enabled
		and not scene.get_node("Occlusion").enabled and not scene.get_node("Environment").hdri_enabled,
		"Preferences not restored")
	_check(scene.get_node("Lakes").mode == scene.get_node("Lakes").Mode.LOCAL, "Reflection mode not restored")
	var options := scene.get_node("HUD/Options")
	_check(options.get_node("%Noise").button_pressed and not options.get_node("%Normals").button_pressed
		and not options.get_node("%Roughness").button_pressed
		and not options.get_node("%Occlusion").button_pressed and not options.get_node("%HDRI").button_pressed,
		"Switches do not match restored settings")
	_check(not scene.get_node("WinterSun").soft_shadows_enabled
		and not options.get_node("%SoftShadows").button_pressed, "Shadow setting not restored")
	scene.free()

	# A graphics.cfg from stage 5 has no shadow preference.
	var config := ConfigFile.new()
	_check(config.load(settings) == OK and config.has_section_key("graphics", "soft_shadows"),
		"Missing shadow preference")
	config.erase_section_key("graphics", "soft_shadows")
	config.erase_section_key("graphics", "lake_reflections")
	config.save(settings)
	scene = _start()
	_check(scene.get_node("Lakes").mode == scene.get_node("Lakes").Mode.PLANAR, "Legacy reflection default")
	_check(scene.get_node("WinterSun").soft_shadows_enabled and not scene.get_node("Environment").hdri_enabled,
		"Legacy graphics settings should enable soft shadows and preserve the selected sky")
	scene.free()
	DirAccess.remove_absolute(settings)
	if not failed:
		print("PASS: pause, tabs, driving controls, switches, resume and saved preferences")
	quit(1 if failed else 0)
