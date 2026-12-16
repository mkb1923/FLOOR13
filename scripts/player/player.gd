class_name Player
extends CharacterBody3D
## First-person controller. The head is top-level and follows the interpolated
## body, so looking around stays smooth at any refresh rate.

signal stepped(surface: StringName)

const WALK_SPEED := 2.5
const SPRINT_SPEED := 4.6
const CROUCH_SPEED := 1.25
const ACCELERATION := 13.0
const DECELERATION := 17.0
const AIR_CONTROL := 2.0
const BASE_SENSITIVITY := 0.002
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.0
const EYE_OFFSET := 0.14
const CROUCH_RATE := 5.0
const STEP_LENGTH := 0.95
const BOB_HEIGHT := 0.016
const BOB_SWAY := 0.007

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interactor: Interactor = $Head/Camera3D/Interactor
@onready var _collision: CollisionShape3D = $CollisionShape3D

## False while reading, during scripted moments and on the title screen.
var input_enabled := true:
	set(value):
		input_enabled = value
		if interactor:
			interactor.active = value

## Slows walking and running, e.g. on stairs.
var speed_scale := 1.0
var sprint_factor := 1.0
var covered := false
## Falling below this height puts the player back on solid ground.
var kill_y := -4.0
var riding := false
var lean := 0.0
var yaw := 0.0
var pitch := 0.0
var crouching := false

var _capsule: CapsuleShape3D
var _clearance := CapsuleShape3D.new()
var _height := STAND_HEIGHT
var _stride := 0.0
var _bob_weight := 0.0
var _shake := 0.0
var _last_safe := Vector3.ZERO


func _ready() -> void:
	_capsule = _collision.shape.duplicate()
	_collision.shape = _capsule
	_clearance.radius = _capsule.radius - 0.03
	yaw = rotation.y
	rotation = Vector3.ZERO
	_last_safe = global_position
	head.top_level = true
	head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_update_head(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not riding and input_enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = BASE_SENSITIVITY * Settings.values.sensitivity
		yaw = wrapf(yaw - event.screen_relative.x * k, -PI, PI)
		pitch = clampf(pitch - event.screen_relative.y * k, deg_to_rad(-85), deg_to_rad(85))


func _physics_process(delta: float) -> void:
	if riding: return
	var wish := Vector2.ZERO
	if input_enabled:
		wish = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if covered and wish.length()>0.1:
		covered = false
	_update_crouch(delta, covered or (input_enabled and Input.is_action_pressed(&"crouch")))

	var speed := WALK_SPEED
	if crouching:
		speed = CROUCH_SPEED
	elif Input.is_action_pressed(&"sprint") and wish.y < 0.0:
		speed = SPRINT_SPEED * sprint_factor
	var goal := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0.0, wish.y) * speed * speed_scale
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var rate := AIR_CONTROL
	if is_on_floor():
		rate = ACCELERATION if wish != Vector2.ZERO else DECELERATION
	flat = flat.lerp(goal, 1.0 - exp(-rate * delta))
	if goal == Vector3.ZERO and flat.length() < 0.03:
		flat = Vector3.ZERO
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_update_stride(delta)

	if global_position.y < kill_y:
		teleport(_last_safe, yaw)
	elif is_on_floor() and Engine.get_physics_frames() % 30 == 0:
		_last_safe = global_position


var seated_final:=false
func _process(delta: float) -> void:
	if seated_final:return
	if input_enabled and not riding:
		var look := Input.get_vector("look_l","look_r","look_u","look_d",Settings.values.deadzone)
		var rate := float(Settings.values.pad_speed)*delta
		yaw = wrapf(yaw - look.x*rate,-PI,PI)
		pitch = clampf(pitch-look.y*rate,-1.48,1.48)
	_update_head(delta)


func teleport(to: Vector3, new_yaw: float) -> void:
	global_position = to
	velocity = Vector3.ZERO
	yaw = new_yaw
	_last_safe = to
	reset_physics_interpolation()
	_update_head(0.0)


## Small, short camera tremor. Disabled together with head bob.
func shake(amount: float) -> void:
	if Settings.values.head_bob:
		_shake = minf(_shake + amount, 1.0)


func forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


func has_headroom() -> bool:
	_clearance.height = STAND_HEIGHT - 0.06
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _clearance
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (STAND_HEIGHT * 0.5 + 0.02))
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _update_crouch(delta: float, wanted: bool) -> void:
	if wanted:
		crouching = true
	elif crouching and has_headroom():
		crouching = false
	var goal := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	if is_equal_approx(_height, goal):
		return
	_height = move_toward(_height, goal, CROUCH_RATE * delta * absf(STAND_HEIGHT - CROUCH_HEIGHT))
	_capsule.height = _height
	_collision.position.y = _height * 0.5


func _update_stride(delta: float) -> void:
	var travelled := Vector2(get_real_velocity().x, get_real_velocity().z).length() * delta if is_on_floor() else 0.0
	var moving := travelled > 0.3 * delta
	_bob_weight = move_toward(_bob_weight, 1.0 if moving else 0.0, delta * 4.0)
	if not moving:
		return
	var before := floorf(_stride)
	var length := STEP_LENGTH * (0.7 if crouching else (1.35 if velocity.length() > 3.5 else 1.0))
	_stride += travelled / length
	if floorf(_stride) != before:
		_footstep()


func _footstep() -> void:
	var surface := &"tile"
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as Node
		if hit.get_normal().y > 0.7 and body and body.has_meta(&"surface"):
			surface = body.get_meta(&"surface")
	var volume := -20.0 if crouching else (-7.0 if velocity.length() > 3.5 else -13.0)
	Audio.play_at(self, "step_%s_%d" % [surface, randi() % 4], Vector3.ZERO, volume, randf_range(0.92, 1.06))
	stepped.emit(surface)


func _update_head(delta: float) -> void:
	var origin := get_global_transform_interpolated().origin if delta > 0.0 else global_position
	var bob := Vector3.ZERO
	if Settings.values.head_bob:
		# Lowest point of the bob lands on the footstep.
		bob.y = (absf(sin(_stride * PI)) - 0.5) * BOB_HEIGHT * _bob_weight
		bob.x = cos(_stride * PI) * BOB_SWAY * _bob_weight
	head.global_position = origin + Vector3.UP * (_height - EYE_OFFSET)
	head.rotation = Vector3(pitch, yaw, lean*float(Settings.values.motion))
	if riding: head.global_position.y -= 0.21
	_shake = maxf(_shake - delta * 1.6, 0.0)
	var s := _shake * _shake * 0.012
	camera.position = bob * float(Settings.values.bob_amount)
	s *= float(Settings.values.motion)
	camera.rotation = Vector3(randf_range(-s, s), randf_range(-s, s), 0.0)
