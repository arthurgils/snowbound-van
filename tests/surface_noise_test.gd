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
	await process_frame
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var lakes := scene.get_node("Lakes")
	var water := lakes.get_node("Lake1").material_override as ShaderMaterial
	for lake in lakes.find_children("*", "MeshInstance3D", false, false):
		_check(lake.material_override == water, "Unshared lake shader")
		meshes.erase(lake)
	var originals: Array[StandardMaterial3D] = []
	var variants: Array[StandardMaterial3D] = []
	var normal_map: NoiseTexture2D
	var textures: Dictionary[Node, Texture2D] = {}
	var colors: Array[Texture2D] = []
	var roughness_map: Texture2D
	var scales: Dictionary[String, float] = {}
	for instance: MeshInstance3D in meshes:
		var base := instance.mesh.surface_get_material(0) as StandardMaterial3D
		var active := instance.get_active_material(0) as StandardMaterial3D
		originals.append(base)
		variants.append(active)
		var label := str(instance.get_path())
		_check(active != base and base.albedo_texture == null, "Modified source: " + label)
		_check(active.vertex_color_use_as_albedo == base.vertex_color_use_as_albedo
			and active.cull_mode == base.cull_mode,
			"Base material properties changed: " + label)
		_check(base.roughness_texture == null and active.roughness_texture != null,
			"Expected roughness only on variant: " + label)
		if not roughness_map:
			roughness_map = active.roughness_texture
		_check(active.roughness_texture == roughness_map, "Unshared roughness map: " + label)
		scales[base.resource_name] = active.roughness
		var texture := active.albedo_texture as NoiseTexture2D
		colors.append(texture)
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
		if base.resource_name == "Water":
			continue
		var branch := instance.get_parent()
		_check(textures.get(branch, texture) == texture, "Unshared texture: " + label)
		textures[branch] = texture
	_check(textures.has(scene.get_node("Valley")) and textures.has(scene.get_node("Van/Model")),
		"Expected both scenery and vehicle")
	_check(scales.has_all(["Water", "Mud", "Road", "Landscape"])
		and scales["Water"] < scales["Mud"] and scales["Mud"] < scales["Road"]
		and scales["Road"] < scales["Landscape"], "Expected increasing roughness from water to snow")
	await process_frame
	var roughness := roughness_map.get_image()
	_check(roughness and roughness.has_mipmaps()
		and roughness.get_pixel(0, 0) != roughness.get_pixelv(roughness.get_size() / 2),
		"Expected a nonuniform roughness map")
	for texture: Texture2D in textures.values():
		var image := texture.get_image()
		_check(image and image.has_mipmaps() and not image.is_invisible()
			and image.get_pixel(0, 0) != image.get_pixelv(image.get_size() / 2), "No visible noise variation")
	var relief := normal_map.get_image()
	_check(relief and relief.has_mipmaps() and relief.get_pixel(0, 0).b > 0.5
		and relief.get_pixel(0, 0) != relief.get_pixelv(relief.get_size() / 2),
		"Expected a nonuniform normal map")

	var ao := scene.get_node("Occlusion")
	var world := scene.get_node("Environment")
	var environment: Environment = world.environment
	var winter := environment.sky
	var material := winter.sky_material as PanoramaSkyMaterial
	_check(world.hdri_enabled and material and material.panorama, "Expected the winter panorama")
	if material and material.panorama:
		var image := material.panorama.get_image()
		_check(image and image.get_width() == 2 * image.get_height(), "Expected a 2:1 panorama")
		var sun: Vector3 = scene.get_node("WinterSun").global_basis.z
		var u := fposmod(atan2(sun.x, -sun.z) / TAU, 1.0)
		var v := acos(sun.y) / PI
		var disc := image.get_pixel(int(u * image.get_width()), int(v * image.get_height()))
		_check(disc.get_luminance() > 1.0, "Sun should retain HDR intensity and match WinterSun")
	var forward_plus := RenderingServer.get_current_rendering_method() == "forward_plus"
	var plain := scene.get_node("Valley/Plain") as MeshInstance3D
	var banks := scene.get_node("Valley/Snowbanks") as MeshInstance3D
	var overlay := plain.material_overlay as ShaderMaterial
	var contacts := scene.get_node("Van/VanContacts") as MultiMeshInstance3D
	_check(contacts.multimesh.instance_count == 5, "Expected contacts for chassis and four tyres")
	_check(overlay and overlay.get_shader_parameter("contact_mask") is ImageTexture,
		"Missing snow contact mask")

	var light := scene.get_node("WinterSun")
	var direction: Vector3 = light.global_basis.z
	var energy: float = light.light_energy
	_check(light.soft_shadows_enabled, "Soft shadows disabled on startup")
	var mirror := lakes.get_node("Mirror") as SubViewport
	var probes := lakes.find_children("*", "ReflectionProbe", false, false)
	_check(probes.size() == 2, "Expected both reflection probes")
	for mask in 192:
		var mode := mask >> 6
		if lakes.mode != mode:
			lakes.mode = mode
		scene.noise_enabled = bool(mask & 1)
		scene.normals_enabled = bool(mask & 2)
		scene.roughness_enabled = bool(mask & 4)
		ao.enabled = bool(mask & 8)
		world.hdri_enabled = bool(mask & 16)
		var soft := bool(mask & 32)
		light.soft_shadows_enabled = soft
		_check(water.get_shader_parameter("noise_enabled") == scene.noise_enabled
			and water.get_shader_parameter("normals_enabled") == scene.normals_enabled
			and water.get_shader_parameter("roughness_enabled") == scene.roughness_enabled,
			"Lake material switches failed")
		_check(environment.ssr_enabled == (forward_plus and mode == lakes.Mode.LOCAL), "SSR switch failed")
		for probe in probes:
			_check(probe.visible == (mode == lakes.Mode.LOCAL), "Probe switch failed")
		_check((mirror.render_target_update_mode == SubViewport.UPDATE_ALWAYS) == (mode == lakes.Mode.PLANAR),
			"Mirror switch failed")
		_check(light.shadow_enabled and light.global_basis.z == direction and light.light_energy == energy,
			"Shadow switch changed the sun")
		_check(light.directional_shadow_blend_splits == soft
			and is_equal_approx(light.directional_shadow_max_distance, 144.0 if soft else 115.0)
			and is_equal_approx(light.directional_shadow_fade_start, 0.72 if soft else 0.8),
			"Unexpected cascade settings")
		_check((light.light_angular_distance > 0.0) == (soft and forward_plus)
			and (light.shadow_blur > 1.0 if soft else is_equal_approx(light.shadow_blur, 1.0)),
			"Unexpected shadow filtering")
		if mask & 16:
			_check(environment.sky == winter and environment.ambient_light_source == Environment.AMBIENT_SOURCE_SKY,
				"HDRI or ambient sky lighting missing")
		else:
			_check(environment.sky.sky_material is ProceduralSkyMaterial
				and environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR,
				"Original sky or ambient lighting not restored")
		_check(environment.ssao_enabled == (ao.enabled and forward_plus), "SSAO switch failed")
		_check(contacts.visible == ao.enabled, "Van contact switch failed")
		_check(plain.material_overlay == (overlay if ao.enabled else null)
			and banks.material_overlay == plain.material_overlay, "Snow contact switch failed")
		for i in meshes.size():
			var active := meshes[i].get_active_material(0) as StandardMaterial3D
			var base := originals[i]
			var label := "%s, mask %d" % [meshes[i].name, mask]
			_check(active == (base if (mask & 7) == 0 else variants[i]), "Unexpected material: " + label)
			_check(active.albedo_texture == (colors[i] if scene.noise_enabled else null),
				"Colour switch failed: " + label)
			if not scene.noise_enabled:
				_check(active.albedo_color == base.albedo_color, "Changed base colour: " + label)
			_check(active.normal_enabled == scene.normals_enabled
				and (not scene.normals_enabled or active.normal_texture == normal_map),
				"Normals switch failed: " + label)
			_check(active.roughness_texture == (roughness_map if scene.roughness_enabled else null),
				"Roughness switch failed: " + label)
			if not scene.roughness_enabled:
				_check(active.roughness == base.roughness, "Changed base roughness: " + label)
	if not failed:
		print("PASS: %d material meshes and two lakes, all 192 graphics combinations" % meshes.size())
	quit(1 if failed else 0)
