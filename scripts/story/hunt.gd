extends Chapter
## The thing follows a noise, waits for a second one, then checks the pipes.
## Alerting it costs concealment time, never the whole chapter.
const PIPE := Vector3(9.2,0,21.94)
var hunter: Entity
var patrol := 0.0
var detected := 0

func run(_entry: String, fresh: bool) -> void:
	enter_corridor(3)
	world.set_outdoors(false)
	hunter = world.double
	if fresh:
		world.place(Vector3(5.4,0.05,16.8),PI)
		lift.snap(false)
	lift.call_enabled = false
	lift.set_light(0)
	rooms.set_fuse(true,true,true)
	building.doors["security"].swing(84)
	building.doors["maintenance"].swing(84)
	rooms.security_light.visible = true
	rooms.set_security_sign(true)
	var beacon := OmniLight3D.new()
	add_child(beacon)
	beacon.position = PIPE+Vector3.UP*1.3
	beacon.light_color = Color("86d1bc")
	beacon.omni_range = 2.9
	beacon.light_energy = 1.15
	Audio.set_ambience({"loop_drone_dark":-28},0.8)
	Audio.play_at(world,"m6_far",Vector3(0,1,16),-6)
	await say("V6_H1")
	var s := world.survival
	hunter.appear(Vector3(0,0,13.2),Vector3(0,0,20),"stalk")
	var lane:=randf_range(-.59,.59)
	s.behavior="patrol"
	hunter.move_to(Vector3(lane,0,20.6),5.8,"stalk")
	var from := Vector3(0,0,20.6)
	var arrived := false
	while not s.hidden:
		await tick()
		patrol += get_physics_process_delta_time()
		if patrol>=5.8 and not arrived:
			arrived = true
			s.behavior="observe"
			hunter.rig.play("search",false)
			hunter.rig.ground_speed = 0
			Audio.play_at(hunter,"m6_stalk",Vector3.UP,-5)
		if arrived:
			hunter.rig.watch = s.last_sound+Vector3.UP if s.noise>0.26 and s.audible(hunter.position) else Vector3(6,1.2,20)
			if s.noise>0.7 and patrol>8 and detected==0 and s.audible(hunter.position):
				detected = 1
				s.behavior="investigate"
				hunter.move_to(Vector3(clampf(s.last_sound.x,1.3,4.5),0,20.6),2.3,"stalk")
				Audio.play_at(hunter,"m6_growl",Vector3.UP,-8)
		if distance(PIPE)<1.2: world.goals.task("pipes")
	if patrol<5.8: await wait(5.8-patrol)
	await wait(0.25)
	while true:
		world.goals.task("hold")
		s.hide_time = 0
		hunter.rig.watch = null
		var travel := maxf(0.65,hunter.position.distance_to(Vector3(8.17,0,20.66))/1.76)
		hunter.move_to(Vector3(8.17,0,20.66),travel,"stalk")
		Audio.play_at(hunter,"m6_scratch",Vector3.UP,-8)
		await wait(travel)
		hunter.rig.play("search",false)
		hunter.rig.ground_speed = 0
		Audio.play_at(hunter,"m6_near",Vector3.UP,-6)
		await wait(1.65+Settings.values.difficulty*0.44)
		if not world.rules.holding and s.hidden:
			hunter.rig.play("peer",false)
			Audio.play_at(hunter,"p9_receiver",Vector3.UP,-16)
			await wait(.39+.25*Settings.values.difficulty)
		if s.hidden and not phone.has_flashlight(): break
		world.goals.task("pipes")
		Audio.play_at(hunter,"m6_growl",Vector3.UP,-7)
		while not s.hidden or phone.has_flashlight(): await tick()
	hunter.move_to(Vector3(3.0,0,20.7),2.1,"withdraw")
	Audio.play_at(hunter,"m6_retreat",Vector3.UP,-6)
	beacon.hide()
	world.goals.task("slip")
	await wait(2.18)
	hunter.rig.play("search",false)
	hunter.rig.ground_speed = 0
	var quiet := 0.0
	var warning := 0.0
	while true:
		await tick()
		var dt := get_physics_process_delta_time()
		warning -= dt
		if (s.noise>0.32 and s.audible(hunter.position)) or phone.has_flashlight():
			quiet = 0
			hunter.rig.watch = s.last_sound+Vector3.UP if not phone.has_flashlight() else Vector3(5.6,1,20.7)
			if warning<=0:
				detected += 1
				Audio.play_at(hunter,"m6_stalk",Vector3.UP,-6)
				warning = 3.3
				world.goals.task("quiet")
		else:
			quiet += dt
			if quiet>1.5:
				hunter.rig.watch = null
				world.goals.task("slip")
		if quiet>=1.6 and player.position.z<18.2 and absf(player.position.x-5.5)<1.6: break
	hunter.rig.watch = null
	hunter.move_to(from,0.9,"withdraw")
	await wait(0.95)
	hunter.vanish()
	await say("V6_H2")
	story.advance("ch5")
