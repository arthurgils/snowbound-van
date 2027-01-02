extends Node3D

enum Mode { SKY, LOCAL, PLANAR }
const Lake := preload("res://Levels/lake.gd")
const WATER_LAYER := 2
const MIRROR_RANGE := 110.0
const WAVE_PERIOD := 45.0

@export var mode := Mode.PLANAR:
	set(value):
		mode = value
		if is_node_ready():
			_apply_mode()

@onready var _camera: Camera3D = $"../Camera"
@onready var _environment: Environment = $"../Environment".environment
@onready var _mirror: SubViewport = $Mirror
@onready var _reflected: Camera3D = $Mirror/Camera

var _time := 0.0
var _water := ShaderMaterial.new()
var _probes: Array[ReflectionProbe] = []
var _bounds: Array[AABB] = []


func _ready() -> void:
	_water.shader = preload("res://shaders/lake.gdshader")
	_water.set_shader_parameter("reflection", _mirror.get_texture())
	for lake in $"../Valley".lakes:
		_add_lake(lake)
	get_parent().effects_changed.connect(_sync_material)
	_apply_mode()


func _add_lake(lake: Lake) -> void:
	var water := MeshInstance3D.new()
	water.name = "Lake%d" % (_bounds.size() + 1)
	water.mesh = lake.water_mesh()
	water.material_override = _water
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.layers = WATER_LAYER
	add_child(water)
	_bounds.append(water.get_aabb())

	# Only the water receives this static capture. Exclude the van and water itself.
	var probe := ReflectionProbe.new()
	probe.size = Vector3(2.0 * lake.radii.x + 6.0, 32.0, 2.0 * lake.radii.y + 6.0)
	probe.position = Vector3(lake.center.x, Lake.LEVEL + 1.5, lake.center.y)
	probe.box_projection = true
	probe.cull_mask = Lake.SCENERY_LAYER
	probe.reflection_mask = WATER_LAYER
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probes.append(probe)
	add_child(probe)


func _sync_material() -> void:
	var scene := get_parent()
	_water.set_shader_parameter("noise_enabled", scene.noise_enabled)
	_water.set_shader_parameter("normals_enabled", scene.normals_enabled)
	_water.set_shader_parameter("roughness_enabled", scene.roughness_enabled)


func _apply_mode() -> void:
	var local := mode == Mode.LOCAL
	for probe in _probes:
		probe.visible = local
	_update_mirror()


func _process(delta: float) -> void:
	if not get_tree().paused:
		_time = fmod(_time + delta, WAVE_PERIOD)
		_water.set_shader_parameter("phase", TAU * _time / WAVE_PERIOD)
	_update_mirror()


func lake_on_left() -> bool:
	var lake := _visible_lake()
	return lake != -1 and _camera.to_local(_bounds[lake].get_center()).x < 0.0


func _visible_lake() -> int:
	var planes := _camera.get_frustum()
	for i in _bounds.size():
		var box := _bounds[i]
		if _camera.global_position.distance_to(box.get_center()) > MIRROR_RANGE:
			continue
		var outside := false
		for plane in planes:
			if plane.is_point_over(box.get_support(-plane.normal)):
				outside = true
				break
		if not outside:
			return i
	return -1


func _update_mirror() -> void:
	var lake := _visible_lake() if mode != Mode.SKY else -1
	var ssr := (mode == Mode.LOCAL and lake != -1
		and RenderingServer.get_current_rendering_method() == "forward_plus")
	if _environment.ssr_enabled != ssr:
		_environment.ssr_enabled = ssr
	if mode != Mode.PLANAR or lake == -1:
		_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_water.set_shader_parameter("planar_weight", 0.0)
		return

	var distance := _camera.global_position.distance_to(_bounds[lake].get_center())
	var weight := 1.0 - smoothstep(MIRROR_RANGE - 20.0, MIRROR_RANGE, distance)
	_water.set_shader_parameter("planar_weight", weight)
	_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var size := _camera.get_viewport().get_visible_rect().size
	_mirror.size = Vector2i(size * minf(0.5, 960.0 / size.x))
	_reflected.fov = _camera.fov
	_reflected.far = _camera.far
	# Reflect in the water, then flip camera up to preserve a right-handed basis.
	var pose := _camera.get_global_transform_interpolated()
	pose.origin.y = 2.0 * Lake.LEVEL - pose.origin.y
	pose.basis = Basis.FLIP_Y * pose.basis * Basis.FLIP_Y
	_reflected.global_transform = pose
