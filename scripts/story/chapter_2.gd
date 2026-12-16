extends Chapter
## The Missing Courier: the corridor ages, the number is wrong, the power goes.

const ORDER: Array[String] = ["main", "lighting", "elevator"]

var _power := true


func run(_entry: String, fresh: bool) -> void:
	if fresh:
		start_in_lift()
		enter_corridor(0)
		Audio.set_ambience({"loop_drone": -27}, 1.0)
	world.set_outdoors(false)
	lift.call_enabled = true
	lift.panel_enabled = false
	lift.auto_close = 7.0
	refusal = "LINE_LIFT_DEAD"
	phone.set_parcel(true)
	lift.open()
	await wait(1.8)
	message("C2_CUSTOMER_1")
	await wait(3.2)
	message("C2_CUSTOMER_2")
	line("C2_ME_1")
	await until(["zone:mid", "zone:door3", "zone:door1"])
	world.survival.shock = 0.75
	world.double.dart(Vector3(-1.12,0,20.45),Vector3(3.6,0,20.72),0.32)
	await _age()
	await _wrong_door()
	world.goals.task("search")
	_missing_courier()
	await _wait_for_dark()
	world.goals.task("power")
	await _restore_power()
	world.goals.task("monitor")
	await _monitor()
	world.goals.task("lift")
	await _leave()
	story.advance("ch3")


## The lights drop out; a different corridor comes back.
func _age() -> void:
	Audio.play("power_down", -10.0)
	lamps(CeilingLamp.Mode.OFF)
	building.set_reflections(0.0)
	await wait(1.6)
	enter_corridor(1)
	lift.auto_close = 7.0
	lift.panel_enabled = false
	building.set_old_bag(true)
	remark("old_bag", "LINE_OLD_BAG")
	Audio.play_at(building, "lamp_pop", Vector3(0, 2.5, 11), -6.0)
	await wait(1.4)
	line("C2_ME_2")


func _wrong_door() -> void:
	offer("a1", "PROMPT_PLACE")
	while true:
		await tick()
		if story.seen_since("use:a1", 0) and distance(Vector3(-1.3, 0, 15.2)) < 2.2 or distance(Vector3(-1.3, 0, 15.2)) < 1.7:
			break
	withdraw("a1")
	message("C2_CUSTOMER_3")
	# The number changes the moment it is out of sight, or in a blink.
	var left := 3.0
	while left > 0.0 and facing(Vector3(-1.3, 0, 15.2), 0.3):
		await tick()
		left -= get_physics_process_delta_time()
	lamps(CeilingLamp.Mode.OFF, [2, 3])
	building.doors["a1"].set_number("1305")
	await wait(0.22)
	lamps(CeilingLamp.Mode.FLICKER, [2, 3])
	await wait(1.6)
	line("C2_ME_3")
	building.items["a1"].enabled = true
	building.items["a1"].prompt = "PROMPT_DOOR"
	await wait(2.4)
	building.doors["a4"].swing(76.0, 2.2, "creak")
	building.items["a4"].enabled = false
	haunt.allowed = ["cross", "peek", "shadow"]
	_hint_dark()


func _hint_dark() -> void:
	await until(["zone:flat4"])
	if not phone.has_flashlight():
		hint("HINT_FLASHLIGHT")


## Optional: flat 1304 and the phone nobody answers.
func _missing_courier() -> void:
	rooms.set_lost_phone(true)
	offer("lost_phone")
	remark("lost_bag", "LINE_LOST_BAG")
	var at := thing("lost_phone")
	var mark := story.mark_now()
	while not story.seen_since("use:lost_phone", mark):
		Audio.play_at(at, "phone_buzz", Vector3.ZERO, 1.0, 0.85)
		await until(["use:lost_phone"], 3.4)
	withdraw("lost_phone")
	await read("DOC_LOST_PHONE")
	story.discover("courier", "NOTE_COURIER")
	rooms.set_lost_phone(false)
	await wait(2.0)
	offer("wardrobe")
	mark = story.mark_now()
	while not story.seen_since("use:wardrobe", mark):
		Audio.play_at(rooms, "knock", Vector3(4.6, 1.2, 3.3), -1.0, 0.9)
		await until(["use:wardrobe"], 4.5)
	withdraw("wardrobe")
	rooms.open_wardrobe()
	await wait(.32)
	world.strike.hit("ghost")
	await wait(1.38)
	Audio.play_at(rooms, "scratch", Vector3(4.6, 1.0, 3.2), -10.0, 0.8)
	line("LINE_WARDROBE")


## Waits for a moment when losing the lights cannot trap anyone in the lift.
func _wait_for_dark() -> void:
	var since := story.mark_now()
	var time := 0.0
	while true:
		await tick()
		time += get_physics_process_delta_time()
		if lift.has_player() or lift.is_doorway_blocked() or inside("flat4"):
			continue
		if time > 14.0 and (inside("lobby") or inside("corner")):
			break
		if story.seen_since("call:pressed", since) or time > 80.0:
			break
		if story.flags.has("courier") and player.global_position.x < 1.2:
			await wait(1.6)
			break


func _restore_power() -> void:
	haunt.allowed = []
	_power = false
	lift.call_enabled = false
	lift.auto_close = 0.0
	if lift.state in [Elevator.State.OPEN, Elevator.State.OPENING]:
		lift.close()
	Audio.play("power_down", -5.0)
	Audio.hush(true, 0.6)
	lamps(CeilingLamp.Mode.OFF)
	building.set_reflections(0.0)
	building.set_emergency(true)
	lift.set_display("")
	Audio.set_ambience({"loop_drone_dark": -25}, 2.0)
	for id: String in Rooms.SWITCHES:
		rooms.set_switch(id, false)
	await wait(1.6)
	line("C2_ME_4")
	hint("HINT_FLASHLIGHT")
	for id: String in Rooms.SWITCHES:
		offer("switch_" + id)
	offer("instructions")
	_read_instructions()
	_follow()
	var done: Array[String] = []
	var tries := 0
	while done.size() < ORDER.size():
		var used := await until(["use:switch_lighting", "use:switch_elevator", "use:switch_main"])
		var id := String(used).trim_prefix("use:switch_")
		if id in done:
			continue
		rooms.set_switch(id, true)
		Audio.play_at(rooms, "switch", Vector3(5.0, 1.4, 21.9), 0.0)
		if id == ORDER[done.size()]:
			done.append(id)
			continue
		await wait(0.35)
		Audio.play_at(rooms, "switch_bad", Vector3(5.0, 1.4, 21.9), 0.0)
		for s: String in Rooms.SWITCHES:
			rooms.set_switch(s, false)
		done.clear()
		tries += 1
		if tries==2 and Settings.values.guidance>=2:hint("P9_ORDER",5.)
		line("LINE_SWITCH_ORDER" if tries < 2 else "LINE_SWITCH_HELP")
	for id: String in Rooms.SWITCHES:
		withdraw("switch_" + id)
	withdraw("instructions")
	_power = true
	await wait(0.5)
	Audio.play("breaker", -5.0)
	Audio.hush(false, 2.0)
	building.set_emergency(false)
	enter_corridor_again()


func enter_corridor_again() -> void:
	var setup: Dictionary = world.loops.current().setup
	for i in building.lamps.size():
		building.lamps[i].set_mode(CeilingLamp.MODES[setup.get("lamps", {}).get(str(i), setup.lamp_mode)])
	building.set_reflections(setup.get("reflections", 1.0), 1.0)
	Audio.set_ambience(setup.ambience)
	lift.set_display("13")


func _read_instructions() -> void:
	while not _power:
		if await until(["use:instructions"], 1.0):
			await read("DOC_PANEL")


## Bare feet come up behind whoever is working at the panel.
func _follow() -> void:
	await until(["zone:side"])
	await wait(3.0)
	for i in 2:
		while not _power and facing(Vector3(0, 0, 18), 0.3):
			await tick()
		if _power:
			return
		await follow_steps(Vector3(0.1, 0, 12.5 + i * 3.0), Vector3(1.6, 0, 20.6))
		await wait(randf_range(6.0, 10.0))


## The monitor sees what the corridor does not.
func _monitor() -> void:
	var screen := rooms.wall_monitor
	var cam := world.cam(&"side")
	await wait(0.8)
	screen.show_camera(cam)
	screen.glitch(0.9)
	Audio.play_at(screen, "radio_burst", Vector3.ZERO, -4.0)
	remark("wall_monitor", "LINE_MONITOR")
	cam.sees_entity = true
	var left := 11.5
	var watched := 0.0
	while left > 0.0 and watched < 2.6:
		await tick()
		var d := get_physics_process_delta_time()
		left -= d
		var back := behind(1.25)
		back.x = clampf(back.x, 1.7, 8.1)
		back.z = clampf(back.z, 19.8, 21.6)
		if not entity.visible:
			entity.appear(back, player.global_position, "stare", Entity.Seen.CAMERAS_ONLY)
		entity.position = entity.position.lerp(back, 0.1)
		entity.face(player.global_position)
		if facing(screen.global_position, 0.75) and distance(screen.global_position) < 5.5:
			watched += d
	if watched > 0.5:
		# It notices the camera.
		entity.rig.watch = cam.global_position
		await wait(1.3)
	screen.glitch(0.3, 1.0)
	Audio.play_at(screen, "radio_burst", Vector3.ZERO, -2.0, 0.8)
	await wait(0.35)
	entity.vanish()
	await preview_shift(screen)
	withdraw("wall_monitor")
	entity.vanish()
	cam.sees_entity = false
	await wait(1.6)
	if watched > 0.5:
		line("C2_ME_5")


func _leave() -> void:
	await wait(1.0)
	lift.call_enabled = true
	lift.chime()
	lift.open()
	haunt.allowed = ["shadow", "run"]
	while not lift.has_player():
		await tick()
		if lift.state == Elevator.State.CLOSED:
			lift.open()
	world.goals.task("")
	haunt.allowed = []
	# At the far end, under the last working lamp.
	lamps(CeilingLamp.Mode.OFF, [1, 2])
	lamps(CeilingLamp.Mode.STEADY, [4])
	entity.set_darkness(0.9)
	entity.appear(Vector3(0.15, 0, 19.2), Vector3(0, 0, 0), "stare")
	var left := 7.0
	var looked := 0.0
	while left > 0.0 and looked < 1.7:
		await tick()
		left -= get_physics_process_delta_time()
		if facing(Vector3(0, 0, 18), 0.85):
			looked += get_physics_process_delta_time()
	building.lamps[4].fail()
	entity.vanish()
	entity.set_darkness(0.0)
	await seal(lift, true)
	var outside := Node3D.new()
	world.add_child(outside)
	outside.position = Vector3(0, 1.5, 0.8)
	await imitate("P_ME_1", outside)
	outside.queue_free()
	await _ride()


func _ride() -> void:
	lift.begin_motion()
	await count_floors(lift, [12, 11, 10], 0.5)
	lift.flicker(0.7)
	await count_floors(lift, ["--", 13, "--", 13], 0.35)
	line("C2_ME_6")
	building.set_old_bag(false)
	await wait(2.2)
	lift.end_motion()
	await wait(1.2)
	lift.chime(true)
	await wait(0.6)
