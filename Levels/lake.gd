extends RefCounted

# Both lakes share a water level so a single mirrored camera can serve them.
const LEVEL := 0.0
const SCENERY_LAYER := 4
const SEGMENTS := 112

var center: Vector2
var radii: Vector2
var shoreline := PackedVector2Array()


func _init(origin: Vector2, size: Vector2) -> void:
	center = origin
	radii = size
	for i in SEGMENTS:
		var angle := TAU * i / SEGMENTS
		shoreline.append(center + Vector2.from_angle(angle) * radii * _radius(angle))


func _radius(angle: float) -> float:
	return 0.94 + 0.035 * sin(5.0 * angle) + 0.018 * cos(9.0 * angle) + 0.007 * sin(17.0 * angle)


# Approximate clearance in metres for trees, hills and the roadside bank.
func clearance(point: Vector3) -> float:
	var local := (Vector2(point.x, point.z) - center) / radii
	return (local.length() - _radius(local.angle())) * minf(radii.x, radii.y)


func add_shore(valley: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(center.x)) + 700
	var rim := PackedVector3Array()
	var crest := PackedVector3Array()
	var foot := PackedVector3Array()
	for point in shoreline:
		var out := (point - center).normalized()
		var bank := Vector3(point.x, LEVEL, point.y)
		var radial := Vector3(out.x, 0, out.y)
		rim.append(bank)
		crest.append(bank + radial * 0.64 + Vector3.UP * rng.randf_range(0.09, 0.24))
		foot.append(bank + radial * 1.8 - Vector3.UP * 0.12)
		if rng.randf() < 0.14:
			var rock := bank - radial * rng.randf_range(0.2, 1.5)
			var width := rng.randf_range(0.6, 1.8)
			valley._ring(rock - Vector3.UP * 0.1, width, width * 0.7, width * 0.58, valley.STONE, 7)
			valley._ring(rock + Vector3.UP * (width * 0.58 - 0.1), width * 0.74, 0, width * 0.24, valley.SNOW, 7)
		# Leave the view from the road open. Frame the far shore with small groves.
		if out.x < 0.22 and rng.randf() < 0.72:
			var p := bank + radial * rng.randf_range(4.0, 10.0)
			valley._pine(p, rng.randf_range(4.0, 12.0))
			if rng.randf() < 0.7:
				valley._pine(p + radial * 6.0, rng.randf_range(9.0, 18.0))
	for i in SEGMENTS:
		valley._quad(rim[i-1], crest[i-1], crest[i], rim[i], Color("b6d7e5"))
		valley._quad(crest[i-1], foot[i-1], foot[i], crest[i], valley.SNOW)


func water_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	# UV.x interpolates from the deep centre to the shallow edge.
	for i in SEGMENTS:
		surface.set_uv(Vector2.ZERO)
		surface.add_vertex(Vector3(center.x, LEVEL, center.y))
		surface.set_uv(Vector2.RIGHT)
		for point in [shoreline[i-1], shoreline[i]]:
			surface.add_vertex(Vector3(point.x, LEVEL, point.y))
	return surface.commit()
