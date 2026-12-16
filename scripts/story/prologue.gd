extends Chapter
## The Last Delivery: street, intercom, lobby, lift.

const INTERCOM_CODE := "1301"


func run(_entry: String, _fresh: bool) -> void:
	lift = world.ground_lift
	world.place(world.to_global(World.GROUND_AT) + Ground.START, 0.35)
	world.set_outdoors(true)
	ground.set_rain(true)
	ground.set_tea(true)
	Audio.set_ambience({"loop_rain": -11, "loop_city": -21}, 2.0)
	phone.time = "03:08"
	phone.reception = 3
	phone.set_delivery("PHONE_ADDRESS_1301", "PHONE_STATUS_ACTIVE")
	if _entry in ["dispatch","arrival"]:
		var ride := preload("res://scripts/story/ride.gd").new()
		ride.name = "NightRide"
		ground.add_child(ride)
		ride.start(world,_entry=="arrival")
		if _entry=="dispatch": line("V6_ORDER")
		await ride.delivered
		story.mark("prologue")
	phone.set_parcel(true)
	world.goals.task("prologue")
	remark("bike", "LINE_BIKE")
	remark("entrance", "LINE_ENTRANCE", "PROMPT_DOOR")
	remark("tea", "LINE_TEA")
	await wait(2.4)
	await say("P_ME_1")
	if not story.flags.has("manifest"):
		story.flags["manifest"] = true
		phone.add_message("PHONE_APP","V5_HISTORY")
	await say("V5_ME")
	hint("HINT_MOVE")
	await wait(3.0)
	phone.buzz()
	world.notified.emit("PHONE_APP", "PHONE_REMINDER")
	await wait(4.0)
	hint("HINT_PHONE")
	_thunder()
	await _intercom()
	await _lobby()
	await _ride()
	world.card_requested.emit("FLOOR 13", 2.6)
	story.advance("ch1")


func _thunder() -> void:
	while ground.is_visible_in_tree() and player.global_position.x > 100.0:
		await wait(randf_range(14.0, 30.0))
		Audio.play("thunder", -14.0, randf_range(0.85, 1.1))


func _intercom() -> void:
	offer("intercom")
	var at := thing("intercom")
	while true:
		await until(["use:intercom"])
		var code := await keypad("KEYPAD_INTERCOM")
		if code == INTERCOM_CODE:
			break
		if code:
			Audio.play_at(at, "keypad_bad", Vector3.ZERO, -4.0)
			line("LINE_NO_ANSWER")
	withdraw("intercom")
	for i in 2:
		Audio.play_at(at, "intercom_ring", Vector3.ZERO, -6.0)
		await wait(2.0)
	await say("P_CUSTOMER_1", CUSTOMER, "phone", at, 0.86)
	Audio.play_at(at, "door_buzz", Vector3(-2, 0, 0), -6.0)
	await wait(0.9)
	ground.set_entrance(true)
	withdraw("entrance")
	world.goals.task("lobby")


func _lobby() -> void:
	offer("lobby_cctv")
	_lobby_monitors()
	world.goals.optional = "V5_FEEDS"
	await until(["zone:g_lobby"])
	world.goals.task("lift")
	if thing("lobby_cctv").enabled: world.goals.optional = "V5_FEEDS"
	phone.time = "03:10"
	phone.refresh()
	Audio.set_ambience({"loop_rain_inside": -16, "loop_drone": -32}, 1.5)
	lift.call_enabled = true
	lift.panel_enabled = false
	await until(["call:pressed"])
	await wait(1.2)
	message("P_CUSTOMER_2")


## Optional: the recording of the courier's own arrival, and of who followed.
func _lobby_monitors() -> void:
	var screens := ground.monitors
	screens[0].show_camera(world.cam(&"street"))
	screens[1].show_camera(world.cam(&"lobby"))
	await until(["use:lobby_cctv"])
	withdraw("lobby_cctv")
	world.goals.optional = ""
	var cam := world.cam(&"lobby")
	var o := World.GROUND_AT
	cam.set_caption("CAM 01  REC 03:09")
	screens[1].glitch(0.6)
	var ghost := Courier.new()
	world.add_child(ghost)
	world.avatar_follows = false
	world.avatar.hide()
	line("LINE_CCTV_1")
	await ghost.walk(o + Vector3(0.1, 0, 7.7), o + Vector3(0.6, 0, 2.6), 3.2)
	await wait(0.4)
	# Somebody came in after the courier.
	entity.set_darkness(1.0)
	cam.sees_entity = true
	entity.appear(o + Vector3(0.2, 0, 7.4), o + Vector3(-3.7, 0, 0.5), "stare", Entity.Seen.CAMERAS_ONLY)
	screens[1].glitch(0.5)
	await wait(2.2)
	entity.move_to(o + Vector3(1.5, 0, 5.4), 0.5, "dart")
	await wait(0.5)
	entity.rig.play("stare")
	entity.rig.watch = cam.global_position
	var left := 6.0
	while left > 0.0 and facing(screens[1].global_position, 0.2):
		await tick()
		left -= get_physics_process_delta_time()
	entity.vanish()
	entity.set_darkness(0.0)
	cam.sees_entity = false
	ghost.queue_free()
	world.avatar_follows = true
	cam.set_caption("CAM 01  LOBBY")
	screens[1].glitch(0.4)
	if inside("g_lobby"):
		line("LINE_CCTV_2")


func _ride() -> void:
	await seal(lift, true)
	world.goals.task("")
	withdraw("lobby_cctv")
	world.goals.optional = ""
	lift.begin_motion()
	Audio.set_ambience({"loop_drone": -24}, 3.0)
	for m in ground.monitors:
		m.turn_off()
	await count_floors(lift, range(0, 4), 0.75)
	phone.reception = 1
	phone.refresh()
	await count_floors(lift, range(4, 6), 0.7)
	phone.reception = 0
	phone.refresh()
	phone.buzz()
	world.notified.emit("PHONE_APP", "PHONE_NO_SIGNAL")
	lift.flicker(1.6)
	player.shake(0.5)
	await count_floors(lift, [6, 7], 0.6)
	line("P_ME_2")
	await count_floors(lift, [8, 9, 10, 11, 12], 0.5)
	lift.flicker(0.8)
	world.swap_lift(world.ground_lift, world.elevator)
	lift = world.elevator
	lift.set_display("13")
	Audio.silence(2.4)
	await wait(1.0)
	phone.time = "03:13"
	phone.refresh()
	lift.end_motion()
	await wait(1.4)
	lift.chime()
	await wait(0.6)
