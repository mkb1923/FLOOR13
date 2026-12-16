@tool
class_name Elevator
extends Node3D
## Lift with paired landing/cabin doors and an explicit state machine.
## Origin is the threshold centre on the corridor wall; the cabin is at -Z.
## The cabin never moves: motion is sold with sound, light and the readouts.

signal state_changed(state: State)
signal call_pressed
signal panel_pressed
signal refused(where: StringName)
signal ride_requested
signal obstructed
signal doors_opened
signal doors_closed

enum State { CLOSED, OPENING, OPEN, CLOSING, MOVING }

const OPENING_HALF := 0.55
const DOOR_HEIGHT := 2.1
const DOOR_TIME := 1.75
const PANEL_SHIFT := 0.545
## Slightly wider than half the opening, so closed panels overlap the jambs.
const PANEL_WIDTH := 0.6
const CABIN_HALF := 0.85
const CABIN_FRONT := -0.39
const CABIN_BACK := -2.15
const CABIN_HEIGHT := 2.4
const CABIN_CENTER := Vector3(0, 0, -1.3)
const ARRIVAL_TIME := 3.2

var state := State.CLOSED
## Set by the loop data. A dead control buzzes and emits `refused`.
var call_enabled := true
var panel_enabled := true
## Seconds an empty, open lift waits before closing. 0 disables it.
var auto_close := 0.0
## What the display counts through while the cabin is called.
var approach: Array[String] = ["10", "11", "12", "13"]

var cabin_light: OmniLight3D

var _panels: Array[AnimatableBody3D] = []
var _glass: Array[ShaderMaterial] = []
var _displays: Array[SegmentDisplay] = []
var _tube: StandardMaterial3D
var _call_lamp: StandardMaterial3D
var _ground_lamp: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _cabin_zone: Area3D
var _doorway_zone: Area3D
var _openness := 0.0
var _idle := 0.0
var _travel := 0.0
var _arriving := false
var _ride_pending := false
var _light_energy := 1.5


func _ready() -> void:
	_build_shell()
	_build_doors()
	_build_controls()
	_build_light()
	set_display("13")
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	_hum = Audio.loop_at(self, "loop_elevator", Vector3(0, 2.2, -1.3), -60.0, 14.0)


func _physics_process(delta: float) -> void:
	match state:
		State.OPENING, State.CLOSING:
			if state == State.CLOSING and is_doorway_blocked():
				open()
				if _ride_pending:
					obstructed.emit()
				return
			var step := delta / DOOR_TIME
			_set_openness(_openness + (step if state == State.OPENING else -step))
			if state == State.OPENING and _openness >= 1.0:
				_set_state(State.OPEN)
				doors_opened.emit()
			elif state == State.CLOSING and _openness <= 0.0:
				_set_state(State.CLOSED)
				doors_closed.emit()
				_finish_close()
		State.OPEN:
			if _ride_pending:
				# Somebody stood in the doorway: try again once it is clear.
				_idle += delta
				if not is_doorway_blocked():
					if not has_player():
						_ride_pending = false
					elif _idle > 0.8:
						close()
			elif auto_close > 0.0 and not has_player() and not is_doorway_blocked():
				_idle += delta
				if _idle >= auto_close:
					close()
			else:
				_idle = 0.0
		State.MOVING:
			_travel = fmod(_travel + delta * 0.42, 1.0)
			for g in _glass:
				g.set_shader_parameter(&"travel", _travel)


# --- Commands ---------------------------------------------------------------

func press_call() -> void:
	Audio.play_at(self, "button", Vector3(0.82, 1.1, 0.05), -4.0)
	call_pressed.emit()
	if not call_enabled:
		_refuse(&"call", Vector3(0.82, 1.1, 0.05))
	elif state == State.CLOSING:
		open()
	elif state == State.CLOSED and not _arriving:
		_arrive()


func press_panel() -> void:
	Audio.play_at(self, "button", Vector3(0.8, 1.2, -0.8), -4.0)
	panel_pressed.emit()
	if not panel_enabled:
		_refuse(&"panel", Vector3(0.8, 1.2, -0.8))
	elif state == State.CLOSED and has_player():
		ride_requested.emit()
	elif state in [State.OPEN, State.OPENING]:
		_ride_pending = true
		_ground_lamp.emission_energy_multiplier = 3.0
		close()


func open() -> void:
	if state in [State.CLOSED, State.CLOSING]:
		_ground_lamp.emission_energy_multiplier = 0.25
		Audio.play_at(self, "door_slide", Vector3(0, 1.2, -0.25), -3.0)
		_idle = 0.0
		_set_state(State.OPENING)


func close() -> void:
	if state in [State.OPEN, State.OPENING]:
		Audio.play_at(self, "door_slide", Vector3(0, 1.2, -0.25), -3.0, 0.97)
		_set_state(State.CLOSING)


## Only legal with closed doors. Returns false if the request is refused.
func begin_motion() -> bool:
	if state != State.CLOSED:
		return false
	_set_state(State.MOVING)
	_tween_hum(-11.0, 1.6)
	create_tween().tween_method(_set_motion, 0.0, 1.0, 1.2)
	return true


func end_motion() -> void:
	if state != State.MOVING:
		return
	_tween_hum(-60.0, 1.0)
	create_tween().tween_method(_set_motion, 1.0, 0.0, 0.8)
	Audio.play_at(self, "elevator_stop", Vector3(0, 2.0, -1.3), -5.0)
	_set_state(State.CLOSED)


func chime(wrong := false) -> void:
	Audio.play_at(self, "chime_wrong" if wrong else "chime", Vector3(0, 2.3, 0.05), -6.0)


func set_display(text: String) -> void:
	for d in _displays:
		d.text = text


## 0 is dark, 1 normal. Also drives the visible tube.
func set_light(level: float) -> void:
	cabin_light.light_energy = _light_energy * level
	cabin_light.visible = level > 0.0
	_tube.emission_energy_multiplier = 3.5 * level


func flicker(duration: float) -> void:
	while duration > 0.0:
		var beat := randf_range(0.04, 0.13)
		duration -= beat
		set_light([0.0, 0.15, 0.5, 1.0].pick_random())
		await get_tree().create_timer(beat, false).timeout
	set_light(1.0)


## Instantly puts the lift in a stable state between scripted scenes.
func snap(open_doors: bool) -> void:
	_ride_pending = false
	_arriving = false
	_tween_hum(-60.0, 0.3)
	_set_motion(0.0)
	_set_openness(1.0 if open_doors else 0.0)
	_set_state(State.OPEN if open_doors else State.CLOSED)


# --- Queries ----------------------------------------------------------------

func has_player() -> bool:
	return _cabin_zone.has_overlapping_bodies()


func is_doorway_blocked() -> bool:
	return _doorway_zone.has_overlapping_bodies()


# --- Internals --------------------------------------------------------------

func _arrive() -> void:
	_arriving = true
	_call_lamp.emission_energy_multiplier = 3.0
	_tween_hum(-20.0, 1.0)
	for text in approach:
		set_display(text)
		await get_tree().create_timer(ARRIVAL_TIME / approach.size(), false).timeout
		if not _arriving:
			return
	_arriving = false
	_tween_hum(-60.0, 0.6)
	_call_lamp.emission_energy_multiplier = 0.25
	chime()
	open()


func _finish_close() -> void:
	if not _ride_pending:
		return
	_ride_pending = false
	if has_player():
		ride_requested.emit()
	else:
		open()


func _refuse(where: StringName, at: Vector3) -> void:
	Audio.play_at(self, "refuse", at, -10.0)
	refused.emit(where)


func _set_state(new_state: State) -> void:
	if state != new_state:
		state = new_state
		state_changed.emit(state)


func _tween_hum(db: float, time: float) -> void:
	if _hum:
		create_tween().tween_property(_hum, "volume_db", db, time)


func _set_motion(v: float) -> void:
	for g in _glass:
		g.set_shader_parameter(&"motion", v)


func _set_openness(v: float) -> void:
	_openness = clampf(v, 0.0, 1.0)
	var eased := smoothstep(0.0, 1.0, _openness)
	for i in _panels.size():
		var side := -1.0 if i == 0 else 1.0
		_panels[i].position.x = side * (PANEL_WIDTH * 0.5 + PANEL_SHIFT * eased)


func _build_shell() -> void:
	var b := MeshBatch.new()
	var steel := Kit.steel()
	var dark := Kit.dark_steel()
	var panel := Kit.painted(Color(0.25, 0.22, 0.17), 0.16)
	var depth := CABIN_FRONT - CABIN_BACK
	var mid := (CABIN_FRONT + CABIN_BACK) * 0.5
	# Scuffed brass sill, with two recessed black guide channels.
	b.box(Kit.brass(),Vector3(0,0.002,CABIN_FRONT-0.042), Vector3(OPENING_HALF*2,0.004,0.08))
	for gap: float in [0.024,0.06]:
		b.box(dark,Vector3(0,0.0045,CABIN_FRONT-gap),Vector3(OPENING_HALF*2,0.002,0.009))
	# Cabin: rubber floor, three clad walls, ceiling tray, front returns.
	b.box(Kit.plain(Color(0.035, 0.034, 0.033), 0.7), Vector3(0, -0.02, mid), Vector3(CABIN_HALF * 2, 0.04, depth))
	for i in 11:
		b.box(Kit.plain(Color(0.05, 0.049, 0.047), 0.6), Vector3(-0.75 + i * 0.15, 0.001, mid), Vector3(0.05, 0.005, depth - 0.1), 0.002)
	b.box(dark, Vector3(0, CABIN_HEIGHT + 0.03, mid), Vector3(CABIN_HALF * 2 + 0.1, 0.06, depth + 0.1))
	for s: float in [-1.0, 1.0]:
		b.box(dark, Vector3(s * (CABIN_HALF + 0.03), CABIN_HEIGHT * 0.5, mid), Vector3(0.06, CABIN_HEIGHT, depth + 0.1))
		for k in 3:
			b.box(panel, Vector3(s * (CABIN_HALF - 0.002), 1.2, CABIN_FRONT - 0.3 - k * 0.58), Vector3(0.02, 2.02, 0.55), 0.007)
		b.cylinder(steel, Vector3(s * (CABIN_HALF - 0.065), 0.92, CABIN_FRONT - (0.62 if s > 0.0 else 0.15)), Vector3(s * (CABIN_HALF - 0.065), 0.92, CABIN_BACK + 0.12), 0.017)
		b.box(steel, Vector3(s * (CABIN_HALF + OPENING_HALF) * 0.5, CABIN_HEIGHT * 0.5, CABIN_FRONT + 0.025), Vector3(CABIN_HALF - OPENING_HALF, CABIN_HEIGHT, 0.05), 0.004)
	b.box(dark, Vector3(0, CABIN_HEIGHT * 0.5, CABIN_BACK - 0.03), Vector3(CABIN_HALF * 2, CABIN_HEIGHT, 0.06))
	for k in 3:
		b.box(panel, Vector3(-0.565 + k * 0.565, 1.2, CABIN_BACK + 0.002), Vector3(0.54, 2.02, 0.02), 0.007)
	b.cylinder(steel, Vector3(-0.72, 0.92, CABIN_BACK + 0.065), Vector3(0.72, 0.92, CABIN_BACK + 0.065), 0.017)
	b.box(steel, Vector3(0, (DOOR_HEIGHT + CABIN_HEIGHT) * 0.5, CABIN_FRONT + 0.025), Vector3(OPENING_HALF * 2, CABIN_HEIGHT - DOOR_HEIGHT, 0.05), 0.004)
	# Threshold, header closing the gap, landing architrave.
	b.box(steel, Vector3(0, -0.018, -0.18), Vector3(1.2, 0.04, 0.4), 0.004)
	for z: float in [-0.235, -0.305]:
		b.box(Kit.plain(Color(0.01, 0.01, 0.01), 0.9), Vector3(0, 0.0025, z), Vector3(1.2, 0.002, 0.016))
	b.box(dark, Vector3(0, DOOR_HEIGHT + 0.1, -0.19), Vector3(2.3, 0.17, 0.28))
	for s: float in [-1.0, 1.0]:
		b.box(steel, Vector3(s * (OPENING_HALF + 0.055), DOOR_HEIGHT * 0.5 + 0.05, -0.05), Vector3(0.11, DOOR_HEIGHT + 0.1, 0.17), 0.012)
	b.box(steel, Vector3(0, DOOR_HEIGHT + 0.065, -0.05), Vector3(OPENING_HALF * 2 + 0.22, 0.13, 0.17), 0.012)
	var tag := Vector3(0.56,1.58,CABIN_BACK+0.021)
	b.box(Kit.brass(),tag,Vector3(0.31,0.18,0.009),0.004)
	for x: float in [-0.13,0.13]:
		for y: float in [-0.064,0.064]:
			b.cylinder(steel,tag+Vector3(x,y,0.004),tag+Vector3(x,y,0.008),0.005)
	Kit.label(self,"1986   /   618\n   480 kg",tag+Vector3.BACK*0.008,0.023,Color("231f18"))
	for i in 19:
		b.box(dark,Vector3((i-9)*0.019,2.04,CABIN_BACK+0.016),Vector3(0.009,0.069,0.003))
	b.commit(self, "Shell")

	var body := Kit.static_body(self, "ShellBody", "metal")
	Kit.collider(body, Vector3(0, -0.5, -1.1), Vector3(2.6, 1.0, 2.4))
	Kit.collider(body, Vector3(0, CABIN_HEIGHT + 0.2, -1.2), Vector3(2.4, 0.4, 2.6))
	Kit.collider(body, Vector3(0, 1.2, CABIN_BACK - 0.2), Vector3(2.4, 2.6, 0.4))
	for s: float in [-1.0, 1.0]:
		Kit.collider(body, Vector3(s * (CABIN_HALF + 0.2), 1.2, mid), Vector3(0.4, 2.6, depth))
		# Solid door pockets: the player can never step in beside the doors.
		Kit.collider(body, Vector3(s * (OPENING_HALF + 0.5), 1.2, CABIN_FRONT * 0.5), Vector3(1.0, 2.6, -CABIN_FRONT))
	_cabin_zone = Kit.zone(self, "CabinZone", Vector3(0, 1.0, (CABIN_FRONT + CABIN_BACK) * 0.5 - 0.05), Vector3(1.5, 1.8, depth - 0.3))
	_doorway_zone = Kit.zone(self, "DoorwayZone", Vector3(0, 1.0, -0.27), Vector3(1.0, 1.8, 0.16))


func _build_doors() -> void:
	var steel := Kit.steel()
	for side: float in [-1.0, 1.0]:
		var body := AnimatableBody3D.new()
		body.name = "DoorLeft" if side < 0.0 else "DoorRight"
		body.sync_to_physics = false
		body.collision_layer = Kit.LAYER_WORLD
		body.collision_mask = 0
		add_child(body)
		_panels.append(body)
		Kit.collider(body, Vector3(0, DOOR_HEIGHT * 0.5, -0.27), Vector3(PANEL_WIDTH, DOOR_HEIGHT, 0.12))
		var glass := ShaderMaterial.new()
		glass.shader = load("res://shaders/door_window.gdshader")
		_glass.append(glass)
		var b := MeshBatch.new()
		for z: float in [-0.235, -0.305]:
			b.box(steel, Vector3(0, DOOR_HEIGHT * 0.5 + 0.01, z), Vector3(PANEL_WIDTH, DOOR_HEIGHT + 0.01, 0.036), 0.004)
		# Cabin side: a narrow frosted window in a raised frame.
		var wx := -side * 0.1
		for e: float in [-1.0, 1.0]:
			b.box(Kit.dark_steel(), Vector3(wx + e * 0.06, 1.4, -0.325), Vector3(0.02, 0.76, 0.014), 0.004)
			b.box(Kit.dark_steel(), Vector3(wx, 1.4 + e * 0.37, -0.325), Vector3(0.14, 0.02, 0.014), 0.004)
		b.box(Kit.plain(Color(0.015, 0.015, 0.015), 0.8), Vector3(-side * 0.297, DOOR_HEIGHT * 0.5, -0.27), Vector3(0.006, DOOR_HEIGHT, 0.1))
		b.commit(body, "Panels")
		b.box(glass, Vector3(wx, 1.4, -0.3235), Vector3(0.1, 0.72, 0.004))
		b.commit(body, "Window", false)
	_set_openness(0.0)


func _build_controls() -> void:
	var steel := Kit.steel()
	var dark := Kit.plain(Color(0.02, 0.02, 0.02), 0.5)
	var b := MeshBatch.new()
	_call_lamp = Kit.emissive(Color(1.0, 0.45, 0.1), 0.25)
	_ground_lamp = Kit.emissive(Color(1.0, 0.45, 0.1), 0.25)
	# Landing call station.
	b.box(steel, Vector3(0.84, 1.12, 0.006), Vector3(0.1, 0.22, 0.012), 0.004)
	b.cylinder(_call_lamp, Vector3(0.84, 1.1, 0.01), Vector3(0.84, 1.1, 0.0155), 0.024)
	b.cylinder(steel, Vector3(0.84, 1.1, 0.01), Vector3(0.84, 1.1, 0.021), 0.018)
	# Cabin panel on the right-hand wall.
	var px := CABIN_HALF - 0.016
	b.box(steel, Vector3(px, 1.2, -0.72), Vector3(0.016, 0.95, 0.27), 0.004)
	for i in 14:
		var pos := Vector3(px - 0.01, 0.84 + (i / 2) * 0.083, -0.67 - (0.1 if i % 2 == 0 else 0.0))
		b.cylinder(_ground_lamp if i == 0 else dark, pos, pos - Vector3(0.004, 0, 0), 0.024)
		b.cylinder(steel, pos, pos - Vector3(0.01, 0, 0), 0.019)
	for row in 4:
		for j in 7:
			var port:=Vector3(px-.009,1.524+.018*row,-.78+j*.02)
			b.cylinder(dark,port,port-Vector3.RIGHT*.002,.005,-1,6)
	b.commit(self, "Controls")
	for i in 14:
		var l := Kit.label(self, "Z" if i == 0 else str(i), Vector3(px - 0.0208, 0.84 + (i / 2) * 0.083, -0.67 - (0.1 if i % 2 == 0 else 0.0)), 0.02, Color(0.8, 0.78, 0.7))
		l.rotation_degrees.y = -90
	_displays.append(SegmentDisplay.create(self, Vector3(0, DOOR_HEIGHT + 0.072, 0.043), 0.07, 2))
	_displays.append(SegmentDisplay.create(self, Vector3(px - 0.013, 1.53, -0.72), 0.07, 2))
	_displays[1].rotation_degrees.y = -90
	_displays.append(SegmentDisplay.create(self, Vector3(0, DOOR_HEIGHT + 0.15, CABIN_FRONT - 0.006), 0.1, 2))
	_displays[2].rotation_degrees.y = 180
	if Engine.is_editor_hint():
		return
	Interactable.create(self, "CallButton", "PROMPT_CALL", Vector3(0.84, 1.12, 0.03), Vector3(0.22, 0.34, 0.08)).interacted.connect(press_call)
	Interactable.create(self, "CabinPanel", "PROMPT_GROUND", Vector3(px - 0.03, 1.2, -0.72), Vector3(0.1, 1.0, 0.36)).interacted.connect(press_panel)


func _build_light() -> void:
	_tube = Kit.emissive(Color(0.86, 0.95, 0.86), 3.5, Color(0.6, 0.62, 0.58))
	var b := MeshBatch.new()
	b.box(_tube, Vector3(0, CABIN_HEIGHT - 0.012, -1.3), Vector3(0.9, 0.016, 0.16))
	b.commit(self, "LightPanel", false)
	b.box(Kit.dark_steel(), Vector3(0, CABIN_HEIGHT - 0.01, -1.2), Vector3(1.0, 0.024, 0.03), 0.004)
	b.box(Kit.dark_steel(), Vector3(0, CABIN_HEIGHT - 0.01, -1.4), Vector3(1.0, 0.024, 0.03), 0.004)
	b.commit(self, "LightFrame", false)
	cabin_light = OmniLight3D.new()
	cabin_light.position = Vector3(0, CABIN_HEIGHT - 0.22, -1.3)
	cabin_light.light_color = Color(0.82, 0.95, 0.84)
	cabin_light.light_energy = _light_energy
	cabin_light.omni_range = 6.0
	cabin_light.omni_attenuation = 1.2
	cabin_light.light_size = 0.02
	cabin_light.shadow_enabled = true
	cabin_light.shadow_bias = 0.04
	add_child(cabin_light)
	var probe := ReflectionProbe.new()
	probe.position = Vector3(0, 1.3, -1.28)
	probe.size = Vector3(1.8, 2.5, 1.9)
	probe.interior = true
	probe.box_projection = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = 0.8
	add_child(probe)
