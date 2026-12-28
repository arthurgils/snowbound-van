extends StaticBody3D

# Horizontal centre line, in metres. Both sides of the pass share this curve.
const KNOTS := [
	Vector2.ZERO, Vector2(0, -48), Vector2(33, -115), Vector2(20, -198),
	Vector2(80, -259), Vector2(169, -225), Vector2(216, -135),
	Vector2(167, -44), Vector2(183, 36), Vector2(128, 112),
	Vector2(38, 99), Vector2(0, 48),
]
const STEP_COUNT := 24
const SNOW := Color("e1edf6")
const STONE := Color("687e99")
const PINES := [Color("1a5357"), Color("286261"), Color("234452")]
var route := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _forest_rng := RandomNumberGenerator.new()
var _surface := SurfaceTool.new()
var _walls := PackedVector3Array()


func _ready() -> void:
	_rng.seed = 1704
	_forest_rng.seed = 803
	for i in KNOTS.size():
		var n := KNOTS.size()
		for j in STEP_COUNT:
			route.append(KNOTS[i].cubic_interpolate(KNOTS[(i+1)%n], KNOTS[i-1],
				KNOTS[(i+2)%n], float(j) / STEP_COUNT))
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_road()
	_peaks()
	# One static draw surface with flat normals and per-vertex colour.
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	_surface.set_material(mat)
	var landscape := MeshInstance3D.new()
	landscape.mesh = _surface.commit()
	add_child(landscape)
	_surface.clear()
	var banks := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_walls)
	banks.shape = shape
	add_child(banks)


func _road() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(1400, 1400)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SNOW
	ground.material = mat
	var plain := MeshInstance3D.new()
	plain.mesh = ground
	plain.position.y = -0.055
	add_child(plain)

	# Cross section from the left snowbank to the right, including two tyre tracks.
	var widths := [-9.0, -6.5, -5.2, -4.7, -3.9, -1.3, -0.65, 0.65, 1.3, 3.9, 4.7, 5.2, 6.5, 9.0]
	var palette := [SNOW, SNOW, Color("c0d1e0"), Color("948c85"), Color("716768"),
		Color("514b50"), Color("796d67"), Color("514b50"), Color("716768"),
		Color("948c85"), Color("c0d1e0"), SNOW, SNOW]
	var rows: Array[PackedVector3Array] = []
	for i in route.size():
		var p := Vector3(route[i].x, 0, route[i].y)
		var tangent := (route[(i+1)%route.size()] - route[i-1]).normalized()
		var right := Vector3(-tangent.y, 0, tangent.x)
		var row := PackedVector3Array()
		for w in widths:
			var y := 0.0
			var jitter := 0.075
			if absf(w) >= 3.9:
				jitter = 0.26
			if absf(w) == 6.5:
				y = _rng.randf_range(0.48, 1.05)
			elif absf(w) == 9:
				y = -0.08
			row.append(p + right * (w + _rng.randf_range(-jitter, jitter)) + Vector3.UP*y)
		rows.append(row)
		for side in [-1, 1]:
			var outwards: Vector3 = right * side
			if i % 6 == 3:
				_marker(p + outwards * 6.15)
			if i % 2 == 0:
				_pine(p + outwards * _rng.randf_range(10, 17), _rng.randf_range(4, 10))
			for j in 2:
				var distance := _rng.randf_range(18, 44)
				_pine(p + outwards * distance, _rng.randf_range(6, 16))
			if i % 5 == 0:
				var hill := p + outwards * _rng.randf_range(22, 33)
				_ring(hill - Vector3.UP * 0.4, 13, 0, _rng.randf_range(2, 6), SNOW, 7)
	for i in rows.size():
		var a := rows[i-1]
		var b := rows[i]
		for k in palette.size():
			var tint: Color = palette[k]
			_quad(a[k], a[k+1], b[k+1], b[k], tint.darkened(_rng.randf_range(0, 0.035)))
		# Vertical faces follow the raised inner edges, keeping scenery clear of the van.
		for k in [2, 11]:
			var u := Vector3.UP * 2.5
			_walls.append_array([a[k], a[k]+u, b[k], b[k], a[k]+u, b[k]+u])


func _marker(p: Vector3) -> void:
	_ring(p, 0.095, 0.095, 1.18, Color("443d3d"), 6)
	_ring(p + Vector3.UP*1.18, 0.097, 0.097, 0.23, Color("ff592a"), 6)
	_ring(p + Vector3.UP*1.41, 0.098, 0, 0.11, SNOW, 6)


func _pine(p: Vector3, height: float) -> void:
	var tint: Color = PINES[_rng.randi_range(0, PINES.size()-1)]
	# Avoid planting across the next bend or over a shoulder.
	for point in route:
		if point.distance_squared_to(Vector2(p.x, p.z)) < 9.0 * 9.0:
			return
	var snow_line := _forest_rng.randf_range(0.058, 0.155)
	if _forest_rng.randf() < 0.17:
		height *= 0.53
	_ring(p - Vector3.UP*0.12, height*0.032, height*0.02, height*0.49, Color("584849"), 5)
	for tier in 3:
		var base := p + Vector3.UP * height * (0.14 + tier*0.21)
		var radius := height * (0.215 - tier*0.038)
		var length := height * 0.44
		_ring(base, radius, 0, length, tint, 7)
		_ring(base + Vector3.UP*height*snow_line, radius*(1.1 - snow_line*2.27), 0, length - height*snow_line + 0.04, SNOW, 7)


func _peaks() -> void:
	for i in 34:
		var angle := i * TAU / 34
		var direction := Vector3(sin(angle), 0, cos(angle))
		var p := Vector3(100, -6, -72) + direction * _rng.randf_range(325, 420)
		var h := _rng.randf_range(56, 106)
		var radius := _rng.randf_range(108, 161)
		var tip := p + Vector3.UP*h + Vector3(_rng.randf_range(-47, 47), 0, 0)
		var rim := PackedVector3Array()
		var line := PackedVector3Array()
		for j in 10:
			var v := Vector3.FORWARD.rotated(Vector3.UP, TAU*j/10)
			var foot := p + radius * v * _rng.randf_range(0.78, 1.18)
			rim.append(foot)
			line.append(foot.lerp(tip, _rng.randf_range(0.37, 0.72)))
		for j in 10:
			_quad(rim[j-1], rim[j], line[j], line[j-1], STONE)
			_triangle(line[j-1], line[j], tip, SNOW)


func _ring(p: Vector3, base: float, top: float, height: float, color: Color, sides: int) -> void:
	var q := p + Vector3.UP * height
	var a := Vector3.FORWARD
	for i in range(1, sides+1):
		var b := Vector3.FORWARD.rotated(Vector3.UP, TAU*i/sides)
		_triangle(p + a*base, p + b*base, q + b*top, color)
		if top > 0:
			_triangle(p + a*base, q + b*top, q + a*top, color)
		a = b


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(a, b, c, color)
	_triangle(a, c, d, color)


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	# Author with right-handed normals, reverse the winding for Godot.
	_surface.set_normal((b-a).cross(c-a).normalized())
	_surface.set_color(color.srgb_to_linear())
	_surface.add_vertex(a)
	_surface.add_vertex(c)
	_surface.add_vertex(b)
