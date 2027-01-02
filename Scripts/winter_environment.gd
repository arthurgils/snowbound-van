extends WorldEnvironment

@export var procedural_sky: Sky
@onready var _panorama: Sky = environment.sky

var hdri_enabled: bool:
	get:
		return environment.sky == _panorama
	set(enabled):
		environment.sky = _panorama if enabled else procedural_sky
		environment.ambient_light_source = (
			Environment.AMBIENT_SOURCE_SKY if enabled else Environment.AMBIENT_SOURCE_COLOR
		)
