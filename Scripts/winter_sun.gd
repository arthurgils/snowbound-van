extends DirectionalLight3D

# The directional filter is global. Restore the project preset on exit.
const FILTER_SETTING := "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"

@export var soft_shadows_enabled := true:
	set(enabled):
		if soft_shadows_enabled == enabled:
			return
		soft_shadows_enabled = enabled
		if is_node_ready():
			_apply_shadows()

@onready var _original_filter: RenderingServer.ShadowQuality = ProjectSettings.get_setting_with_override(FILTER_SETTING)
@onready var _original_distance := directional_shadow_max_distance


func _ready() -> void:
	_apply_shadows()


func _exit_tree() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(_original_filter)


func _apply_shadows() -> void:
	var soft := soft_shadows_enabled
	var forward_plus := RenderingServer.get_current_rendering_method() == "forward_plus"
	# Keep the van inside the first cascade and fade distant trees into the fog.
	directional_shadow_max_distance = 144.0 if soft else _original_distance
	directional_shadow_blend_splits = soft
	directional_shadow_fade_start = 0.72 if soft else 0.8
	light_angular_distance = 0.75 if soft and forward_plus else 0.0
	# PCSS varies the penumbra in Forward+. Use a wider fixed filter elsewhere.
	var blur := 1.15 if forward_plus else 2.0
	shadow_blur = blur if soft else 1.0
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH if soft else _original_filter
	)
