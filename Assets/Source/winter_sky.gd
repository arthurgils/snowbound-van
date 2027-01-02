extends SceneTree
## Offline bake from Blender's CC0 sunrise panorama. See docs/ASSETS.md.
## The game only needs the resulting EXR.

const WIDTH := 1024
const HEIGHT := WIDTH / 2
const SUN_X := 614 # Centre of the sun in the source image.
const SUN_Y := 233
const HORIZON := Color(0.86, 0.68, 0.54)
const SNOW := Color(0.31, 0.40, 0.54)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Expected the path to sunrise.hdr")
		quit(1)
		return
	var source := Image.load_from_file(args[0])
	if not source or source.get_size() != Vector2i(WIDTH, HEIGHT):
		push_error("Expected a 1024 × 512 HDR panorama")
		quit(1)
		return

	var clouds := FastNoiseLite.new()
	clouds.seed = 1704
	clouds.frequency = 1.0
	clouds.fractal_octaves = 6
	var sky := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBH)
	for y in HEIGHT:
		var elevation := PI * (0.5 - (y + 0.5) / HEIGHT)
		if elevation < 0:
			# Replace the field below the horizon with snow for vehicle reflections.
			var ground := HORIZON.lerp(SNOW, smoothstep(0.0, 0.32, -elevation))
			sky.fill_rect(Rect2i(0, y, WIDTH, 1), ground)
			continue
		for x in WIDTH:
			var azimuth := TAU * (x + 0.5) / WIDTH
			sky.set_pixel(x, y, _sky_color(source, clouds, azimuth, elevation))
	quit(sky.save_exr("res://Assets/Skies/winter.exr"))


func _sky_color(source: Image, clouds: FastNoiseLite, azimuth: float, elevation: float) -> Color:
	# Match the azimuth and elevation of WinterSun in main.tscn.
	# Godot samples the panorama from -Z towards +X.
	var angle := wrapf(azimuth - deg_to_rad(180.0 + 44.0), -PI, PI)
	var offset := angle * WIDTH / TAU
	var x := posmod(SUN_X + roundi(offset), WIDTH)
	# Keep the clear sky above the tree line and soften the glare near the sun.
	var y := roundi(196.0 * (1.0 - elevation / (PI / 2.0)))
	var color := source.get_pixel(x, y)
	color *= Color(0.88, 1.08, 1.17) / (1.0 + 0.8 * color.get_luminance())
	color = color.lerp(HORIZON, 1.0 - smoothstep(0.0, 0.25, elevation))

	# Project wisps on a curved cloud layer, continuous at the panorama seam.
	var p := Vector2(sin(azimuth), cos(azimuth)) * cos(elevation) / (sin(elevation) + 0.12)
	p *= Vector2(1.35, 1.95)
	var density := clouds.get_noise_2dv(p)
	var coverage := smoothstep(-0.04, 0.33, density) * smoothstep(0.0, 0.11, elevation)
	var light := clampf(0.53 + 2.0 * (density - clouds.get_noise_2dv(p + Vector2(0.07, -0.07))), 0.0, 1.0)
	var cloud := Color(0.44, 0.51, 0.69).lerp(Color(1.08, 0.86, 0.69), light)
	color = color.lerp(cloud, coverage * 0.88)

	# Reproject the solar disc separately so the photographed horizon stays hidden.
	var delta := Vector2(offset * cos(elevation), (deg_to_rad(34.0) - elevation) * HEIGHT / PI)
	var radius := delta.length()
	color += Color(0.55, 0.32, 0.14, 0) * exp(-radius * radius / 1100.0)
	if radius < 12.0:
		var disc := source.get_pixelv(Vector2i(SUN_X, SUN_Y) + Vector2i(delta.round()))
		# Preserve HDR highlights without the source's clipped colour channels.
		var luminance := clampf(disc.get_luminance(), 4.0, 24.0)
		var core := Color(1.0, 0.94, 0.76) * luminance
		color = color.lerp(core, pow(1.0 - smoothstep(0.0, 12.0, radius), 5.0))
	return color
