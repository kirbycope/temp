extends StaticBody3D
## One metre of floor. The origin is at the centre of the walking surface.

const AFTERGLOW: float = 1.0
# Vector3 rounds decimal coordinates to float32. Allow one micrometre at tangency.
const CONTACT_TOLERANCE: float = 0.000001

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _box: BoxShape3D = _shape.shape as BoxShape3D
@onready var _tile: MeshInstance3D = $Tile
@onready var _material: ShaderMaterial = _tile.material_override as ShaderMaterial

var _remaining: float = 0.0
var _reset_positions: Dictionary[Node, Vector3] = {}


func _ready() -> void:
	_set_remaining(AFTERGLOW if _in_light() else 0.0)


func _physics_process(delta: float) -> void:
	_set_remaining(AFTERGLOW if _in_light() else maxf(_remaining - delta, 0.0))
	if not _reset_positions.is_empty():
		_reset_positions.clear()


## Rebuild footing on entry and restart. Never carry afterglow across attempts.
func refresh_light() -> void:
	# A lantern frozen in hand can report its last loose position for one sync.
	# Preserve just that position. Shutters and other lights can change immediately.
	_reset_positions.clear()
	if not Engine.is_in_physics_frame():
		for light: Node in get_tree().get_nodes_in_group(&"light"):
			if light is RigidBody3D and light.freeze:
				_reset_positions[light] = light.global_position
	_set_remaining(AFTERGLOW if _in_light() else 0.0)


func _set_remaining(next: float) -> void:
	# Repeated subtraction at some physics rates leaves a tiny positive remainder.
	if is_zero_approx(next):
		next = 0.0
	if next == _remaining:
		return

	var solid: bool = next > 0.0
	if solid != (_remaining > 0.0):
		if not solid:
			_wake_contacts()
		_shape.disabled = not solid
		_tile.visible = solid
	_remaining = next
	_material.set_shader_parameter(&"charge", next / AFTERGLOW)


func _wake_contacts() -> void:
	# Jolt can leave a sleeping lantern suspended when its support disappears.
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _box
	query.transform = _shape.global_transform
	query.margin = 0.01 # Include bodies resting just outside the collision surface.
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query):
		var body: RigidBody3D = hit.collider as RigidBody3D
		if body and body.sleeping and not body.freeze:
			body.sleeping = false


func _in_light() -> bool:
	var half_size: Vector3 = _box.size * 0.5
	for source: Node in get_tree().get_nodes_in_group(&"light"):
		if not is_instance_valid(source) or not source is Node3D or not source.is_inside_tree():
			continue
		var radius: Variant = source.get(&"radius")
		if not radius is float or not is_finite(radius) or radius <= 0.0:
			continue
		var centre: Vector3 = (source as Node3D).global_position
		if source is RigidBody3D and source.freeze and _reset_positions.has(source):
			centre = _reset_positions[source]
		var local: Vector3 = _shape.to_local(centre).clamp(-half_size, half_size)
		var reach: float = radius + CONTACT_TOLERANCE
		if centre.distance_squared_to(_shape.to_global(local)) <= reach * reach:
			return true
	return false
