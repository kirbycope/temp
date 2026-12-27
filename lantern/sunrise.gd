class_name Sunrise
extends DirectionalLight3D
## The ending. The sun joins group "light", so once it is up every floor stays.
## The sky shader draws the sun and the ridges.

@export var world: WorldEnvironment
@export var rise_seconds: float = 4.0
@export var reach: float = 100.0

var radius: float = 0.0

var _tween: Tween


func _ready() -> void:
	reset()


func rise() -> void:
	radius = reach
	visible = true
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "light_energy", 1.4, rise_seconds)
	_tween.tween_property(_sky(), "shader_parameter/dawn", 1.0, rise_seconds)
	_tween.tween_property(world.environment, "ambient_light_energy", 0.9, rise_seconds)


func reset() -> void:
	if is_instance_valid(_tween):
		_tween.kill()
	radius = 0.0
	visible = false
	light_energy = 0.0
	_sky().set_shader_parameter(&"dawn", 0.0)
	world.environment.ambient_light_energy = 0.25


func _sky() -> ShaderMaterial:
	return world.environment.sky.sky_material as ShaderMaterial
