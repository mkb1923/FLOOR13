@tool
class_name ApartmentDoor
extends Node3D
## Door in a steel frame: veneered flat door, plain steel door or fire door.
## Origin is the threshold centre and +Z faces the corridor. The leaf swings
## towards -Z.

signal moved(opening: bool)

enum Style { FLAT, STEEL, FIRE }

const WIDTH := 0.94
const HEIGHT := 2.08
const LEAF_Z := -0.085

var slot := ""
var interact: Interactable
var is_open := false
## Held shut by the player: nothing gets through.
var barred := false

var _pivot: Node3D
var _number: Label3D
var _under: StandardMaterial3D
var _under_light: OmniLight3D
var _feet: Node3D
var _tween: Tween
var _handles: Array[Node3D] = []
var _body: AnimatableBody3D


static func create(parent: Node3D, slot_id: String, pos: Vector3, yaw_deg: float, tone: int, sealed := true, style := Style.FLAT) -> ApartmentDoor:
	var d := ApartmentDoor.new()
	d.name = "Door_" + slot_id
	d.slot = slot_id
	d.position = pos
	d.rotation_degrees.y = yaw_deg
	parent.add_child(d)
	d._build(tone, sealed, style)
	return d


func set_number(text: String) -> void:
	_number.text = text


func set_under_light(on: bool) -> void:
	_under.emission_energy_multiplier = 2.2 if on else 0.0
	_under_light.visible = on
	_feet.visible = false


## Two shadows cross the strip of light: somebody is standing behind the door.
func show_feet(on: bool) -> void:
	_feet.visible = on


## angle in degrees; 0 closes. duration 0 snaps without sound.
var manual:=false
func swing(angle: float, duration := 0.0, sound := "") -> void:
	manual=false
	if _tween:
		_tween.kill()
	is_open = angle > 1.0
	if is_open:
		barred = false
	var goal := deg_to_rad(angle)
	if duration <= 0.0:
		_pivot.rotation.y = goal
		_pivot.reset_physics_interpolation()
		return
	if not Engine.is_editor_hint():
		moved.emit(is_open)
	if sound:
		Audio.play_at(self, sound, Vector3(0, 1, 0), 2.0)
	set_physics_process(true)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_pivot, "rotation:y", goal, duration).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN if angle == 0.0 else Tween.EASE_IN_OUT)


## A swinging leaf never pins the player against a wall: as long as it touches
## them it lets them through, and turns solid again once they are clear.
func _physics_process(_delta: float) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, HEIGHT, 0.16)
	q.shape = box
	q.transform = _pivot.global_transform * Transform3D(Basis.IDENTITY, Vector3(WIDTH * 0.5, HEIGHT * 0.5, 0))
	q.collision_mask = Kit.LAYER_PLAYER
	var touching := not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
	_body.collision_layer = 0 if touching else Kit.LAYER_WORLD
	if not touching and not (_tween and _tween.is_running()):
		set_physics_process(false)


## Thrown open from the other side.
func burst() -> void:
	swing(104.0, 0.14, "slam")


## Somebody tries the handle.
func rattle() -> void:
	Audio.play_at(self, "handle", Vector3(0.35, 1.05, 0), 2.0)
	var t := create_tween()
	for k in 5:
		for h in _handles:
			t.parallel().tween_property(h, "rotation:z", deg_to_rad(-34.0), 0.07)
		t.tween_interval(0.05)
		for h in _handles:
			t.parallel().tween_property(h, "rotation:z", 0.0, 0.1)
		t.tween_interval(0.08)


## True while a body at this point would be hit by the closing leaf.
func is_obstructed(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < WIDTH * 0.5 + 0.25 and local.z > -WIDTH - 0.25 and local.z < 0.3


func _build(tone: int, sealed: bool, style: Style) -> void:
	var tones: Array[Color] = [Color(0.2, 0.095, 0.045), Color(0.26, 0.15, 0.075), Color(0.13, 0.065, 0.04), Color(0.22, 0.12, 0.08)]
	var wood: Material = Kit.wood(tones[tone % 4], tone * 0.83)
	if style == Style.STEEL:
		wood = Kit.painted(Color(0.23, 0.26, 0.27), 0.28)
	elif style == Style.FIRE:
		wood = Kit.painted(Color(0.3, 0.31, 0.28), 0.3)
	var frame := Kit.painted(Color(0.12, 0.105, 0.09), 0.25)
	var brass := Kit.brass()
	var b := MeshBatch.new()
	var w := WIDTH * 0.5
	# Steel frame, wrapped around the wall edge.
	for s: float in [-1.0, 1.0]:
		b.box(frame, Vector3(s * (w + 0.03), HEIGHT * 0.5, -0.07), Vector3(0.06, HEIGHT, 0.18), 0.008)
		b.box(frame, Vector3(s * (w + 0.055), HEIGHT * 0.5 + 0.02, 0.012), Vector3(0.09, HEIGHT + 0.1, 0.024), 0.008)
	b.box(frame, Vector3(0, HEIGHT + 0.03, -0.07), Vector3(WIDTH + 0.12, 0.06, 0.18), 0.008)
	b.box(frame, Vector3(0, HEIGHT + 0.055, 0.012), Vector3(WIDTH + 0.2, 0.09, 0.024), 0.008)
	b.box(Kit.plain(Color(0.28, 0.27, 0.25), 0.5), Vector3(0, 0.006, -0.07), Vector3(WIDTH, 0.012, 0.19), 0.004)
	if not sealed:
		# The far side of the wall needs its own architrave.
		for s: float in [-1.0, 1.0]:
			b.box(frame, Vector3(s * (w + 0.055), HEIGHT * 0.5 + 0.02, -0.212), Vector3(0.09, HEIGHT + 0.1, 0.024), 0.008)
		b.box(frame, Vector3(0, HEIGHT + 0.055, -0.212), Vector3(WIDTH + 0.2, 0.09, 0.024), 0.008)
		b.box(frame, Vector3(0, HEIGHT + 0.03, -0.18), Vector3(WIDTH + 0.12, 0.06, 0.06))
	if sealed:
		b.box(Kit.plain(Color.BLACK, 1.0), Vector3(0, HEIGHT * 0.5, -0.19), Vector3(WIDTH + 0.1, HEIGHT + 0.1, 0.02))
	# Doorbell on the right-hand wall.
	if style == Style.FLAT:
		b.box(Kit.plain(Color(0.6, 0.57, 0.48), 0.5), Vector3(w + 0.21, 1.22, 0.009), Vector3(0.055, 0.085, 0.018), 0.005)
		b.cylinder(Kit.plain(Color(0.75, 0.72, 0.6), 0.4), Vector3(w + 0.21, 1.21, 0.016), Vector3(w + 0.21, 1.21, 0.023), 0.011)
	b.commit(self, "Frame")

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_pivot.position = Vector3(-w, 0, LEAF_Z)
	add_child(_pivot)
	b.box(wood, Vector3(w, HEIGHT * 0.5 + 0.007, 0), Vector3(WIDTH - 0.008, HEIGHT - 0.018, 0.05), 0.004)
	# Raised mouldings around three panels.
	for panel: Array in ([[0.42, 0.56], [1.1, 0.52], [1.72, 0.48]] if style == Style.FLAT else []):
		var y: float = panel[0]
		var ph: float = panel[1]
		for side: float in [-1.0, 1.0]:
			var pw := 0.64
			for z: float in [0.028, -0.028]:
				b.box(wood, Vector3(w + side * pw * 0.5, y, z), Vector3(0.03, ph, 0.016), 0.006)
				b.box(wood, Vector3(w, y + side * ph * 0.5, z), Vector3(pw + 0.03, 0.03, 0.016), 0.006)
		b.box(wood, Vector3(w, y, 0.026), Vector3(0.5, ph - 0.14, 0.012), 0.005)
	# Handle set, deadlock, peephole, hinges, kick plate.
	var hx := WIDTH - 0.075
	for z: float in [1.0, -1.0]:
		b.box(brass, Vector3(hx, 1.02, z * 0.029), Vector3(0.044, 0.24, 0.008), 0.003)
		b.cylinder(Kit.plain(Color(0.02, 0.02, 0.02)), Vector3(hx, 0.96, z * 0.03), Vector3(hx, 0.96, z * 0.0345), 0.009)
	if style == Style.FLAT:
		b.cylinder(brass, Vector3(hx, 1.38, 0.025), Vector3(hx, 1.38, 0.034), 0.027)
		b.cylinder(brass, Vector3(w, 1.53, 0.025), Vector3(w, 1.53, 0.037), 0.014)
		b.cylinder(Kit.plain(Color(0.01, 0.01, 0.012), 0.1), Vector3(w, 1.53, 0.037), Vector3(w, 1.53, 0.0385), 0.009)
		b.box(brass, Vector3(w, 1.655, 0.034), Vector3(0.17, 0.075, 0.008), 0.003)
	else:
		for z: float in [0.027, -0.027]:
			b.box(Kit.dark_steel(), Vector3(w, 0.14, z), Vector3(WIDTH - 0.06, 0.22, 0.004), 0.001)
	if style == Style.FIRE:
		for z: float in [1.0, -1.0]:
			b.cylinder(Kit.steel(), Vector3(0.1, 0.98, z * 0.075), Vector3(WIDTH - 0.14, 0.98, z * 0.075), 0.017)
			for x: float in [0.12, WIDTH - 0.16]:
				b.box(Kit.dark_steel(), Vector3(x, 0.98, z * 0.05), Vector3(0.045, 0.09, 0.06), 0.006)
	if style==Style.FLAT:
		for y: float in [0.925,1.115,1.448]:
			b.cylinder(brass,Vector3(hx,y,0.033),Vector3(hx,y,0.037),0.004,-1,8)
		for y: float in [0.17,1.86]:
			b.box(frame,Vector3(0.053,y,0.027),Vector3(0.084,0.115,0.004),0.001)
			for i in 3:
				b.cylinder(brass,Vector3(0.074,y-0.04+i*0.04,0.03),Vector3(0.074,y-0.04+i*0.04,0.033),0.006,-1,7)
	if style==Style.FLAT:
		b.box(brass,Vector3(hx-.04,1.36,-.033),Vector3(.144,.052,.012),.005)
		b.cylinder(brass,Vector3(hx-.068,1.36,-.048),Vector3(hx+.042,1.36,-.048),.011)
		for offset:float in [-.084,.008]:
			b.torus(brass,Vector3(hx+offset,1.36,-.048),Vector3.RIGHT,.014,.004,10,4)
		b.torus(brass,Vector3(w,1.53,.037),Vector3.BACK,.016,.003)
	b.commit(_pivot, "Leaf")
	for z: float in [1.0, -1.0]:
		var handle := Node3D.new()
		handle.position = Vector3(hx, 1.06, 0)
		_pivot.add_child(handle)
		b.cylinder(brass, Vector3(0, 0, z * 0.03), Vector3(0, 0, z * 0.075), 0.01)
		b.cylinder(brass, Vector3(0.006, 0, z * 0.072), Vector3(-0.125, -0.005, z * 0.072), 0.0105, 0.008)
		b.commit(handle, "Handle")
		_handles.append(handle)
	_number = Kit.label(_pivot, "", Vector3(w, 1.655, 0.0395), 0.042, Color(0.035, 0.025, 0.015))

	var body := AnimatableBody3D.new()
	body.name = "LeafBody"
	body.sync_to_physics = false
	body.collision_layer = Kit.LAYER_WORLD
	body.collision_mask = 0
	body.set_meta(&"door", self)
	_body = body
	_pivot.add_child(body)
	Kit.collider(body, Vector3(w, HEIGHT * 0.5, 0), Vector3(WIDTH, HEIGHT, 0.06))
	interact = Interactable.create(self, "Interact", "PROMPT_DOOR", Vector3(0, 1.1, -0.07), Vector3(WIDTH, 2.0, 0.22))

	_under = Kit.emissive(Color(1.0, 0.62, 0.26), 0.0)
	b.box(_under, Vector3(0, 0.014, LEAF_Z + 0.024), Vector3(WIDTH - 0.02, 0.011, 0.004))
	b.commit(self, "UnderGlow", false)
	_under_light = OmniLight3D.new()
	_under_light.position = Vector3(0, 0.05, 0.06)
	_under_light.light_color = Color(1.0, 0.62, 0.26)
	_under_light.light_energy = 0.35
	_under_light.omni_range = 1.1
	_under_light.visible = false
	add_child(_under_light)
	for s: float in [-0.13, 0.12]:
		b.box(Kit.plain(Color.BLACK, 1.0), Vector3(s, 0.014, LEAF_Z + 0.029), Vector3(0.11, 0.014, 0.005))
	_feet = b.commit(self, "Feet", false)
	_feet.visible = false
