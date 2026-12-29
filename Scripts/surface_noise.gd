extends Node3D

signal noise_changed(enabled: bool)

@export var noise_enabled := true:
	set(value):
		noise_enabled = value
		noise_changed.emit(value)


func _ready() -> void:
	# Tile size in metres, then contrast. Keep the plain and snowbanks in sync.
	_prepare($Valley, 14.0, 0.24)
	_prepare($Van/Model, 2.8, 0.13)
	noise_changed.emit(noise_enabled)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_noise"):
		noise_enabled = not noise_enabled
		get_viewport().set_input_as_handled()


func _prepare(branch: Node3D, tile_size: float, contrast: float) -> void:
	var texture := _make_texture(contrast)
	var variants: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
	for instance: MeshInstance3D in branch.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var source := instance.get_active_material(surface) as StandardMaterial3D
			if not source or source.albedo_texture or instance.material_override:
				continue
			if not variants.has(source):
				# Keep the GLB's vertex paint, two-sided faces and lighting response.
				var material := source.duplicate() as StandardMaterial3D
				material.albedo_texture = texture
				material.uv1_triplanar = true
				material.uv1_scale = Vector3.ONE / tile_size
				# Offset the ramp's grey midpoint, allowing lighter and darker patches.
				var gain := 1.0 + contrast
				material.albedo_color *= Color(gain, gain, gain)
				variants[source] = material
			var original := instance.get_surface_override_material(surface)
			var variant := variants[source]
			noise_changed.connect(func(enabled: bool) -> void:
				instance.set_surface_override_material(surface, variant if enabled else original)
			)


func _make_texture(contrast: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 1704
	noise.frequency = 0.026
	noise.fractal_octaves = 6
	noise.fractal_gain = 0.84
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.08, 0.5, 0.92])
	var mid := 1.0 / (1.0 + contrast)
	var low := mid - contrast * 1.4
	ramp.colors = PackedColorArray([Color(low, low, low), Color(mid, mid, mid), Color.WHITE])
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.color_ramp = ramp
	texture.seamless = true
	texture.generate_mipmaps = true
	return texture
