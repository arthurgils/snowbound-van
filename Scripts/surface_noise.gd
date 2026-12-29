extends Node3D

signal effects_changed(color_on: bool, normals_on: bool)

@export var noise_enabled := true:
	set(value):
		noise_enabled = value
		effects_changed.emit(noise_enabled, normals_enabled)

@export var normals_enabled := true:
	set(value):
		normals_enabled = value
		effects_changed.emit(noise_enabled, normals_enabled)

var _normal_map := NoiseTexture2D.new()


func _ready() -> void:
	# Sample the same height field as the colour ramps, without their contrast adjustment.
	var noise := FastNoiseLite.new()
	noise.seed = 1704
	noise.frequency = 0.026
	noise.fractal_octaves = 6
	noise.fractal_gain = 0.84
	_normal_map.noise = noise
	_normal_map.seamless = true
	_normal_map.generate_mipmaps = true
	_normal_map.as_normal_map = true
	_normal_map.bump_strength = 1.6

	# Tile size in metres, colour contrast and normal intensity.
	_prepare($Valley, 14.0, 0.24, 0.76)
	_prepare($Van/Model, 2.8, 0.13, 0.18)
	effects_changed.emit(noise_enabled, normals_enabled)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_noise"):
		noise_enabled = not noise_enabled
	elif event.is_action_pressed("toggle_normals"):
		normals_enabled = not normals_enabled
	else:
		return
	get_viewport().set_input_as_handled()


func _prepare(branch: Node3D, tile_size: float, contrast: float, strength: float) -> void:
	var texture := _make_texture(contrast)
	var variants: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
	for instance: MeshInstance3D in branch.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var source := instance.get_active_material(surface) as StandardMaterial3D
			if not source or source.albedo_texture or source.normal_texture or instance.material_override:
				continue
			if not variants.has(source):
				var material := source.duplicate() as StandardMaterial3D
				material.uv1_triplanar = true
				material.uv1_scale = Vector3.ONE / tile_size
				material.normal_texture = _normal_map
				material.normal_scale = strength
				# Apply the grey midpoint compensation only with the colour ramp.
				var gain := 1.0 + contrast
				var tint := source.albedo_color * Color(gain, gain, gain)
				effects_changed.connect(func(color_on: bool, normals_on: bool) -> void:
					material.albedo_texture = texture if color_on else null
					material.albedo_color = tint if color_on else source.albedo_color
					material.normal_enabled = normals_on
				)
				variants[source] = material
			var original := instance.get_surface_override_material(surface)
			var variant := variants[source]
			effects_changed.connect(func(color_on: bool, normals_on: bool) -> void:
				var active := variant if color_on or normals_on else original
				instance.set_surface_override_material(surface, active)
			)


func _make_texture(contrast: float) -> NoiseTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.08, 0.5, 0.92])
	var mid := 1.0 / (1.0 + contrast)
	var low := mid - contrast * 1.4
	ramp.colors = PackedColorArray([Color(low, low, low), Color(mid, mid, mid), Color.WHITE])
	var texture := NoiseTexture2D.new()
	texture.noise = _normal_map.noise
	texture.color_ramp = ramp
	texture.seamless = true
	texture.generate_mipmaps = true
	return texture
