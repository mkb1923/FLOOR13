extends Chapter
## The Customer: an ordinary corridor, one parcel, one photograph.

var _household: Array[AudioStreamPlayer3D] = []
var _door_done := false


func run(_entry: String, _fresh: bool) -> void:
	if _fresh:
		start_in_lift()
	enter_corridor(0)
	world.set_outdoors(false)
	lift.call_enabled = true
	lift.panel_enabled = false
	refusal = "LINE_DELIVER_FIRST"
	phone.set_parcel(true)
	phone.time = "03:13"
	phone.refresh()
	for s: Array in [["loop_tv", Vector3(2.6, 1.2, 11.6), -5.0], ["loop_household", Vector3(2.8, 1.2, 5.0), -4.0], ["loop_tv", Vector3(-2.6, 1.2, 8.2), -11.0]]:
		_household.append(Audio.loop_at(world, s[0], s[1], s[2], 11.0))
	lift.open()
	await until(["zone:lobby", "zone:near"])
	await wait(0.6)
	line("C1_ME_1")
	await _deliver()
	world.goals.task("photo")
	await _photograph()
	world.goals.task("")
	await _conversation()
	refusal = ""
	lift.panel_enabled = true
	_neighbour()
	world.goals.task("return")
	await seal(lift, false)
	world.goals.task("")
	await _ride()
	story.advance("ch2")


func _deliver() -> void:
	haunt.allowed = ["cross","run"]
	if player.global_position.z<14 and player.forward().z>0.35:
		world.double.dart(Vector3(3.45,0,20.6),Vector3(-1.1,0,20.5),0.31)
	offer("a1", "PROMPT_PLACE")
	await until(["use:a1"])
	haunt.allowed = []
	withdraw("a1")
	phone.set_parcel(false)
	building.set_parcel(true)
	Audio.play_at(building, "cardboard", Vector3(-0.96, 0.1, 15.2), -4.0)
	await wait(1.0)


func _photograph() -> void:
	var target := Vector3(-1.1, 0.8, 15.2)
	phone.open_page(Phone.Page.CAMERA)
	phone.set_raised(true)
	hint("HINT_PHOTO")
	await action("PROMPT_PHOTO", func() -> bool: return phone.raised and facing(target, 0.75) and distance(target) < 3.6 and distance(target) > 0.5)
	phone.enabled = false
	Audio.play("shutter", -6.0)
	# One blink: for the length of the exposure the door is open.
	world.fade_requested.emit(1.0, 0.0)
	var door := building.doors["a1"]
	door.swing(13.0)
	phone.camera.camera.global_transform = player.camera.global_transform
	phone.camera.viewers = 0
	var shot := await phone.camera.snapshot()
	door.swing(0.0)
	phone.show_photo(shot, "PHONE_PHOTO_1")
	world.fade_requested.emit(0.0, 0.18)
	phone.enabled = true
	await wait(2.2)
	line("C1_ME_2")
	await wait(2.4)
	phone.set_status("PHONE_STATUS_UNVERIFIED")
	phone.buzz()
	world.notified.emit("PHONE_APP", "PHONE_STATUS_UNVERIFIED")
	await wait(3.0)


func _conversation() -> void:
	message("C1_CUSTOMER_1")
	await wait(2.6)
	await reply("C1_ME_3")
	await wait(1.8)
	message("C1_CUSTOMER_2")
	await wait(2.6)
	await reply("C1_ME_4")
	phone.set_raised(false)
	await wait(2.0)


## 1303 opens a hand's width. What happens depends on the player.
func _neighbour() -> void:
	var door := building.doors["a3"]
	var at := door.global_position
	while player.global_position.z > 13.5 or player.global_position.z < 5.0:
		await tick()
	door.swing(15.0, 1.7, "creak")
	Audio.play_at(door,"echo_step",Vector3.ZERO,-8)
	var whisper := Audio.speak("V5_RESIDENT","room",read_time("V5_RESIDENT"),door)
	if distance(at)<7:
		world.line_requested.emit("V5_RESIDENT",whisper,"V5_NEIGHBOUR")
	var left := 24.0
	while left > 0.0:
		await tick()
		left -= get_physics_process_delta_time()
		if distance(at) < 1.9 and facing(at, 0.6):
			# Someone is breathing in there.
			var breath := Audio.loop_at(world, "loop_breath", at + Vector3(-0.5, 1.5, 0), -2.0, 5.0)
			await wait(2.6)
			door.swing(0.0, 0.22, "slam")
			breath.queue_free()
			break
		if player.global_position.z < 5.4 or lift.has_player():
			door.swing(0.0, 0.8, "creak")
			await wait(0.8)
			Audio.play_at(building, "knock_single", at + Vector3(0, 1.1, 0), -2.0, 0.7)
			break
	if door.is_open:
		door.swing(0.0, 0.8, "creak")
	_door_done = true


func _ride() -> void:
	lift.begin_motion()
	await wait(0.8)
	await count_floors(lift, [12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1], 0.42)
	lift.set_display("0")
	# The corridor outside goes quiet while nobody is looking.
	for s in _household:
		s.queue_free()
	building.doors["a3"].swing(0.0)
	building.set_parcel(false)
	phone.set_parcel(true)
	Audio.set_ambience({"loop_drone": -27}, 1.0)
	await wait(1.5)
	lift.flicker(0.5)
	lift.set_display("13")
	player.shake(0.35)
	Audio.play_at(lift, "elevator_stop", Vector3(0, 2, -1.3), -8.0)
	await wait(1.6)
	lift.end_motion()
	await wait(1.3)
	lift.chime()
	await wait(0.6)
