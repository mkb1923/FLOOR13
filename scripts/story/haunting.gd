class_name Haunting
extends Node
## Unscripted glimpses between story beats. Picks something that suits where
## the player is looking, at irregular intervals, never the same thing twice in
## a row, and usually without any sound. Chapters switch it on and off.

const GAP := Vector2(10.0, 21.0)

var world: World
## Kinds allowed right now; empty means nothing happens.
var allowed: Array[String] = []

var _left := 0.0
var _busy := false
var _walking := 0.0
var _echoed := false

func _echo() -> void:
	_echoed = true
	var at := world.player.global_position - world.player.forward() * 2.4
	for i in 2:
		await _wait(0.29)
		if allowed.is_empty() or world.entity.visible or not world.player.input_enabled or world.survival.quiet>0:
			return
		Audio.play_at(world, "step_tile_%d" % i, at, -13.0 - i * 3, 0.91)
		at += world.player.forward() * 0.55



func _ready() -> void:
	_left = randf_range(GAP.x, GAP.y) * 0.7


func _physics_process(delta: float) -> void:
	if allowed.is_empty() or _busy or world.entity.visible or world.survival.glass.visible or world.survival.hidden:
		return
	if not _echoed and _in_corridor() and world.player.input_enabled:
		if world.player.velocity.length() > 1.0:
			_walking += delta
		elif _walking > 2.2 and world.player.velocity.length() < 0.1:
			_echo()
	if blocked(): return
	var run := world.survival
	check_delay -= delta
	if not moved and check_delay<=0 and _in_corridor() and run.elapsed-run.last_event>10:
		check_delay = .18
		if displace():
			_left = maxf(_left,12.)
			return
	_left -= delta
	if _left>0:
		return
	if run.elapsed-run.last_event<7 or run.shock>0.3:
		_left = 1.0
		return
	var kind := choose()
	_fire(kind)


func blocked() -> bool:
	var run := world.survival
	return allowed.is_empty() or world.entity.visible or world.double.visible or run.quiet>0 or run.hidden or run.safe_run or world.goals.id in ["photo","call","install","lever"] or world.over or not world.player.input_enabled or world.phone.page==Phone.Page.CAMERA or world.story.checkpoint in ["ch4_chase","ch5_collapse","ch6","ch6_stairs"]


func choose() -> String:
	var run := world.survival
	var pool: Array[String] = []
	if world.story.checkpoint not in ["ch1","arrival","dispatch","prologue"] and world.strike.cooldown<=0 and "breach" not in run.history and not world.phone.raised and randf()<float([.21,.34,.48][Settings.values.difficulty]):
		return "breach"
	if world.rules.call_cd<=0 and not world.phone.raised and world.story.checkpoint in ["ch2","ch3","ch4","ch5"] and randf()<.43:return "wire"
	var due := run.elapsed-run.last_entity>=run.next_entity
	if due:
		for kind in allowed:
			if kind!="run" and kind not in run.history and call("_can_"+kind):
				pool.append(kind)
		if _in_corridor() and _heading()!=0:
			if "ceiling" not in run.history and world.story.checkpoint!="ch1":
				pool.append("ceiling")
			if "investigate" not in run.history:
				pool.append("investigate")
				if run.noise>0.4 or world.phone.has_flashlight() or run.sprint_time>1.2:
					pool.append("investigate")
	if pool.is_empty():
		if world.story.checkpoint in ["ch3","ch3_security","ch4","ch5"] and "borrowed" not in run.history and _in_corridor():
			pool.append("borrowed")
		for kind in ["plumbing","overhead","handle","water","joint","run"]:
			if kind not in run.history and (kind!="run" or _in_corridor()):
				pool.append(kind)
		if run.still>4.0 and "handle" not in run.history:
			pool.append("handle")
	return pool.pick_random()


func _fire(kind: String) -> void:
	var run := world.survival
	_busy = true
	run.history.append(kind)
	if run.history.size()>3:
		run.history.pop_front()
	run.last_event = run.elapsed
	_left = randf_range(GAP.x,GAP.y)*float([1.4,1.0,0.78][Settings.values.intensity])*float([1.1,1.0,0.93][Settings.values.difficulty])
	if kind in ["plumbing","overhead","handle","water","joint"]:
		_foley(kind)
	else:
		await call("_do_"+kind)
	_busy = false


func _do_wire()->void:
	if world.rules.begin_call(randi_range(0,3)):
		await _wait(4.75)

func _do_breach()->void:
	if not blocked() and not world.phone.raised:
		world.strike.hit("ghost")
		await _wait(.42)

func _foley(kind: String) -> void:
	var p := world.player.global_position
	var source := p + Vector3([-2.1,2.1].pick_random(),1.3,randf_range(-3,3))
	var sound := "p4_joint"
	match kind:
		"overhead":
			source = p+Vector3(0.3,3.1,-1.2)
			sound = "m6_ceiling"
		"water": sound = "p4_water"
		"plumbing": sound = "p4_pipe%d"%randi_range(0,2)
		"handle":
			var closest := 8.0
			var door: ApartmentDoor
			for id in Building.FLATS:
				var d := world.building.doors[id]
				if not d.is_open and p.distance_to(d.position)<closest:
					closest = p.distance_to(d.position)
					door = d
			if door:
				door.rattle()
				source = door.position+Vector3.UP
				sound = "p4_pressure"
	var muffled := not clear_path(p+Vector3.UP,source)
	Audio.play_at(world,sound,source,-17.0 if muffled else -11.0,randf_range(0.81,1.08))


func clear_path(a: Vector3,b: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(a,b,Kit.LAYER_WORLD)
	return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func detects(origin: Vector3) -> bool:
	var run := world.survival
	if run.hidden:
		return false
	var p := world.player
	var range_m := 14.0 if world.phone.has_flashlight() else (5.0 if p.crouching else 9.0)
	var seen := origin.distance_to(p.global_position)<range_m and clear_path(origin+Vector3.UP,p.global_position+Vector3.UP)
	if seen:
		run.last_sound = p.global_position
	return seen or run.audible(origin)


func _do_investigate() -> void:
	var p := world.player
	var run := world.survival
	var origin := Vector3(0,0,clampf(p.position.z+_heading()*9.0,1.5,20.7))
	if origin.distance_to(p.position)<4.0:
		_foley("joint")
		return
	var d := world.double
	run.behavior = "observe"
	Audio.play_at(world,"m6_stalk",origin+Vector3.UP,-11)
	await _wait(randf_range(0.31,0.58))
	if world.entity.visible or d.visible or origin.distance_to(p.position)<3.4:
		run.behavior = "hidden"
		return
	d.appear(origin,p.position,"stare")
	if detects(origin):
		var end := Vector3(0,0,clampf(run.last_sound.z,1.5,20.7))
		var point := origin.move_toward(end,maxf(0,origin.distance_to(end)-2.7))
		run.behavior = "investigate"
		if clear_path(origin+Vector3.UP,point+Vector3.UP):
			Audio.play_at(world,"p4_joint",origin+Vector3.UP,-12)
			var seconds := clampf(point.distance_to(origin)/6.4,0.32,1.55)
			d.move_to(point,seconds,"stalk" if run.noise<0.42 else "sprint")
			await _wait(seconds+0.03)
	if not world.entity.visible:
		run.behavior = "search"
		d.rig.play("search",false)
		Audio.play_at(world,"m6_scratch",d.position+Vector3.UP,-10,randf_range(0.88,1.08))
		if run.last_sound.distance_to(d.position)<4:
			d.rig.watch = run.last_sound+Vector3.UP
			await _wait(0.27)
		var check := Vector3(1.2,1.2,5) if d.position.z<9 else Vector3(-1.2,1.2,15.2)
		d.rig.watch = check
		await _wait(randf_range(0.32,0.8))
		d.rig.watch = null
		run.behavior = "retreat"
		Audio.play_at(world,"m6_retreat",origin,-14,0.81)
		d.move_to(origin,0.31,"withdraw")
		await _wait(0.32)
	d.vanish()
	run.behavior = "hidden"


func _do_ceiling() -> void:
	var p := world.player
	Audio.play_at(world,"m6_ceiling",p.position+Vector3.UP*2.64,-9)
	var left := 3.2
	while p.pitch<0.21 and left>0:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
		if blocked() or not _in_corridor():
			return
	var z := clampf(p.position.z+_heading()*2.9,1.5,20.0)
	var d := world.double
	var start := Vector3(-0.87,2.63,z)
	var finish := Vector3(0.87,2.63,clampf(z-4.5*_heading(),1,21))
	d.appear(start,finish,"crawl")
	d.rig.rotation.z = PI
	Audio.play_at(d,"p4_crawl",Vector3.ZERO,-20)
	d.move_to(finish,0.38,"crawl")
	await _wait(0.4)
	d.rig.rotation.z = 0
	d.vanish()


func _exit_tree() -> void:
	for prop in [parcel,locker,cabinet]:
		if is_instance_valid(prop) and not prop.is_queued_for_deletion(): prop.queue_free()
	if _busy and is_instance_valid(world) and is_instance_valid(world.double) and world.double.is_inside_tree():
		world.double.rig.rotation.z = 0
		world.double.vanish()


func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


## +1 looking south (away from the lift), -1 north, 0 sideways.
func _heading() -> int:
	var f := world.player.forward()
	return 0 if absf(f.z) < 0.8 else int(signf(f.z))


func _in_corridor() -> bool:
	var p := world.player.global_position
	return absf(p.x) < 1.35 and p.z > 0.2 and p.z < 22.0 and p.y > -0.5


# --- Crossing the far junction ----------------------------------------------

func _can_cross() -> bool:
	return _in_corridor() and _heading() == 1 and world.player.global_position.z < 14.0


func _do_cross() -> void:
	var left := randf() < 0.5
	var a := Vector3(-1.15, 0, 20.9)
	var b := Vector3(3.2, 0, 20.5)
	if randf() < 0.3:
		Audio.play_at(world, "step_bare_%d" % (randi() % 4), Vector3(1, 0, 20.7), -2.0)
	await world.double.dart(b if left else a, a if left else b, randf_range(0.235, 0.31))


# --- A head around the corner that pulls back --------------------------------

func _can_peek() -> bool:
	return _in_corridor() and _heading() == 1 and world.player.global_position.z < 16.5


func _do_peek() -> void:
	var d := world.double
	d.appear(Vector3(1.42, 0, 19.75), world.player.global_position, "stare")
	d.rig.watch = world.player.head.global_position
	await _wait(randf_range(0.4, 0.8))
	d.move_to(Vector3(3.4, 0, 20.1), 0.18, "dart")
	await _wait(0.34)
	d.vanish()


# --- Rare stillness at the end of the hall -----------------------------------

func _can_still() -> bool:
	return _in_corridor() and _heading() == 1 and world.player.global_position.z < 9.0


func _do_still() -> void:
	var d := world.double
	d.appear(Vector3(0.1, 0, 20.9), world.player.global_position, "stare")
	var left := randf_range(1.6, 2.8)
	while left > 0.0 and world.player.global_position.distance_to(d.position) > 8.0:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	world.building.lamps[4].flash(0.05)
	await _wait(0.06)
	d.vanish()


# --- Only a shadow -----------------------------------------------------------

func _can_shadow() -> bool:
	return _in_corridor() and absf(world.player.global_position.z - 11.0) < 8.0 and _heading() != 0


func _do_shadow() -> void:
	var z := world.player.global_position.z - 1.6 * _heading()
	var y := _heading()
	await world.double.dart(Vector3(0.5, 0, z), Vector3(-0.4, 0, z + 6.0 * y), 0.55, Entity.Seen.SHADOW_ONLY)


# --- Bare feet running past behind the player ---------------------------------

func _can_run() -> bool:
	return _in_corridor()


func _do_run() -> void:
	var back := world.player.global_position - world.player.forward() * 7.0
	back.x = clampf(back.x, -1.0, 1.0)
	back.z = clampf(back.z, 0.5, 21.5)
	for i in 6:
		Audio.play_at(world, "step_bare_%d" % (i % 4), back + world.player.forward() * (6.0 - absf(i - 2.5) * 1.2), -1.0, 1.1)
		await _wait(0.13)


# --- Across a security monitor -------------------------------------------------

func _can_screen() -> bool:
	var s := world.building.rooms.wall_monitor
	return s.powered and s.camera and world.player.global_position.distance_to(s.position) < 5.0


func _do_screen() -> void:
	var c := world.building.rooms.wall_monitor.camera
	c.sees_entity = true
	await world.double.dart(Vector3(1.6, 0, 20.4), Vector3(7.6, 0, 21.2), 0.45, Entity.Seen.CAMERAS_ONLY)
	c.sees_entity = false

# The numbered return parcel is a visual prop only. It never blocks the aisle.
var parcel: Node3D
var cabinet: MeshInstance3D
var locker: Node3D
var witnessed := false
var moved := false
var check_delay := 0.0
var second_stop := Vector3.ZERO

func route_memory() -> void:
	if world.story.checkpoint not in ["ch2","ch3","ch3_security","rescue","archive","misdial","ch4","ch4_room","ch5"]: return
	parcel = Node3D.new()
	world.building.add_child(parcel)
	var b := MeshBatch.new()
	var oxblood := Kit.painted(Color("6c2821"),0.11)
	var seam := Kit.plain(Color("2e211b"))
	var tag := Kit.plain(Color("c6b492"))
	b.box(oxblood,Vector3(0,0.197,0),Vector3(0.39,0.39,0.32),0.027)
	b.box(seam,Vector3(0,0.307,0),Vector3(0.407,0.029,0.332),0.008)
	b.torus(seam,Vector3(0,0.399,0),Vector3.BACK,0.069,0.011,18,7)
	for side: float in [-1.,1.]:
		b.box(seam,Vector3(side*.146,.192,.163),Vector3(.024,.366,.009))
	b.box(tag,Vector3(0,.19,.164),Vector3(.222,.143,.008),.002)
	b.commit(parcel,"Return bag",false)
	Kit.label(parcel,"618",Vector3(0,.19,.171),.059,Color("302521"))
	parcel.position = Vector3(-1.045,0,12.8)
	parcel.rotation.y = PI*.5
	second_stop = [Vector3(1.045,0,8.94),Vector3(1.045,0,14.36)].pick_random()
	var frame := Vector3(-1.235,1.39,11.9)
	b.box(Kit.dark_steel(),frame,Vector3(.092,.65,.46),.01)
	for i in 5:
		b.box(Kit.brass(),frame+Vector3(.049,.142-i*.065,0),Vector3(.01,.018,.28))
	cabinet = b.commit(world.building,"Letters618",false)
	locker = Node3D.new()
	parcel.get_parent().add_child(locker)
	locker.position = frame+Vector3(.055,0,-.22)
	b.box(Kit.painted(Color("44554c"),.27),Vector3(0,0,.22),Vector3(.02,.64,.44),.009)
	b.cylinder(Kit.brass(),Vector3(.01,0,.37),Vector3(.036,0,.37),.026)
	b.commit(locker,"Service hatch",false)

func displace() -> bool:
	if not parcel or moved: return false
	var camera := world.player.camera
	var a := parcel.global_position+Vector3.UP*.27
	var b := second_stop+Vector3.UP*.27
	if camera.is_position_in_frustum(a):
		if a.distance_to(camera.global_position)<6: witnessed = true
		return false
	if not witnessed or camera.is_position_in_frustum(b) or b.distance_to(camera.global_position)<2.4: return false
	parcel.position = second_stop
	parcel.rotation.y = -PI/2
	moved = true
	var t := locker.create_tween()
	t.tween_property(locker,"rotation:y",1.19,1.66).set_trans(Tween.TRANS_SINE)
	t.tween_interval(4.0)
	t.tween_property(locker,"rotation:y",0.0,0.37)
	Audio.play_at(locker,"creak",Vector3.ZERO,-18,0.81)
	if not world.survival.collected.has("return618"):
		world.survival.collected["return618"] = true
		world.phone.add_message("PHONE_APP","S7_SCAN",true)
	world.survival.last_event = world.survival.elapsed
	return true

func _do_borrowed() -> void:
	var at := world.building.doors["a1"] as ApartmentDoor
	if at.global_position.distance_to(world.player.global_position)<3: at = world.building.doors["a3"]
	var key := "P_ME_1" if randf()<0.5 else "C1_ME_3"
	Audio.play_at(at,"knock_single",Vector3.UP,-16,0.76)
	await _wait(0.48)
	if blocked(): return
	var duration := Audio.speak(key,"entity",Chapter.read_time(key),at,0.91)
	world.line_requested.emit(key,duration,"SPK_ENTITY")
	await _wait(duration)
	if not blocked() and not world.rules.muted: Audio.play_at(at,"p9_laugh",Vector3.UP,-14,.81)
