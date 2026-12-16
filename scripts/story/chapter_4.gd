extends Chapter
## The Pursuit: power for the security room, and what comes for the delivery.

const IN_ROOM := Vector3(4.9, 0.02, 16.7)
const IN_SHED := Vector3(11.0, 0.02, 20.7)

var _barred := false


func run(entry: String, fresh: bool) -> void:
	world.set_outdoors(false)
	enter_corridor(3)
	rooms.set_security_sign(true)
	lift.call_enabled = false
	refusal = "LINE_LIFT_DEAD"
	if fresh:
		lift.snap(false)
		lift.set_light(0.0)
		lift.set_display("")
	match entry:
		"start":
			if fresh:
				world.place(Vector3(5.2, 0.02, 20.7), -PI * 0.5)
			await _restore_power()
			await _security_room()
			await _chase()
			await _aftermath()
		"room":
			world.place(Vector3(9.6, 0.02, 20.7), PI * 0.5)
			_power_on(true)
			await _security_room()
			await _chase()
			await _aftermath()
		"chase":
			world.place(IN_ROOM, 0.0)
			_power_on(true)
			building.doors["security"].swing(0.0)
			_monitors()
			await wait(2.0)
			await _chase()
			await _aftermath()
		"after":
			world.place(IN_SHED, -PI * 0.5)
			_power_on(true)
			_bar(true)
			await _aftermath()


# --- Power ------------------------------------------------------------------

func _restore_power() -> void:
	haunt.allowed = ["run", "shadow"]
	remark("security", "LINE_NO_POWER", "PROMPT_DOOR")
	remark("status", "LINE_FAULT", "PROMPT_READ")
	offer("maintenance", "PROMPT_DOOR")
	await wait(1.5)
	line("C4_ME_1")
	rooms.maintenance_lamp.set_mode(CeilingLamp.Mode.UNSTABLE)
	await until(["use:maintenance"])
	withdraw("maintenance")
	building.doors["maintenance"].swing(84.0, 1.3, "creak")
	haunt.allowed = []
	offer("fuse")
	world.goals.task("fuse")
	offer("fusebox")
	var taken := false
	while true:
		var used := await until(["use:fuse", "use:fusebox"])
		if used == &"use:fuse":
			taken = true
			withdraw("fuse")
			world.goals.task("install")
			rooms.set_fuse(true, false, false)
			Audio.play_at(player, "button", Vector3(0, 1, 0), -8.0, 1.3)
		elif taken:
			break
		else:
			line("LINE_FUSE")
	rooms.set_fuse(true, true, false)
	Audio.play_at(rooms, "switch", Vector3(10.6, 1.4, 22.4), 0.0)
	world.goals.task("lever")
	withdraw("fusebox")
	await wait(0.7)
	# Something crosses between the doorway and the corridor light.
	lamps(CeilingLamp.Mode.STEADY, [6])
	building.lamps[6].light.light_energy *= 1.8
	rooms.maintenance_lamp.set_mode(CeilingLamp.Mode.OFF)
	entity.dart(Vector3(8.05, 0, 19.7), Vector3(8.1, 0, 21.8), 0.31, Entity.Seen.SHADOW_ONLY)
	Audio.play_at(building, "step_bare_1", Vector3(8.0, 0, 20.5), -1.0)
	await wait(0.35)
	Audio.play_at(building, "step_bare_2", Vector3(8.0, 0, 21.5), -3.0)
	await wait(1.6)
	offer("fusebox", "PROMPT_LEVER")
	await until(["use:fusebox"])
	withdraw("fusebox")
	_power_on(false)
	player.shake(0.3)
	await wait(1.4)
	line("C4_ME_2")
	story.mark("ch4_room")
	world.goals.task("ch4_room")


func _power_on(instant: bool) -> void:
	rooms.set_fuse(true, true, true)
	rooms.maintenance_lamp.set_mode(CeilingLamp.Mode.STEADY)
	rooms.set_led("status", true)
	building.doors["maintenance"].swing(84.0)
	if not instant:
		Audio.play("breaker", -4.0)
		Audio.play_at(building, "door_buzz", Vector3(5.6, 1.2, 19.4), -8.0, 0.8)


# --- Security room ----------------------------------------------------------

func _monitors() -> void:
	var order: Array[StringName] = [&"lobby", &"street", &"corridor", &"lift", &"side", &"stray"]
	world.cam(&"stray").camera.look_at_from_position(Vector3(12.7, 2.4, 22.3), Vector3(9.5, 0.7, 20.0))
	world.cam(&"stray").camera.reset_physics_interpolation()
	world.cam(&"stray").set_caption("CAM 07  /  REC 14")
	for i in rooms.monitors.size():
		rooms.monitors[i].show_camera(world.cam(order[i]))
	rooms.security_light.visible = true


func _security_room() -> void:
	remarks.erase("security")
	withdraw("status")
	offer("security", "PROMPT_OPEN_DOOR")
	haunt.allowed = ["run"]
	await until(["use:security"])
	withdraw("security")
	haunt.allowed = []
	building.doors["security"].swing(84.0, 1.1, "creak")
	_monitors()
	offer("monitors")
	world.goals.task("screens")
	remark("radio", "LINE_RADIO_DEAD", "PROMPT_RADIO")
	await until(["use:monitors", "zone:security_room"])
	world.goals.task("listen")
	if story.flags.has("shift_preview"):
		await shift_beats(false)
	else:
		await wait(1.6)
	await say("C4_ME_3")
	# Camera 04 looks at this room's own door.
	var cam := world.cam(&"side")
	cam.sees_entity = true
	entity.appear(Vector3(5.6, 0, 20.5), Vector3(5.6, 0, 17), "stare", Entity.Seen.CAMERAS_ONLY)
	rooms.monitors[4].glitch(0.8)
	world.strike.hit("ghost")
	Audio.play_at(rooms.monitors[4], "radio_burst", Vector3.ZERO, -6.0)
	var left := 9.0
	var saw := false
	while left > 0.0:
		await tick()
		left -= get_physics_process_delta_time()
		if facing(Vector3(5.6, 0, 20.0), 0.75) and distance(rooms.monitors[4].global_position) < 5.0 and left < 7.0:
			saw = true
			break
	await wait(0.9)
	line("C4_ME_4" if saw else "LINE_CAM_4")
	await wait(1.4)
	# Rush only on CAM 04. The regular render budget stays in effect.
	entity.move_to(Vector3(8.04,0,21.55),0.36,"sprint")
	Audio.play_at(rooms.monitors[4],"p4_rush",Vector3.ZERO,-12.0)
	await wait(0.36)
	rooms.monitors[4].show_static()
	entity.vanish()
	await wait(0.45)
	rooms.monitors[4].show_camera(cam)
	cam.sees_entity = false
	await _floor_plan()
	# Only ever begins with the player in the room.
	while not inside("security_room") or building.doors["security"].is_obstructed(player.global_position):
		await tick()
	story.mark("ch4_chase")
	world.goals.task("ch4_chase")


## Optional: the drawing that shows a second way down.
func _floor_plan() -> void:
	rooms.desk_lamp.visible = true
	# The elevator is dead. Its arrival tone comes from the paper.
	Audio.play_at(rooms, "chime_wrong", Vector3(3.4, 0.8, 17.0), -12.0, 0.82)
	Audio.play_at(rooms, "switch", Vector3(3.3, 1.1, 17.2), -8.0, 1.4)
	offer("floor_plan")
	var left := 20.0
	while left > 0.0:
		if await until(["use:floor_plan"], 0.5):
			withdraw("floor_plan")
			await read("DOC_PLAN", FloorPlan.new())
			story.discover("plan", "NOTE_PLAN")
			if story.flags.has("shift_preview"):phone.add_message("S8_CAM","P9_FEED",true)
			await say("C4_ME_5")
			await wait(1.0)
			return
		left -= 0.5


# --- Pursuit ----------------------------------------------------------------

func _chase() -> void:
	withdraw("monitors")
	withdraw("floor_plan")
	remarks.erase("radio")
	withdraw("radio")
	building.doors["security"].swing(0.0, 0.3, "slam")
	building.doors["maintenance"].swing(0.0)
	for m in rooms.monitors:
		m.turn_off()
		Audio.play_at(m, "button", Vector3.ZERO, -6.0, 0.6)
		await wait(0.14)
	rooms.security_light.light_energy = 0.46
	rooms.security_light.visible = true
	Audio.silence(3.0, 0.1)
	await wait(1.2)
	building.doors["security"].rattle()
	Audio.play_at(building.doors["security"],"p4_pressure",Vector3.UP,-11)
	await say("C4_ENTITY_1", ENTITY, "entity", building.doors["security"], 0.8)
	# The way out announces itself before anything comes in.
	rooms.set_passage_lamps(CeilingLamp.Mode.STEADY)
	var beacon := OmniLight3D.new()
	rooms.service.add_child(beacon)
	beacon.global_position = Vector3(7.35, 2.12, 16.0)
	beacon.light_color = Color(0.25, 1.0, 0.65)
	beacon.light_energy = 1.35
	beacon.omni_range = 3.6
	building.doors["security_back"].swing(96.0, 0.6, "creak")
	building.doors["passage_1"].swing(98.0)
	building.doors["passage_2"].swing(98.0)
	building.doors["maintenance_back"].swing(96.0)
	hint("P3_EXIT", 6.0)
	world.reset_trail()
	await wait(2.0)
	building.doors["security"].burst()
	player.shake(0.6)
	entity.decay = 0.65
	var route: Array[Vector3] = [Vector3(5.6, 0, 20.5), Vector3(5.6, 0, 19.0), Vector3(5.7, 0, 17.6)]
	if player.global_position.x > 7.4:
		route.append(Vector3(7.0, 0, 16.0))
		for point in world.trail:
			if point.x >= 7.0:
				route.append(point)
	entity.chase(player, route, 4.0)
	entity.freeze([3.65, 3.15, 2.8][Settings.values.difficulty])
	Audio.play_at(entity, "shriek", Vector3(0, 1.8, 0), -3.0, 0.75)
	Audio.set_ambience({"loop_drone_dark": -14}, 0.6)
	offer("maintenance_back", "PROMPT_BAR")
	_chase_events()
	_watch_exit()
	while not _barred:
		await tick()
	entity.vanish()
	story.mark("ch4_after")
	world.goals.task("ch4_after")


## Doors give the player a lead, lamps take the light away behind them.
func _chase_events() -> void:
	for step: Array in [["passage_1", [0, 1, 2]], ["passage_2", [3, 4, 5, 6]]]:
		await until(["zone:%s_out" % step[0]])
		var door := building.doors[step[0]]
		while door.is_obstructed(player.global_position):
			await tick()
		if door.to_local(entity.global_position).z > 0.4 and entity.distance_to_player() > 1.6:
			door.swing(0.0, 0.2, "slam")
			world.survival.stamina=minf(1.,world.survival.stamina+.24)
		for i: int in step[1]:
			rooms.passage_lamps[i].fail()
	while player.global_position.x < 21.2:
		await tick()
	rooms.passage_lamps[7].fail()
	rooms.passage_lamps[9].flash(0.1)
	while player.global_position.x < 24.4:
		await tick()
	rooms.passage_lamps[8].fail()
	rooms.passage_lamps[9].fail()


func _watch_exit() -> void:
	while not _barred:
		await until(["use:maintenance_back"])
		if player.global_position.x < 12.95:
			_bar(false)
		else:
			line("LINE_OTHER_SIDE")


func _bar(instant: bool) -> void:
	_barred = true
	entity.stop_chase()
	rooms.security_light.light_energy = 0.7
	var door := building.doors["maintenance_back"]
	door.swing(0.0, 0.0 if instant else 0.16, "" if instant else "slam")
	door.barred = true
	remark("maintenance_back", "LINE_NO_OPEN", "PROMPT_OPEN_DOOR")


# --- Afterwards -------------------------------------------------------------

func _aftermath() -> void:
	var door := building.doors["maintenance_back"]
	Audio.set_ambience({"loop_drone_dark": -24}, 2.0)
	building.doors["maintenance"].swing(0.0)
	for i in 3:
		Audio.play_at(door, "bang", Vector3(0, 1.2, 0), 2.0, randf_range(0.9, 1.05))
		player.shake(0.45)
		await wait(randf_range(0.7, 1.1))
	await wait(2.6)
	await imitate("C4_ENTITY_2", door)
	await wait(1.4)
	await imitate("C4_ENTITY_3", door)
	await wait(1.6)
	for i in 7:
		Audio.play_at(building, "step_bare_%d" % (i % 4), Vector3(14.0 + i * 1.2, 0, 20.7), 0.0 - i * 1.5, 0.8)
		await wait(0.5)
	offer("maintenance", "PROMPT_OPEN_DOOR")
	world.goals.task("radio")
	_call_from_radio()
	await until(["use:maintenance"])
	withdraw("maintenance")
	building.doors["maintenance"].swing(84.0, 1.2, "creak")
	building.doors["security"].swing(84.0)
	rooms.security_light.visible = true
	_monitors()
	offer("radio", "PROMPT_RADIO")
	await until(["use:radio"])
	withdraw("radio")
	_answered = true
	world.goals.task("")
	var at := rooms.radio
	await wait(0.4)
	await say("C4_RADIO_1", SECURITY, "radio", at)
	await say("C4_RADIO_2")
	await say("C4_RADIO_3", SECURITY, "radio", at)
	phone.add_message("SPK_SECURITY","S7_LIGHT")
	Audio.play_at(at, "radio_burst", Vector3.ZERO, 0.0)
	rooms.set_led("radio", false)
	await wait(0.8)
	for m in rooms.monitors:
		m.show_text("13")
	Audio.play_at(rooms.monitors[1], "radio_burst", Vector3.ZERO, -2.0, 0.6)
	await wait(2.2)
	for m in rooms.monitors:
		m.turn_off()
	await wait(1.0)
	story.advance("hunt")


var _answered := false


func _call_from_radio() -> void:
	rooms.set_led("radio", true)
	while not _answered:
		Audio.play_at(rooms.radio, "radio_burst", Vector3.ZERO, 3.0, randf_range(0.8, 1.1))
		await wait(randf_range(2.6, 4.2))
