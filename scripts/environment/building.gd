@tool
class_name Building
extends Place
## Builds floor 13. Geometry is generated so the level has no external assets;
## it also previews in the editor. Rooms off the corridor are in rooms.gd.
##   main corridor  x -1.3..1.3, z 0 (lift) .. 22 (service exit)
##   side corridor  x 1.3..8.5, z 19.4..22 (security on its north side,
##                  maintenance room at the far end)

const HALF := 1.3
const LENGTH := 22.0
const SIDE_Z := 19.4
const SIDE_X := 8.5
const HEIGHT := 2.7

## slot: [position, yaw, wood tone, sealed, style]
const DOORS := {
	"a1": [Vector3(-HALF, 0, 15.2), 90.0, 3, false, 0],
	"a2": [Vector3(HALF, 0, 11.6), -90.0, 0, false, 0],
	"a3": [Vector3(-HALF, 0, 8.2), 90.0, 2, false, 0],
	"a4": [Vector3(HALF, 0, 5.0), -90.0, 1, false, 0],
	"security": [Vector3(5.6, 0, SIDE_Z), 0.0, 0, false, 1],
	"maintenance": [Vector3(SIDE_X, 0, 20.7), -90.0, 0, false, 1],
	"security_back": [Vector3(7.81, 0, 16.0), 90.0, 0, false, 1],
	"maintenance_back": [Vector3(13.1, 0, 20.7), 90.0, 0, false, 1],
	"passage_1": [Vector3(11.75, 0, 8.1), 180.0, 0, false, 1],
	"passage_2": [Vector3(18.35, 0, 12.1), 180.0, 0, false, 1],
	"service": [Vector3(0, 0, LENGTH), 180.0, 0, false, 2],
}
const FLATS: Array[String] = ["a1", "a2", "a3", "a4"]
const LAMPS: Array[Vector3] = [
	Vector3(0, HEIGHT, 2.3), Vector3(0, HEIGHT, 6.8), Vector3(0, HEIGHT, 11.3), Vector3(0, HEIGHT, 15.8),
	Vector3(0, HEIGHT, 20.4), Vector3(3.2, HEIGHT, 20.7), Vector3(7.2, HEIGHT, 20.7)]

var doors: Dictionary[String, ApartmentDoor] = {}
var lamps: Array[CeilingLamp] = []
var clock: SegmentDisplay
var rooms: Rooms
var emergency: Array[OmniLight3D] = []

var _exit_panel: StandardMaterial3D
var _exit_light: OmniLight3D
var _exit_text: Label3D
var _notice_title: Label3D
var _shoes: Array[Node3D] = []
var _plugs: Dictionary[String, MeshInstance3D] = {}
var _emergency_mat: StandardMaterial3D
var _parcel: Node3D
var _old_bag: Node3D
var _probes: Array[ReflectionProbe] = []


func _ready() -> void:
	_build_structure()
	_build_services()
	_service_run()
	_build_props()
	rooms = Rooms.new()
	rooms.name = "Rooms"
	add_child(rooms)
	rooms.build(self)
	for slot: String in DOORS:
		var d: Array = DOORS[slot]
		doors[slot] = ApartmentDoor.create(rooms.service if slot.contains("_") or slot == "maintenance" else self, slot, d[0], d[1], d[2], d[3], d[4])
		if slot in FLATS:
			doors[slot].set_number("13%02d" % slot.substr(1).to_int())
		doors[slot].interact.interacted.connect(used.emit.bind(StringName(slot)))
		items[slot] = doors[slot].interact
	for i in LAMPS.size():
		var lamp := CeilingLamp.new()
		lamp.position = LAMPS[i]
		lamp.keeps_shadow = i % 2 == 0
		if i >= 5:
			lamp.rotation_degrees.y = 90
		add_child(lamp)
		lamps.append(lamp)
	_build_probes()
	if not Engine.is_editor_hint():
		_build_zones()
		_build_ambient_sources()


# --- State, driven by loop data and horror events ---------------------------

func set_lamp_look(color: Color, energy: float) -> void:
	for l in lamps:
		l.set_look(color, energy)


func set_exit_sign(color: Color, energy: float, text := "SIGN_SERVICE") -> void:
	_exit_panel.emission = color
	_exit_panel.emission_energy_multiplier = energy * 0.45
	_exit_light.light_color = color
	_exit_light.light_energy = energy * 0.55
	_exit_text.text = text


func set_notice(title_key: String) -> void:
	_notice_title.text = title_key


## Battery bulkheads that stay on when the mains fail.
func set_emergency(on: bool) -> void:
	_emergency_mat.emission_energy_multiplier = 2.4 if on else 0.0
	for l in emergency:
		l.visible = on


## The courier's parcel on the mat outside 1301.
func set_parcel(on: bool) -> void:
	_parcel.visible = on


func set_old_bag(on: bool) -> void:
	_old_bag.visible = on


## Replaces a door with bare wall.
func set_door_gone(slot: String, gone: bool) -> void:
	doors[slot].visible = not gone
	doors[slot].process_mode = Node.PROCESS_MODE_DISABLED if gone else Node.PROCESS_MODE_INHERIT
	_plugs[slot].visible = gone
	(_plugs[slot].get_child(0) as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT if gone else Node.PROCESS_MODE_DISABLED


func set_warp(value: float) -> void:
	Kit.wall().set_shader_parameter(&"warp", value)


## layout: "normal", "turned" (toes against the door) or "procession".
func set_shoes(layout: String) -> void:
	for i in _shoes.size():
		var pair := _shoes[i]
		var home: Transform3D = pair.get_meta(&"home")
		match layout:
			"turned":
				pair.transform = home * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
			"procession":
				# Every pair on the floor now walks towards the lift.
				pair.position = Vector3(-0.28 + 0.56 * (i % 2), 0, 3.4 + i * 3.6)
				pair.rotation = Vector3(0, PI, 0)
			_:
				pair.transform = home


## Reflections are captured once, so they are faded with the lights.
func set_reflections(level: float, time := 0.0) -> void:
	for p in _probes:
		if time <= 0.0:
			p.intensity = level
		else:
			create_tween().tween_property(p, "intensity", level, time)


# --- Construction -----------------------------------------------------------

func _build_structure() -> void:
	var b := MeshBatch.new()
	var concrete := Kit.concrete()
	var plan := Plan.new(b, Kit.static_body(self, "WallBody"), Kit.static_body(self, "FloorBody", "tile"), Kit.wall(), Kit.floor_tile(), concrete)
	plan.cell = 0.45
	var gap := ApartmentDoor.WIDTH + 0.1
	var top := ApartmentDoor.HEIGHT + 0.05
	var cuts := [[0, 0.0, 0.0, Elevator.OPENING_HALF * 2 + 0.2, Elevator.DOOR_HEIGHT + 0.1], [0, LENGTH, 0.0, gap, top], [0, SIDE_Z, 5.6, gap, top]]
	for slot in FLATS:
		cuts.append([2, DOORS[slot][0].x, DOORS[slot][0].z, gap, top])
	# The end wall of the side corridor belongs to rooms.gd, which can remove it.
	plan.build([Rect2(-HALF, 0, HALF * 2, LENGTH), Rect2(HALF, SIDE_Z, SIDE_X - HALF, LENGTH - SIDE_Z)], cuts, [Rect2(SIDE_X, SIDE_Z, 5, LENGTH - SIDE_Z)])
	# Ceiling beams give the corridor rhythm and break up the light.
	for z: float in [4.55, 9.05, 13.55, 18.05]:
		b.box(concrete, Vector3(0, HEIGHT - 0.09, z), Vector3(HALF * 2, 0.2, 0.26), 0.012)
	b.box(concrete, Vector3(1.43, HEIGHT - 0.09, 20.7), Vector3(0.26, 0.2, LENGTH - SIDE_Z), 0.012)
	b.commit(self, "Structure")
	# Wall plugs used when doors disappear.
	for slot in FLATS:
		var d: Vector3 = DOORS[slot][0]
		var inward := signf(-d.x)
		b.panel(Kit.wall(), Vector3(d.x + inward * 0.03, 0, d.z - 0.7), Vector3(0, 0, 1.4), Vector3(0, 2.3, 0), Vector3(inward, 0, 0), 0.35)
		var plug := b.commit(self, "Plug_" + slot)
		var body := Kit.static_body(plug, "PlugBody")
		Kit.collider(body, Vector3(d.x - inward * 0.05, 1.1, d.z), Vector3(0.16, 2.2, 1.3))
		_plugs[slot] = plug
		plug.visible = false
		body.process_mode = Node.PROCESS_MODE_DISABLED


func _build_services() -> void:
	var b := MeshBatch.new()
	var pipe := Kit.painted(Color(0.27, 0.25, 0.21), 0.42)
	var red := Kit.painted(Color(0.27, 0.035, 0.025), 0.3)
	var grey := Kit.painted(Color(0.3, 0.31, 0.3), 0.2)
	var dark := Kit.plain(Color(0.015, 0.015, 0.015), 0.9)
	var steel := Kit.dark_steel()
	# Heating and sprinkler lines, west ceiling corner.
	for p: Array in [[pipe, -1.2, 2.45, 0.042], [pipe, -1.22, 2.33, 0.026], [red, -1.06, 2.5, 0.03]]:
		b.cylinder(p[0], Vector3(p[1], p[2], 0.02), Vector3(p[1], p[2], LENGTH - 0.02), p[3], -1.0, 14, false)
		for z: float in [3.1, 8.2, 12.6, 17.2]:
			b.cylinder(p[0], Vector3(p[1], p[2], z), Vector3(p[1], p[2], z + 0.09), p[3] * 1.35)
	for z: float in [1.2, 5.6, 10.6, 15.6, 20.6]:
		b.box(steel, Vector3(-1.17, 2.55, z), Vector3(0.28, 0.012, 0.03))
		for x: float in [-1.265, -1.145, -1.02]:
			b.box(steel, Vector3(x, 2.45, z), Vector3(0.008, 0.2, 0.026))
	# A riser drops to the floor beside d5, with a valve.
	b.cylinder(pipe, Vector3(-1.24, 0, 12.6), Vector3(-1.24, 2.45, 12.6), 0.03)
	b.cylinder(red, Vector3(-1.19, 1.15, 12.6), Vector3(-1.165, 1.15, 12.6), 0.055)
	b.cylinder(steel, Vector3(-1.24, 1.15, 12.6), Vector3(-1.15, 1.15, 12.6), 0.011)
	# Cable trunking and junction boxes, east side.
	b.box(grey, Vector3(1.265, 2.42, SIDE_Z * 0.5), Vector3(0.07, 0.06, SIDE_Z - 0.1), 0.006)
	for z: float in [2.9, 8.8, 13.9, 18.4]:
		b.box(grey, Vector3(1.255, 2.3, z), Vector3(0.07, 0.13, 0.13), 0.008)
		b.cylinder(dark, Vector3(1.265, 2.24, z), Vector3(1.265, 1.42, z), 0.007)
		b.box(Kit.plain(Color(0.5, 0.48, 0.41), 0.55), Vector3(1.29, 1.34, z), Vector3(0.022, 0.085, 0.085), 0.005)
		b.box(Kit.plain(Color(0.42, 0.4, 0.34), 0.45), Vector3(1.277, 1.34, z), Vector3(0.01, 0.05, 0.04), 0.003)
	# Wall grilles, and an open duct run in the side corridor.
	for v: Array in [[-1.29, 6.0, 1.0], [1.29, 14.2, -1.0], [-1.29, 17.8, 1.0]]:
		_grille(b, Vector3(v[0], 2.02, v[1]), v[2])
	# Meter cabinet in the corridor, breaker cabinet at the far end.
	_cabinet(b, Vector3(1.3, 1.45, 9.1), -90.0, Vector3(0.62, 0.8, 0.13), grey)
	b.commit(self, "Services")

	# Battery-backed emergency bulkheads.
	_emergency_mat = Kit.emissive(Color(1.0, 0.42, 0.1), 0.0, Color(0.3, 0.2, 0.12))
	for at: Vector3 in [Vector3(1.24, 2.1, 3.2), Vector3(-1.24, 2.1, 10.6), Vector3(1.24, 2.1, 17.9), Vector3(6.9, 2.1, SIDE_Z + 0.06)]:
		var side := Vector3(0, 0, 1) if at.x > 2.0 else Vector3(-signf(at.x), 0, 0)
		b.box(_emergency_mat, at, Vector3(0.05, 0.1, 0.2) if at.x < 2.0 else Vector3(0.2, 0.1, 0.05), 0.015)
		var l := OmniLight3D.new()
		l.position = at + side * 0.2
		l.light_color = Color(1.0, 0.42, 0.12)
		l.light_energy = 0.4
		l.omni_range = 5.0
		l.visible = false
		add_child(l)
		emergency.append(l)
	b.commit(self, "Emergency", false)


func _grille(b: MeshBatch, pos: Vector3, side: float) -> void:
	var frame := Kit.painted(Color(0.33, 0.32, 0.28), 0.35)
	b.box(Kit.plain(Color(0.004, 0.004, 0.004), 1.0), pos, Vector3(0.012, 0.24, 0.4))
	for e: float in [-1.0, 1.0]:
		b.box(frame, pos + Vector3(side * 0.01, e * 0.125, 0), Vector3(0.022, 0.025, 0.45), 0.004)
		b.box(frame, pos + Vector3(side * 0.01, 0, e * 0.212), Vector3(0.022, 0.27, 0.025), 0.004)
	for i in 8:
		b.box(frame, pos + Vector3(side * 0.008, -0.1 + i * 0.029, 0), Vector3(0.022, 0.004, 0.4), 0.0, Basis(Vector3.BACK, side * -0.6))


func _cabinet(b: MeshBatch, pos: Vector3, yaw: float, size: Vector3, mat: Material) -> void:
	var r := Basis(Vector3.UP, deg_to_rad(yaw))
	var at := func(v: Vector3) -> Vector3: return pos + r * v
	b.box(mat, at.call(Vector3(0, 0, size.z * 0.5)), size, 0.008, r)
	b.box(mat, at.call(Vector3(0, 0, size.z + 0.006)), Vector3(size.x - 0.04, size.y - 0.04, 0.016), 0.005, r)
	for y: float in [-0.35, 0.35]:
		b.cylinder(Kit.dark_steel(), at.call(Vector3(-size.x * 0.5 + 0.02, y * size.y - 0.04, size.z + 0.016)), at.call(Vector3(-size.x * 0.5 + 0.02, y * size.y + 0.04, size.z + 0.016)), 0.009)
	b.box(Kit.dark_steel(), at.call(Vector3(size.x * 0.5 - 0.06, -0.1, size.z + 0.018)), Vector3(0.025, 0.09, 0.014), 0.004, r)
	# High-voltage warning plate.
	b.box(Kit.plain(Color(0.62, 0.46, 0.04), 0.55), at.call(Vector3(0, size.y * 0.26, size.z + 0.0155)), Vector3(0.15, 0.13, 0.004), 0.0, r)
	var bolt := Kit.plain(Color(0.02, 0.02, 0.02), 0.6)
	for k: Array in [[0.012, 0.024, -0.5], [0.0, 0.0, 1.1], [-0.012, -0.024, -0.5]]:
		b.box(bolt, at.call(Vector3(k[0], size.y * 0.26 + k[1], size.z + 0.018)), Vector3(0.011, 0.05, 0.003), 0.0, r * Basis(Vector3.BACK, k[2]))


func _build_props() -> void:
	var b := MeshBatch.new()
	var mats: Array[Color] = [Color(0.07, 0.065, 0.055), Color(0.13, 0.06, 0.035), Color(0.05, 0.07, 0.06), Color(0.1, 0.09, 0.07)]
	var shoe_colors: Array[Color] = [Color(0.03, 0.022, 0.018), Color(0.1, 0.035, 0.02), Color(0.05, 0.05, 0.055), Color(0.14, 0.13, 0.12)]
	var shoe: Mesh = load("res://assets/meshes/shoe.res")
	var i := 0
	for slot in FLATS:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(DOORS[slot][1])), DOORS[slot][0])
		b.box(Kit.plain(mats[i % 4], 1.0), xf * Vector3(0, 0.007, 0.34), Vector3(0.66, 0.014, 0.4), 0.005, xf.basis)
		if slot != "a1":
			var pair := Node3D.new()
			# Toes point into the corridor, the way people leave them.
			pair.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0.62 if i % 2 else -0.62, 0, 0.22))
			pair.set_meta(&"home", pair.transform)
			add_child(pair)
			for s: float in [-1.0, 1.0]:
				var mi := MeshInstance3D.new()
				mi.mesh = shoe
				mi.material_override = Kit.plain(shoe_colors[i % 4], 0.5)
				mi.position = Vector3(s * 0.058, 0, s * 0.012)
				mi.rotation.y = s * 0.07
				mi.scale = Vector3.ONE * (0.82 if slot == "a3" else 1.0)
				pair.add_child(mi)
			_shoes.append(pair)
		i += 1
	# Notice board beside the lift.
	var board := Vector3(-1.295, 1.5, 2.0)
	b.box(Kit.plain(Color(0.27, 0.17, 0.085), 1.0), board, Vector3(0.016, 0.68, 0.96))
	var rim := Kit.wood(Color(0.14, 0.08, 0.04), 1.4)
	for e: float in [-1.0, 1.0]:
		b.box(rim, board + Vector3(0.008, e * 0.35, 0), Vector3(0.032, 0.035, 1.03), 0.006)
		b.box(rim, board + Vector3(0.008, 0, e * 0.497), Vector3(0.032, 0.7, 0.035), 0.006)
	for p: Array in [[0.0, 0.05, 0.3, 0.42, 0.02], [-0.3, 0.12, 0.2, 0.26, -0.05], [0.31, -0.1, 0.21, 0.28, 0.06], [-0.31, -0.18, 0.17, 0.13, 0.1], [0.3, 0.2, 0.15, 0.17, -0.08]]:
		b.box(Kit.plain(Color(0.6, 0.57, 0.46) if p[0] == 0.0 else Color(0.48, 0.44, 0.33), 0.95), board + Vector3(0.0095, p[1], -p[0]), Vector3(0.002, p[3], p[2]), 0.0, Basis(Vector3.RIGHT, p[4]))
		b.sphere(Kit.plain(Color(0.45, 0.03, 0.02), 0.35), board + Vector3(0.014, p[1] + p[3] * 0.42, -p[0]), 0.008, Vector3.ONE, 5, 8)
		for k in int(p[3] / 0.03) - 4:
			b.box(Kit.plain(Color(0.16, 0.15, 0.13), 1.0), board + Vector3(0.0108, p[1] + p[3] * 0.18 - k * 0.026, -p[0] + 0.01 * (k % 3)), Vector3(0.0008, 0.005, p[2] * (0.78 - 0.12 * (k % 2))), 0.0, Basis(Vector3.RIGHT, p[4]))
	_notice_title = Kit.label(self, "NOTICE_1_TITLE", board + Vector3(0.0115, 0.2, 0), 0.026, Color(0.1, 0.02, 0.02))
	_notice_title.rotation_degrees.y = 90
	# Extinguisher, bucket and waste bags.
	var red := Kit.painted(Color(0.36, 0.03, 0.02), 0.12)
	var ext := Vector3(1.17, 0.62, 3.6)
	b.cylinder(red, ext, ext + Vector3(0, 0.44, 0), 0.078, -1.0, 20)
	b.sphere(red, ext + Vector3(0, 0.44, 0), 0.078, Vector3(1, 0.6, 1))
	b.cylinder(Kit.dark_steel(), ext + Vector3(0, 0.46, 0), ext + Vector3(0, 0.56, 0), 0.02)
	b.box(Kit.plain(Color(0.02, 0.02, 0.02), 0.5), ext + Vector3(-0.03, 0.56, 0), Vector3(0.13, 0.02, 0.025), 0.005)
	b.cylinder(Kit.plain(Color(0.02, 0.02, 0.02), 0.6), ext + Vector3(-0.05, 0.5, 0.03), ext + Vector3(-0.07, 0.12, 0.05), 0.012)
	b.box(Kit.plain(Color(0.55, 0.53, 0.46), 0.7), ext + Vector3(-0.0775, 0.24, 0), Vector3(0.004, 0.16, 0.08))
	b.box(Kit.dark_steel(), ext + Vector3(0.09, 0.3, 0), Vector3(0.03, 0.05, 0.14))
	for s: Array in [[Vector3(8.15, 0.2, 21.65), 0.22], [Vector3(7.8, 0.16, 21.72), 0.18]]:
		b.sphere(Kit.plain(Color(0.012, 0.012, 0.014), 0.28), s[0], s[1], Vector3(1.0, 0.92, 1.0), 9, 13)
		b.cylinder(Kit.plain(Color(0.012, 0.012, 0.014), 0.28), s[0] + Vector3(0, s[1] * 0.85, 0), s[0] + Vector3(0.02, s[1] * 1.35, 0), 0.03, 0.055, 9)
	b.commit(self, "Props")
	Kit.collider(Kit.static_body(self, "ExtinguisherBody", "metal"), Vector3(1.2, 0.85, 3.6), Vector3(0.18, 0.6, 0.18))
	# The delivery, and the bag somebody else left behind.
	_parcel = Node3D.new()
	_parcel.position = Vector3(-0.96, 0.014, 15.2)
	_parcel.rotation_degrees.y = 12
	add_child(_parcel)
	Kit.build_parcel(b)
	b.commit(_parcel, "Parcel")
	_old_bag = Node3D.new()
	_old_bag.position = Vector3(-1.02, 0, 14.35)
	_old_bag.rotation_degrees = Vector3(0, 70, 0)
	add_child(_old_bag)
	Kit.build_courier_bag(b)
	b.commit(_old_bag, "OldBag")
	_parcel.visible = false
	_old_bag.visible = false

	# Illuminated exit sign.
	_exit_panel = Kit.emissive(Color(0.05, 0.75, 0.25), 0.45, Color(0.02, 0.1, 0.04))
	b.box(Kit.plain(Color(0.2, 0.2, 0.19), 0.5), Vector3(0, 2.34, LENGTH - 0.07), Vector3(0.74, 0.22, 0.14), 0.01)
	b.box(_exit_panel, Vector3(0, 2.34, LENGTH - 0.1415), Vector3(0.7, 0.18, 0.004))
	b.commit(self, "ExitSign", false)
	_exit_text = Kit.label(self, "SIGN_SERVICE", Vector3(0, 2.34, LENGTH - 0.145), 0.068, Color(0.9, 1.0, 0.92), false)
	_exit_text.rotation_degrees.y = 180
	_exit_light = OmniLight3D.new()
	_exit_light.position = Vector3(0, 2.2, LENGTH - 0.35)
	_exit_light.light_energy = 0.8
	_exit_light.omni_range = 4.0
	_exit_light.light_volumetric_fog_energy = 1.6
	add_child(_exit_light)
	set_exit_sign(Color(0.05, 0.75, 0.25), 0.0)
	# The clock above the board never moves on.
	clock = SegmentDisplay.create(self, Vector3(-1.285, 2.06, 2.0), 0.1, 4, Color(1.0, 0.03, 0.01), true)
	clock.rotation_degrees.y = 90
	clock.text = "0313"
	if Engine.is_editor_hint():
		return
	item("notice", "PROMPT_READ", Vector3(-1.27, 1.5, 2.0), Vector3(0.06, 0.75, 1.0))


func _build_probes() -> void:
	for p: Array in [
		[Vector3(0, 1.4, 5.5), Vector3(2.6, 2.7, 11.0)], [Vector3(0, 1.4, 16.5), Vector3(2.6, 2.7, 11.0)],
		[Vector3(6.4, 1.4, 20.7), Vector3(4.2, 2.7, 2.6)]]:
		var probe := ReflectionProbe.new()
		probe.position = p[0]
		probe.size = p[1]
		probe.interior = true
		probe.box_projection = true
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		add_child(probe)
		_probes.append(probe)


func _build_zones() -> void:
	for z: Array in [
		["lobby", Vector3(0, 1.2, 1.6), Vector3(2.4, 2.2, 2.6)], ["near", Vector3(0, 1.2, 6.2), Vector3(2.4, 2.2, 1.0)],
		["door3", Vector3(-0.6, 1.2, 8.2), Vector3(1.3, 2.2, 1.6)], ["mid", Vector3(0, 1.2, 10.2), Vector3(2.4, 2.2, 1.0)],
		["door1", Vector3(0, 1.2, 14.6), Vector3(2.4, 2.2, 3.0)], ["south", Vector3(0, 1.2, 18.4), Vector3(2.4, 2.2, 1.0)],
		["corner", Vector3(0, 1.2, 20.7), Vector3(2.4, 2.2, 2.2)], ["side", Vector3(3.6, 1.2, 20.7), Vector3(3.6, 2.2, 2.4)],
		["side_end", Vector3(7.4, 1.2, 20.7), Vector3(1.8, 2.2, 2.4)],
		["flat4", Vector3(3.4, 1.2, 5.0), Vector3(2.8, 2.2, 3.2)], ["flat2", Vector3(3.4, 1.2, 11.6), Vector3(2.6, 2.2, 3.0)],
		["security_room", Vector3(5.3, 1.2, 16.7), Vector3(4.0, 2.2, 4.2)],
		["maintenance_room", Vector3(10.9, 1.2, 20.7), Vector3(3.4, 2.2, 3.2)], ["maintenance_in", Vector3(12.2, 1.2, 20.7), Vector3(0.9, 2.2, 1.4)],
		["passage_1_out", Vector3(11.75, 1.2, 9.6), Vector3(1.2, 2.2, 0.6)], ["passage_2_out", Vector3(18.35, 1.2, 13.6), Vector3(1.2, 2.2, 0.6)]]:
		zone(z[0], z[1], z[2])


func _build_ambient_sources() -> void:
	Audio.loop_at(self, "loop_vent", Vector3(-1.2, 2.0, 7.2), -24.0, 6.0)
	Audio.loop_at(self, "loop_vent", Vector3(1.2, 2.0, 14.2), -24.0, 6.0)

# Cast-iron pipe collars use one instanced mesh. Occluders sit inside solid wall spans.
func _service_run() -> void:
	var band := CylinderMesh.new()
	band.top_radius = 0.044
	band.bottom_radius = 0.044
	band.radial_segments = 12
	band.height = 0.038
	band.material = Kit.dark_steel()
	var rings := MultiMesh.new()
	rings.transform_format = MultiMesh.TRANSFORM_3D
	rings.mesh = band
	rings.instance_count = 28
	var pipes := MeshBatch.new()
	for side: float in [-1.,1.]:
		var start := Vector3(side*1.19,2.52,0.16)
		pipes.cylinder(Kit.painted(Color("685841"),0.48),start,start+Vector3.BACK*21.6,0.034)
		for i in 14:
			rings.set_instance_transform(i+(14 if side>0 else 0),Transform3D(Basis(Vector3.RIGHT,PI/2),start+Vector3.BACK*(i*1.57+0.45)))
	var enamel:=Kit.painted(Color("663e31"),.65)
	for i in 7:
		var hub:=Vector3((-1. if i%2 else 1.)*1.19,2.52,1.35+i*3.13)
		pipes.cylinder(enamel,hub-Vector3.BACK*.063,hub+Vector3.BACK*.063,.059,-1,10)
		pipes.cylinder(enamel,hub,hub-Vector3.UP*.118,.013,-1,7)
		pipes.torus(enamel,hub-Vector3.UP*.118,Vector3.UP,.068,.008,12,5)
		pipes.cylinder(enamel,hub-Vector3.UP*.118-Vector3.RIGHT*.068,hub-Vector3.UP*.118+Vector3.RIGHT*.068,.006,-1,6)
	pipes.commit(self,"WaterMain",false)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = rings
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	for span: Vector3 in [Vector3(-1.34,1,6.9),Vector3(-1.34,9.6,13.8),Vector3(1.34,6.5,10.2),Vector3(1.34,13.1,18.6)]:
		var block := OccluderInstance3D.new()
		var shape := BoxOccluder3D.new()
		shape.size = Vector3(.025,2.44,span.z-span.y)
		block.occluder = shape
		block.position = Vector3(span.x,1.3,(span.y+span.z)*.5)
		add_child(block)
