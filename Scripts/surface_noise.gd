extends Node3D

signal effects_changed

@export var noise_enabled := true:
	set(value):
		noise_enabled = value
		effects_changed.emit()

@export var normals_enabled := true:
	set(value):
		normals_enabled = value
		effects_changed.emit()

@export var roughness_enabled := true:
	set(value):
		roughness_enabled = value
		effects_changed.emit()

var _normal_map := NoiseTexture2D.new()
var _roughness_map := NoiseTexture2D.new()
var _water_color: NoiseTexture2D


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

	# Linear red channel. A single field scales the roughness of each material.
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.52, 0.52, 0.52), Color.WHITE])
	_roughness_map.noise = noise
	_roughness_map.color_ramp = ramp
	_roughness_map.seamless = true
	_roughness_map.generate_mipmaps = true
	_water_color = _make_texture(0.04)

	# Tile size in metres, colour contrast, normal intensity and peak roughness.
	_prepare($Valley, 14.0, 0.24, 0.76, 0.98)
	_prepare($Van/Model, 2.8, 0.13, 0.18, 0.64)
	effects_changed.emit()


func _prepare(branch: Node3D, tile_size: float, contrast: float, strength: float, roughness: float) -> void:
	var texture := _make_texture(contrast)
	var variants: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
	for instance: MeshInstance3D in branch.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var source := instance.get_active_material(surface) as StandardMaterial3D
			if not source or instance.material_override or source.albedo_texture \
					or source.normal_texture or source.roughness_texture:
				continue
			if not variants.has(source):
				match source.resource_name:
					"Road":
						variants[source] = _variant(source, texture, tile_size, contrast, strength, 0.82)
					"Mud":
						variants[source] = _variant(source, texture, tile_size, contrast, 0.54, 0.44)
					"Water":
						variants[source] = _variant(source, _water_color, 6.0, 0.04, 0.08, 0.13)
					_:
						variants[source] = _variant(source, texture, tile_size, contrast, strength, roughness)
			var original := instance.get_surface_override_material(surface)
			var variant := variants[source]
			effects_changed.connect(func() -> void:
				var active := noise_enabled or normals_enabled or roughness_enabled
				instance.set_surface_override_material(surface, variant if active else original)
			)


func _variant(source: StandardMaterial3D, texture: NoiseTexture2D, tile_size: float,
		contrast: float, strength: float, roughness: float) -> StandardMaterial3D:
	var material := source.duplicate() as StandardMaterial3D
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE / tile_size
	material.normal_texture = _normal_map
	material.normal_scale = strength
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	# Apply the grey midpoint compensation only with the colour ramp.
	var gain := 1.0 + contrast
	var tint := source.albedo_color * Color(gain, gain, gain)
	effects_changed.connect(func() -> void:
		material.albedo_texture = texture if noise_enabled else null
		material.albedo_color = tint if noise_enabled else source.albedo_color
		material.normal_enabled = normals_enabled
		material.roughness_texture = _roughness_map if roughness_enabled else null
		material.roughness = roughness if roughness_enabled else source.roughness
	)
	return material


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
