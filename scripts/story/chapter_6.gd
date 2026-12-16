extends Chapter
## The Last Exit: two ways out, and only one of them leads outside.

const CODE := "0714"
const FAR := Vector3(33.0, 0, 20.7)
const Collapse := preload("res://scripts/story/chapter_5.gd")

var committed:=false
var _chosen := ""
var _shades: Array[Courier] = []


func run(entry: String, fresh: bool) -> void:
	world.set_outdoors(false)
	if fresh:
		building.set_warp(1.0)
		Collapse.collapse_look(world)
		building.set_door_gone("a3", true)
		phone.set_parcel(false)
		lift.snap(false)
	entity.decay = 0.85
	if entry == "stairs":
		await _stairs(fresh)
		return
	if fresh:
		world.place(Vector3(0, 0.02, 16.5), PI)
	remark("security", "LINE_LOCKED", "PROMPT_DOOR")
	await _last_exit()


# --- The corridor -----------------------------------------------------------

func _last_exit() -> void:
	entity.appear(FAR, player.global_position, "stare")
	entity.set_darkness(0.5)
	for at: Vector3 in [Vector3(34.2, 0, 19.9), Vector3(34.8, 0, 21.3), Vector3(35.6, 0, 20.5), Vector3(32.2, 0, 21.6)]:
		var shade := Courier.new()
		world.add_child(shade)
		shade.become_silhouette()
		shade.stand(at, -PI * 0.5, false)
		_shades.append(shade)
	await wait(1.0)
	lift.set_light(1.0)
	lift.set_display("13")
	lift.chime()
	lift.open()
	building.set_exit_sign(Color(0.05, 0.85, 0.28), 2.2)
	rooms.set_led("keypad", true)
	offer("keypad")
	remark("service", "LINE_CODE", "PROMPT_DOOR")
	Audio.set_ambience({"loop_drone_dark": -12, "loop_drone": -20}, 2.0)
	message("C6_CUSTOMER_1")
	phone.glitch(3.0)
	_approach()
	_pressure()
	_spill()
	_keypad()
	_lift()
	while _chosen.is_empty():
		await tick()
	if _chosen == "stairs":
		story.advance("ch6_stairs")
	else:
		await _false_escape()


## It comes closer whenever the light fails, then it stops pretending.
func _spill()->void:
	var batch:=MeshBatch.new()
	var mirror:=Kit.plain(Color("95b4b7"),.12,.84)
	var frame:=Kit.dark_steel()
	var rng:=RandomNumberGenerator.new()
	rng.seed=618
	for z:float in [6.8,12.5]:
		for i in 44:
			var a:=Vector3(rng.randf_range(-.62,.62),.008,z+rng.randf_range(-.59,.59))
			var b:=a+Vector3(.033,.003,rng.randf_range(-.05,.036))
			var c:=a+Vector3(-.03,.002,.068)
			batch._tri(mirror,a,b,c,Vector3.UP)
		batch.box(frame,Vector3(0,.012,z),Vector3(.06,.019,.68),0.,Basis(Vector3.UP,.91))
	var shards:=batch.commit(world,"BrokenGlass",false)
	var triggered:={}
	while not _chosen and not world.over:
		await tick()
		for z:float in [6.8,12.5]:
			if absf(player.position.z-z)<.64 and absf(player.position.x)<.64 and not triggered.has(z):
				triggered[z]=true
				Audio.play_at(world,"p4_joint",player.position,-7.,1.35)
				world.survival.emit_noise(1.)
				world.survival.stamina=maxf(0.,world.survival.stamina-.28)
				if entity.chasing:entity._ramp=1.
				if Settings.values.guidance>=2 and z>10:hint("P9_RUN",2.2)
	shards.queue_free()

func _pressure()->void:
	while not _chosen and not entity.chasing:
		await tick()
		if player.position.z<15.8 and absf(player.position.x)<1.35 and _chosen.is_empty():
			committed=true
			var junction:=Vector3(1.,0,20.6)
			# Sprint through the far hall before joining the player's trail.
			if entity.position.x>9.:
				entity.move_to(Vector3(10.8,0,20.6),1.16,"dart")
				await wait(1.17)
				if _chosen:return
			var path:Array[Vector3]=[entity.position,junction,Vector3(0,0,19.)]
			entity.chase(player,path,4.2)
			entity.freeze(.6)
			entity.final_sprint=true
			Audio.play("p9_pulse",-13.)
			for i in 5:
				if _chosen or world.over:return
				building.set_warp(.025+float(i)*.015)
				Audio.play_at(entity,"m6_pursuit",Vector3.UP,-14.+i,1.+.05*i)
				await wait(.93)
			return

func _approach() -> void:
	await wait(4.0)
	var stops: Array[float] = [28.0, 23.5, 19.0, 15.0, 11.8]
	for i in stops.size():
		if _chosen or entity.chasing or committed:
			return
		if i < rooms.endless_lamps.size():
			rooms.endless_lamps[rooms.endless_lamps.size() - 1 - i].fail()
		await wait(0.25)
		if entity.chasing or committed or _chosen:return
		entity.move_to(Vector3(stops[i], 0, 20.7 + (0.5 if i % 2 else -0.5)), 0.4, "dart")
		Audio.play_at(building, "step_bare_%d" % (i % 4), Vector3(stops[i], 0, 20.7), 4.0)
		await wait(0.42)
		if _chosen or entity.chasing or committed:
			return
		entity.appear(entity.position, player.global_position, "stare")
		entity.rig.watch = player.head.global_position
		var left := 4.4
		while left > 0.0:
			await tick()
			left -= get_physics_process_delta_time()
			if _chosen:
				return
			if entity.chasing or committed:return
			if entity.position.distance_to(player.global_position) < 3.2:
				left = -1.0
				stops = []
		if stops.is_empty():
			break
	if _chosen:
		return
	_hunt()


func _hunt() -> void:
	var from := Vector3(entity.position.x, 0, entity.position.z)
	var route: Array[Vector3] = [from]
	if player.global_position.x < 1.3 and player.global_position.z < 19.4:
		route.append(Vector3(1.0, 0, 20.4))
		route.append(Vector3(0, 0, 19.2))
	entity.chase(player, route, 4.1)
	entity.freeze([3.0, 1.6, 0.9][Settings.values.difficulty])
	Audio.play_at(entity, "shriek", Vector3(0, 1.8, 0), 0.0, 0.8)


func _keypad() -> void:
	while _chosen.is_empty():
		await until(["use:keypad"])
		var code := await keypad("KEYPAD_EXIT")
		if _chosen:
			return
		if code == CODE:
			_chosen = "stairs"
			withdraw("keypad")
			remarks.erase("service")
			withdraw("service")
			Audio.play_at(building, "keypad_ok", Vector3(0.8, 1.3, 21.9), -2.0)
			building.doors["service"].swing(100.0, 0.7, "creak")
		elif code:
			Audio.play_at(building, "keypad_bad", Vector3(0.8, 1.3, 21.9), -2.0)
			line("LINE_WRONG_CODE")


func _lift() -> void:
	lift.call_enabled = true
	lift.auto_close = 0.0
	lift.doors_closed.connect(func() -> void:
		if lift.has_player() and _chosen.is_empty():
			_chosen = "lift")
	_rush_lift()
	await seal(lift, true)


## It reaches the threshold as the doors meet.
func _rush_lift() -> void:
	while not (lift.state == Elevator.State.CLOSING and lift.has_player()):
		await tick()
		if _chosen:
			return
	var near := entity.chasing and entity.distance_to_player() < 9.0
	if entity.chasing:
		if near:entity.freeze(1.45)
		return
	entity.appear(Vector3(0, 0, 13.5), LIFT, "sprint")
	entity.move_to(Vector3(0, 0, 0.75), 0.96, "sprint")
	for i in 6:
		Audio.play_at(building, "step_bare_%d" % (i % 4), Vector3(0, 0, 11.5 - i * 2.0), -3.0)
		await wait(0.15)
	await wait(0.2)
	if _chosen.is_empty():
		# The player stepped back out.
		entity.chase(player, [entity.position] as Array[Vector3], 3.6)
		entity.freeze(1.5)


# --- Ending 1: False Escape --------------------------------------------------

func _false_escape() -> void:
	world.goals.task("")
	entity.final_sprint=false
	entity.vanish()
	Audio.play_at(lift, "bang", Vector3(0, 1.2, -0.1), 4.0)
	player.shake(0.8)
	await wait(0.9)
	Audio.play_at(lift, "bang", Vector3(0, 1.4, -0.1), 2.0, 0.9)
	await wait(1.2)
	lift.begin_motion()
	Audio.set_ambience({"loop_drone": -26}, 3.0)
	await count_floors(lift, [12, 11, 10, 9, 8, 7, 6, 5], 0.6)
	building.set_warp(0.0)
	_clear_shades()
	lift.set_display("4")
	ground.set_rain(false)
	ground.set_headlight(true)
	ground.set_entrance(true, true)
	world.swap_lift(world.elevator, world.ground_lift)
	lift = world.ground_lift
	await count_floors(lift, [4, 3, 2, 1, 0], 0.6)
	phone.time = "03:14"
	phone.reception = 3
	phone.refresh()
	lift.end_motion()
	Audio.set_ambience({"loop_city": -15}, 3.0)
	await wait(1.4)
	lift.chime()
	await wait(0.5)
	lift.call_enabled = false
	lift.open()
	await until(["zone:g_lobby", "zone:g_entrance"])
	world.goals.task("bike")
	var keys := MeshBatch.new()
	var brass := Kit.plain(Color("bc9041"),0.28,0.82)
	var thread := Kit.emissive(Color("2275c9"),0.82)
	var ring := Ground.BIKE+Vector3(0,1.27,-0.16)
	keys.torus(brass,ring,Vector3.BACK,0.042,0.005)
	keys.box(brass,ring+Vector3(0,-0.084,0),Vector3(0.018,0.09,0.012))
	keys.box(brass,ring+Vector3(-0.013,-0.114,0),Vector3(0.025,0.018,0.012))
	keys.cylinder(thread,ring+Vector3.UP*0.04,ring+Vector3(0.18,0.06,0.16),0.006)
	keys.commit(ground,"SpareKey")
	phone.set_status("PHONE_STATUS_DONE")
	phone.buzz()
	world.notified.emit("PHONE_APP", "PHONE_STATUS_DONE")
	await until(["zone:g_street", "zone:g_bike"])
	await wait(0.8)
	await say("C6_ME_1")
	await until(["zone:g_bike"])
	world.goals.task("")
	# Nothing in the street tracks or announces the strike.
	player.input_enabled=false
	phone.enabled=false
	phone.set_raised(false)
	entity.vanish()
	world.double.vanish()
	var seat:=World.GROUND_AT+Ground.BIKE+Vector3(0,1.46,-.02)
	var start:=player.head.global_position
	var heading:=player.yaw
	var tilt:=player.pitch
	player.seated_final=true
	player.riding=true
	var elapsed:=0.
	while elapsed<.69:
		await tick()
		elapsed+=get_physics_process_delta_time()
		var f:=smoothstep(0.,.69,elapsed)
		player.head.global_position=start.lerp(seat,f)+Vector3.UP*.125*sin(f*PI)
		player.head.rotation=Vector3(lerpf(tilt,-.21,f),lerp_angle(heading,-1.71,f),sin(f*PI)*.11*float(Settings.values.motion))
		if elapsed<.18 and elapsed+get_physics_process_delta_time()>=.18: world.reach.perform("mount")
	player.head.global_position=seat
	world.strike.mount_frame=Engine.get_process_frames()
	world.strike.hit("mount")
	player.shake(.94)
	await wait(.295)
	world.fade_requested.emit(1.,.029)
	await wait(.15)
	phone.set_delivery("PHONE_ADDRESS_HOME", "PHONE_STATUS_NEW", "PHONE_NOTE_HOME", "")
	phone.open_page(Phone.Page.DELIVERY)
	world.notified.emit("PHONE_APP","PHONE_NEW_ORDER")
	await say("V5_HOME")
	await imitate("P_ME_1")
	story.finish("false_escape")


func _clear_shades() -> void:
	for s in _shades:
		s.queue_free()
	_shades.clear()


# --- Ending 2: True Escape ----------------------------------------------------

func _stairs(fresh: bool) -> void:
	var door := building.doors["service"]
	player.kill_y = -60.0
	lift.call_enabled = false
	if lift.state in [Elevator.State.OPEN, Elevator.State.OPENING]:
		lift.close()
	if fresh:
		world.place(World.STAIRS_AT + Vector3(0, 0.02, 0.8), PI)
		door.swing(0.0)
	stairs.set_lamps(CeilingLamp.Mode.FLICKER)
	offer("final_exit", "PROMPT_EXIT")
	while player.global_position.z < World.STAIRS_AT.z + 0.3:
		await tick()
	entity.vanish()
	player.speed_scale = 0.81
	world.reset_trail()
	while door.is_obstructed(player.global_position):
		await tick()
	door.swing(0.0, 0.25, "slam")
	_clear_shades()
	hint("HINT_RUN", 3.5)
	await until(["zone:s1_0"], 5.0)
	await wait(1.6)
	door.burst()
	Audio.play_at(door, "bang", Vector3(0, 1.2, 0), 5.0)
	player.shake(0.5)
	var route: Array[Vector3] = [Vector3(0, 0, 20.9), World.STAIRS_AT + Vector3(0, 0, 0.5)]
	route.append_array(world.trail)
	entity.chase(player, route, 3.35, "crawl")
	entity.freeze([2.85, 1.95, 1.35][Settings.values.difficulty])
	Audio.play_at(entity, "shriek", Vector3(0, 1.2, 0), 2.0, 0.7)
	Audio.set_ambience({"loop_drone_dark": -10}, 1.0)
	_descent()
	await until(["use:final_exit"])
	# The door is the finish line: nothing can take it away any more.
	entity.stop_chase()
	stairs.exit_door.swing(100.0, 0.5, "slam")
	await until(["zone:out"])
	entity.stop_chase()
	entity.vanish()
	await _true_escape()


func _descent() -> void:
	await until(["zone:s1_2"])
	# For a moment it is above, folded over the railing, looking down.
	world.double.decay = 0.85
	world.double.appear(World.STAIRS_AT + Vector3(0, -Stairs.STOREY, 1.05), World.STAIRS_AT + Vector3(0, 0, 4.6), "peer")
	world.double.rig.watch = player.head.global_position
	Audio.play_at(world.double, "scratch", Vector3(0, 1, 0), -2.0, 0.7)
	await wait(0.9)
	world.double.vanish()
	await until(["zone:h1"])
	for l in stairs.lamps:
		l.fail()
	if not phone.has_flashlight():
		await wait(0.5)
		phone.set_flashlight(true)
	await until(["zone:h1_mid"])
	_voice("C4_RADIO_3", SECURITY)
	await until(["zone:s2_0"])
	for i in [4, 5, 6, 7]:
		stairs.lamps[i].set_mode(CeilingLamp.Mode.UNSTABLE)
	await until(["zone:s2_2"])
	_voice("C4_ENTITY_2", ENTITY)
	await until(["zone:h2"])
	for l in stairs.lamps:
		l.set_mode(CeilingLamp.Mode.OFF)
	await until(["zone:h2_mid"])
	stairs.lamps.back().set_mode(CeilingLamp.Mode.STEADY)
	_voice("P_ME_1", ENTITY)


## Borrowed voices from somewhere behind.
func _voice(key: String, speaker: String) -> void:
	world.line_requested.emit(key,Audio.speak(key,"entity",read_time(key),entity,1.1),speaker)


func _true_escape() -> void:
	world.goals.task("")
	world.fade_requested.emit(1.0, 0.12)
	player.input_enabled = false
	Audio.set_ambience({}, 0.2)
	Audio.play("slam", -6.0, 0.7)
	await wait(1.6)
	building.set_warp(0.0)
	player.speed_scale = 1.0
	player.kill_y = -4.0
	ground.set_rain(false)
	ground.set_vacant(true)
	world.ground_lift.visible = false
	world.ground_lift.process_mode = Node.PROCESS_MODE_DISABLED
	world.set_outdoors(true)
	world.environment.background_color = Color(0.022, 0.03, 0.048)
	world.place(World.GROUND_AT + Vector3(0, 0.05, 10.2), PI)
	player.pitch = 0.0
	phone.set_flashlight(false)
	phone.time = "03:14"
	phone.reception = 3
	phone.clear_delivery()
	phone.open_page(Phone.Page.DELIVERY)
	Audio.set_ambience({"loop_city": -13}, 3.0)
	world.fade_requested.emit(0.0, 2.6)
	player.input_enabled = true
	await wait(3.4)
	phone.buzz()
	world.notified.emit("PHONE_APP", "PHONE_EMPTY")
	phone.open_page(Phone.Page.CALL)
	phone.set_raised(true)
	Audio.play("six_home",-20)
	await say("V5_FREE")
	phone.set_raised(false)
	var left := 22.0
	var seen := 0.0
	while left > 0.0 and seen < 1.4:
		await tick()
		var d := get_physics_process_delta_time()
		left -= d
		if facing(World.GROUND_AT, 0.8):
			seen += d
	Audio.silence(30.0, 1.6)
	await wait(3.6)
	player.input_enabled = false
	world.fade_requested.emit(1.0, 3.0)
	if story.flags.has("shift_return"):
		Audio.play("switch",-16,.85)
	await wait(3.6)
	story.finish("true_escape")
