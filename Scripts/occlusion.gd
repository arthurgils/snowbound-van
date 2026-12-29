extends Node

# Contacts stay on the receiving surface, even as the suspension compresses.
# Water markings reach 13 mm above the road.
const ROAD_Y := 0.016
const MASK_SIZE := 2048
const PIXELS_PER_METRE := 4.0
const CONTACT_SHADER := preload("res://shaders/snow_contacts.gdshader")

@export var enabled := true:
	set(value):
		enabled = value
		if is_node_ready():
			_apply()

@onready var _environment: Environment = $"../Environment".environment
var _snow: ShaderMaterial
var _vehicle: MultiMeshInstance3D


func _ready() -> void:
	var valley := $"../Valley"
	var van: Node3D = $"../Van"
	_snow = _snow_overlay(valley.snow_contacts)
	# Preserve detail in sunlit snow on the non-HDR Compatibility renderer.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		$"../WinterSun".light_energy = 0.32
		_environment.ambient_light_energy = 0.73

	var chassis: Array[Transform3D] = [_footprint(Vector3.UP * ROAD_Y, 3.5, 6.5)]
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wheel := van.get_node("Model/" + wheel_name) as Node3D
		var center := van.to_local(wheel.global_position)
		center.y = ROAD_Y
		chassis.append(_footprint(center, 0.94, 1.38))
	_vehicle = _batch(van, "VanContacts", chassis, Color("091628"), 0.82)
	_apply()


func _apply() -> void:
	_environment.ssao_enabled = enabled and RenderingServer.get_current_rendering_method() == "forward_plus"
	$"../Valley/Plain".material_overlay = _snow if enabled else null
	$"../Valley/Snowbanks".material_overlay = _snow if enabled else null
	_vehicle.visible = enabled


# Bake the static contacts once, using cached brushes for each diameter.
# The mask follows the actual triangles on sloped snow and never covers foliage.
func _snow_overlay(spots: PackedVector3Array) -> ShaderMaterial:
	var bounds := Rect2(Vector2.ZERO, Vector2.ZERO)
	for spot in spots:
		bounds = bounds.expand(Vector2(spot.x, spot.y))
	var span := maxf(MASK_SIZE / PIXELS_PER_METRE, maxf(bounds.size.x, bounds.size.y) + 8.0)
	var origin := bounds.get_center() - Vector2.ONE * span * 0.5
	var mask := Image.create_empty(MASK_SIZE, MASK_SIZE, false, Image.FORMAT_RGBA8)
	mask.fill(Color.BLACK)
	var brushes: Dictionary[int, Image] = {}
	for spot in spots:
		var diameter := maxi(4, roundi(spot.z * MASK_SIZE / span))
		if not brushes.has(diameter):
			brushes[diameter] = _brush(diameter)
		var center := (Vector2(spot.x, spot.y) - origin) * MASK_SIZE / span
		var corner := Vector2i((center - Vector2.ONE * diameter * 0.5).round())
		mask.blend_rect(brushes[diameter], Rect2i(0, 0, diameter, diameter), corner)
	mask.convert(Image.FORMAT_R8)
	mask.generate_mipmaps()
	var overlay := ShaderMaterial.new()
	overlay.shader = CONTACT_SHADER
	overlay.set_shader_parameter("contact_mask", ImageTexture.create_from_image(mask))
	overlay.set_shader_parameter("origin", origin)
	overlay.set_shader_parameter("span", span)
	return overlay


func _brush(size: int) -> Image:
	var stamp := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2.ONE * (size - 1) * 0.5
	for y in size:
		for x in size:
			var radius := Vector2(x, y).distance_to(center) * 2.0 / size
			var falloff := 1.0 - smoothstep(0.0, 1.0, radius)
			stamp.set_pixel(x, y, Color(1, 1, 1, falloff * falloff))
	return stamp


func _footprint(center: Vector3, width: float, length: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(width, 1.0, length)), center)


func _batch(parent: Node3D, label: String, transforms: Array[Transform3D],
		tint: Color, opacity: float) -> MultiMeshInstance3D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.55, 0.85, 1.0])
	ramp.colors = PackedColorArray([Color(tint, opacity), Color(tint, opacity * 0.83),
		Color(tint, opacity * 0.34), Color(tint, opacity * 0.05), Color(tint, 0.0)])
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = plane
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
	var contacts := MultiMeshInstance3D.new()
	contacts.name = label
	contacts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contacts.multimesh = batch
	parent.add_child(contacts)
	return contacts
