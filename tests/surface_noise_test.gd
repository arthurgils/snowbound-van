extends SceneTree

var failed := false


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _press_n() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_N
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _run() -> void:
	var scene := (load("res://Scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var originals: Array[Material] = []
	var variants: Array[Material] = []
	var textures: Dictionary[Node, Texture2D] = {}
	for instance: MeshInstance3D in meshes:
		var base := instance.mesh.surface_get_material(0) as StandardMaterial3D
		var active := instance.get_active_material(0) as StandardMaterial3D
		originals.append(base)
		variants.append(active)
		var label := str(instance.get_path())
		_check(active != base and base.albedo_texture == null, "Modified source: " + label)
		_check(active.vertex_color_use_as_albedo == base.vertex_color_use_as_albedo
			and active.roughness == base.roughness and active.cull_mode == base.cull_mode,
			"Base material properties changed: " + label)
		var texture := active.albedo_texture as NoiseTexture2D
		_check(texture and texture.noise is FastNoiseLite and texture.seamless
			and texture.generate_mipmaps, "Missing tiled noise: " + label)
		_check(active.uv1_triplanar and not active.uv1_world_triplanar, "Projection: " + label)
		var branch := instance.get_parent()
		_check(textures.get(branch, texture) == texture, "Unshared texture: " + label)
		textures[branch] = texture
	_check(textures.has(scene.get_node("Valley")) and textures.has(scene.get_node("Van/Model")),
		"Expected both scenery and vehicle")
	await process_frame
	for texture: Texture2D in textures.values():
		var image := texture.get_image()
		_check(image and image.has_mipmaps() and not image.is_invisible()
			and image.get_pixel(0, 0) != image.get_pixelv(image.get_size() / 2), "No visible noise variation")
	_press_n()
	for i in meshes.size():
		_check(meshes[i].get_active_material(0) == originals[i], "N did not restore source")
	_press_n()
	for i in meshes.size():
		_check(meshes[i].get_active_material(0) == variants[i], "N did not reuse noise")
	if not failed:
		print("PASS: procedural noise on %d meshes, material preservation and N toggle" % meshes.size())
	quit(1 if failed else 0)
