@tool
class_name Stairs
extends Place
## The service stairs behind floor 13. Deliberately short and impossible: two
## four-storey shafts joined by passages that cannot fit inside the building.
## Origin is the top landing, just behind the service door.

const STOREY := 2.7
const STEPS := 8
const RUN := 0.3
const LAND := 1.5
const MID := LAND + STEPS * RUN
const DEPTH := MID + 1.4
const WIDE := 1.35
const EYE := 0.25
const LABELS: Array[Array] = [["12", "11", "12", "11"], ["13", "13", "13", ""]]
## Origin of the second shaft (turned by 180 degrees).
const SECOND := Vector3(7.25, -STOREY * 4.0, -30.4)
const BOTTOM := -STOREY * 8.0
const EXIT := Vector3(-0.25, BOTTOM, -4.2)

var lamps: Array[CeilingLamp] = []
var exit_door: ApartmentDoor

var _b := MeshBatch.new()


func _ready() -> void:
	_shaft(Vector3.ZERO, 0.0, 0)
	_shaft(SECOND, PI, 1)
	var walls := Kit.static_body(self, "PassageWalls")
	var floors := Kit.static_body(self, "PassageFloor", "tile")
	var plan := Plan.new(_b, walls, floors, Kit.wall(), Kit.concrete(), Kit.concrete())
	plan.height = 2.3
	plan.cell = 2.0
	plan.skirting = false
	var gap := 1.1
	plan.y = SECOND.y
	plan.build([Rect2(-0.75, -16.2, 1.5, 16.0), Rect2(0.75, -16.2, 5.75, 1.5), Rect2(6.5, -30.2, 1.5, 15.5)],
		[[0, -0.2, 0.0, gap, 2.1], [0, -30.2, 7.25, gap, 2.1]])
	plan.y = BOTTOM
	plan.build([Rect2(6.5, -30.2, 1.5, 14.0), Rect2(0.5, -17.7, 6.0, 1.5), Rect2(-1.0, -17.7, 1.5, 13.5)],
		[[0, -30.2, 7.25, gap, 2.1], [0, -4.2, -0.25, ApartmentDoor.WIDTH + 0.1, ApartmentDoor.HEIGHT + 0.05]])
	plan.build([Rect2(-1.0, -4.0, 1.5, 1.6)], [[0, -4.0, -0.25, ApartmentDoor.WIDTH + 0.1, ApartmentDoor.HEIGHT + 0.05]])
	# Fallen pipework to crawl under in the last passage.
	var props := Kit.static_body(self, "Debris", "metal")
	var rust := Kit.painted(Color(0.3, 0.16, 0.09), 0.8)
	_b.box(Kit.painted(Color(0.24, 0.25, 0.24), 0.6), Vector3(3.4, BOTTOM + 1.74, -16.95), Vector3(1.8, 1.14, 1.49), 0.03)
	Kit.collider(props, Vector3(3.4, BOTTOM + 1.8, -16.95), Vector3(1.8, 1.3, 1.5))
	for z: float in [-17.4, -16.9, -16.5]:
		_b.cylinder(rust, Vector3(2.2, BOTTOM + 1.3, z), Vector3(4.7, BOTTOM + 1.2, z + 0.1), 0.045)
	for run: Array in [[0.6, -16.0, -0.3, SECOND.y], [7.85, -30.0, -16.3, SECOND.y], [6.65, -30.0, -16.3, BOTTOM], [-0.88, -16.0, -4.4, BOTTOM]]:
		_b.cylinder(rust, Vector3(run[0], run[3] + 2.1, run[1]), Vector3(run[0], run[3] + 2.1, run[2]), 0.05, -1.0, 12, false)
	_b.commit(self, "Passages")
	for at: Array in [[Vector3(0, SECOND.y, -5), 0.0], [Vector3(0, SECOND.y, -12.5), 0.0], [Vector3(4, SECOND.y, -15.45), 90.0], [Vector3(7.25, SECOND.y, -23), 0.0],
		[Vector3(7.25, BOTTOM, -23), 0.0], [Vector3(1.4, BOTTOM, -16.95), 90.0], [Vector3(-0.25, BOTTOM, -9), 0.0]]:
		_lamp(at[0] + Vector3(0, 2.3, 0), at[1])
	exit_door = ApartmentDoor.create(self, "final_exit", EXIT, 180.0, 0, false, ApartmentDoor.Style.FIRE)
	if Engine.is_editor_hint():
		return
	exit_door.interact.prompt = "PROMPT_EXIT"
	exit_door.interact.interacted.connect(used.emit.bind(&"final_exit"))
	items["final_exit"] = exit_door.interact
	for i in 4:
		zone("s1_%d" % i, Vector3(0, -STOREY * i - 0.2, 4.6), Vector3(2.6, 2.2, 1.3))
		zone("s2_%d" % i, SECOND + Vector3(0, -STOREY * i - 0.2, -4.6), Vector3(2.6, 2.2, 1.3))
	zone("h1", Vector3(0, SECOND.y + 1.1, -2.0), Vector3(1.4, 2.0, 1.0))
	zone("h1_mid", Vector3(3.5, SECOND.y + 1.1, -15.45), Vector3(1.0, 2.0, 1.4))
	zone("h1_end", Vector3(7.25, SECOND.y + 1.1, -27.0), Vector3(1.4, 2.0, 1.0))
	zone("h2", Vector3(7.25, BOTTOM + 1.1, -27.0), Vector3(1.4, 2.0, 1.0))
	zone("h2_mid", Vector3(0.0, BOTTOM + 1.1, -15.0), Vector3(1.4, 2.0, 1.0))
	zone("out", Vector3(-0.25, BOTTOM + 1.1, -3.3), Vector3(1.4, 2.0, 1.0))


func set_lamps(mode: CeilingLamp.Mode) -> void:
	for l in lamps:
		l.set_mode(mode)


func _lamp(at: Vector3, yaw: float) -> void:
	var l := CeilingLamp.new()
	l.cheap = true
	l.position = at
	l.rotation_degrees.y = yaw
	add_child(l)
	lamps.append(l)


func _shaft(origin: Vector3, yaw: float, index: int) -> void:
	var n := Node3D.new()
	n.name = "Shaft%d" % index
	n.position = origin
	n.rotation.y = yaw
	add_child(n)
	var labels: Array = LABELS[index]
	var count := labels.size()
	var concrete := Kit.concrete()
	var rail := Kit.painted(Color(0.16, 0.17, 0.16), 0.55)
	var walls := Kit.static_body(n, "ShaftWalls")
	var floors := Kit.static_body(n, "ShaftFloor", "metal")
	var low := -STOREY * count
	# Shaft walls, floor and ceiling. Openings at the top and bottom of z 0.
	for s: float in [-1.0, 1.0]:
		_slab(walls, Vector3(s * (WIDE + 0.05), (STOREY + low) * 0.5, DEPTH * 0.5), Vector3(0.1, STOREY - low, DEPTH + 0.2))
	_slab(walls, Vector3(0, (STOREY + low) * 0.5, DEPTH + 0.05), Vector3(WIDE * 2, STOREY - low, 0.1))
	for s: float in [-1.0, 1.0]:
		_slab(walls, Vector3(s * 0.95, (STOREY + low) * 0.5, -0.05), Vector3(0.8, STOREY - low, 0.1))
	_slab(walls, Vector3(0, (STOREY + 2.1) * 0.5, -0.05), Vector3(1.1, STOREY - 2.1, 0.1))
	_slab(walls, Vector3(0, (low + 2.1) * 0.5, -0.05), Vector3(1.1, -low - 2.1, 0.1))
	_slab(walls, Vector3(0, STOREY + 0.1, DEPTH * 0.5), Vector3(WIDE * 2, 0.2, DEPTH))
	_slab(floors, Vector3(0, low - 0.1, DEPTH * 0.5), Vector3(WIDE * 2, 0.2, DEPTH))
	# Thin floor under the doorways.
	for y: float in [0.0, low]:
		_slab(floors, Vector3(0, y - 0.1, -0.12), Vector3(1.1, 0.2, 0.26))
	var rise := STOREY * 0.5 / STEPS
	var angle := atan2(STOREY * 0.5, STEPS * RUN)
	var length := Vector2(STOREY * 0.5, STEPS * RUN).length()
	var tape := Kit.emissive(Color(0.38,0.78,0.55),0.47)
	for k in count:
		var y := -STOREY * k
		_slab(floors, Vector3(0, y - 0.08, LAND * 0.5), Vector3(WIDE * 2, 0.16, LAND))
		_slab(floors, Vector3(0, y - STOREY * 0.5 - 0.08, (MID + DEPTH) * 0.5), Vector3(WIDE * 2, 0.16, DEPTH - MID))
		for flight in 2:
			var side := -1.0 if flight == 0 else 1.0
			var x := side * (WIDE + EYE) * 0.5
			var top := y - STOREY * 0.5 * flight
			var dir := 1.0 if flight == 0 else -1.0
			var from := LAND if flight == 0 else MID
			for i in STEPS:
				var at := Vector3(x, top - rise * (i + 1) - 0.07, from + dir * RUN * (i + 0.5))
				_b.box(rail, at + Vector3(0,.071,-dir*RUN*.22),Vector3(WIDE-EYE,.003,.009))
				_b.box(concrete, at, Vector3(WIDE - EYE, 0.14, RUN + 0.02), 0.006)
				if i == 0 or i == STEPS - 1:
					_b.box(tape, at + Vector3(0,0.072,-dir*0.086), Vector3(0.68,0.003,0.021))
				_b.box(rail, at + Vector3(0, 0.0715, -dir * RUN * 0.44), Vector3(WIDE - EYE, 0.003, 0.035))
			var turn := Basis(Vector3.RIGHT, dir * angle)
			var mid := Vector3(x, top - STOREY * 0.25, (LAND + MID) * 0.5)
			var ramp := Kit.collider(floors, mid + turn * Vector3(0, -0.17, 0), Vector3(WIDE - EYE, 0.2, length + 0.1))
			ramp.basis = turn
			var edge := Vector3(side * EYE, mid.y, mid.z)
			var guard := Kit.collider(walls, edge + Vector3(0, 0.5, 0), Vector3(0.05, 1.0, length))
			guard.basis = turn
			for h: float in [0.45, 0.92]:
				_b.cylinder(rail, edge + turn * Vector3(0, 0, -length * 0.5) + Vector3(0, h, 0), edge + turn * Vector3(0, 0, length * 0.5) + Vector3(0, h, 0), 0.02)
			for i in 4:
				var p := edge + turn * Vector3(0, 0, lerpf(-length * 0.5, length * 0.5, i / 3.0))
				_b.cylinder(rail, p, p + Vector3(0, 0.92, 0), 0.016)
		# Close the eye of the stairs at both landings.
		for e: Array in [[y, LAND], [y - STOREY * 0.5, MID]]:
			_b.cylinder(rail, Vector3(-EYE, e[0] + 0.92, e[1]), Vector3(EYE, e[0] + 0.92, e[1]), 0.02)
			Kit.collider(walls, Vector3(0, e[0] + 0.5, e[1]), Vector3(EYE * 2, 1.0, 0.05))
		if labels[k]:
			Kit.label(n, labels[k], Vector3(0, y - STOREY * 0.5 + 1.55, DEPTH - 0.012), 0.5, Color(0.3, 0.05, 0.035)).rotation.y = PI
		elif not Engine.is_editor_hint():
			# Where a number should be there is only a cleaner patch.
			_b.box(Kit.plain(Color(0.2, 0.2, 0.19), 0.95), Vector3(0, y - STOREY * 0.5 + 1.55, DEPTH - 0.006), Vector3(0.6, 0.6, 0.004))
		var lamp_at := n.transform * Vector3(0, y - STOREY * 0.5 + STOREY - 0.17, (MID + DEPTH) * 0.5)
		_lamp(lamp_at, 90.0)
	_b.commit(n, "Shaft")


func _slab(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	_b.box(Kit.concrete(), center, size)
	Kit.collider(body, center, size)
