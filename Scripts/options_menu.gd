extends Control

const INK := Color("122b3c")
const PAPER := Color("fff7e6")
const AMBER := Color("ffb64a")
const ICE := Color("b4d0d8")
const REFLECTION_MODES := ["Céu", "Local", "Planar"]
const ACTIONS := {
	"drive_forward": "Acelerar",
	"drive_back": "Frear e segurar para dar ré",
	"drive_left": "Virar à esquerda",
	"drive_right": "Virar à direita",
	"drive_brake": "Frear até parar",
	"drive_reset": "Voltar ao início",
}
const KEY_LABELS := {KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_SPACE: "Espaço"}

var settings_path := "user://graphics.cfg"
@onready var _scene := $"../.."
@onready var _panel: PanelContainer = $Panel
@onready var _tabs: TabContainer = %Tabs
@onready var _noise: Button = %Noise
@onready var _normals: Button = %Normals
@onready var _roughness: Button = %Roughness
@onready var _occlusion: Button = %Occlusion
@onready var _hdri: Button = %HDRI
@onready var _soft_shadows: Button = %SoftShadows
@onready var _reflections: Button = %Reflections
@onready var _lakes := $"../../Lakes"
@onready var _sun := $"../../WinterSun"
@onready var _world := $"../../Environment"
@onready var _shading := $"../../Occlusion"


func _ready() -> void:
	_load_graphics()
	_build_controls()
	_style_menu()
	$Open.pressed.connect(_set_open.bind(true))
	%Resume.pressed.connect(_set_open.bind(false))
	_noise.toggled.connect(_save_graphics)
	_normals.toggled.connect(_save_graphics)
	_roughness.toggled.connect(_save_graphics)
	_occlusion.toggled.connect(_save_graphics)
	_hdri.toggled.connect(_save_graphics)
	_soft_shadows.toggled.connect(_save_graphics)
	_reflections.pressed.connect(_cycle_reflections)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_set_open(not _panel.visible)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	_panel.visible = open
	$Open.visible = not open
	$"../Instruments".visible = not open
	get_tree().paused = open
	if open:
		# Keep the active lake unobstructed while comparing reflection modes.
		var right: bool = _lakes.lake_on_left()
		_panel.set_anchor_and_offset(SIDE_LEFT, 1.0 if right else 0.0, -484 if right else 36, true)
		_panel.set_anchor_and_offset(SIDE_RIGHT, 1.0 if right else 0.0, -36 if right else 484)
		_tabs.get_tab_bar().grab_focus()


func _exit_tree() -> void:
	if _panel.visible:
		get_tree().paused = false


func _load_graphics() -> void:
	var config := ConfigFile.new()
	if not settings_path.is_empty() and config.load(settings_path) == OK:
		_scene.noise_enabled = config.get_value("graphics", "noise", _scene.noise_enabled)
		_scene.normals_enabled = config.get_value("graphics", "normals", _scene.normals_enabled)
		_scene.roughness_enabled = config.get_value("graphics", "roughness", _scene.roughness_enabled)
		_shading.enabled = config.get_value("graphics", "occlusion", _shading.enabled)
		_world.hdri_enabled = config.get_value("graphics", "hdri", _world.hdri_enabled)
		_sun.soft_shadows_enabled = config.get_value("graphics", "soft_shadows", _sun.soft_shadows_enabled)
		var mode = config.get_value("graphics", "lake_reflections", _lakes.mode)
		if mode is int and mode >= 0 and mode < REFLECTION_MODES.size():
			_lakes.mode = mode
	_soft_shadows.button_pressed = _sun.soft_shadows_enabled
	_hdri.button_pressed = _world.hdri_enabled
	_occlusion.button_pressed = _shading.enabled
	_noise.button_pressed = _scene.noise_enabled
	_normals.button_pressed = _scene.normals_enabled
	_roughness.button_pressed = _scene.roughness_enabled


func _cycle_reflections() -> void:
	_lakes.mode = (_lakes.mode + 1) % REFLECTION_MODES.size()
	_reflections.queue_redraw()
	_save_graphics()


func _save_graphics(_pressed := false) -> void:
	if _scene.noise_enabled != _noise.button_pressed:
		_scene.noise_enabled = _noise.button_pressed
	if _scene.normals_enabled != _normals.button_pressed:
		_scene.normals_enabled = _normals.button_pressed
	if _scene.roughness_enabled != _roughness.button_pressed:
		_scene.roughness_enabled = _roughness.button_pressed
	if _shading.enabled != _occlusion.button_pressed:
		_shading.enabled = _occlusion.button_pressed
	if _world.hdri_enabled != _hdri.button_pressed:
		_world.hdri_enabled = _hdri.button_pressed
	if _sun.soft_shadows_enabled != _soft_shadows.button_pressed:
		_sun.soft_shadows_enabled = _soft_shadows.button_pressed
	var config := ConfigFile.new()
	config.set_value("graphics", "lake_reflections", _lakes.mode)
	config.set_value("graphics", "soft_shadows", _sun.soft_shadows_enabled)
	config.set_value("graphics", "hdri", _world.hdri_enabled)
	config.set_value("graphics", "occlusion", _shading.enabled)
	config.set_value("graphics", "noise", _scene.noise_enabled)
	config.set_value("graphics", "normals", _scene.normals_enabled)
	config.set_value("graphics", "roughness", _scene.roughness_enabled)
	if config.save(settings_path) != OK:
		%Hint.text = "Não foi possível salvar. Ajustes válidos nesta sessão."


func _build_controls() -> void:
	# Van registers these actions before the HUD enters the tree.
	for action in ACTIONS:
		var row := HBoxContainer.new()
		%Controles.add_child(row)
		var label := Label.new()
		label.text = ACTIONS[action]
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key := Label.new()
				var code: Key = event.physical_keycode
				key.text = KEY_LABELS.get(code, OS.get_keycode_string(code))
				key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				key.custom_minimum_size.x = 38
				key.add_theme_stylebox_override("normal", _box(Color("29495b"), 7, 9, 4))
				row.add_child(key)


func _box(color: Color, radius: int, horizontal := 0, vertical := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style


func _style_menu() -> void:
	var panel := _box(INK, 20, 26, 24)
	panel.shadow_color = Color("07192855")
	panel.shadow_size = 14
	_panel.add_theme_stylebox_override("panel", panel)
	$Panel/Layout/Header.draw.connect(_draw_peaks)
	var focus := _box(Color.TRANSPARENT, 10)
	focus.set_border_width_all(2)
	focus.border_color = PAPER
	theme = Theme.new()
	theme.set_color("font_color", "Label", PAPER)
	theme.set_stylebox("focus", "Button", focus)
	_tabs.get_tab_bar().add_theme_stylebox_override("tab_focus", focus)
	for state: String in ["normal", "pressed", "hover", "hover_pressed"]:
		var hover := state.begins_with("hover")
		var bg := Color("31596c") if hover else Color("214255")
		var row := _box(bg, 12, 16)
		row.content_margin_bottom = 22
		var font_color := "font_color" if state == "normal" else "font_" + state + "_color"
		theme.set_stylebox(state, "Button", row)
		theme.set_color(font_color, "Button", PAPER)
		$Open.add_theme_stylebox_override(state, _box(bg, 12))
		%Resume.add_theme_stylebox_override(state, _box(AMBER.lightened(0.2) if hover else AMBER, 11))
		%Resume.add_theme_color_override(font_color, INK)
	%Resume.add_theme_color_override("font_focus_color", INK)
	$Open.add_theme_stylebox_override("normal", _box(Color("122b3cec"), 12))
	_tabs.add_theme_stylebox_override("panel", _box(INK, 0, 0, 14))
	_tabs.add_theme_stylebox_override("tab_selected", _box(Color("356272"), 9, 54, 9))
	_tabs.add_theme_stylebox_override("tab_unselected", _box(INK, 9, 54, 9))
	_tabs.add_theme_stylebox_override("tab_hovered", _box(Color("264758"), 9, 54, 9))
	_tabs.add_theme_color_override("font_selected_color", PAPER)
	_tabs.add_theme_color_override("font_unselected_color", ICE)
	_tabs.get_tab_bar().tab_alignment = TabBar.ALIGNMENT_CENTER
	_tabs.get_tab_bar().focus_mode = FOCUS_ALL
	_reflections.draw.connect(_draw_reflections)
	_noise.draw.connect(_draw_switch.bind(_noise, "Varia a cor das superfícies."))
	_normals.draw.connect(_draw_switch.bind(_normals, "Realça os detalhes com a luz."))
	_soft_shadows.draw.connect(_draw_switch.bind(_soft_shadows, "Suaviza as bordas das sombras do sol."))
	_hdri.draw.connect(_draw_switch.bind(_hdri, "Muda o céu, a luz ambiente e os reflexos."))
	_occlusion.draw.connect(_draw_switch.bind(_occlusion, "Sombreia frestas e pontos de contato."))
	_roughness.draw.connect(_draw_switch.bind(_roughness, "Varia o brilho do solo e da água."))


func _draw_reflections() -> void:
	var font := ThemeDB.fallback_font
	_reflections.draw_string(font, Vector2(16, 43), "Alterne entre céu, local e planar.",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ICE)
	_reflections.draw_string(font, Vector2(_reflections.size.x - 114, 33),
		REFLECTION_MODES[_lakes.mode] + "  ›", HORIZONTAL_ALIGNMENT_RIGHT, 94, 17, AMBER)


func _draw_switch(button: Button, description: String) -> void:
	var center := Vector2(button.size.x - 44, button.size.y / 2)
	var track := AMBER if button.button_pressed else Color("718895")
	button.draw_style_box(_box(track, 14), Rect2(center - Vector2(26, 14), Vector2(52, 28)))
	button.draw_circle(center + Vector2(12 if button.button_pressed else -12, 0), 10, INK, true, -1, true)
	button.draw_string(ThemeDB.fallback_font, Vector2(16, button.size.y / 2 + 18), description,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ICE)


func _draw_peaks() -> void:
	var header := $Panel/Layout/Header
	var offset := Vector2(header.size.x - 158, 0)
	header.draw_set_transform(offset)
	header.draw_circle(Vector2(113, 24), 16, AMBER, true, -1, true)
	header.draw_colored_polygon([Vector2(34, 68), Vector2(106, 27), Vector2(158, 68)], Color("47778a"))
	header.draw_colored_polygon([Vector2(0, 68), Vector2(62, 10), Vector2(124, 68)], Color("729ead"))
	header.draw_colored_polygon([Vector2(30, 40), Vector2(62, 10), Vector2(92, 38),
		Vector2(70, 31), Vector2(58, 42), Vector2(51, 32)], PAPER)
