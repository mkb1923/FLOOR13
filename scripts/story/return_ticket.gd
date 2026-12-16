extends Chapter
## No new evidence in this chapter is part of the three optional escape clues.
const GUIDE := "V6_GUIDE"
var witness: Courier
var archive: Node3D
var mark_light: OmniLight3D

func run(entry: String, fresh: bool) -> void:
	world.set_outdoors(false)
	enter_corridor(2)
	lift.snap(false)
	lift.set_light(0)
	lift.call_enabled = false
	lift.panel_enabled = false
	lift.auto_close = 0
	phone.set_parcel(true)
	for flat in Building.FLATS: withdraw(flat)
	rooms.set_security_sign(true)
	if entry=="lead":
		if fresh: world.place(Vector3(5.2,0.05,20.7),PI/2)
		await _guide()
		story.mark("archive")
	if entry!="exit":
		if entry=="archive": world.place(Vector3(0,0.04,5),-PI/2)
		await _room()
		story.mark("misdial")
	elif fresh:
		world.place(Vector3(2,0.04,5),PI/2)
	await _wire()
	await _outside()
	story.advance("ch4")

func _guide() -> void:
	witness = Courier.new()
	add_child(witness)
	witness._body.layers = 1
	var first := Vector3(0.24,0,20.5)
	witness.stand(first,PI/2,false)
	witness.rig.play("stare")
	Audio.play_at(world,"knock_single",first,-7)
	await say("V6_G1",GUIDE,"room",witness)
	await action("V6_ASK",func() -> bool: return distance(first)<2.3)
	await say("V6_Q1")
	await say("V6_G2",GUIDE,"room",witness)
	world.goals.task("follow")
	for z: float in [14.5,8.4,5.0]:
		var to := Vector3(-0.28,0,z)
		var duration := witness.position.distance_to(to)/1.62
		witness.walk(witness.position,to,duration)
		witness.carry(false)
		for j in ceili(duration*2):
			Audio.play_at(witness,"step_tile_%d"%(j%4),Vector3.ZERO,-12)
			await wait(0.5)
		witness.stand(to,0,false)
		witness.rig.play("stare")
		while distance(to)>3.6:
			await tick()
		if z==14.5:
			await say("V6_G3",GUIDE,"room",witness)
			await say("V6_Q2")
		if z==8.4:
			Audio.play_at(world,"m6_far",Vector3(0,1,19),-7)
			await say("V6_G4",GUIDE,"room",witness)
			phone.add_message("PHONE_APP","S7_SHIFT",true)
		world.goals.idle = 0
	building.doors["a4"].swing(86,1.1,"creak")
	await say("V6_G5",GUIDE,"room",witness)
	witness.walk(witness.position,Vector3(3.3,0,5),2.1)
	witness.carry(false)
	await wait(1.78)
	lamps(CeilingLamp.Mode.OFF,[0,1])
	Audio.play("power_down",-15)
	witness.queue_free()
	await wait(0.48)
	lamps(CeilingLamp.Mode.STEADY,[0,1])

func _props() -> void:
	archive = Node3D.new()
	add_child(archive)
	var b := MeshBatch.new()
	var paper := Kit.plain(Color("c7b488"))
	var ink := Kit.plain(Color("221e1a"))
	var cobalt := Kit.emissive(Color("305aa4"),0.55)
	var leather := Kit.painted(Color("71351c"),0.15)
	for i in 3:
		var pt := Vector3(2.17+i*0.19,0.025+i*0.001,5.55)
		b.box(paper,pt,Vector3(0.16,0.003,0.28))
		for j in 11:
			b.box(ink,pt+Vector3(0,0.003,j*0.018-0.105),Vector3(0.12-j%3*0.017,0.002,0.004))
		var frame := Vector3(4.4+i*0.18,1.38,3.66)
		b.box(paper,frame,Vector3(0.16,0.22,0.005))
		b.box(ink,frame+Vector3(0,0.012,0.005),Vector3(0.134,0.154,0.004))
		b.box(cobalt,frame+Vector3(0,0.088,0.008),Vector3(0.045,0.05,0.006))
	var bag := Vector3(4.45,0.49,6.18)
	b.box(leather,bag,Vector3(0.52,0.47,0.45),0.05)
	b.box(ink,bag+Vector3.UP*0.12,Vector3(0.53,0.05,0.46))
	b.box(paper,bag+Vector3(0,0,-0.231),Vector3(0.19,0.12,0.004))
	b.torus(cobalt,bag+Vector3(0,0.25,0),Vector3.BACK,0.09,0.012)
	var ph := Vector3(3.94,0.235,5.81)
	b.box(ink,ph,Vector3(0.105,0.024,0.21),0.009)
	b.box(cobalt,ph+Vector3.UP*0.013,Vector3(0.092,0.002,0.189))
	for j in 5:
		b.cylinder(ink,ph+Vector3.UP*0.016,ph+Vector3(0.041*cos(j*2),0.016,0.088*sin(j*2)),0.0015)
	b.commit(archive,"ReturnSlips",false)
	mark_light = OmniLight3D.new()
	archive.add_child(mark_light)
	mark_light.light_color = Color("ffc980")
	mark_light.omni_range = 1.46
	mark_light.light_energy = 0.72

func _inspect(id: String,at: Vector3,radius: float) -> void:
	world.goals.task(id)
	mark_light.position = at+Vector3.UP*0.29
	await action("G_"+id,func() -> bool: return distance(at)<radius and player.position.x>1.48)
	Audio.play("wrapping",-19,1.22)

func _room() -> void:
	building.doors["a4"].swing(86)
	rooms.set_lost_phone(true)
	_props()
	await _inspect("archive",Vector3(2.4,0.15,5.53),1.28)
	await read("V6_PAPER")
	await say("V6_Q3")
	await _inspect("prints",Vector3(4.56,1.16,3.85),1.59)
	var ghost := world.double
	ghost.appear(Vector3(0.38,0,5),Vector3(3,1,5),"peer",Entity.Seen.CAMERAS_ONLY)
	var shot := await world.picture(Vector3(4.65,2.2,4.42),Vector3(1,1.25,5),Vector3(2.1,0,5),PI/2)
	ghost.vanish()
	var image := TextureRect.new()
	image.texture = shot
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.custom_minimum_size = Vector2(460,243)
	await read("V6_PRINT",image)
	await wait(0.24)
	await _inspect("tape",Vector3(3.94,0.25,5.81),1.31)
	world.goals.task("listen")
	Audio.play("phone_tick",-9)
	await say("V6_T1",UNKNOWN,"radio",mark_light)
	await say("V6_T2",UNKNOWN,"radio",mark_light)
	Audio.play_at(world,"m6_scratch",Vector3(4.52,1.3,3.15),-9)
	await say("V6_T3",UNKNOWN,"radio",mark_light)
	Audio.silence(2.4)
	world.goals.task("threshold")
	ghost.appear(Vector3(-0.68,0,5),player.position,"search")
	ghost.rig.watch = player.head.global_position
	var left := 7.0
	while left>0 and not facing(ghost.position,0.61) and player.position.x>1.65:
		await tick()
		left -= get_physics_process_delta_time()
	Audio.play_at(world,"m6_wail",Vector3(0,1.3,5),-12,0.79)
	ghost.move_to(Vector3(0,0,9.5),0.61,"withdraw")
	await wait(0.65)
	ghost.vanish()
	await say("V6_Q4")
	archive.queue_free()
	rooms.set_lost_phone(false)

func _wire() -> void:
	building.doors["a4"].swing(86)
	world.goals.task("misdial")
	phone.buzz()
	phone.open_page(Phone.Page.CALL)
	await action("V6_ANSWER")
	phone.set_raised(true)
	phone.enabled = false
	world.goals.task("listen")
	await say("V6_S1",SECURITY,"phone")
	await say("V6_Q5")
	Audio.play("radio_burst",-22)
	await say("V6_S2",SECURITY,"phone")
	phone.add_message("SPK_SECURITY","S7_DECOY")
	Audio.play_at(world,"knock_single",Vector3(0,1.3,1),-15,0.77)
	phone.set_raised(false)
	phone.enabled = true
	Audio.play_at(world,"radio_burst",Vector3(0,1.5,1.3),-13)
	world.goals.task("locate")
	lift.set_light(0.7)
	lift.set_display("0")
	while distance(Vector3(0,0,1.2))>2.6:
		await tick()
	await say("V6_S3",SECURITY,"room",lift)
	await say("V6_S4",SECURITY,"phone")
	Audio.play("radio_burst",-11)
	phone.open_page(Phone.Page.DELIVERY)
	await say("V6_Q6")
	if not world.rules.muted:
		Audio.play_at(lift,"p9_laugh",Vector3.UP,-14,.8)
	world.strike.hit("ghost")

func _outside() -> void:
	world.goals.task("returncar")
	lift.open()
	await seal(lift,true)
	world.goals.task("")
	lift.begin_motion()
	await count_floors(lift,[9,6,3],0.61)
	Audio.play_at(lift,"button",Vector3(.45,1,-.5),-17,.66)
	await count_floors(lift,[6,1,8,0],.31)
	world.swap_lift(lift,world.ground_lift)
	var cab := world.ground_lift
	cab.end_motion()
	cab.set_display("0")
	cab.auto_close = 0
	cab.call_enabled = false
	cab.panel_enabled = false
	ground.set_rain(true)
	ground.set_entrance(true,true)
	Audio.set_ambience({"loop_city":-11,"loop_rain":-14},1.1)
	cab.chime()
	cab.open()
	world.goals.task("street")
	while player.global_position.z<5.7: await tick()
	cab.set_display("13")
	phone.add_message("PHONE_APP","S7_VOID",true)
	ground.set_rain(false)
	Audio.set_ambience({},1.5)
	Audio.play_at(ground,"m6_growl",Vector3(0,1.3,2),-6)
	while player.global_position.z<9.25: await tick()
	world.fade_requested.emit(1.0,0.32)
	player.input_enabled = false
	await wait(0.4)
	ground.set_entrance(false,true)
	withdraw("entrance")
	cab.snap(false)
	world.set_outdoors(false)
	world.place(Vector3(0,0.04,1.6),PI)
	player.pitch = 0
	lift.snap(false)
	lift.set_display("13")
	Audio.set_ambience({"loop_drone_dark":-24},1.0)
	Audio.play("chime_wrong",-9,0.8)
	world.fade_requested.emit(0.0,0.65)
	player.input_enabled = true
	world.goals.task("backdesk")
	await say("V6_Q7")
	Audio.play_at(world,"m6_far",Vector3(0,1,0.1),-10)
	while distance(Vector3(5.2,0,20.7))>1.32: await tick()
