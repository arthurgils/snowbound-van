extends SceneTree

var failed := false


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _run() -> void:
	var scene := (load("res://Scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var originals: Array[StandardMaterial3D] = []
	var variants: Array[StandardMaterial3D] = []
	var normal_map: NoiseTexture2D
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
		var normals := active.normal_texture as NoiseTexture2D
		_check(not base.normal_enabled and base.normal_texture == null, "Modified normals: " + label)
		_check(active.normal_enabled and active.normal_scale > 0.0 and normals
			and normals.as_normal_map and normals.seamless and normals.generate_mipmaps
			and normals.noise == texture.noise, "Missing or unrelated normal map: " + label)
		if not normal_map:
			normal_map = normals
		_check(normal_map == normals, "Unshared normal map: " + label)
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
	var relief := normal_map.get_image()
	_check(relief and relief.has_mipmaps() and relief.get_pixel(0, 0).b > 0.5
		and relief.get_pixel(0, 0) != relief.get_pixelv(relief.get_size() / 2),
		"Expected a nonuniform normal map")

	_press(KEY_M)
	for i in meshes.size():
		var color_only := meshes[i].get_active_material(0) as StandardMaterial3D
		_check(not color_only.normal_enabled and color_only.albedo_texture == textures[meshes[i].get_parent()],
			"M did not leave the colour map intact")
	_press(KEY_N)
	for i in meshes.size():
		_check(meshes[i].get_active_material(0) == originals[i], "Did not restore source")
	_press(KEY_M)
	for i in meshes.size():
		var relief_only := meshes[i].get_active_material(0) as StandardMaterial3D
		_check(relief_only.normal_enabled and relief_only.normal_texture == normal_map
			and relief_only.albedo_texture == null and relief_only.albedo_color == originals[i].albedo_color,
			"Normal map alone altered the base colour")
	_press(KEY_N)
	for i in meshes.size():
		_check(meshes[i].get_active_material(0) == variants[i] and variants[i].normal_enabled
			and variants[i].albedo_texture == textures[meshes[i].get_parent()], "Maps were not reused")
	if not failed:
		print("PASS: procedural colour and normals on %d meshes, all four N/M states" % meshes.size())
	quit(1 if failed else 0)
