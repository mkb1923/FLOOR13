extends Chapter
## Don't Look Back: the lift, the telephone, the thing outside the door.

const DOOR_2 := Vector3(1.3, 0, 11.6)
## Camera, target, where the courier stands and faces (the telephone).
const PHOTO := [Vector3(2.2, 2.05, 12.5), Vector3(4.6, 1.0, 11.5), Vector3(4.1, 0, 11.6), PI * 0.5]


func run(entry: String, fresh: bool) -> void:
	world.set_outdoors(false)
	enter_corridor(2)
	lift.call_enabled = false
	lift.panel_enabled = false
	lift.auto_close = 0.0
	refusal = "LINE_LIFT_DEAD"
	phone.set_parcel(true)
	if entry == "security":
		if fresh:
			lift.snap(false)
			world.place(Vector3(0, 0.02, 13.0), PI)
		await _find_security()
		return
	if fresh:
		start_in_lift()
	lift.open()
	await _warning()
	world.goals.task("telephone")
	await _telephone()
	await _delivery()
	await _photograph()
	story.mark("ch3_security")
	world.goals.task("ch3_security")
	await _find_security()


func _warning() -> void:
	await wait(2.0)
	message("C3_CUSTOMER_1")
	await wait(2.6)
	await reply("C3_ME_1")
	await reply("C3_ME_2")
	while lift.has_player() or player.global_position.z < 3.0:
		await tick()
	await wait(0.7)
	message("C3_CUSTOMER_2")
	var turned := false
	var left := 5.5
	while left > 0.0:
		await tick()
		left -= get_physics_process_delta_time()
		if facing(LIFT, 0.75):
			turned = true
			break
	if turned:
		entity.appear(LIFT, player.global_position, "stare")
		entity.rig.watch = player.head.global_position
		lift.set_light(0.5)
		Audio.silence(1.5, 0.05)
		await wait(0.5)
		_slam_lift()
	else:
		var back := behind(0.55) + Vector3(0, 1.6, 0)
		Audio.play_at(world, "breath", back, 2.0, 0.8)
		await wait(1.5)
		_slam_lift()
	entity.vanish()
	await wait(2.2)
	line("C3_ME_3")


func _slam_lift() -> void:
	lift.snap(false)
	lift.set_light(0.0)
	lift.set_display("")
	Audio.play_at(lift, "slam", Vector3(0, 1.2, 0), 1.0, 0.8)
	player.shake(0.6)


func _telephone() -> void:
	haunt.allowed = ["shadow"]
	building.doors["a2"].swing(80.0, 1.6, "creak")
	building.items["a2"].enabled = false
	offer("telephone", "PROMPT_ANSWER")
	remark("tv", "LINE_TV_OFF")
	_remark_clocks()
	var at := thing("telephone")
	var mark := story.mark_now()
	while not story.seen_since("use:telephone", mark):
		Audio.play_at(at, "old_phone", Vector3.ZERO, 0.0)
		await until(["use:telephone"], 4.4)
	withdraw("telephone")
	haunt.allowed = []
	world.goals.task("listen")
	Audio.play_at(at, "button", Vector3.ZERO, -4.0, 0.7)
	await wait(0.7)
	await say("C3_CALL_1", UNKNOWN, "phone", at)
	await say("C3_CALL_2")
	await say("C3_CALL_3", UNKNOWN, "phone", at)
	await say("C3_CALL_4")
	await say("C3_CALL_5", UNKNOWN, "phone", at)
	Audio.play_at(at, "radio_burst", Vector3.ZERO, -5.0, 1.3)
	await wait(1.6)
	offer("telephone", "PROMPT_ANSWER")
	_answer_again()


func _remark_clocks() -> void:
	await until(["zone:flat2"])
	await wait(0.6)
	if thing("telephone").enabled:
		line("LINE_CLOCKS")


## Optional: pick the receiver up again.
func _answer_again() -> void:
	await until(["use:telephone"])
	withdraw("telephone")
	await wait(0.8)
	await imitate("C3_CALL_1", thing("telephone"))
	await wait(0.4)
	await imitate("C3_CALL_2", thing("telephone"))


func _delivery() -> void:
	await wait(3.0)
	await until(["zone:flat2"])
	var door := building.doors["a2"]
	while door.is_obstructed(player.global_position):
		await tick()
	door.swing(0.0, 0.25, "slam")
	remarks.erase("tv")
	withdraw("tv")
	# 1301 and 1303 stand open, dark, by the time the player comes out.
	building.doors["a1"].swing(74.0)
	building.doors["a3"].swing(74.0)
	building.items["a1"].enabled = false
	building.items["a3"].enabled = false
	lamps(CeilingLamp.Mode.UNSTABLE, [1, 3])
	var cam := world.cam(&"corridor")
	cam.sees_entity = true
	rooms.tv.show_camera(cam, 0.14)
	rooms.tv.glitch(0.8, 0.14)
	Audio.play_at(rooms.tv, "radio_burst", Vector3.ZERO, -2.0)
	var hiss := Audio.loop_at(rooms, "loop_radio", rooms.tv.position, -16.0, 6.0)
	entity.appear(Vector3(0.1, 0, 19.4), DOOR_2, "stare", Entity.Seen.CAMERAS_ONLY)
	var left := 5.0
	while left > 0.0 and not facing(rooms.tv.global_position, 0.6):
		await tick()
		left -= get_physics_process_delta_time()
	await wait(1.4)
	entity.move_to(Vector3(0.5, 0, 13.6), 3.4, "walk")
	await wait(3.4)
	rooms.tv.glitch(0.3, 0.14)
	entity.appear(Vector3(0.7, 0, 11.6), Vector3(5, 0, 11.6), "stare", Entity.Seen.CAMERAS_ONLY)
	await wait(1.5)
	rooms.tv.show_static()
	await wait(0.6)
	rooms.tv.turn_off()
	hiss.queue_free()
	entity.vanish()
	cam.sees_entity = false
	Audio.silence(9.0, 0.3)
	await wait(1.4)
	for i in 3:
		Audio.play_at(building, "knock_single", DOOR_2 + Vector3(0, 1.2, 0), 2.0, 0.85)
		await wait(0.95)
	await wait(0.8)
	await say("C3_ENTITY_1", ENTITY, "entity", door, 0.85)
	door.rattle()
	await wait(2.0)
	offer("a2", "PROMPT_OPEN_DOOR")
	world.goals.task("open")
	await until(["use:a2"])
	world.goals.task("")
	withdraw("a2")
	door.swing(86.0, 1.2, "creak")
	await _ambush()


## First jumpscare: not at the door, but a few steps after relief sets in.
func _ambush() -> void:
	while player.global_position.x > 1.2 or absf(player.global_position.z - 11.6) < 1.1:
		await tick()
	var slot := "a3" if player.global_position.z < 11.6 else "a1"
	var from := building.doors[slot].global_position + Vector3(-0.7, 0, 0)
	while distance(from) > 2.7:
		await tick()
		# The player may turn round; then the other doorway answers.
		slot = "a3" if player.global_position.z < 11.6 else "a1"
		from = building.doors[slot].global_position + Vector3(-0.7, 0, 0)
	var eye := player.global_position + (from - player.global_position).normalized() * 0.95
	entity.appear(from, player.global_position, "lurch")
	entity.rig.watch = player.head.global_position
	if not world.strike.hit("ghost"):Audio.play("shriek",-11.)
	player.shake(0.9)
	entity.move_to(Vector3(eye.x, 0, eye.z), 0.24, "lurch")
	await wait(0.2)
	building.lamps[1].flash(0.1)
	building.lamps[3].flash(0.1)
	await wait(0.24)
	lamps(CeilingLamp.Mode.OFF)
	building.set_reflections(0.0)
	await wait(0.1)
	entity.vanish()
	await wait(0.9)
	var setup: Dictionary = world.loops.current().setup
	lamps(CeilingLamp.MODES[setup.lamp_mode])
	building.set_reflections(setup.reflections, 0.6)
	await wait(1.4)
	line("C3_ME_4")


func _photograph() -> void:
	var cam := world.cam(&"stray")
	cam.sees_entity = true
	world.double.appear(Vector3(3.43,0,11.26),PHOTO[0],"peer",Entity.Seen.CAMERAS_ONLY)
	var shot := await world.picture(PHOTO[0], PHOTO[1], PHOTO[2], PHOTO[3])
	cam.sees_entity = false
	world.double.vanish()
	await wait(2.2)
	message("C3_CUSTOMER_3")
	phone.show_photo(shot, "PHONE_PHOTO_2")
	phone.glitch(0.36 if not Settings.values.reduce_flashing else 0.12)
	phone.set_raised(true)
	await wait(2.0)
	line("C3_ME_5")
	await wait(4.2)
	phone.set_raised(false)


func _find_security() -> void:
	rooms.set_security_sign(true)
	for id: String in ["status", "instructions"]:
		withdraw(id)
	building.lamps[4].set_mode(CeilingLamp.Mode.STEADY)
	Audio.play_at(building, "lamp_pop", Vector3(0.9, 2.3, 18.6), -8.0, 1.2)
	haunt.allowed = ["peek", "still", "run"]
	if Settings.values.intensity>0:
		haunt._fire("ceiling")
	offer("security", "PROMPT_DOOR")
	offer("status", "PROMPT_READ")
	remark("maintenance", "LINE_LATER", "PROMPT_DOOR")
	await until(["zone:south", "zone:corner", "use:security"])
	line("C3_ME_6")
	var used := await until(["use:security", "use:status"])
	if used == &"use:security":
		building.doors["security"].rattle()
		line("LINE_NO_POWER")
		await until(["use:status", "zone:side_end"], 12.0)
	await wait(0.4)
	line("LINE_FAULT")
	await wait(2.6)
	story.advance("rescue")
