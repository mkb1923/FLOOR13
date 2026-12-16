@tool
class_name Ground
extends Place
## The rainy street, the lobby and, after the true escape, the empty lot.
## Local axes: lift at z 0, lobby z 0..8, pavement z 8.2..11.5, road beyond.

const HALF := 4.0
const DEPTH := 8.0
const BIKE := Vector3(5.2, 0, 12.5)
const START := Vector3(4.1, 0.1, 10.6)
const ENTRANCE := Vector3(0, 0, DEPTH + 0.2)

var building: Node3D
var vacant: Node3D
var lamps: Array[CeilingLamp] = []
var monitors: Array[CctvScreen] = []
var door_open := false

var _rain: Array[GPUParticles3D] = []
var _road: ShaderMaterial
var _leaf: Node3D
var _leaf_shape: CollisionShape3D
var _sounds: Array[AudioStreamPlayer3D] = []
var gate: CollisionShape3D
var wheels: Array[MeshInstance3D] = []
var _bike_light: SpotLight3D
var _steam: GPUParticles3D


func _ready() -> void:
	building = _group("Apartments")
	vacant = _group("VacantLot")
	_road = ShaderMaterial.new()
	_road.shader = load("res://shaders/street.gdshader")
	_road.set_shader_parameter(&"noise_tex", load("res://assets/textures/surface_noise.res"))
	_build_street()
	_build_lobby()
	_build_facade()
	_build_vacant()
	_build_motorcycle()
	_build_rain()
	if not Engine.is_editor_hint():
		_build_items()
	set_vacant(false)


# --- State ------------------------------------------------------------------

func set_rain(on: bool) -> void:
	_road.set_shader_parameter(&"rain", 1.0 if on else 0.0)
	for p in _rain:
		p.emitting = on
		p.visible = on


func set_vacant(on: bool) -> void:
	for pair: Array in [[building, not on], [vacant, on]]:
		pair[0].visible = pair[1]
		pair[0].process_mode = Node.PROCESS_MODE_INHERIT if pair[1] else Node.PROCESS_MODE_DISABLED


func set_entrance(open: bool, instant := false) -> void:
	door_open = open
	if items.has("entrance"):
		items["entrance"].enabled = not open
	_leaf_shape.set_deferred(&"disabled", open)
	if instant:
		_leaf.rotation_degrees.y = 95.0 if open else 0.0
		return
	Audio.play_at(self, "creak" if open else "slam", ENTRANCE + Vector3(0, 1.2, 0), -10.0, 1.15)
	create_tween().tween_property(_leaf, "rotation_degrees:y", 95.0 if open else 0.0, 1.0 if open else 0.35).set_trans(Tween.TRANS_SINE)


func set_tea(warm: bool) -> void:
	_steam.emitting = warm


func set_headlight(on: bool) -> void:
	_bike_light.visible = on


# --- Construction -----------------------------------------------------------

func _build_street() -> void:
	var b := MeshBatch.new()
	var floors := Kit.static_body(self, "StreetBody", "tile")
	b.box(_road, Vector3(0, -0.11, 15.4), Vector3(44, 0.1, 7.8))
	b.box(_road, Vector3(0, -0.04, 9.85), Vector3(44, 0.1, 3.3), 0.02)
	b.box(_road, Vector3(0, -0.04, 20.8), Vector3(44, 0.1, 3.0), 0.02)
	Kit.collider(floors, Vector3(0, -0.24, 9.85), Vector3(44, 0.5, 3.4))
	Kit.collider(floors, Vector3(0, -0.31, 15.4), Vector3(44, 0.5, 8.0))
	Kit.collider(floors, Vector3(0, -0.24, 20.8), Vector3(44, 0.5, 3.0))
	# A shallow ramp hides the kerb from the character controller.
	var kerb := Kit.collider(floors, Vector3(0, -0.06, 11.55), Vector3(44, 0.1, 0.5))
	kerb.rotation.x = 0.14
	for x: float in [-15.0, 15.0]:
		var wall := Kit.collider(floors, Vector3(x, 2, 14), Vector3(0.3, 5, 16))
		if x>0: gate = wall
	Kit.collider(floors, Vector3(0, 2, 18.8), Vector3(44, 5, 0.3))
	# Street lamps.
	var pole := Kit.painted(Color(0.09, 0.1, 0.1), 0.3)
	for at: Array in [[-6.5, 11.2, true], [8.6, 11.2, true], [1.5, 19.6, false]]:
		var lean := -1.0 if at[1] > 15.0 else 1.0
		b.cylinder(pole, Vector3(at[0], 0, at[1]), Vector3(at[0], 5.4, at[1]), 0.07, 0.05)
		b.cylinder(pole, Vector3(at[0], 5.35, at[1]), Vector3(at[0], 5.6, at[1] + lean * 1.2), 0.035)
		b.box(pole, Vector3(at[0], 5.58, at[1] + lean * 1.4), Vector3(0.26, 0.09, 0.6), 0.02)
		var l := SpotLight3D.new()
		l.position = Vector3(at[0], 5.48, at[1] + lean * 1.4)
		l.rotation_degrees.x = -90
		l.light_color = Color(1.0, 0.76, 0.48)
		l.light_energy = 9.0
		l.spot_range = 11.0
		l.spot_angle = 62.0
		l.spot_angle_attenuation = 0.7
		l.light_volumetric_fog_energy = 0.7
		l.shadow_enabled = at[2]
		l.shadow_blur = 1.5
		add_child(l)
		Kit.collider(floors, Vector3(at[0], 1.0, at[1]), Vector3(0.2, 2.0, 0.2))
	b.commit(self, "Street")
	for x: float in [-6.5, 8.6]:
		b.box(Kit.emissive(Color(1.0, 0.7, 0.38), 6.0), Vector3(x, 5.53, 12.6), Vector3(0.2, 0.015, 0.5))
	b.commit(self, "StreetBulbs", false)
	# Neighbours and the far side of the road: silhouettes with a few windows.
	var dark := Kit.plain(Color(0.11, 0.115, 0.125), 0.95)
	for n: Array in [[-13.5, 4.0, 9.0, 14.0, 8.2], [13.5, 4.0, 9.0, 11.0, 8.2], [-12.0, 26.0, 14.0, 13.0, 8.0], [3.0, 26.0, 15.0, 17.0, 8.0], [17.0, 26.0, 12.0, 10.0, 8.0]]:
		b.box(dark, Vector3(n[0], n[3] * 0.5, n[1]), Vector3(n[2], n[3], n[4]))
	b.commit(self, "Neighbours")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# A regular grid of dark panes; only a few people are still awake.
	var glass := Kit.plain(Color(0.012, 0.014, 0.018), 0.25)
	for x in range(-18, 22, 2):
		for floor_i in 4:
			b.box(glass, Vector3(x + 0.5, 2.4 + floor_i * 2.7, 21.99), Vector3(0.95, 1.25, 0.03))
	for i in 9:
		var c := Color(1.0, 0.72, 0.4) if rng.randf() < 0.7 else Color(0.5, 0.58, 0.7)
		var at := Vector3(rng.randi_range(-9, 9) * 2 + 0.5, 2.4 + rng.randi_range(0, 3) * 2.7, 21.97)
		b.box(Kit.emissive(c, rng.randf_range(0.05, 0.14)), at, Vector3(0.85, 1.15, 0.02))
		# Frame, crossbar and a half-drawn curtain.
		b.box(dark, at + Vector3(0, 0.0, -0.02), Vector3(0.06, 1.15, 0.02))
		b.box(dark, at + Vector3(0, 0.22, -0.02), Vector3(0.85, 0.05, 0.02))
		b.box(dark, at + Vector3(0.32 * (1 if i % 2 else -1), 0, -0.015), Vector3(0.2, 1.15, 0.01))
	b.commit(self, "FarWindows", false)


func _build_lobby() -> void:
	var b := MeshBatch.new()
	var walls := Kit.static_body(building, "LobbyWalls")
	var floors := Kit.static_body(building, "LobbyFloor", "tile")
	var plan := Plan.new(b, walls, floors, Kit.painted(Color(0.42, 0.39, 0.32), 0.07), Kit.floor_tile(), Kit.plain(Color(0.42, 0.41, 0.38), 0.95))
	plan.build([Rect2(-HALF, 0, HALF * 2, DEPTH)], [[0, 0.0, 0.0, Elevator.OPENING_HALF * 2 + 0.2, Elevator.DOOR_HEIGHT + 0.1], [0, DEPTH, 0.0, 3.4, 2.4]])
	# Threshold between lobby and pavement.
	b.box(Kit.concrete(), Vector3(0, -0.05, 8.15), Vector3(3.4, 0.1, 0.4))
	Kit.collider(floors, Vector3(0, -0.25, 8.15), Vector3(3.6, 0.5, 0.5))
	var wood := Kit.wood(Color(0.17, 0.095, 0.05), 5.0)
	var steel := Kit.dark_steel()
	for x: float in [-3.98, 3.98]:
		b.box(wood, Vector3(x, 0.55, 4.0), Vector3(0.03, 1.1, 7.9), 0.004)
		b.box(wood, Vector3(x, 1.11, 4.0), Vector3(0.05, 0.04, 7.9), 0.006)
	# Security desk.
	var body := Kit.static_body(building, "LobbyProps", "metal")
	b.box(wood, Vector3(2.35, 0.55, 5.0), Vector3(0.12, 1.1, 2.4), 0.01)
	b.box(wood, Vector3(2.75, 0.74, 5.0), Vector3(0.7, 0.04, 2.36), 0.008)
	b.box(wood, Vector3(2.4, 1.11, 5.0), Vector3(0.34, 0.04, 2.5), 0.01)
	Kit.collider(body, Vector3(2.68, 0.56, 5.0), Vector3(0.86, 1.12, 2.5))
	Rooms._chair(b, Vector3(3.4, 0, 5.1), 1.9)
	for z: float in [4.45, 5.15]:
		b.box(Kit.plain(Color(0.03, 0.03, 0.032), 0.5), Vector3(2.66, 1.02, z), Vector3(0.1, 0.42, 0.58), 0.012)
		b.box(steel, Vector3(2.66, 0.79, z), Vector3(0.16, 0.06, 0.2), 0.006)
	# Unclaimed envelopes protrude from a few slots.
	for row in 4:
		for col in 8:
			var c := Vector3(-3.93, 0.98 + row * 0.2, 2.4 + col * 0.29)
			b.box(Kit.painted(Color(0.2, 0.22, 0.2), 0.3), c, Vector3(0.12, 0.185, 0.275), 0.006)
			b.box(steel, c + Vector3(0.062, 0.05, 0), Vector3(0.004, 0.015, 0.17))
			if (row * 8 + col) in [2, 6, 11, 16, 17, 27]:
				b.box(Kit.plain(Color(0.55,0.48,0.34)), c + Vector3(0.1,0.037,0), Vector3(0.085,0.003,0.146), 0.0, Basis(Vector3.BACK,-0.32))
	# Potted plant and floor mat.
	b.cylinder(Kit.plain(Color(0.16, 0.07, 0.04), 0.8), Vector3(-3.4, 0, 7.3), Vector3(-3.4, 0.4, 7.3), 0.17, 0.23)
	for i in 16:
		var a := i * 2.4
		b.box(Kit.plain(Color(0.035, 0.07, 0.03), 0.7), Vector3(-3.4 + cos(a) * 0.16, 0.75 + 0.03 * (i % 5), 7.3 + sin(a) * 0.16), Vector3(0.05, 0.75, 0.008), 0.0, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.35))
	b.box(Kit.plain(Color(0.04, 0.038, 0.035), 1.0), Vector3(0, 0.006, 7.2), Vector3(1.8, 0.012, 1.1))
	# The tea.
	b.cylinder(Kit.plain(Color(0.6, 0.58, 0.5), 0.25), Vector3(2.4, 1.13, 5.75), Vector3(2.4, 1.136, 5.75), 0.055)
	b.cylinder(Kit.plain(Color(0.35, 0.12, 0.04), 0.08), Vector3(2.4, 1.137, 5.75), Vector3(2.4, 1.2, 5.75), 0.022, 0.03)
	# Plate with the number the courier will need later.
	b.box(Kit.plain(Color(0.62, 0.6, 0.52), 0.6), Vector3(2.287, 0.84, 5.0), Vector3(0.006, 0.26, 0.74))
	b.commit(building, "Lobby")
	var l := Kit.label(building, "SIGN_LOBBY_SECURITY", Vector3(2.281, 0.84, 5.0), 0.062, Color(0.08, 0.05, 0.04))
	l.rotation_degrees.y = -90
	_steam = GPUParticles3D.new()
	_steam.position = Vector3(2.4, 1.22, 5.75)
	_steam.amount = 10
	_steam.lifetime = 2.4
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.1
	pm.gravity = Vector3(0, 0.03, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	_steam.process_material = pm
	var puff := QuadMesh.new()
	puff.size = Vector2(0.05, 0.07)
	var soft := StandardMaterial3D.new()
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var blob := GradientTexture2D.new()
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(0.5, 0.0)
	blob.gradient = Gradient.new()
	blob.gradient.set_color(0, Color(0.8, 0.8, 0.8, 0.09))
	blob.gradient.set_color(1, Color(0.8, 0.8, 0.8, 0.0))
	soft.albedo_texture = blob
	puff.material = soft
	_steam.draw_pass_1 = puff
	building.add_child(_steam)
	for z: float in [2.2, 5.8]:
		var lamp := CeilingLamp.new()
		lamp.position = Vector3(0, 2.7, z)
		building.add_child(lamp)
		lamps.append(lamp)
	# What the floor and walls throw back at the ceiling.
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 1.1, 4.4)
	fill.light_color = Color(1.0, 0.92, 0.78)
	fill.light_energy = 0.4
	fill.light_specular = 0.0
	fill.omni_range = 7.0
	building.add_child(fill)


func _build_facade() -> void:
	var b := MeshBatch.new()
	var render := Kit.concrete()
	var body := Kit.static_body(building, "FacadeBody")
	for s: float in [-1.0, 1.0]:
		b.box(render, Vector3(s * 5.35, 1.6, 8.15), Vector3(7.3, 3.2, 0.1))
		Kit.collider(body, Vector3(s * 5.35, 1.6, 8.15), Vector3(7.3, 3.2, 0.1))
	b.box(render, Vector3(0, 9.6, 4.1), Vector3(18, 14.4, 8.2))
	b.box(render, Vector3(0, 2.62, 8.15), Vector3(3.4, 0.45, 0.1))
	b.box(render, Vector3(0, 3.05, 8.9), Vector3(4.4, 0.16, 1.5), 0.02)
	b.box(Kit.painted(Color(0.12, 0.11, 0.1), 0.4), Vector3(0, 2.98, 9.66), Vector3(4.4, 0.3, 0.05), 0.01)
	var glass := Kit.plain(Color(0.015, 0.018, 0.022), 0.08, 0.4)
	var frame := Kit.painted(Color(0.2, 0.19, 0.17), 0.4)
	for floor_no in 5:
		for col in 6:
			var c := Vector3(-7.5 + col * 3.0, 4.6 + floor_no * 2.8, 8.21)
			b.box(frame, c, Vector3(1.5, 1.5, 0.06), 0.01)
			b.box(glass, c + Vector3(0, 0, 0.012), Vector3(1.36, 1.36, 0.05))
			b.box(frame, c + Vector3(0, 0, 0.03), Vector3(0.05, 1.4, 0.04))
			b.box(render, c + Vector3(0, -0.82, 0.08), Vector3(1.7, 0.08, 0.26), 0.01)
	b.commit(building, "Facade")
	for c: Array in [[4, 1, 0.5], [1, 3, 0.25]]:
		b.box(Kit.emissive(Color(1.0, 0.7, 0.38), c[2]), Vector3(-7.5 + c[0] * 3.0 - 0.34, 4.6 + c[1] * 2.8, 8.25), Vector3(0.62, 1.3, 0.02))
	b.box(Kit.emissive(Color(0.9, 0.95, 1.0), 2.6), Vector3(0, 2.955, 8.8), Vector3(1.1, 0.03, 0.12))
	b.commit(building, "LitWindows", false)
	var porch := OmniLight3D.new()
	porch.position = Vector3(0, 2.7, 8.9)
	porch.light_color = Color(0.85, 0.93, 1.0)
	porch.light_energy = 1.2
	porch.omni_range = 5.0
	porch.shadow_enabled = true
	building.add_child(porch)
	# Glazed entrance: fixed panes either side of one hinged leaf.
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.35, 0.42, 0.42, 0.14)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.04
	pane.metallic_specular = 0.7
	var steel := Kit.dark_steel()
	for x: float in [-1.68, -0.6, 0.6, 1.68]:
		b.box(steel, Vector3(x, 1.2, 8.2), Vector3(0.06, 2.4, 0.08), 0.006)
	for s: float in [-1.14, 1.14]:
		for y: float in [0.04, 2.36]:
			b.box(steel, Vector3(s, y, 8.2), Vector3(1.06, 0.08, 0.08), 0.006)
	b.box(steel, Vector3(0, 2.3, 8.2), Vector3(1.2, 0.2, 0.08), 0.006)
	b.commit(building, "EntranceFrame")
	for s: float in [-1.14, 1.14]:
		b.box(pane, Vector3(s, 1.2, 8.2), Vector3(1.02, 2.26, 0.012))
		Kit.collider(body, Vector3(s, 1.2, 8.2), Vector3(1.14, 2.4, 0.1))
	b.commit(building, "EntranceGlass", false)
	Kit.collider(body, Vector3(0, 2.5, 8.2), Vector3(3.4, 0.5, 0.1))
	_leaf = Node3D.new()
	_leaf.position = Vector3(-0.56, 0, 8.2)
	building.add_child(_leaf)
	for x: float in [0.04, 1.08]:
		b.box(steel, Vector3(x, 1.1, 0), Vector3(0.07, 2.18, 0.05), 0.006)
	for y: float in [0.06, 2.15]:
		b.box(steel, Vector3(0.56, y, 0), Vector3(1.0, 0.1, 0.05), 0.006)
	for z: float in [-0.06, 0.06]:
		b.cylinder(Kit.steel(), Vector3(0.98, 0.8, z), Vector3(0.98, 1.4, z), 0.012)
	b.commit(_leaf, "Leaf")
	b.box(pane, Vector3(0.56, 1.1, 0), Vector3(0.98, 2.0, 0.012))
	b.commit(_leaf, "LeafGlass", false)
	var door := Kit.static_body(building, "EntranceBody", "metal")
	_leaf_shape = Kit.collider(door, Vector3(0, 1.1, 8.2), Vector3(1.16, 2.2, 0.08))
	# Intercom.
	b.box(Kit.painted(Color(0.25, 0.25, 0.24), 0.2), Vector3(2.15, 1.4, 8.215), Vector3(0.2, 0.36, 0.05), 0.01)
	for i in 12:
		b.box(Kit.plain(Color(0.5, 0.5, 0.47), 0.4), Vector3(2.105 + (i % 3) * 0.045, 1.42 - floorf(i / 3.0) * 0.042, 8.243), Vector3(0.033, 0.03, 0.01), 0.004)
	b.commit(building, "Intercom")
	b.box(Kit.emissive(Color(0.95, 0.5, 0.12), 1.4), Vector3(2.15, 1.52, 8.243), Vector3(0.14, 0.045, 0.004))
	b.commit(building, "IntercomDisplay", false)


func _build_vacant() -> void:
	var b := MeshBatch.new()
	var mud := Kit.plain(Color(0.045, 0.04, 0.032), 0.95)
	var body := Kit.static_body(vacant, "LotBody", "soft")
	b.box(mud, Vector3(0, -0.05, 0.0), Vector3(18, 0.1, 16.4))
	Kit.collider(body, Vector3(0, -0.25, 0.0), Vector3(18, 0.5, 16.4))
	Kit.collider(body, Vector3(0, 2, -8.0), Vector3(18, 5, 0.3))
	b.box(Kit.concrete(), Vector3(0, 1.1, -8.2), Vector3(18, 2.2, 0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 130
	var grass := Kit.plain(Color(0.05, 0.06, 0.028), 0.9)
	for i in 1300:
		var p := Vector3(rng.randf_range(-8.6, 8.6), 0, rng.randf_range(-7.6, 7.6))
		var h := rng.randf_range(0.08, 0.42)
		for k in 3:
			b.box(grass, p + Vector3(rng.randf_range(-0.08, 0.08), h * 0.45, rng.randf_range(-0.08, 0.08)), Vector3(0.012, h, 0.004), 0.0, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.4, 0.4)))
	for i in 26:
		b.box(Kit.concrete(), Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(0.0, 0.1), rng.randf_range(-7.0, 7.0)), Vector3(rng.randf_range(0.15, 0.6), rng.randf_range(0.1, 0.3), rng.randf_range(0.15, 0.5)), 0.02, Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU))
	# A sagging fence along the pavement with one gap.
	for i in 10:
		var x := -8.6 + i * 1.91
		b.cylinder(Kit.painted(Color(0.16, 0.17, 0.16), 0.7), Vector3(x, 0, 8.0), Vector3(x + 0.04 * (i % 3), 1.5, 8.0), 0.025)
		if i < 9 and i != 4:
			for y: float in [0.5, 0.95, 1.4]:
				b.cylinder(Kit.painted(Color(0.16, 0.17, 0.16), 0.7), Vector3(x, y, 8.0), Vector3(x + 1.91, y - 0.05 * (i % 2), 8.0), 0.006, -1.0, 6, false)
	Kit.collider(body, Vector3(0, 0.8, 8.0), Vector3(18, 1.6, 0.1))
	b.commit(vacant, "Lot")
	# The sky is clearing: moonlight, and the city that was always behind it.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 148, 0)
	moon.light_color = Color(0.62, 0.74, 1.0)
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.light_volumetric_fog_energy = 0.4
	vacant.add_child(moon)
	var far := Kit.plain(Color(0.006, 0.007, 0.01), 1.0)
	var lit := Kit.emissive(Color(1.0, 0.75, 0.45), 1.4)
	for i in 9:
		var size := Vector3(rng.randf_range(5, 9), rng.randf_range(7, 20), 6)
		var at := Vector3(-34 + i * 8.5, 0, rng.randf_range(-38, -30))
		b.box(far, at + Vector3(0, size.y * 0.5, 0), size)
		for k in 7:
			b.box(lit, at + Vector3(rng.randf_range(-0.42, 0.42) * size.x, 2.0 + floorf(rng.randf() * (size.y - 3.0) / 1.5) * 1.5, 3.02), Vector3(0.5, 0.75, 0.04))
	b.commit(vacant, "City", false)


func _build_motorcycle() -> void:
	var n := Node3D.new()
	n.name = "Motorcycle"
	n.position = BIKE + Vector3(0, -0.06, 0)
	n.rotation_degrees = Vector3(0, 98, 0)
	add_child(n)
	var b := MeshBatch.new()
	var rubber := Kit.plain(Color(0.015, 0.015, 0.015), 0.85)
	var paint := Kit.plain(Color(0.24, 0.03, 0.018), 0.22, 0.2)
	var metal := Kit.plain(Color(0.3, 0.3, 0.31), 0.3, 0.9)
	var dark := Kit.plain(Color(0.03, 0.03, 0.032), 0.5)
	for z: float in [-0.64, 0.64]:
		var rim := MeshBatch.new()
		rim.torus(rubber, Vector3(0, 0, 0), Vector3.RIGHT, 0.26, 0.052, 30, 10)
		rim.torus(metal, Vector3(0, 0, 0), Vector3.RIGHT, 0.205, 0.012, 26, 6)
		rim.cylinder(metal, Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0), 0.045)
		rim.cylinder(metal, Vector3(0.05, 0, 0), Vector3(0.056, 0, 0), 0.11)
		for i in 8:
			var a := TAU * i / 8.0
			rim.cylinder(metal, Vector3(0, 0, 0), Vector3(0, sin(a) * 0.2, cos(a) * 0.2), 0.004, -1.0, 5, false)
		for j in 24:
			var angle:=j*TAU/24.
			var radial:=Vector3(0,sin(angle),cos(angle))
			rim.cylinder(dark,radial*.091+Vector3.RIGHT*.056,radial*.091+Vector3.RIGHT*.057,.005,-1,6)
			for side:float in [-1.,1.]:
				var crown:=radial*.309+Vector3.RIGHT*.012*side
				rim.cylinder(rubber,crown,radial*.298+Vector3.RIGHT*.035*side+Vector3.RIGHT.cross(radial)*.021,.0045,.003,5)
		var wheel := rim.commit(n,"Rim")
		wheel.position = Vector3(0,0.31,z)
		wheels.append(wheel)
		b.box(paint, Vector3(0, 0.6, z * 1.04), Vector3(0.13, 0.025, 0.42), 0.012)
	for s: float in [-0.075, 0.075]:
		b.cylinder(metal, Vector3(s, 0.31, 0.64), Vector3(s, 0.98, 0.42), 0.018)
		b.cylinder(dark, Vector3(s, 0.31, -0.64), Vector3(s, 0.42, -0.1), 0.02)
		b.cylinder(metal, Vector3(s * 1.2, 0.34, -0.58), Vector3(s * 1.2, 0.72, -0.42), 0.022)
	b.cylinder(dark, Vector3(0, 0.95, 0.4), Vector3(0, 0.42, 0.05), 0.028)
	b.cylinder(dark, Vector3(0, 0.8, 0.3), Vector3(0, 0.75, -0.6), 0.028)
	b.box(Kit.plain(Color(0.12, 0.12, 0.125), 0.45, 0.7), Vector3(0, 0.43, 0.06), Vector3(0.26, 0.28, 0.34), 0.04)
	for i in 5:
		b.box(metal, Vector3(0, 0.5 + i * 0.022, 0.1), Vector3(0.24, 0.008, 0.2))
	b.cylinder(metal, Vector3(0.13, 0.36, 0.1), Vector3(0.15, 0.36, -0.72), 0.034, 0.045)
	b.sphere(paint, Vector3(0, 0.86, 0.14), 0.2, Vector3(0.78, 0.62, 1.25), 18, 32)
	var cap:=Vector3(0,.984,.14)
	b.cylinder(dark,cap-Vector3.UP*.01,cap,.055,-1,32)
	b.torus(metal,cap,Vector3.UP,.045,.005)
	b.cylinder(metal,cap,cap+Vector3.UP*.003,.032,-1,24)
	b.box(dark,cap+Vector3.UP*.004,Vector3(.021,.003,.005))
	for i in 6:
		var bolt:=cap+Vector3(cos(i*PI/3),.08,sin(i*PI/3))*.045
		b.cylinder(dark,bolt,bolt+Vector3.UP*.002,.003,-1,6)
	for side:float in [-1.,1.]:
		for i in 11:
			b.torus(rubber,Vector3(side*(.25+.01*i),1.06,.30),Vector3.RIGHT,.019,.0018,12,4)
		var clamp:=Vector3(.22*side,1.06,.32)
		b.box(dark,clamp,Vector3(.044,.05,.058),.009)
		b.box(paint,clamp+Vector3.UP*.025,Vector3(.021,.009,.019),.003)
		b.cylinder(metal,clamp,clamp+Vector3(.122*side,-.02,.067),.006,.004)
		b.sphere(metal,clamp+Vector3(.122*side,-.02,.067),.009)
		var last:=clamp
		for i in 9:
			var u:float=(i+1)/9.
			var next:=clamp+Vector3(-.17*side*u,-.16*u+.038*sin(PI*u),.092*sin(PI*u))
			b.cylinder(rubber,last,next,.004,-1,6,false)
			last=next
	b.box(dark, Vector3(0, 0.85, -0.3), Vector3(0.25, 0.09, 0.6), 0.04)
	b.cylinder(dark, Vector3(-0.34, 1.06, 0.3), Vector3(0.34, 1.06, 0.3), 0.013)
	for s: float in [-1.0, 1.0]:
		b.cylinder(rubber, Vector3(s * 0.24, 1.06, 0.3), Vector3(s * 0.37, 1.06, 0.3), 0.019)
		b.cylinder(dark, Vector3(s * 0.22, 1.06, 0.31), Vector3(s * 0.28, 1.22, 0.33), 0.006)
		b.box(Kit.plain(Color("576975"),0.14),Vector3(s*0.29,1.25,0.319),Vector3(0.097,0.055,0.005),0.002)
		b.box(dark, Vector3(s * 0.29, 1.25, 0.33), Vector3(0.11, 0.065, 0.015), 0.01)
	b.cylinder(dark, Vector3(0, 0.95, 0.44), Vector3(0, 0.95, 0.56), 0.07, 0.085, 18)
	b.cylinder(metal, Vector3(-0.1, 0.28, 0.0), Vector3(-0.28, 0.02, -0.06), 0.012)
	# Brake lens, amber reflectors and rubber fork gaiters.
	b.box(Kit.plain(Color(0.37,0.012,0.006),0.16), Vector3(0,0.76,-0.81), Vector3(0.16,0.045,0.04),0.008)
	for side: float in [-1.0,1.0]:
		b.box(Kit.plain(Color(0.76,0.31,0.035),0.23),Vector3(side*0.09,0.53,0.57),Vector3(0.012,0.064,0.023),0.004)
		for j in 5:
			b.torus(rubber,Vector3(side*0.075,0.66+j*0.018,0.525-j*0.006),Vector3(0,1,-0.33).normalized(),0.02,0.004,10,4)
	# Insulated delivery box.
	b.box(Kit.painted(Color(0.2, 0.05, 0.025), 0.1), Vector3(0, 1.1, -0.62), Vector3(0.44, 0.42, 0.42), 0.02)
	b.box(Kit.plain(Color(0.4, 0.4, 0.36), 0.5), Vector3(0, 1.15, -0.62), Vector3(0.446, 0.035, 0.426), 0.004)
	b.box(dark, Vector3(0, 0.88, -0.62), Vector3(0.3, 0.02, 0.36))
	for side: float in [-1.0,1.0]:
		b.cylinder(metal,Vector3(side*0.37,1.06,0.3),Vector3(side*0.396,1.06,0.3),0.02)
		b.box(Kit.plain(Color("79909a"),0.12,0.74),Vector3(side*0.29,1.258,0.315),Vector3(0.087,0.007,0.003))
		b.cylinder(dark,Vector3(side*0.19,0.54,0.24),Vector3(side*0.16,0.89,0.39),0.022)
		for i in 6:
			b.box(metal,Vector3(side*0.158,0.42+i*0.024,0.07),Vector3(0.034,0.008,0.21))
	b.torus(metal,Vector3(0,0.95,0.565),Vector3.BACK,0.083,0.008,32)
	b.torus(dark,Vector3(0,0.95,0.568),Vector3.BACK,0.069,0.004,32)
	for sign_x:float in [-1.,1.]:
		var strap:=Vector3(sign_x*.139,1.1,-.62)
		b.box(rubber,strap,Vector3(.029,.43,.438),.004)
		b.box(metal,strap+Vector3(0,.012,-.221),Vector3(.045,.051,.009),.004)
		b.box(dark,strap+Vector3(0,.012,-.226),Vector3(.032,.036,.007))
		var base:=Vector3(sign_x*.117,.34,-.55)
		var axis:=Vector3(0,.33,.165)
		b.cylinder(metal,base,base+axis,.015)
		var prev:=base+Vector3.RIGHT*.028
		for j in range(1,65):
			var a:=TAU*j/8.
			var next:=base+axis*(j/64.)+Vector3.RIGHT*cos(a)*.028+axis.normalized().cross(Vector3.RIGHT)*sin(a)*.028
			b.cylinder(dark,prev,next,.006,-1,5)
			prev=next
	var port:=Vector3(.174,.295,-.22)
	var outlet:=Vector3(.191,.43,-.781)
	b.cylinder(metal,Vector3(.09,.38,.166),port,.028)
	b.cylinder(dark,port,port.lerp(outlet,.24),.029,.067)
	b.cylinder(metal,port.lerp(outlet,.24),outlet,.067,.049,16)
	b.cylinder(rubber,outlet,outlet+Vector3.FORWARD*.003,.036,-1,16)
	b.commit(n, "Bike")
	b.cylinder(Kit.emissive(Color(1.0, 0.92, 0.75), 4.0), Vector3(0, 0.95, 0.56), Vector3(0, 0.95, 0.565), 0.07, -1.0, 18)
	b.box(Kit.emissive(Color(1.0, 0.05, 0.02), 2.0), Vector3(0, 0.78, -0.84), Vector3(0.1, 0.04, 0.02), 0.004)
	b.commit(n, "BikeLamps", false)
	_bike_light = SpotLight3D.new()
	_bike_light.position = Vector3(0, 0.95, 0.6)
	_bike_light.rotation_degrees = Vector3(-6, 180, 0)
	_bike_light.light_color = Color(1.0, 0.92, 0.75)
	_bike_light.light_energy = 5.0
	_bike_light.spot_range = 12.0
	_bike_light.spot_angle = 26.0
	_bike_light.light_volumetric_fog_energy = 2.0
	n.add_child(_bike_light)
	Kit.collider(Kit.static_body(n, "BikeBody", "metal"), Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 1.7))


func _build_rain() -> void:
	for z: float in [9.4, 15.0]:
		var p := GPUParticles3D.new()
		p.position = Vector3(1.0, 7.0, z + (0.6 if z < 10.0 else 0.0))
		p.amount = 1500
		p.lifetime = 0.75
		p.preprocess = 1.0
		p.visibility_aabb = AABB(Vector3(-14, -9, -5), Vector3(28, 12, 10))
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(13, 0.5, 2.6 if z > 10.0 else 0.2)
		m.direction = Vector3(0.132, -1, 0.041)
		m.spread = 2.3
		m.initial_velocity_min = 9.0
		m.initial_velocity_max = 11.0
		p.process_material = m
		if z < 10.0:
			# Keep the pavement strip just outside the canopy and facade.
			p.position.z = 10.75
			m.emission_box_extents.z = 0.85
		var streak := QuadMesh.new()
		streak.size = Vector2(0.005, 0.29)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.fixed_fps = 30
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.7, 0.75, 0.85, 0.16)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		# Drops right in front of the eye would be bars, not rain.
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 0.8
		mat.distance_fade_max_distance = 2.6
		streak.material = mat
		p.draw_pass_1 = streak
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_rain.append(p)


func _build_items() -> void:
	for z: float in [4.45, 5.15]:
		monitors.append(CctvScreen.create(building, Vector3(2.712, 1.02, z), 90.0, Vector2(0.52, 0.36), 0.3))
	item("intercom", "PROMPT_INTERCOM", Vector3(2.15, 1.4, 8.26), Vector3(0.3, 0.46, 0.14), building)
	item("entrance", "PROMPT_DOOR", Vector3(0, 1.1, 8.2), Vector3(1.1, 2.1, 0.2), building)
	item("tea", "PROMPT_LOOK", Vector3(2.4, 1.18, 5.75), Vector3(0.22, 0.2, 0.25), building)
	item("lobby_cctv", "PROMPT_CCTV", Vector3(2.68, 1.05, 4.8), Vector3(0.3, 0.5, 1.4), building)
	item("bike", "PROMPT_BIKE", BIKE + Vector3(0, 0.7, 0), Vector3(1.8, 1.2, 0.6))
	zone("g_entrance", Vector3(0, 1.2, 9.2), Vector3(2.6, 2.2, 1.6))
	zone("g_lobby", Vector3(0, 1.2, 6.4), Vector3(7.6, 2.2, 2.4))
	zone("g_lift", Vector3(0, 1.2, 1.6), Vector3(3.0, 2.2, 2.6))
	zone("g_street", Vector3(0, 1.2, 12.8), Vector3(26.0, 2.2, 5.6))
	zone("g_bike", Vector3(4.6, 1.2, 11.6), Vector3(4.4, 2.2, 3.4))
