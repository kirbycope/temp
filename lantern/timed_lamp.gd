class_name TimedLamp
extends Lamp
## A lamp that starts dark. The lantern lights it in passing, and it goes out again by itself.

## How close the lantern has to come, in metres.
@export var catch_distance: float = 2.5
## How long it burns once the lantern has moved on, in seconds.
@export var burn_time: float = 2.0
@export var lantern: Lantern
## Shown only while the lamp burns.
@export var glow: Node3D

## How far the light makes tiles solid while it burns.
var _lit_radius: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	_lit_radius = radius
	# After the lantern. For one tick after a restart it still reports the place it was thrown to.
	process_physics_priority = 1
	go_out()


func _physics_process(delta: float) -> void:
	if lantern.radius > 0.0 and global_position.distance_to(lantern.global_position) <= catch_distance:
		_burn_for(burn_time)
	elif _left > 0.0:
		_burn_for(maxf(_left - delta, 0.0))


func is_burning() -> bool:
	return _left > 0.0


## Called on every light when the room restarts.
func go_out() -> void:
	_burn_for(0.0)


func _burn_for(length: float) -> void:
	_left = length
	radius = _lit_radius if is_burning() else 0.0
	glow.visible = is_burning()
