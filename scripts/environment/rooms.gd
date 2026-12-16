@tool
class_name Rooms
extends Node3D
## Everything behind the corridor doors of floor 13.
##   vestibules 1301/1303, flats 1302 and 1304, security room
##   `service`: maintenance room and the passages around it (first pursuit)
##   `endless`: the impossible corridor that replaces `service` at the end

const GAP := ApartmentDoor.WIDTH + 0.1
const TOP := ApartmentDoor.HEIGHT + 0.05
## Where each passage lamp hangs, in running order.
const PASSAGE_LAMPS: Array[Vector3] = [
	Vector3(8.45, 2.5, 13.5), Vector3(8.45, 2.5, 6.0), Vector3(11.75, 2.5, 4.6), Vector3(11.75, 2.5, 12.6),
	Vector3(15.05, 2.5, 12.4), Vector3(15.05, 2.5, 4.4), Vector3(18.35, 2.5, 6.4), Vector3(18.35, 2.5, 14.6),
	Vector3(21.65, 2.5, 10.6), Vector3(21.65, 2.5, 3.2), Vector3(24.95, 2.5, 8.2), Vector3(24.95, 2.5, 16.4), Vector3(18.6, 2.5, 20.7)]
const SWITCHES: Array[String] = ["lighting", "elevator", "main"]

var service: Node3D
var endless: Node3D
var passage_lamps: Array[CeilingLamp] = []
var endless_lamps: Array[CeilingLamp] = []
var monitors: Array[CctvScreen] = []
var tv: CctvScreen
var wall_monitor: CctvScreen
var desk_lamp: SpotLight3D
var flat2_light: OmniLight3D
var flat4_light: OmniLight3D
var desk_chair: Node3D
var security_light: OmniLight3D
var maintenance_lamp: CeilingLamp
var telephone: Node3D
var recorder: Node3D
var radio: Node3D

var _b: Building
var _m := MeshBatch.new()
var _levers: Dictionary[String, Node3D] = {}
var _leds: Dictionary[String, StandardMaterial3D] = {}
var _wardrobe: Array[Node3D] = []
var _fuse: Node3D
var _fitted_fuse: Node3D
var _fuse_lever: Node3D
var _sign: Node3D
var _lost_phone: StandardMaterial3D


func build(b: Building) -> void:
	_b = b
	service = _group("Service")
	endless = _group("Endless")
	_shells()
	_flat_1302()
	_flat_1304()
	_security()
	_maintenance()
	_passages()
	_endless()
	_corridor_fittings()
	set_endless(false)


func _group(n: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	add_child(g)
	return g


# --- State ------------------------------------------------------------------

func set_endless(on: bool) -> void:
	for pair: Array in [[service, not on], [endless, on]]:
		pair[0].visible = pair[1]
		pair[0].process_mode = Node.PROCESS_MODE_INHERIT if pair[1] else Node.PROCESS_MODE_DISABLED


func set_switch(id: String, on: bool) -> void:
	create_tween().tween_property(_levers[id], "rotation:x", deg_to_rad(-38.0 if on else 38.0), 0.08)
	set_led(id, on)


func set_led(id: String, on: bool) -> void:
	_leds[id].emission = Color(0.1, 1.0, 0.25) if on else Color(1.0, 0.06, 0.02)
	_leds[id].emission_energy_multiplier = 2.2


func open_wardrobe() -> void:
	Audio.play_at(self, "creak", Vector3(4.6, 1.2, 3.4), 0.0, 0.8)
	for i in 2:
		create_tween().tween_property(_wardrobe[i], "rotation:y", deg_to_rad(-112.0 if i == 0 else 112.0), 1.4).set_trans(Tween.TRANS_SINE)


func set_fuse(taken: bool, fitted: bool, powered: bool) -> void:
	_fuse.visible = not taken
	_fitted_fuse.visible = fitted
	_fuse_lever.rotation.x = deg_to_rad(-40.0 if powered else 40.0)
	set_led("fusebox", powered)


func set_security_sign(on: bool) -> void:
	_sign.visible = on


func set_lost_phone(on: bool) -> void:
	_lost_phone.emission_energy_multiplier = 1.6 if on else 0.0
	flat4_light.light_energy = 0.5 if on else 0.0


func set_passage_lamps(mode: CeilingLamp.Mode) -> void:
	for l in passage_lamps:
		l.set_mode(mode)


# --- Shells -----------------------------------------------------------------

func _shells() -> void:
	var walls := Kit.static_body(self, "RoomWalls")
	var wood := Kit.static_body(self, "RoomFloor", "soft")
	var tile := Kit.static_body(self, "RoomTile", "tile")
	var cuts := [[2, -1.5, 15.2, GAP, TOP], [2, -1.5, 8.2, GAP, TOP], [2, 1.5, 11.6, GAP, TOP], [2, 1.5, 5.0, GAP, TOP],
		[0, 19.2, 5.6, GAP, TOP], [2, 7.6, 16.0, GAP, TOP]]
	var homes := Plan.new(_m, walls, wood, Kit.wallpaper(), Kit.parquet(), Kit.concrete())
	homes.build([Rect2(-3.0, 14.3, 1.5, 1.8), Rect2(-3.0, 7.3, 1.5, 1.8)], cuts)
	homes.build([Rect2(1.5, 9.6, 3.8, 3.8)], cuts)
	homes.build([Rect2(1.5, 3.0, 3.6, 3.8)], cuts)
	var office := Plan.new(_m, walls, tile, Kit.painted(Color(0.27, 0.29, 0.27), 0.08), Kit.floor_tile(), Kit.concrete())
	office.build([Rect2(3.0, 14.4, 4.6, 4.8)], cuts)
	_m.commit(self, "Shells")


func _flat_1302() -> void:
	var dark := Kit.wood(Color(0.13, 0.075, 0.04), 2.1)
	var cloth := Kit.plain(Color(0.14, 0.075, 0.05), 1.0)
	var body := Kit.static_body(self, "Flat2Body", "soft")
	# Telephone table against the far wall.
	_table(_m, dark, Vector3(5.0, 0, 11.6), Vector3(0.45, 0.72, 0.8))
	Kit.collider(body, Vector3(5.0, 0.36, 11.6), Vector3(0.5, 0.72, 0.8))
	# Television stand, armchair and a rug.
	_m.box(dark, Vector3(2.5, 0.25, 9.88), Vector3(1.0, 0.5, 0.42), 0.012)
	_m.box(Kit.plain(Color(0.03, 0.03, 0.032), 0.45), Vector3(2.5, 0.78, 9.86), Vector3(0.74, 0.56, 0.44), 0.03)
	_m.box(Kit.plain(Color(0.06, 0.06, 0.06), 0.4), Vector3(2.82, 0.78, 10.084), Vector3(0.07, 0.44, 0.01))
	Kit.collider(body, Vector3(2.5, 0.55, 9.88), Vector3(1.0, 1.1, 0.46))
	var seat := Vector3(2.6, 0, 12.75)
	_m.box(cloth, seat + Vector3(0, 0.24, 0), Vector3(0.82, 0.36, 0.78), 0.05)
	_m.box(cloth, seat + Vector3(0, 0.62, 0.33), Vector3(0.82, 0.75, 0.18), 0.06, Basis(Vector3.RIGHT, 0.12))
	_m.box(cloth,seat+Vector3(0,.466,-.068),Vector3(.65,.126,.62),.055)
	for j in 4:
		for h in 2:
			var pin:=seat+Vector3(j*.151-.226,.67+h*.16,.234+h*.019)
			_m.cylinder(dark,pin,pin+Vector3.FORWARD*.018,.013,-1,8)
	for s: float in [-0.39, 0.39]:
		_m.box(cloth, seat + Vector3(s, 0.42, 0), Vector3(0.15, 0.4, 0.78), 0.05)
	Kit.collider(body, seat + Vector3(0, 0.5, 0.05), Vector3(0.95, 1.0, 0.9))
	_m.box(Kit.plain(Color(0.13, 0.04, 0.035), 1.0), Vector3(3.2, 0.006, 11.5), Vector3(2.0, 0.012, 1.5))
	# Clocks. Every one of them agrees.
	for c: Array in [[Vector3(5.285, 1.75, 10.5), -90.0, 0.17], [Vector3(5.285, 1.5, 11.15), -90.0, 0.11], [Vector3(5.285, 1.95, 11.7), -90.0, 0.2],
		[Vector3(5.285, 1.55, 12.35), -90.0, 0.13], [Vector3(5.285, 1.9, 12.9), -90.0, 0.1], [Vector3(3.5, 1.8, 9.615), 0.0, 0.19], [Vector3(4.15, 1.5, 9.615), 0.0, 0.12],
		[Vector3(4.7, 1.9, 9.615), 0.0, 0.14], [Vector3(2.0, 1.85, 9.615), 0.0, 0.13], [Vector3(2.3, 1.75, 13.385), 180.0, 0.16], [Vector3(3.3, 1.9, 13.385), 180.0, 0.12], [Vector3(4.1, 1.65, 13.385), 180.0, 0.2]]:
		_clock(c[0], c[1], c[2])
	_m.commit(self, "Flat1302")
	telephone = Node3D.new()
	telephone.position = Vector3(4.95, 0.74, 11.6)
	telephone.rotation_degrees.y = -90
	add_child(telephone)
	var black := Kit.plain(Color(0.012, 0.012, 0.013), 0.22)
	_m.box(black, Vector3(0, 0.035, 0), Vector3(0.22, 0.07, 0.2), 0.02)
	_m.box(black, Vector3(0, 0.085, -0.03), Vector3(0.12, 0.05, 0.1), 0.015)
	_m.torus(Kit.plain(Color(0.5, 0.48, 0.42), 0.4), Vector3(0, 0.075, 0.06), Vector3(0, 0.8, 0.6), 0.042, 0.008, 18, 6)
	_m.cylinder(black, Vector3(-0.11, 0.135, -0.03), Vector3(0.11, 0.135, -0.03), 0.014)
	for s: float in [-0.11, 0.11]:
		_m.cylinder(black, Vector3(s, 0.145, -0.03), Vector3(s, 0.105, -0.03), 0.02, 0.028)
	_m.commit(telephone, "Telephone")
	flat2_light = _omni(self, Vector3(4.6, 1.9, 12.7), Color(1.0, 0.68, 0.36), 0.8, 4.5, true)
	if Engine.is_editor_hint():
		return
	tv = CctvScreen.create(self, Vector3(2.43, 0.78, 10.086), 0.0, Vector2(0.56, 0.44), 1.1)
	Audio.loop_at(self, "loop_clocks", Vector3(5.1, 1.8, 11.5), -12.0, 6.5)
	_b.item("telephone", "PROMPT_ANSWER", Vector3(4.95, 0.84, 11.6), Vector3(0.45, 0.35, 0.45))
	_b.item("tv", "PROMPT_LOOK", Vector3(2.5, 0.78, 10.0), Vector3(0.8, 0.6, 0.3))


func _flat_1304() -> void:
	var dark := Kit.wood(Color(0.1, 0.06, 0.035), 0.4, 0.9)
	var body := Kit.static_body(self, "Flat4Body", "soft")
	# Overturned table, a broken chair, mattress, containers.
	_m.box(dark, Vector3(2.5, 0.42, 6.3), Vector3(1.1, 0.04, 0.72), 0.008, Basis(Vector3.RIGHT, 1.25))
	for s: Vector2 in [Vector2(-0.48, 0.2), Vector2(0.48, 0.2), Vector2(-0.48, 0.7), Vector2(0.48, 0.62)]:
		_m.box(dark, Vector3(2.5 + s.x, s.y, 5.95), Vector3(0.05, 0.05, 0.6), 0.005, Basis(Vector3.RIGHT, -0.32))
	Kit.collider(body, Vector3(2.5, 0.4, 6.2), Vector3(1.15, 0.8, 0.7))
	_m.box(Kit.plain(Color(0.3, 0.27, 0.2), 1.0), Vector3(4.35, 0.1, 6.0), Vector3(1.2, 0.18, 1.3), 0.06, Basis(Vector3.UP, 0.12))
	_m.box(Kit.plain(Color(0.12, 0.13, 0.1), 1.0), Vector3(4.4, 0.21, 6.15), Vector3(0.9, 0.06, 0.8), 0.03, Basis(Vector3.UP, 0.5))
	Kit.collider(body, Vector3(4.35, 0.1, 6.0), Vector3(1.2, 0.2, 1.3))
	for c: Array in [[3.3, 5.7, 0.06, 0.1], [3.5, 5.85, 0.06, 0.1], [3.42, 5.5, 0.05, 0.14], [2.0, 3.6, 0.06, 0.1], [2.2, 3.4, 0.045, 0.15], [3.75, 5.4, 0.06, 0.09]]:
		_m.cylinder(Kit.painted(Color(0.36, 0.33, 0.27), 0.5), Vector3(c[0], 0.002, c[1]), Vector3(c[0], c[3], c[1]), c[2], c[2] * 1.12, 12)
	for c: Array in [[3.1, 0.03, 6.1, 0.4], [1.9, 0.03, 3.9, 1.2], [3.6, 0.03, 6.15, 2.0]]:
		_m.box(Kit.plain(Color(0.45, 0.44, 0.4), 0.5), Vector3(c[0], c[1], c[2]), Vector3(0.2, 0.06, 0.14), 0.01, Basis(Vector3.UP, c[3]))
	for s: Array in [[2.95, 3.35, 0.7], [3.15, 3.5, 2.1]]:
		_m.box(dark, Vector3(s[0], 0.03, s[1]), Vector3(0.5, 0.04, 0.05), 0.004, Basis(Vector3.UP, s[2]))
	# Wardrobe in the far corner.
	var w := Vector3(4.6, 0, 3.32)
	for s: float in [-0.46, 0.46]:
		_m.box(dark, w + Vector3(s, 1.0, 0), Vector3(0.03, 2.0, 0.56), 0.004)
	_m.box(dark, w + Vector3(0, 2.0, 0), Vector3(0.98, 0.04, 0.6), 0.006)
	_m.box(dark, w + Vector3(0, 0.05, 0), Vector3(0.92, 0.1, 0.56))
	_m.box(dark, w + Vector3(0, 1.0, -0.27), Vector3(0.92, 2.0, 0.02))
	var pale := Kit.plain(Color(0.42, 0.3, 0.19), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 46:
		var p := w + Vector3(rng.randf_range(-0.38, 0.34), rng.randf_range(0.35, 1.5), -0.2585)
		var lean := rng.randf_range(-0.35, 0.35)
		for k in rng.randi_range(2, 4):
			_m.box(pale, p + Vector3(k * 0.017, 0, 0), Vector3(0.004, rng.randf_range(0.08, 0.26), 0.002), 0.0, Basis(Vector3.BACK, lean))
	Kit.collider(body, w + Vector3(0, 1.0, -0.2), Vector3(1.0, 2.0, 0.16))
	for i in 2:
		var leaf := Node3D.new()
		leaf.position = w + Vector3(-0.46 if i == 0 else 0.46, 0, 0.29)
		add_child(leaf)
		var dir := 1.0 if i == 0 else -1.0
		_m.box(dark, Vector3(dir * 0.228, 1.04, 0), Vector3(0.45, 1.9, 0.022), 0.005)
		_m.sphere(Kit.brass(), Vector3(dir * 0.41, 1.05, 0.022), 0.014, Vector3.ONE, 6, 10)
		_m.commit(leaf, "Leaf")
		_wardrobe.append(leaf)
	# What is left of somebody else's shift.
	var bag := Node3D.new()
	bag.position = Vector3(3.95, 0, 4.15)
	bag.rotation_degrees = Vector3(0, 200, 0)
	add_child(bag)
	Kit.build_courier_bag(_m)
	_m.commit(bag, "LostBag")
	_m.box(Kit.plain(Color(0.015, 0.015, 0.017), 0.2), Vector3(3.3, 0.012, 4.35), Vector3(0.078, 0.012, 0.16), 0.004, Basis(Vector3.UP, 0.5))
	_m.commit(self, "Flat1304")
	_lost_phone = Kit.emissive(Color(0.65, 0.8, 1.0), 0.0, Color(0.03, 0.035, 0.04))
	_m.box(_lost_phone, Vector3(3.3, 0.019, 4.35), Vector3(0.068, 0.001, 0.145), 0.0, Basis(Vector3.UP, 0.5))
	_m.commit(self, "LostPhoneScreen", false)
	flat4_light = _omni(self, Vector3(3.3, 0.35, 4.35), Color(0.6, 0.75, 1.0), 0.0, 2.6, false)
	if Engine.is_editor_hint():
		return
	_b.item("lost_phone", "PROMPT_PICK_PHONE", Vector3(3.3, 0.1, 4.35), Vector3(0.45, 0.25, 0.45))
	_b.item("lost_bag", "PROMPT_LOOK", Vector3(3.95, 0.25, 4.15), Vector3(0.5, 0.5, 0.5))
	_b.item("wardrobe", "PROMPT_OPEN", w + Vector3(0, 1.0, 0.25), Vector3(0.95, 1.9, 0.15))


func _security() -> void:
	var steel := Kit.dark_steel()
	var grey := Kit.painted(Color(0.2, 0.21, 0.21), 0.1)
	var body := Kit.static_body(self, "SecurityBody", "metal")
	# Monitor wall and control desk on the north side.
	_m.box(grey, Vector3(5.0, 0.72, 14.85), Vector3(2.9, 0.05, 0.75), 0.01)
	for x: float in [3.62, 5.0, 6.38]:
		_m.box(grey, Vector3(x, 0.35, 14.85), Vector3(0.05, 0.7, 0.7))
	Kit.collider(body, Vector3(5.0, 0.4, 14.82), Vector3(2.9, 0.8, 0.8))
	for row in 2:
		for col in 3:
			_m.box(Kit.plain(Color(0.025, 0.025, 0.027), 0.5), Vector3(4.06 + col * 0.94, 1.22 + row * 0.66, 14.56), Vector3(0.88, 0.6, 0.3), 0.02)
	_m.box(Kit.plain(Color(0.03, 0.03, 0.03), 0.6), Vector3(5.1, 0.76, 15.0), Vector3(0.62, 0.025, 0.2), 0.008)
	for i in 14:
		_m.box(Kit.plain(Color(0.2, 0.2, 0.2), 0.6), Vector3(4.85 + (i % 7) * 0.082, 0.776, 14.96 + floorf(i / 7.0) * 0.07), Vector3(0.06, 0.012, 0.045), 0.003)
	# Carbon-copy duty sheets, each stamped at the same minute.
	var paper := Kit.plain(Color(0.53, 0.51, 0.42))
	var stamp := Kit.plain(Color(0.23, 0.055, 0.035))
	for i in 3:
		var sheet := Vector3(4.0 + i * 0.043, 0.747 + i * 0.002, 14.97 + i * 0.034)
		_m.box(paper, sheet, Vector3(0.21, 0.001, 0.27))
		for j in 6:
			_m.box(steel, sheet + Vector3(0, 0.0008, j * 0.021 - 0.09), Vector3(0.16, 0.0004, 0.002))
		_m.torus(stamp, sheet + Vector3(0.05, 0.001, 0.064), Vector3.UP, 0.022, 0.0015, 14, 4)
	# Side desk with the floor plan under a lamp.
	_m.box(grey, Vector3(3.36, 0.74, 17.1), Vector3(0.7, 0.04, 1.3), 0.01)
	_m.box(grey, Vector3(3.36, 0.37, 17.6), Vector3(0.6, 0.72, 0.28), 0.01)
	_m.box(grey, Vector3(3.36, 0.37, 16.5), Vector3(0.6, 0.72, 0.04))
	Kit.collider(body, Vector3(3.36, 0.38, 17.1), Vector3(0.72, 0.76, 1.3))
	var turn := Basis(Vector3.UP, 0.06)
	_m.box(Kit.plain(Color(0.4, 0.46, 0.5), 0.9), Vector3(3.4, 0.7625, 17.0), Vector3(0.5, 0.002, 0.66), 0.0, turn)
	var ink := Kit.plain(Color(0.05, 0.08, 0.16), 0.9)
	for l: Array in [[0.0, 0.0, 0.004, 0.5], [-0.12, 0.0, 0.004, 0.5], [-0.06, 0.25, 0.12, 0.004], [-0.06, -0.25, 0.12, 0.004], [0.09, 0.2, 0.18, 0.004], [0.09, 0.14, 0.18, 0.004], [0.1, 0.02, 0.1, 0.004], [0.1, -0.1, 0.1, 0.004], [-0.17, 0.05, 0.1, 0.004], [-0.17, -0.1, 0.1, 0.004]]:
		_m.box(ink, Vector3(3.4 + l[0], 0.7642, 17.0 + l[1]), Vector3(l[2], 0.0008, l[3]), 0.0, turn)
	_m.torus(Kit.plain(Color(0.5, 0.04, 0.03), 0.9), Vector3(3.36, 0.7646, 17.31), Vector3.UP, 0.05, 0.0025, 18, 4)
	_m.cylinder(steel, Vector3(3.14, 0.76, 17.5), Vector3(3.14, 0.785, 17.5), 0.07)
	_m.cylinder(steel, Vector3(3.14, 0.78, 17.5), Vector3(3.18, 1.1, 17.42), 0.008)
	_m.cylinder(steel, Vector3(3.18, 1.1, 17.42), Vector3(3.34, 1.22, 17.16), 0.008)
	_m.cylinder(Kit.painted(Color(0.05, 0.14, 0.09), 0.1), Vector3(3.33, 1.24, 17.17), Vector3(3.37, 1.15, 17.1), 0.025, 0.085, 18)
	# Chair and lockers.
	desk_chair = Node3D.new()
	add_child(desk_chair)
	desk_chair.position = Vector3(5.2,0,15.75)
	var swivel := MeshBatch.new()
	_chair(swivel,Vector3.ZERO,0.35)
	swivel.commit(desk_chair,"Chair")
	_m.box(grey, Vector3(6.95, 0.95, 18.9), Vector3(0.9, 1.9, 0.5), 0.012)
	for x: float in [6.73, 7.17]:
		_m.box(grey, Vector3(x, 0.95, 18.645), Vector3(0.42, 1.82, 0.015), 0.006)
		_m.box(steel, Vector3(x + 0.14, 1.0, 18.633), Vector3(0.02, 0.1, 0.012))
	Kit.collider(body, Vector3(6.95, 0.95, 18.9), Vector3(0.9, 1.9, 0.52))
	_m.commit(self, "Security")
	radio = Node3D.new()
	radio.position = Vector3(6.1, 0.745, 14.95)
	radio.rotation_degrees.y = -18
	add_child(radio)
	_m.box(Kit.plain(Color(0.03, 0.03, 0.03), 0.6), Vector3(0, 0.09, 0), Vector3(0.28, 0.18, 0.16), 0.012)
	_m.cylinder(steel, Vector3(0.11, 0.18, -0.05), Vector3(0.14, 0.55, -0.06), 0.004, 0.002)
	for i in 6:
		_m.box(steel, Vector3(-0.05, 0.05 + i * 0.016, 0.081), Vector3(0.13, 0.004, 0.004))
	_leds["radio"] = Kit.emissive(Color(1.0, 0.5, 0.05), 0.0)
	_m.box(_leds["radio"], Vector3(0.09, 0.13, 0.081), Vector3(0.05, 0.02, 0.004))
	_m.commit(radio, "Radio")
	desk_lamp = SpotLight3D.new()
	desk_lamp.position = Vector3(3.37, 1.14, 17.1)
	desk_lamp.rotation_degrees.x = -90
	desk_lamp.light_color = Color(1.0, 0.84, 0.56)
	desk_lamp.light_energy = 3.0
	desk_lamp.spot_angle = 52
	desk_lamp.spot_range = 2.4
	desk_lamp.visible = false
	add_child(desk_lamp)
	security_light = _omni(self, Vector3(5.2, 2.3, 16.8), Color(0.75, 0.85, 0.9), 0.7, 5.5, true)
	security_light.visible = false
	if Engine.is_editor_hint():
		return
	for row in 2:
		for col in 3:
			monitors.append(CctvScreen.create(self, Vector3(4.06 + col * 0.94, 1.22 + (1 - row) * 0.66, 14.713), 0.0, Vector2(0.78, 0.5), 0.35 if col == 1 else 0.0))
	_b.item("monitors", "PROMPT_LOOK", Vector3(5.0, 1.5, 14.8), Vector3(2.8, 1.2, 0.3))
	_b.item("floor_plan", "PROMPT_LOOK", Vector3(3.4, 0.82, 17.0), Vector3(0.62, 0.2, 0.75))
	_b.item("radio", "PROMPT_RADIO", Vector3(6.1, 0.85, 15.02), Vector3(0.42, 0.3, 0.36))


func _maintenance() -> void:
	var walls := Kit.static_body(service, "ServiceWalls")
	var floors := Kit.static_body(service, "ServiceFloor", "tile")
	var cuts := [[2, 8.6, 20.7, GAP, TOP], [2, 13.0, 20.7, GAP, TOP]]
	var shed := Plan.new(_m, walls, floors, Kit.concrete(), Kit.concrete(), Kit.concrete())
	shed.skirting = false
	shed.build([Rect2(8.7, 18.9, 4.2, 3.7)], cuts)
	# End wall of the side corridor.
	var face := Plan.new(_m, walls, floors, Kit.wall(), null, null)
	face.cell = 0.45
	face.wall(2, 8.5, -1.0, 19.4, 22.0, [Vector3(20.7, GAP, TOP)])
	var steel := Kit.steel()
	var dark := Kit.dark_steel()
	var pipe := Kit.painted(Color(0.3, 0.2, 0.14), 0.6)
	var body := Kit.static_body(service, "MaintenanceBody", "metal")
	# Workbench along the north wall.
	_m.box(Kit.wood(Color(0.16, 0.11, 0.06), 3.0, 1.0), Vector3(10.6, 0.86, 19.25), Vector3(2.4, 0.06, 0.62), 0.01)
	for x: float in [9.5, 11.7]:
		for z: float in [19.0, 19.5]:
			_m.box(dark, Vector3(x, 0.42, z), Vector3(0.05, 0.84, 0.05))
	_m.box(dark, Vector3(10.6, 0.2, 19.25), Vector3(2.3, 0.03, 0.56))
	Kit.collider(body, Vector3(10.6, 0.45, 19.22), Vector3(2.4, 0.9, 0.62))
	# Pegboard with tools.
	_m.box(Kit.plain(Color(0.2, 0.17, 0.12), 0.95), Vector3(10.6, 1.55, 18.915), Vector3(2.2, 0.8, 0.02))
	for i in 7:
		var x := 9.7 + i * 0.3
		_m.box(steel, Vector3(x, 1.55, 18.94), Vector3(0.02, 0.24 + 0.05 * (i % 3), 0.012), 0.003)
		_m.box(Kit.plain([Color(0.3, 0.05, 0.03), Color(0.05, 0.05, 0.06), Color(0.3, 0.22, 0.04)][i % 3], 0.6), Vector3(x, 1.4, 18.945), Vector3(0.03, 0.1, 0.022), 0.006)
	_m.box(Kit.painted(Color(0.32, 0.04, 0.03), 0.4), Vector3(9.75, 0.97, 19.25), Vector3(0.42, 0.16, 0.22), 0.01)
	# Pipes and a humming transformer.
	for i in 4:
		_m.cylinder(pipe, Vector3(8.85 + i * 0.13, 0, 22.45), Vector3(8.85 + i * 0.13, 2.7, 22.45), 0.04 - 0.004 * i, -1.0, 12, false)
	_m.cylinder(pipe, Vector3(8.7, 2.45, 22.2), Vector3(12.9, 2.45, 22.2), 0.06)
	_m.cylinder(pipe, Vector3(8.7, 2.3, 22.35), Vector3(12.9, 2.3, 22.35), 0.035)
	_m.box(Kit.painted(Color(0.16, 0.2, 0.19), 0.35), Vector3(12.3, 0.6, 22.25), Vector3(0.9, 1.2, 0.6), 0.02)
	for i in 8:
		_m.box(dark, Vector3(11.98 + i * 0.09, 0.6, 21.93), Vector3(0.03, 0.9, 0.06))
	Kit.collider(body, Vector3(12.3, 0.6, 22.25), Vector3(0.95, 1.2, 0.7))
	_m.torus(Kit.plain(Color(0.02, 0.02, 0.02), 0.8), Vector3(9.15, 0.05, 21.9), Vector3.UP, 0.2, 0.025, 22, 6)
	_m.torus(Kit.plain(Color(0.02, 0.02, 0.02), 0.8), Vector3(9.17, 0.1, 21.92), Vector3(0.1, 1, 0), 0.19, 0.025, 22, 6)
	# Fuse box.
	var f := Vector3(10.6, 1.4, 22.6)
	_m.box(Kit.painted(Color(0.3, 0.31, 0.3), 0.25), f + Vector3(0, 0, -0.06), Vector3(0.62, 0.8, 0.12), 0.01)
	_m.box(Kit.plain(Color(0.03, 0.03, 0.03), 0.8), f + Vector3(0, 0, -0.121), Vector3(0.54, 0.72, 0.006))
	for i in 5:
		if i != 2:
			_m.cylinder(Kit.plain(Color(0.6, 0.57, 0.48), 0.4), f + Vector3(-0.2 + i * 0.1, 0.06, -0.15), f + Vector3(-0.2 + i * 0.1, 0.22, -0.15), 0.022)
		for y: float in [0.05, 0.23]:
			_m.box(Kit.brass(), f + Vector3(-0.2 + i * 0.1, y, -0.135), Vector3(0.03, 0.02, 0.03))
	_m.commit(service, "Maintenance")
	_leds["fusebox"] = Kit.emissive(Color(1.0, 0.06, 0.02), 2.2)
	_m.sphere(_leds["fusebox"], f + Vector3(0.2, -0.16, -0.13), 0.014, Vector3.ONE, 6, 8)
	_m.commit(service, "FuseLed", false)
	_fitted_fuse = _fuse_mesh(f + Vector3(0, 0.14, -0.15), Vector3.ZERO)
	_fuse = _fuse_mesh(Vector3(11.3, 0.915, 19.3), Vector3(90, 0, 30))
	_fuse_lever = Node3D.new()
	_fuse_lever.position = f + Vector3(0, -0.2, -0.13)
	service.add_child(_fuse_lever)
	_m.box(Kit.plain(Color(0.4, 0.04, 0.03), 0.5), Vector3(0, 0, -0.06), Vector3(0.05, 0.035, 0.13), 0.008)
	_m.commit(_fuse_lever, "Lever")
	recorder = Node3D.new()
	recorder.position = Vector3(10.35, 0.89, 19.35)
	recorder.rotation_degrees.y = 14
	service.add_child(recorder)
	_m.box(Kit.plain(Color(0.06, 0.06, 0.065), 0.45), Vector3(0, 0.02, 0), Vector3(0.16, 0.04, 0.1), 0.008)
	for s: float in [-0.035, 0.035]:
		_m.cylinder(Kit.plain(Color(0.3, 0.3, 0.28), 0.5), Vector3(s, 0.04, 0.008), Vector3(s, 0.043, 0.008), 0.02, -1.0, 12)
	_leds["recorder"] = Kit.emissive(Color(1.0, 0.04, 0.02), 0.0)
	_m.box(_leds["recorder"], Vector3(0.06, 0.042, -0.035), Vector3(0.008, 0.004, 0.008))
	_m.commit(recorder, "Recorder")
	set_fuse(false, false, false)
	maintenance_lamp = _lamp(service, Vector3(10.8, 2.7, 20.7), false, 90.0)
	if Engine.is_editor_hint():
		return
	Audio.loop_at(service, "loop_transformer", Vector3(12.3, 0.8, 22.1), -16.0, 7.0)
	_b.item("fuse", "PROMPT_TAKE_FUSE", Vector3(11.3, 0.95, 19.3), Vector3(0.35, 0.2, 0.35), service)
	_b.item("fusebox", "PROMPT_FUSEBOX", f + Vector3(0, 0, -0.1), Vector3(0.65, 0.85, 0.2), service)
	_b.item("recorder", "PROMPT_LISTEN", Vector3(10.35, 0.93, 19.35), Vector3(0.35, 0.2, 0.3), service)


func _fuse_mesh(pos: Vector3, rot: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	service.add_child(n)
	_m.cylinder(Kit.plain(Color(0.62, 0.6, 0.5), 0.35), Vector3(0, -0.075, 0), Vector3(0, 0.075, 0), 0.022)
	for s: float in [-1.0, 1.0]:
		_m.cylinder(Kit.brass(), Vector3(0, s * 0.075, 0), Vector3(0, s * 0.095, 0), 0.024)
	_m.commit(n, "Fuse")
	return n


## About 120 m of narrow passage: the first lethal pursuit.
func _passages() -> void:
	var walls := Kit.static_body(service, "PassageWalls")
	var floors := Kit.static_body(service, "PassageFloor", "tile")
	var plan := Plan.new(_m, walls, floors, Kit.wall(), Kit.concrete(), Kit.concrete())
	plan.height = 2.5
	plan.skirting = false
	plan.cell = 2.0
	plan.build([
		Rect2(7.8, 1.6, 1.3, 15.4), Rect2(9.1, 1.6, 2.0, 1.3), Rect2(11.1, 1.6, 1.3, 14.8), Rect2(12.4, 15.1, 2.0, 1.3),
		Rect2(14.4, 1.6, 1.3, 14.8), Rect2(15.7, 1.6, 2.0, 1.3), Rect2(17.7, 1.6, 1.3, 14.8), Rect2(19.0, 15.1, 2.0, 1.3),
		Rect2(21.0, 1.6, 1.3, 14.8), Rect2(22.3, 1.6, 2.0, 1.3), Rect2(24.3, 1.6, 1.3, 19.75), Rect2(13.1, 20.05, 11.2, 1.3)],
		[[2, 7.7, 16.0, GAP, TOP], [2, 13.1, 20.7, GAP, TOP]])
	plan.partition(0, 8.2, 11.1, 12.4, Vector3(11.75, GAP, TOP))
	plan.partition(0, 12.2, 17.7, 19.0, Vector3(18.35, GAP, TOP))
	var pipe := Kit.painted(Color(0.28, 0.22, 0.17), 0.6)
	var red := Kit.painted(Color(0.3, 0.04, 0.03), 0.35)
	for run: Array in [[8.95, 1.7, 16.9, pipe], [11.25, 1.7, 16.3, red], [15.55, 1.7, 16.3, pipe], [17.85, 1.7, 16.3, pipe], [22.15, 1.7, 16.3, red], [24.45, 1.7, 21.2, pipe]]:
		_m.cylinder(run[3], Vector3(run[0], 2.3, run[1]), Vector3(run[0], 2.3, run[2]), 0.05, -1.0, 12, false)
		_m.cylinder(pipe, Vector3(run[0], 2.15, run[1]), Vector3(run[0], 2.15, run[2]), 0.025, -1.0, 10, false)
	var body := Kit.static_body(service, "PassageProps", "metal")
	# A duct that has come down: crouch. Placed on the third leg.
	_m.box(Kit.painted(Color(0.24, 0.25, 0.24), 0.45), Vector3(15.05, 1.75, 8.4), Vector3(1.29, 1.2, 2.2), 0.03)
	Kit.collider(body, Vector3(15.05, 1.85, 8.4), Vector3(1.3, 1.4, 2.2))
	for z: float in [7.28, 9.52]:
		_m.box(Kit.plain(Color(0.6, 0.42, 0.03), 0.6), Vector3(15.05, 1.22, z), Vector3(1.29, 0.09, 0.02))
	# Things to steer around. Always leaves more than 0.75 m.
	for p: Array in [[Vector3(8.02, 0.45, 9.8), Vector3(0.42, 0.9, 0.5)], [Vector3(12.2, 0.4, 11.0), Vector3(0.4, 0.8, 0.7)], [Vector3(17.9, 0.35, 5.0), Vector3(0.4, 0.7, 0.6)],
		[Vector3(22.1, 0.5, 12.6), Vector3(0.4, 1.0, 0.45)], [Vector3(21.2, 0.35, 6.4), Vector3(0.4, 0.7, 0.8)], [Vector3(25.4, 0.45, 11.6), Vector3(0.4, 0.9, 0.5)], [Vector3(20.4, 0.3, 20.25), Vector3(0.8, 0.6, 0.4)]]:
		_m.box(Kit.cardboard() if p[1].y < 0.75 else Kit.painted(Color(0.2, 0.24, 0.25), 0.5), p[0], p[1], 0.012)
		Kit.collider(body, p[0], p[1])
	_m.commit(service, "Passages")
	for i in PASSAGE_LAMPS.size():
		passage_lamps.append(_lamp(service, PASSAGE_LAMPS[i], true, 90.0 if i == PASSAGE_LAMPS.size() - 1 else 0.0))
	# Arrows keep the route readable at a run.
	for a: Array in [[Vector3(7.815, 1.6, 4.4), 90.0, "SIGN_ARROW_R"], [Vector3(12.385, 1.6, 13.6), -90.0, "SIGN_ARROW_R"], [Vector3(14.415, 1.6, 4.0), 90.0, "SIGN_ARROW_R"], [Vector3(18.985, 1.6, 13.8), -90.0, "SIGN_ARROW_R"], [Vector3(21.015, 1.6, 4.2), 90.0, "SIGN_ARROW_R"], [Vector3(25.585, 1.6, 18.2), -90.0, "SIGN_ARROW_R"]]:
		var l := Kit.label(service, a[2], a[0], 0.17, Color(0.5, 0.42, 0.1))
		l.rotation_degrees.y = a[1]


## The side corridor, continued far past the outer wall.
func _endless() -> void:
	var walls := Kit.static_body(endless, "EndlessWalls")
	var floors := Kit.static_body(endless, "EndlessFloor", "tile")
	var plan := Plan.new(_m, walls, floors, Kit.wall(), Kit.floor_tile(), Kit.concrete())
	plan.cell = 0.6
	plan.build([Rect2(8.5, 19.4, 28.5, 2.6)], [], [Rect2(1.3, 19.4, 7.2, 2.6)])
	for i in 9:
		_m.box(Kit.concrete(), Vector3(10.0 + i * 3.2, 2.61, 20.7), Vector3(0.26, 0.2, 2.6), 0.012)
		# Doors that were never hung: frames with bare wall behind them.
		if i < 8:
			for s: float in [-1.0, 1.0]:
				var z := 20.7 + s * 1.285
				for e: float in [-0.52, 0.52]:
					_m.box(Kit.dark_steel(), Vector3(11.6 + i * 3.2 + e, 1.05, z), Vector3(0.09, 2.1, 0.04), 0.008)
				_m.box(Kit.dark_steel(), Vector3(11.6 + i * 3.2, 2.12, z), Vector3(1.13, 0.09, 0.04), 0.008)
	_m.commit(endless, "EndlessMesh")
	for i in 5:
		endless_lamps.append(_lamp(endless, Vector3(11.0 + i * 5.2, 2.7, 20.7), i % 2 == 1, 90.0))
	for i in 8:
		var l := Kit.label(endless, "1301", Vector3(11.6 + floorf(i / 2.0) * 3.2, 1.65, 19.415 if i % 2 == 0 else 21.985), 0.09, Color(0.05, 0.03, 0.02))
		l.rotation_degrees.y = 0.0 if i % 2 == 0 else 180.0


## Electrical panel, wall monitor, security sign, keypad and cabling.
func _corridor_fittings() -> void:
	var grey := Kit.painted(Color(0.3, 0.31, 0.3), 0.2)
	var p := Vector3(5.0, 1.42, 22.0)
	_m.box(grey, p + Vector3(0, 0, -0.06), Vector3(0.78, 0.66, 0.12), 0.01)
	_m.box(Kit.plain(Color(0.03, 0.03, 0.032), 0.7), p + Vector3(0, 0, -0.121), Vector3(0.7, 0.58, 0.006))
	# Monitor bracket.
	var mon := Vector3(2.9, 1.72, 21.86)
	_m.box(Kit.plain(Color(0.025, 0.025, 0.027), 0.5), mon, Vector3(0.82, 0.58, 0.26), 0.02)
	_m.box(Kit.dark_steel(), mon + Vector3(0, 0.33, 0.06), Vector3(0.06, 0.12, 0.12))
	# Cable bundle from the security door to the maintenance room.
	var cable := Kit.plain(Color(0.015, 0.015, 0.016), 0.7)
	for i in 4:
		var y := 2.3 + i * 0.035
		_m.cylinder(cable, Vector3(6.55, 1.5, 19.43 + i * 0.012), Vector3(6.55 + i * 0.03, y, 19.45), 0.012, -1.0, 8)
		_m.cylinder(cable, Vector3(6.55 + i * 0.03, y, 19.45), Vector3(8.48, y - 0.03, 19.45), 0.012, -1.0, 8)
		_m.cylinder(cable, Vector3(8.46, y - 0.03, 19.45), Vector3(8.46, y - 0.03, 20.1), 0.012, -1.0, 8)
	# Status box beside the security door, keypad beside the service exit.
	_m.box(grey, Vector3(6.55, 1.35, 19.43), Vector3(0.24, 0.32, 0.06), 0.008)
	_m.box(Kit.plain(Color(0.04, 0.04, 0.045), 0.4), Vector3(0.82, 1.28, 21.975), Vector3(0.13, 0.2, 0.05), 0.01)
	for i in 12:
		_m.box(Kit.plain(Color(0.32, 0.32, 0.3), 0.5), Vector3(0.858 - (i % 3) * 0.038, 1.312 - floorf(i / 3.0) * 0.034, 21.947), Vector3(0.028, 0.025, 0.008), 0.003)
	_m.commit(self, "Fittings")
	for led: Array in [["status", Vector3(6.55, 1.43, 19.463)], ["keypad", Vector3(0.82, 1.355, 21.946)]]:
		_leds[led[0]] = Kit.emissive(Color(1.0, 0.06, 0.02), 2.2)
		_m.box(_leds[led[0]], led[1], Vector3(0.03, 0.014, 0.004))
	for i in 3:
		_leds[SWITCHES[i]] = Kit.emissive(Color(1.0, 0.06, 0.02), 2.2)
		_m.sphere(_leds[SWITCHES[i]], p + Vector3(0.22 - i * 0.22, 0.1, -0.13), 0.011, Vector3.ONE, 6, 8)
	_m.commit(self, "Leds", false)
	for i in 3:
		var lever := Node3D.new()
		lever.position = p + Vector3(0.22 - i * 0.22, -0.02, -0.13)
		add_child(lever)
		_m.box(Kit.plain(Color(0.45, 0.43, 0.38), 0.4), Vector3(0, 0, -0.035), Vector3(0.05, 0.035, 0.08), 0.008)
		_m.commit(lever, "Lever")
		_levers[SWITCHES[i]] = lever
		var l := Kit.label(self, "SWITCH_" + SWITCHES[i].to_upper(), p + Vector3(0.22 - i * 0.22, -0.16, -0.1245), 0.026, Color(0.85, 0.82, 0.7), false)
		l.rotation_degrees.y = 180
	# Printed instructions beside the panel.
	_m.box(Kit.plain(Color(0.66, 0.6, 0.42), 0.9), Vector3(4.25, 1.5, 21.994), Vector3(0.44, 0.5, 0.004))
	_m.commit(self, "Instructions")
	var text := Kit.label(self, "SIGN_PANEL", Vector3(4.25, 1.5, 21.99), 0.027, Color(0.08, 0.04, 0.03))
	text.rotation_degrees.y = 180
	_sign = _group("SecuritySign")
	var blue := Kit.painted(Color(0.03, 0.07, 0.13), 0.05)
	_m.box(blue, Vector3(1.6, 2.2, 20.4), Vector3(0.05, 0.24, 1.05), 0.008)
	for z: float in [20.0, 20.8]:
		_m.cylinder(Kit.dark_steel(), Vector3(1.6, 2.3, z), Vector3(1.6, 2.7, z), 0.006)
	_m.box(blue, Vector3(0.9, 2.25, 18.6), Vector3(0.84, 0.2, 0.04), 0.008)
	_m.box(blue, Vector3(5.6, 2.36, 19.43), Vector3(0.8, 0.18, 0.03), 0.008)
	_m.commit(_sign, "SignPlates")
	for s: Array in [[Vector3(1.572, 2.2, 20.4), -90.0, "SIGN_SECURITY"], [Vector3(0.9, 2.25, 18.578), 180.0, "SIGN_SECURITY_LEFT"], [Vector3(5.6, 2.36, 19.447), 0.0, "SIGN_SECURITY"]]:
		var l := Kit.label(_sign, s[2], s[0], 0.075, Color(0.85, 0.9, 0.95), false)
		l.rotation_degrees.y = s[1]
	_sign.visible = false
	if Engine.is_editor_hint():
		return
	wall_monitor = CctvScreen.create(self, Vector3(2.9, 1.72, 21.728), 180.0, Vector2(0.72, 0.48), 0.5)
	for i in 3:
		_b.item("switch_" + SWITCHES[i], "PROMPT_SWITCH", p + Vector3(0.22 - i * 0.22, 0, -0.15), Vector3(0.2, 0.42, 0.14), self)
	_b.item("instructions", "PROMPT_READ", Vector3(4.25, 1.5, 21.98), Vector3(0.44, 0.5, 0.06), self)
	_b.item("wall_monitor", "PROMPT_LOOK", mon + Vector3(0, 0, -0.12), Vector3(0.84, 0.6, 0.12), self)
	_b.item("status", "PROMPT_READ", Vector3(6.55, 1.35, 19.45), Vector3(0.28, 0.36, 0.12), self)
	_b.item("keypad", "PROMPT_KEYPAD", Vector3(0.82, 1.28, 21.95), Vector3(0.22, 0.3, 0.14), self)
	_b.item("old_bag", "PROMPT_LOOK", Vector3(-1.02, 0.25, 14.35), Vector3(0.5, 0.5, 0.5), self)


# --- Furniture --------------------------------------------------------------

func _lamp(parent: Node3D, pos: Vector3, is_cheap: bool, yaw := 0.0) -> CeilingLamp:
	var l := CeilingLamp.new()
	l.cheap = is_cheap
	l.position = pos
	l.rotation_degrees.y = yaw
	parent.add_child(l)
	return l


func _omni(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float, shadows: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = shadows
	l.shadow_bias = 0.04
	l.distance_fade_enabled = true
	l.distance_fade_begin = 20.0
	parent.add_child(l)
	return l


static func _table(b: MeshBatch, mat: Material, at: Vector3, size: Vector3) -> void:
	b.box(mat, at + Vector3(0, size.y, 0), Vector3(size.x, 0.035, size.z), 0.008)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(mat, at + Vector3(x * (size.x * 0.5 - 0.04), size.y * 0.5, z * (size.z * 0.5 - 0.04)), Vector3(0.04, size.y, 0.04), 0.004)


static func _chair(b: MeshBatch, at: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var dark := Kit.plain(Color(0.03, 0.032, 0.036), 0.8)
	for j in 6:
		b.box(dark,at+r*Vector3(0,.65+j*.065,.163+.007*j),Vector3(.38,.063,.049),.02,r)
	for side:float in [-1.,1.]:
		b.box(dark,at+r*Vector3(.244*side,.674,0),Vector3(.052,.039,.32),.017,r)
		b.cylinder(Kit.dark_steel(),at+r*Vector3(.18*side,.43,0),at+r*Vector3(.244*side,.67,0),.012)
	b.box(dark, at + Vector3(0, 0.46, 0), Vector3(0.46, 0.07, 0.46), 0.03, r)
	b.box(dark, at + r * Vector3(0, 0.82, 0.22), Vector3(0.42, 0.5, 0.06), 0.03, r * Basis(Vector3.RIGHT, 0.12))
	b.cylinder(Kit.dark_steel(), at + Vector3(0, 0.08, 0), at + Vector3(0, 0.44, 0), 0.025)
	for i in 5:
		var d := Basis(Vector3.UP, TAU * i / 5.0 + yaw) * Vector3(0.26, 0, 0)
		b.cylinder(Kit.dark_steel(), at + Vector3(0, 0.1, 0), at + d + Vector3(0, 0.05, 0), 0.016)


## All hands say 03:13.
func _clock(at: Vector3, yaw_deg: float, r: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var out := b * Vector3.BACK
	var rim: Material = Kit.wood(Color(0.16, 0.09, 0.05), r) if r > 0.14 else Kit.brass()
	_m.cylinder(rim, at, at + out * 0.035, r, -1.0, 26)
	_m.cylinder(Kit.plain(Color(0.6, 0.57, 0.47), 0.7), at + out * 0.035, at + out * 0.037, r * 0.87, -1.0, 26)
	var ink := Kit.plain(Color(0.03, 0.03, 0.03), 0.6)
	for i in 12:
		var a := TAU * i / 12.0
		_m.box(ink, at + b * Vector3(sin(a) * r * 0.76, cos(a) * r * 0.76, 0.0375), Vector3(r * 0.035, r * 0.12, 0.001), 0.0, b * Basis(Vector3.BACK, -a))
	for hand: Array in [[TAU * (3.0 + 13.0 / 60.0) / 12.0, 0.48, 0.07], [TAU * 13.0 / 60.0, 0.72, 0.045]]:
		var dir := Vector3(sin(hand[0]), cos(hand[0]), 0)
		_m.box(ink, at + b * (dir * r * hand[1] * 0.45 + Vector3(0, 0, 0.04)), Vector3(r * hand[2], r * hand[1], 0.002), 0.0, b * Basis(Vector3.BACK, -hand[0]))
