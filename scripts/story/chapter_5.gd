extends Chapter
## The Floor That Never Existed: the call, and what is left of the building.

var _radio_done := false
var _listening := false
var _calling := false
var _scramble := false


func run(entry: String, fresh: bool) -> void:
	world.set_outdoors(false)
	enter_corridor(4)
	lift.call_enabled = false
	refusal = "LINE_LIFT_DEAD"
	rooms.set_fuse(true, true, true)
	phone.set_parcel(true)
	if fresh:
		lift.snap(false)
		lift.set_light(0.0)
		lift.set_display("")
	if entry == "collapse":
		world.place(Vector3(0, 0.02, 18.6), PI)
		await wait(1.5)
	else:
		if fresh:
			world.place(Vector3(5.0, 0.02, 16.8), PI)
		rooms.set_security_sign(true)
		building.doors["security"].swing(84.0)
		building.doors["maintenance"].swing(84.0)
		rooms.security_light.visible = true
		_radio()
		_recorder()
		await _reception()
		await _call()
		story.flags["revealed"] = true
		story.mark("ch5_collapse")
		world.goals.task("ch5_collapse")
	await _collapse()
	story.advance("ch6")


# --- Radio and recorder -----------------------------------------------------

func _radio() -> void:
	var at := rooms.radio
	world.double.appear(Vector3(3.6,0,18.52),player.position,"peer")
	world.double.move_to(Vector3(5.7,0,18.64),0.33,"dart")
	await wait(0.35)
	world.double.vanish()
	rooms.set_led("radio", true)
	await wait(2.0)
	Audio.play_at(at, "radio_burst", Vector3.ZERO, -2.0)
	await wait(0.6)
	for i in 4:
		# Each repetition is a little less like a person.
		await say("C5_RADIO_1", SECURITY, "radio", at, 1.0 - i * 0.16)
		Audio.play_at(at, "radio_burst", Vector3.ZERO, -4.0 + i, 1.0 - i * 0.13)
		await wait(1.6 - i * 0.2)
	await imitate("C5_RADIO_1", at)
	rooms.set_led("radio", false)
	await wait(0.6)
	await say("C5_ME_1")
	_radio_done = true


## Optional: the last recording of somebody who found the stairs.
func _recorder() -> void:
	offer("recorder")
	rooms.set_led("recorder", false)
	var hiss := Audio.loop_at(rooms.service, "loop_radio", Vector3(10.35, 0.95, 19.35), -5.0, 8.0)
	await until(["use:recorder"])
	withdraw("recorder")
	if _calling: return
	_listening = true
	hiss.volume_db = -14.0
	var at := rooms.recorder
	# The code is safe in the notes from the first second.
	if story.flags.has("plan") and story.flags.has("shift_return"):
		phone.add_message("S8_CAM","P9_TAG",true)
	story.discover("code", "NOTE_CODE")
	while not _radio_done:
		await tick()
	await say("V5_TAPE",UNKNOWN,"radio",at)
	for key: String in ["C5_TAPE_1", "C5_TAPE_2", "C5_TAPE_3", "C5_TAPE_4", "C5_TAPE_5"]:
		await say(key, UNKNOWN, "radio", at, 1.08)
	await wait(1.7)
	Audio.play_at(at, "creak", Vector3.ZERO, -2.0, 0.7)
	await wait(1.4)
	hiss.queue_free()
	_listening = false
	Audio.play_at(at, "button", Vector3.ZERO, -4.0)


# --- The call ---------------------------------------------------------------

func _in_hall() -> bool:
	return player.global_position.x < 7.0 and not inside("security_room") and player.global_position.z > 0.3


func _reception() -> void:
	haunt.allowed = ["run", "cross"]
	if story.flags.has("plan") and not story.flags.has("code") and Settings.values.guidance>=2:
		hint("P9_REEL",4.)
	var left := 22.0
	while left > 0.0 or not _in_hall():
		await tick()
		left -= get_physics_process_delta_time()
		if _radio_done and (inside("corner") or inside("south") or inside("door1")):
			break
	while not _radio_done or _listening:
		await tick()
	haunt.allowed = []
	phone.reception = 2
	phone.refresh()
	phone.buzz()
	world.notified.emit("PHONE_APP", "PHONE_SIGNAL_BACK")
	await wait(1.2)
	line("C5_ME_2")
	phone.open_page(Phone.Page.CALL)
	world.goals.task("call")
	phone.set_raised(true)
	await action("PROMPT_CALL_SECURITY", func() -> bool: return _in_hall() and not _listening)
	_calling = true
	withdraw("recorder")
	world.goals.task("")
	phone.set_raised(true)


func _call() -> void:
	for slot: String in ["security", "maintenance"]:
		building.doors[slot].swing(0.0, 0.8)
		remark(slot, "LINE_LOCKED", "PROMPT_DOOR")
	for i in 2:
		Audio.play("intercom_ring", -20.0, 0.9)
		await wait(2.1)
	await say("C5_SEC_1", SECURITY, "phone", null, 0.9)
	await say("C5_ME_3")
	await say("V5_SEC",SECURITY,"phone")
	await say("V5_ME2")
	await say("V5_SEC2",SECURITY,"phone")
	await say("C5_SEC_2", SECURITY, "phone", null, 0.9)
	await say("C5_ME_4")
	# From here on the building slowly stops making any noise.
	Audio.set_ambience({}, 9.0)
	Audio.hush(true, 9.0)
	await say("C5_SEC_3", SECURITY, "phone", null, 0.9)
	await say("C5_ME_5")
	await wait(2.6)
	await say("C5_SEC_4", SECURITY, "phone", null, 0.9)
	await wait(0.5)
	await say("C5_SEC_5", SECURITY, "phone", null, 0.88)
	await wait(1.2)
	await say("C5_ME_6")
	await say("C5_SEC_6", SECURITY, "phone", null, 0.9)
	await say("C5_ME_7")
	Audio.play("phone_tick", -12.0, 0.6)
	phone.reception = 0
	phone.open_page(Phone.Page.MESSAGES)
	phone.set_raised(false)
	await wait(2.6)


# --- Collapse ---------------------------------------------------------------

func _collapse() -> void:
	for slot: String in ["security", "maintenance"]:
		remark(slot, "LINE_LOCKED", "PROMPT_DOOR")
	# In darkness the side corridor loses its end.
	Audio.play("power_down", -4.0, 0.7)
	lamps(CeilingLamp.Mode.OFF)
	building.set_reflections(0.0)
	player.shake(0.8)
	if player.global_position.x > 6.9:
		world.fade_requested.emit(1.0, 0.15)
		await wait(0.25)
		player.teleport(Vector3(6.2, 0.02, 20.7), player.yaw)
		world.fade_requested.emit(0.0, 0.5)
	await wait(1.3)
	collapse_look(world)
	_scramble = true
	_shuffle_numbers()
	var warp := create_tween()
	warp.tween_method(building.set_warp, 0.0, 1.0, 9.0)
	Audio.hush(false, 1.0)
	Audio.set_ambience({"loop_drone_dark": -15, "loop_transformer": -26}, 3.0)
	await wait(1.6)
	message("C5_CUSTOMER_1")
	await wait(3.0)
	_previous_couriers()
	message("C5_CUSTOMER_2")
	await wait(3.4)
	message("C5_CUSTOMER_3")
	building.set_door_gone("a3", true)
	await wait(3.0)
	message("C5_CUSTOMER_4")
	await wait(2.6)
	await _folded_hall()
	world.goals.task("package")
	await _package()
	_scramble = false


## Everything the collapse changes at once; also used when restarting later.
static func collapse_look(w: World) -> void:
	w.loops.enter(5)
	var b := w.building
	b.rooms.set_endless(true)
	b.rooms.set_security_sign(false)
	b.set_door_gone("a1", true)
	for l in b.rooms.endless_lamps:
		l.set_look(Color(0.75, 0.9, 0.7), 1.1)
		l.set_mode(CeilingLamp.Mode.UNSTABLE)
	for slot: String in ["security", "a2", "a4"]:
		b.doors[slot].swing(0.0)
	for slot: String in ["a2", "a4"]:
		b.doors[slot].set_number("1301")
	w.phone.set_parcel(true)


func _shuffle_numbers() -> void:
	while _scramble:
		await wait(0.16)
		for slot: String in ["a2", "a4"]:
			building.doors[slot].set_number(["1301", "1310", "1313", "1331", "1033", "0313", "3113", ""].pick_random())


## One after another they arrive with the same parcel. Nobody comes out.
func _previous_couriers() -> void:
	var screen := rooms.wall_monitor
	var cam := world.cam(&"lobby")
	var o := World.GROUND_AT
	screen.show_camera(cam, 0.16)
	screen.glitch(0.7, 0.16)
	Audio.play_at(screen, "radio_burst", Vector3.ZERO, 0.0)
	remark("wall_monitor", "C5_ME_8")
	var ghost := Courier.new()
	world.add_child(ghost)
	for d: String in ["11.02.2003", "13.03.2009", "13.03.2016", "13.11.2021"]:
		cam.set_caption("CAM 01  REC %s  03:13" % d)
		screen.glitch(0.4, 0.16)
		ghost.scale = Vector3.ONE * randf_range(0.94, 1.05)
		await ghost.walk(o + Vector3(randf_range(-0.2, 0.3), 0, 7.7), o + Vector3(0.1, 0, 0.6), randf_range(3.4, 4.4))
	ghost.queue_free()
	cam.set_caption("CAM 01  --:--")


func _package() -> void:
	world.rules.locked=true
	world.rules.retrieve(true)
	for i in 3:
		Audio.play("phone_buzz", -7.0, 0.55)
		phone.shake_parcel(0.7)
		await wait(1.1)
	_keep_buzzing()
	var shot := await world.picture(World.GROUND_AT + Vector3(-1.6, 2.6, 8.9), World.GROUND_AT + Vector3(3.4, 0.9, 11.6), World.GROUND_AT + Vector3(2.6, 0, 10.4), -2.2)
	await action("PROMPT_OPEN_PACKAGE")
	Audio.play("wrapping",-10)
	_opened = true
	Audio.play("cardboard", -6.0)
	phone.set_parcel(false)
	await wait(0.7)
	await read("DOC_PACKAGE", CourierCard.create(shot))


var _opened := false


func _keep_buzzing() -> void:
	while not _opened:
		await wait(1.8)
		if not _opened:
			Audio.play("phone_buzz", -9.0, 0.55)
			phone.shake_parcel(0.7)


# Each threshold returns the courier to the same stretch, closer to reality.
# The lamps behind the player die in order. The last threshold stays open.
func _folded_hall() -> void:
	var run := world.survival
	run.safe_run = true
	phone.set_raised(false)
	var marker := OmniLight3D.new()
	rooms.endless.add_child(marker)
	marker.position = Vector3(2.4,1.65,20.7)
	marker.light_color = Color(0.21,1.0,0.58)
	marker.omni_range = 6.2
	marker.light_energy = 2.4
	var signpost := Kit.label(rooms.endless,"",Vector3(3.3,2.02,20.7),0.18,Color(0.38,1.0,0.62))
	signpost.rotation.y = PI*0.5
	for i in 3:
		entity.vanish()
		world.fade_requested.emit(1.0,0.22)
		await wait(0.27)
		player.teleport(Vector3(32.25,0.02,20.7),PI*0.5)
		player.pitch = 0
		signpost.text = ["03:13","03:13","03:14"][i]
		for l in rooms.endless_lamps:
			l.set_mode(CeilingLamp.Mode.STEADY)
		world.fade_requested.emit(0.0,0.25)
		await wait(0.32)
		if i==1:
			phone.glitch(0.4)
			Audio.play_at(world,"chime_wrong",Vector3(3,1.8,20.7),-10,0.74)
		if i==2:
			marker.light_energy = 3.0
			Audio.play("p4_rush",-13)
			for j in rooms.endless_lamps.size():
				rooms.endless_lamps[j].set_look(Color(0.92,0.51,0.32),0.96)
		run.lap = i+1
		hint("P4_FOLD",4.0)
		var route: Array[Vector3] = [Vector3(36.1,0,20.7)]
		entity.chase(player,route,3.55+i*0.16)
		entity.freeze([4.2,2.8,2.0][Settings.values.difficulty])
		Audio.play_at(world,"p4_pressure",route[0]+Vector3.UP,-8)
		var next := rooms.endless_lamps.size()-1
		while player.global_position.x>3.5 and not world.over:
			await tick()
			if next>=0 and player.global_position.x<rooms.endless_lamps[next].position.x-2.0:
				rooms.endless_lamps[next].set_mode(CeilingLamp.Mode.OFF)
				Audio.play_at(world,"switch",rooms.endless_lamps[next].position,-10)
				next -= 1
		if world.over:
			await gone
		entity.vanish()
		run.lap = 0
	run.safe_run = false
	marker.queue_free()
	signpost.queue_free()
	for l in rooms.endless_lamps:
		l.set_look(Color(0.75,0.9,0.7),1.1)
		l.set_mode(CeilingLamp.Mode.UNSTABLE)
