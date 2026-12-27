class_name Night
extends Node
## Plays rooms one after another. Each door leads to the next room, and the sun rises after the last.
## Shift+R at that sunrise plays the whole night again.

signal room_opened(index: int)

@export var rooms: Array[PackedScene] = []

var index: int = -1
var room: LastSecondRoom


func _ready() -> void:
	_open_next()


## Comes before the room's own _unhandled_input, where any R is a restart of that room.
func _unhandled_key_input(event: InputEvent) -> void:
	if not (event as InputEventKey).shift_pressed or not event.is_action_pressed("restart"):
		return
	if room.ends_at_sunrise and room.is_crossed:
		get_viewport().set_input_as_handled()
		index = -1
		_open_next()


func _open_next() -> void:
	# A new player takes the mouse. One freed with Esc stays free, and where it is, until a click.
	var is_mouse_free: bool = is_instance_valid(room) and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	var mouse_at: Vector2 = get_viewport().get_mouse_position()
	if is_instance_valid(room):
		remove_child(room)
		room.queue_free()
	index += 1
	room = rooms[index].instantiate() as LastSecondRoom
	room.ends_at_sunrise = index == rooms.size() - 1
	if not room.ends_at_sunrise:
		# Deferred, because the door reports the player from inside a physics step.
		room.crossed.connect(_open_next, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	add_child(room)
	if is_mouse_free:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(mouse_at)
	room_opened.emit(index)
