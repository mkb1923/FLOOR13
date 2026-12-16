class_name HorrorDirector
extends Node
## Vocabulary of the loop data: every `_do_*` method is an action that
## loops.json can use by name. Methods may await; sequences then wait for them.

signal line_requested(key: String, duration: float)
signal fade_requested(alpha: float, duration: float)
signal flag_raised(flag: String)

var player: Player
var elevator: Elevator
var building: Building
var environment: Environment

var _knock_id := 0
var _setup_id := 0


func has_action(action: String) -> bool:
	return has_method("_do_" + action)


func perform(action: String, args: Dictionary) -> void:
	if has_action(action):
		@warning_ignore("redundant_await")
		await call("_do_" + action, args)
	else:
		push_error("Unknown horror action: " + action)


func apply_setup(s: Dictionary) -> void:
	_knock_id += 1
	_setup_id += 1
	Kit.set_decay(s.get("decay", 0.2))
	building.set_lamp_look(Color(s.get("lamp_color", "ffe6b8")), s.get("lamp_energy", 1.6))
	building.set_reflections(s.get("reflections", 1.0))
	building.set_exit_sign(Color(s.get("exit_sign", "0dbf40")), s.get("exit_energy", 0.0))
	building.set_notice(s.get("notice_title", "NOTICE_1_TITLE"))
	building.set_shoes(s.get("shoes", "normal"))
	environment.volumetric_fog_density = s.get("fog", 0.03)
	environment.fog_density = float(s.get("fog", 0.03)) * 0.6
	environment.ambient_light_energy = s.get("ambient", 0.3)
	for i in building.lamps.size():
		building.lamps[i].set_mode(CeilingLamp.MODES[s.get("lamps", {}).get(str(i), s.get("lamp_mode", "steady"))])
	for slot: String in building.doors:
		var d := building.doors[slot]
		d.barred = false
		d.swing(s.get("doors", {}).get(slot, 0.0))
		if slot in Building.FLATS:
			d.set_number(s.get("numbers", {}).get(slot, "13%02d" % slot.substr(1).to_int()))
			d.set_under_light(slot in s.get("lit_doors", []))
	elevator.call_enabled = s.get("call", true)
	elevator.panel_enabled = s.get("panel", true)
	elevator.auto_close = s.get("auto_close", 0.0)
	Audio.set_ambience(s.get("ambience", {}))


# --- Helpers ----------------------------------------------------------------

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _vec(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])


## "a3" style slots resolve to the middle of that door.
func _place(at: Variant) -> Vector3:
	if at is String:
		return building.doors[at].position + Vector3(0, 1.2, 0)
	return _vec(at)


func _player_distance(point: Vector3) -> float:
	return Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length()


# --- Actions: general -------------------------------------------------------

func _do_wait(a: Dictionary) -> void:
	await _wait(a.t)


func _do_say(a: Dictionary) -> void:
	line_requested.emit(a.key, a.get("t", 4.0))


func _do_flag(a: Dictionary) -> void:
	flag_raised.emit(a.name)


func _do_fade(a: Dictionary) -> void:
	fade_requested.emit(a.to, a.get("t", 1.0))


func _do_shake(a: Dictionary) -> void:
	player.shake(a.get("amount", 0.5))


# --- Actions: sound ---------------------------------------------------------

func _do_sound(a: Dictionary) -> void:
	if a.has("at"):
		Audio.play_at(building, a.name, _place(a.at), a.get("db", 0.0), a.get("pitch", 1.0))
	else:
		Audio.play(a.name, a.get("db", 0.0), a.get("pitch", 1.0))


func _do_ambience(a: Dictionary) -> void:
	Audio.set_ambience(a.bed, a.get("fade", 3.0))


func _do_silence(a: Dictionary) -> void:
	Audio.silence(a.t, a.get("fade_out", 0.25), a.get("fade_in", 3.0))


## Footsteps travelling from one point to another.
func _do_steps(a: Dictionary) -> void:
	var count := int(a.get("count", 8))
	var me := _setup_id
	for i in count:
		if me != _setup_id:
			return
		var p := _vec(a.from).lerp(_vec(a.to), float(i) / maxf(count - 1, 1))
		Audio.play_at(building, "step_%s_%d" % [a.get("surface", "tile"), i % 4], p, a.get("db", 0.0), a.get("pitch", 0.82))
		await _wait(a.get("every", 0.55) * randf_range(0.93, 1.07))


## Repeats a knock until `stop_knocking` or the loop changes. Returns at once.
func _do_knocking(a: Dictionary) -> void:
	_knock_id += 1
	_knock_loop(a, _knock_id)


func _knock_loop(a: Dictionary, me: int) -> void:
	while me == _knock_id and is_inside_tree():
		Audio.play_at(building, a.get("name", "knock"), _place(a.at), a.get("db", 2.0), randf_range(0.94, 1.0))
		await _wait(a.get("every", 6.0) * randf_range(0.85, 1.2))


func _do_stop_knocking(_a: Dictionary) -> void:
	_knock_id += 1


# --- Actions: environment ---------------------------------------------------

func _do_lamps(a: Dictionary) -> void:
	for i in building.lamps.size():
		if not a.has("which") or float(i) in a.which:
			building.lamps[i].set_mode(CeilingLamp.MODES[a.mode])


func _do_reflections(a: Dictionary) -> void:
	building.set_reflections(a.to, a.get("t", 0.0))


func _do_door(a: Dictionary) -> void:
	building.doors[a.slot].swing(a.angle, a.get("t", 0.0), a.get("sound", ""))


func _do_numbers(a: Dictionary) -> void:
	for slot: String in a:
		building.doors[slot].set_number(a[slot])


func _do_prompt(a: Dictionary) -> void:
	building.doors[a.slot].interact.prompt = a.key


func _do_under_light(a: Dictionary) -> void:
	building.doors[a.slot].set_under_light(a.on)


func _do_feet(a: Dictionary) -> void:
	building.doors[a.slot].show_feet(a.on)


func _do_shoes(a: Dictionary) -> void:
	building.set_shoes(a.layout)


func _do_notice(a: Dictionary) -> void:
	building.set_notice(a.title)


# --- Actions: lift ----------------------------------------------------------

func _do_elevator(a: Dictionary) -> void:
	elevator.call_enabled = a.get("call", elevator.call_enabled)
	elevator.panel_enabled = a.get("panel", elevator.panel_enabled)
	if a.has("open"):
		if a.open:
			elevator.open()
		elif not elevator.has_player():
			elevator.close()


func _do_display(a: Dictionary) -> void:
	elevator.set_display(a.text)


func _do_count(a: Dictionary) -> void:
	var to := int(a.to)
	var floor_no := int(a.from)
	while true:
		elevator.set_display(str(floor_no))
		await _wait(a.get("every", 0.6))
		if floor_no == to:
			return
		floor_no += signi(to - floor_no)


func _do_cabin_flicker(a: Dictionary) -> void:
	await elevator.flicker(a.get("t", 1.0))


func _do_cabin_light(a: Dictionary) -> void:
	elevator.set_light(a.level)
