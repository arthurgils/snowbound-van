extends Control

const INK := Color("122b3cec")
const PAPER := Color("fff7e6")
const AMBER := Color("ffb64a")
const MAP_SCALE := 0.34
@onready var van := $"../../Van"
@onready var valley := $"../../Valley"
var _map := PackedVector2Array()
var _intro := 8.0


func _ready() -> void:
	for point in valley.route:
		_map.append(_map_point(point))
	_map.append(_map[0])


func _map_point(point: Vector2) -> Vector2:
	return (point - Vector2(108, -74)) * MAP_SCALE


func _process(delta: float) -> void:
	_intro = maxf(0, _intro - delta)
	queue_redraw()


func _panel(box: Rect2) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.set_corner_radius_all(13)
	draw_style_box(style, box)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var corner := Vector2(28, size.y-98)
	_panel(Rect2(corner, Vector2(165, 70)))
	draw_string(font, corner + Vector2(0, 47), "%02d" % roundi(absf(van.speed)*3.6),
		HORIZONTAL_ALIGNMENT_RIGHT, 74, 40, PAPER)
	draw_string(font, corner + Vector2(86, 45), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, AMBER)
	if van.speed < -0.01:
		draw_string(font, corner + Vector2(136, 45), "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PAPER)
	var middle := Vector2(size.x-95, size.y-108)
	_panel(Rect2(middle - Vector2(67, 80), Vector2(134, 160)))
	draw_set_transform(middle)
	draw_polyline(_map, Color("a3c7cd"), 3.5, true)
	var pos := _map_point(Vector2(van.position.x, van.position.z))
	draw_circle(pos, 7, INK, true, -1, true)
	draw_set_transform(middle + pos, -van.rotation.y)
	draw_colored_polygon([Vector2(0,-9), Vector2(6,6), Vector2(0,3), Vector2(-6,6)], AMBER)
	draw_set_transform(Vector2.ZERO)
	if _intro > 0:
		var origin := Vector2(size.x*0.5, 28)
		_panel(Rect2(origin - Vector2(360, 0), Vector2(720, 44)))
		draw_string(font, origin + Vector2(-360, 28),
			"W A S D   /   Setas     •     Espaço   Frear     •     R   Reiniciar     •     N   Ruído     •     M   Relevo",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 16, PAPER)
