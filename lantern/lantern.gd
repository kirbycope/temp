class_name Lantern
extends RigidBody3D
## The thrown light. Tiles read only two things: membership of group "light" and [member radius].

signal thrown
signal caught

enum State { HELD, LOOSE, RETURNING }

## Space kept between the middle of a held lantern and a wall. Its box fits inside at any angle.
const CLEARANCE: float = 0.25

## How far the light makes tiles solid, in metres, while the shutter is open.
@export var light_radius: float = 3.0
@export var throw_speed: float = 8.0
## Upward speed added to every throw, so a level aim still arcs.
@export var throw_lift: float = 3.0
@export var recall_speed: float = 16.0
## A recall never takes longer than this, however far the lantern fell.
@export var longest_recall: float = 0.75
@export var catch_distance: float = 0.6
@export var shuttered: bool = false:
	set(value):
		shuttered = value
		if is_node_ready():
			_glow.visible = not shuttered

var radius: float:
	get:
		return 0.0 if shuttered else light_radius

var state: State = State.HELD

var _hand: Node3D
var _holder: PhysicsBody3D
var _return_speed: float = 0.0
var _ball: SphereShape3D = SphereShape3D.new()

@onready var _glow: Node3D = $Glow
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_ball.radius = CLEARANCE
	_glow.visible = not shuttered


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_hand) or not _hand.is_inside_tree():
		return
	match state:
		State.HELD:
			_follow_hand()
		State.RETURNING:
			var target: Vector3 = _hand.global_position
			global_position = global_position.move_toward(target, _return_speed * delta)
			if global_position.distance_to(target) <= catch_distance:
				hold(_hand, _holder)
				caught.emit()


## Puts the lantern in [param hand] at once. [param holder] never collides with it.
func hold(hand: Node3D, holder: PhysicsBody3D) -> void:
	if is_instance_valid(_holder) and _holder != holder:
		remove_collision_exception_with(_holder)
	if is_instance_valid(holder) and _holder != holder:
		add_collision_exception_with(holder)
	_hand = hand
	_holder = holder
	state = State.HELD
	_set_loose(false)
	_follow_hand()


## Throws along [param direction], keeping [param carried] velocity from the thrower.
func throw(direction: Vector3, carried: Vector3 = Vector3.ZERO) -> bool:
	if state != State.HELD or direction.is_zero_approx():
		return false
	# The player may have turned since the last tick.
	_follow_hand()
	state = State.LOOSE
	var from: Vector3 = global_position
	_set_loose(true)
	# Clicks land between physics ticks. Without this the next tick puts back the old position.
	global_position = from
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
	linear_velocity = direction.normalized() * throw_speed + Vector3.UP * throw_lift + carried
	angular_velocity = Vector3.ZERO
	thrown.emit()
	return true


## Calls the lantern back through anything in its way. It lights what it passes.
func recall() -> bool:
	if state != State.LOOSE:
		return false
	state = State.RETURNING
	_return_speed = maxf(recall_speed, global_position.distance_to(_hand.global_position) / longest_recall)
	_set_loose(false)
	return true


## Whether a returning lantern is caught in the next [param ticks] physics ticks, if the hand goes on
## moving at [param velocity], falling with [param gravity]. An estimate: the hand can do something else.
func is_nearly_caught(ticks: int, velocity: Vector3, gravity: Vector3) -> bool:
	var delta: float = 1.0 / Engine.physics_ticks_per_second
	var target: Vector3 = _hand.global_position
	var at: Vector3 = global_position
	for tick: int in ticks:
		velocity += gravity * delta
		target += velocity * delta
		at = at.move_toward(target, _return_speed * delta)
		if at.distance_to(target) <= catch_distance:
			return true
	return false


## Sits in the hand, or as far along the way there as walls allow: from the body out to the shoulder,
## up or down to the height of the hand, then forward. The shoulder is wider than the body, so it can be
## inside a wall. Height comes before reach, so a high throw still clears a gate the player leans on.
func _follow_hand() -> void:
	var held: Transform3D = _hand.global_transform.orthonormalized()
	var body: Vector3 = _hand.get_parent_node_3d().global_position + Vector3.UP * _hand.position.y
	var shoulder: Vector3 = held.origin - held.basis.z * _hand.position.z
	var at: Vector3 = _reach(body, shoulder)
	at = _reach(at, Vector3(at.x, held.origin.y, at.z))
	held.origin = _reach(at, held.origin)
	global_transform = held


## How far a ball around the lantern gets from [param from] towards [param to].
func _reach(from: Vector3, to: Vector3) -> Vector3:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _ball
	query.transform.origin = from
	query.motion = to - from
	query.collision_mask = 1
	if is_instance_valid(_holder):
		query.exclude = [_holder.get_rid()]
	return from + query.motion * get_world_3d().direct_space_state.cast_motion(query)[0]


func _set_loose(loose: bool) -> void:
	freeze = not loose
	_shape.disabled = not loose
	if not loose:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
