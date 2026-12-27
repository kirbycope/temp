class_name LastSecondRoom
extends Node3D
## Joins player, lantern and tiles. Throws, recalls, restarts and ends the room at sunrise.

signal restarted
signal crossed

const MOVES: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
## Longest a throw pressed in time waits, in seconds. A turn swings the hand away and delays the catch.
const LONGEST_EARLY_THROW: float = 0.3

## Falling this far below the ledges counts as a fall.
@export var fall_depth: float = 5.0
## Where the player looks when the room opens and after a middle click, in radians above level. High
## enough that a throw without aiming clears the gate.
@export var first_look: float = 0.35
## Off for a room that leads to another one. The night goes on there.
@export var ends_at_sunrise: bool = true
## A throw pressed this many seconds before the lantern is caught goes off on the catch.
@export var early_throw: float = 0.1
@export var player: CharacterBody3D
@export var hand: Node3D
@export var lantern: Lantern
@export var start: Marker3D
@export var goal: Area3D
@export var sunrise: Sunrise
## Stops the lantern behind the door. It goes from sight at sunrise so the dawn shows.
@export var back_wall: Node3D

var is_crossed: bool = false
## The way the player faces when the room opens.
var _first_yaw: float
## In the doorway, standing or not.
var _is_at_door: bool = false

var _safe_position: Vector3
## Last physics tick on which a throw pressed during the return still goes off, -1 for none.
var _early_throw_tick: int = -1
var _is_restarting: bool = false
var _is_going_to_start: bool = false
## R came while a fall was still putting the player back.
var _start_wanted: bool = false
## A click while R puts the player back throws as soon as that is done. After a fall or a new door it does not.
var _is_reset_by_key: bool = false
var _throw_wanted: bool = false
var _click_takes_mouse: bool = false


func _ready() -> void:
	_first_yaw = player.rotation.y
	_look_ahead()
	lantern.caught.connect(_on_lantern_caught)
	goal.body_exited.connect(_on_goal_body_exited)
	restart(true)


func _physics_process(_delta: float) -> void:
	if _is_restarting:
		return
	if player.axis_lock_linear_z and not MOVES.any(Input.is_action_pressed):
		_hold_feet(false)
	if player.global_position.y < start.global_position.y - fall_depth:
		restart()
	elif lantern.state == Lantern.State.HELD:
		_save_footing()
	# A late jump over a dark ledge can fall past the door, so only a standing player is across.
	if _is_at_door and not is_crossed and player.is_on_floor():
		_cross()


## Runs before the player captures the mouse, so the click that does it can be told apart.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_click_takes_mouse = (DisplayServer.window_can_draw()
				and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and _click_takes_mouse:
		return
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_MIDDLE:
		_look_ahead(click.shift_pressed)
	elif event.is_action_pressed("restart"):
		_throw_wanted = false
		var is_first: bool = not _is_restarting
		restart(true)
		_is_reset_by_key = _is_reset_by_key or is_first
	elif event.is_action_pressed("throw"):
		if _is_restarting:
			_throw_wanted = _is_reset_by_key
		else:
			throw_lantern()
	elif event.is_action_pressed("recall") and not lantern.recall():
		# In hand or already on its way: takes back a throw asked for since.
		_early_throw_tick = -1
		_throw_wanted = false


## Or the opposite way, at the same pitch.
func _look_ahead(back: bool = false) -> void:
	player.rotation.y = _first_yaw + (PI if back else 0.0)
	hand.get_parent_node_3d().rotation.x = first_look


func throw_lantern() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _is_restarting or not is_instance_valid(camera):
		return false
	if lantern.state == Lantern.State.RETURNING:
		_early_throw_tick = maxi(_early_throw_tick, Engine.get_physics_frames() + _early_throw_ticks())
		return false
	return lantern.throw(-camera.global_basis.z, Vector3(player.velocity.x, 0.0, player.velocity.z))


## How long a throw pressed now waits for the catch. One that is in time as the player moves now stays in
## time if they turn or run off after it.
func _early_throw_ticks() -> int:
	var ticks: int = floori(early_throw * Engine.physics_ticks_per_second)
	var gravity: Vector3 = Vector3.ZERO if player.is_on_floor() else player.get_gravity()
	if lantern.is_nearly_caught(ticks, player.velocity, gravity):
		ticks = floori(LONGEST_EARLY_THROW * Engine.physics_ticks_per_second)
	return ticks


## Back to the last tile stood on with the lantern in hand, or to Start.
func restart(from_start: bool = false) -> void:
	if _is_restarting:
		_start_wanted = _start_wanted or (from_start and not _is_going_to_start)
		return
	_is_restarting = true
	_is_going_to_start = from_start
	_early_throw_tick = -1
	_is_reset_by_key = false
	_throw_wanted = false
	_is_at_door = false
	if from_start:
		_safe_position = start.global_position
		is_crossed = false
		sunrise.reset()
		back_wall.show()
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.global_position = _safe_position
	_hold_feet(true)
	lantern.hold(hand, player)
	get_tree().call_group(&"light", &"go_out")
	get_tree().call_group(&"platforms", &"refresh_light")
	# The tile relights before gravity gets a vote.
	for i: int in 3:
		await get_tree().physics_frame
		# The night can move on to another room meanwhile.
		if not is_inside_tree():
			return
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	_is_restarting = false
	restarted.emit()
	if _start_wanted:
		_start_wanted = false
		restart(true)
	elif _throw_wanted:
		_throw_wanted = false
		throw_lantern()


## Nobody lets go of the key in a fall or at a door. Held, it would run the player off the ledge again,
## so the feet stay put until the movement keys have been let go.
func _hold_feet(held: bool) -> void:
	player.axis_lock_linear_x = held
	player.axis_lock_linear_z = held


func _on_goal_body_entered(body: Node3D) -> void:
	if body == player and not _is_restarting:
		_is_at_door = true


func _on_goal_body_exited(body: Node3D) -> void:
	if body == player:
		_is_at_door = false


func _cross() -> void:
	is_crossed = true
	if ends_at_sunrise:
		sunrise.rise()
		back_wall.hide()
	crossed.emit()


func _on_lantern_caught() -> void:
	var last_tick: int = _early_throw_tick
	_early_throw_tick = -1
	if Engine.get_physics_frames() > last_tick:
		return
	# The lantern leaves again before the next tick could note where it was in hand.
	_save_footing()
	throw_lantern()


func _save_footing() -> void:
	if player.is_on_floor():
		_safe_position = _tile_centre(player.global_position)


## Centre of the closest floor tile, so a player on the lip wakes up on stone. Gates do not count.
func _tile_centre(at: Vector3) -> Vector3:
	var best: Vector3 = start.global_position
	for tile: Node in get_tree().get_nodes_in_group(&"platforms"):
		if (tile as Node3D).global_basis.y.y < 0.9:
			continue
		var centre: Vector3 = (tile as Node3D).global_position
		if at.distance_squared_to(centre) < at.distance_squared_to(best):
			best = centre
	return best
