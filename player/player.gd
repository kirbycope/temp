extends CharacterBody3D

signal restarted(safe_position: Vector3)
signal fell

@export var handle_restart: bool = false
@export var speed: float = 5.0
@export var jump_velocity: float = 5.0
## One fresh jump this many seconds after the last grounded physics tick.
@export var jump_grace: float = 0.1
const GRAVITY: float = 9.8
const MOUSE_SENS: float = 0.0025
const FALL_DROP: float = 3.5
const PITCH_MIN: float = -1.4
const PITCH_MAX: float = 1.4

@onready var camera: Camera3D = $Camera3D

var start_position: Vector3 = Vector3.ZERO
var last_safe_position: Vector3 = Vector3.ZERO
var has_safe_footing: bool = false
var gravity_held: bool = false
var restart_count: int = 0

var _last_grounded_tick: int = -1
var _jump_grace_used: bool = false
var _last_physics_tick: int = -1


func _ready() -> void:
	_ensure_actions()
	start_position = global_position
	last_safe_position = global_position
	camera.current = true
	if DisplayServer.window_can_draw():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		rotate_y(-motion.relative.x * MOUSE_SENS)
		camera.rotation.x = clampf(camera.rotation.x - motion.relative.y * MOUSE_SENS, PITCH_MIN, PITCH_MAX)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		# Left and right click stay reserved for throw and recall.
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.window_can_draw():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	if _last_physics_tick >= 0 and now - _last_physics_tick > 1:
		_clear_jump_grace()
	_last_physics_tick = now

	if handle_restart and (Input.is_action_just_pressed("reset") or Input.is_action_just_pressed("restart")):
		restart()
		return

	if not gravity_held and not is_on_floor():
		velocity.y -= GRAVITY * delta

	if Input.is_action_just_pressed("jump") and not gravity_held and _can_jump():
		velocity.y = jump_velocity
		_jump_grace_used = true

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (global_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()

	if is_on_floor() and not gravity_held:
		last_safe_position = global_position
		has_safe_footing = true
		_last_grounded_tick = Engine.get_physics_frames()
		_jump_grace_used = false

	if handle_restart and global_position.y < _fall_line():
		fell.emit()
		restart()


func restart() -> void:
	restart_count += 1
	var dest: Vector3 = last_safe_position if has_safe_footing else start_position
	global_position = dest
	velocity = Vector3.ZERO
	gravity_held = true
	_clear_jump_grace()
	restarted.emit(dest)
	call_deferred("_resume_if_still_held")


func finish_restart() -> void:
	gravity_held = false
	_clear_jump_grace()


func set_start(pos: Vector3) -> void:
	start_position = pos
	if not has_safe_footing:
		last_safe_position = pos


func camera_forward() -> Vector3:
	return -camera.global_transform.basis.z


func _can_jump() -> bool:
	if is_on_floor():
		return true
	if _jump_grace_used or _last_grounded_tick < 0:
		return false
	var elapsed: int = Engine.get_physics_frames() - _last_grounded_tick
	return elapsed <= floori(jump_grace * float(Engine.physics_ticks_per_second))


func _clear_jump_grace() -> void:
	_last_grounded_tick = -1
	_jump_grace_used = false


func _resume_if_still_held() -> void:
	if gravity_held:
		gravity_held = false
		_clear_jump_grace()


func _fall_line() -> float:
	var anchor: Vector3 = last_safe_position if has_safe_footing else start_position
	return anchor.y - FALL_DROP


func _ensure_actions() -> void:
	_bind_key("move_forward", KEY_W)
	_bind_key("move_back", KEY_S)
	_bind_key("move_left", KEY_A)
	_bind_key("move_right", KEY_D)
	_bind_key("jump", KEY_SPACE)
	_bind_key("reset", KEY_R)
	_bind_key("restart", KEY_R)
	_bind_mouse("throw", MOUSE_BUTTON_LEFT)
	_bind_mouse("recall", MOUSE_BUTTON_RIGHT)


func _bind_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing is InputEventKey and (existing as InputEventKey).physical_keycode == keycode:
			return
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)


func _bind_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing is InputEventMouseButton and (existing as InputEventMouseButton).button_index == button:
			return
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)
