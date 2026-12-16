class_name Survival
extends Node

const GEAR := Vector3(11.86,0.93,19.36)
const BANK := Vector3(6.02,0.79,15.1)
const CELL := Vector3(9.28,0.95,19.33)
const COVER := Vector3(4.59,0,3.98)
var w: World
var stamina := 1.0
var stress := 0.0
var phone_power := 65.0
var charge := 100.0
var torch := false
var spare := false
var collected: Dictionary = {}
var elapsed := 0.0
var deaths := 0
var encounters := 0
var hidden := false
var hide_time := 0.0
var last_sound := Vector3.ZERO
var noise := 0.0
var sound_age := 99.0

func audible(origin: Vector3) -> bool:
	if hidden or not heard or noise<=0.12 or sound_age>2.35: return false
	var radius := noise*15.0
	var dist := origin.distance_to(last_sound)
	if dist>=radius: return false
	var query := PhysicsRayQueryParameters3D.create(origin+Vector3.UP,last_sound+Vector3.UP,Kit.LAYER_WORLD)
	if not w.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		radius *= 0.32
	return dist<radius
var still := 0.0
var quiet := 0.0
var shock := 0.0
var breath := 0.0
var beat := 0.0
var sprint_time := 0.0
var safe_run := false
var finished := false
var lap := 0
var active := false
var held: MeshInstance3D
var items := {}
var panel: Label
var pursuit := AudioStreamPlayer.new()
var last_air := -1
var hum: AudioStreamPlayer
var cooldown := 0.0
var message := ""
var info := 0.0
var swapping := 0.0
var tension := 0
var heard := false
var last_event := -20.0
var last_entity := -45.0
var next_entity := 46.0
var history: Array[String] = []
var behavior := "hidden"
var last_percent := -1
var shadow_visit := false
var glass := TextureRect.new()
var lens_time := 0.0
var checks := 0
var lens_entity := false

func setup(world: World) -> void:
	w = world
	w.player.stepped.connect(_step)
	for door: ApartmentDoor in w.building.doors.values():
		door.moved.connect(_door_sound.bind(door))
	w.phone.notified.connect(func(_a: String,_b: String) -> void: emit_noise(0.65))
	w.line_requested.connect(func(_a: String,t: float,_b: String) -> void: quiet = maxf(quiet,t+1.1))
	w.entity.visibility_changed.connect(_seen.bind(w.entity))
	w.double.visibility_changed.connect(_seen.bind(w.double))
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(glass)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.hide()
	var lens := ShaderMaterial.new()
	lens.shader = preload("res://shaders/peephole.gdshader")
	glass.material = lens
	panel = UiKit.label("",22,UiKit.BONE)
	canvas.add_child(panel)
	panel.position = Vector2(42,260)
	panel.add_theme_constant_override("outline_size",6)
	panel.add_theme_color_override("font_outline_color",Color.BLACK)
	add_child(pursuit)
	pursuit.bus = &"Music"
	pursuit.stream = Audio.stream("loop_sixth")
	pursuit.volume_db = -64
	hum = AudioStreamPlayer.new()
	add_child(hum)
	hum.bus = &"Music"
	hum.stream = Audio.stream("p4_undertow")
	hum.volume_db = -65
	for sound in ["joint","pressure","crawl","air0","air1","air2","step0","step1","step2","pulse","rush","rasp","pipe0","pipe1","pipe2","water"]:
		Audio.stream("p4_"+sound)
	_props()

func _props() -> void:
	var rooms := w.building.rooms
	var black := Kit.plain(Color(0.055,0.059,0.062),0.45,0.5)
	var stripe := Kit.emissive(Color(0.27,0.82,0.64),1.4)
	var b := MeshBatch.new()
	b.box(black,Vector3.ZERO,Vector3(0.19,0.034,0.095),0.009)
	for i in 4:
		b.box(stripe,Vector3(0.034+i*0.013,0.018,0.02),Vector3(0.006,0.002,0.016))
	items.bank = b.commit(rooms,"Bank",false)
	items.bank.position = BANK
	for x in [-0.018,0.018]:
		b.cylinder(Kit.brass(),Vector3(x,0,-0.042),Vector3(x,0,0.042),0.016)
		b.cylinder(stripe,Vector3(x,0,0.03),Vector3(x,0,0.039),0.017)
	items.cell = b.commit(rooms.service,"Cells",false)
	items.cell.position = CELL
	for hand in [false,true]:
		b.cylinder(black,Vector3(0,0,0.08),Vector3(0,0,-0.083),0.022)
		b.cylinder(black,Vector3(0,0,-0.06),Vector3(0,0,-0.12),0.023,0.039)
		b.torus(stripe,Vector3(0,0,-0.089),Vector3.BACK,0.031,0.003,16,5)
		for i in 5:
			b.torus(black,Vector3(0,0,0.015*i),Vector3.BACK,0.022,0.002,12,4)
		if hand:
			for i in 4:
				b.cylinder(black,Vector3(-0.03,-0.014,i*0.018),Vector3(0.028,-0.012,i*0.018),0.011)
			b.cylinder(black,Vector3(0.02,-0.02,0.04),Vector3(0.084,-0.125,0.13),0.037,0.05)
			held = b.commit(w.player.camera,"Torch",false)
			held.layers = Kit.VISUAL_HELD
			held.position = Vector3(0.145,-0.123,-0.25)
			held.visible = false
		else:
			items.torch = b.commit(rooms.service,"SpareTorch",false)
			items.torch.position = GEAR
			items.torch.rotation.y = 1.5

func save() -> Dictionary:
	return {"phone":phone_power,"charge":charge,"collected":collected.duplicate(),"spare":spare,"elapsed":elapsed,"deaths":deaths,"encounters":encounters}

func restore(data: Dictionary) -> void:
	phone_power = clampf(float(data.get("phone",65)),0,100)
	charge = clampf(float(data.get("charge",100)),0,100)
	collected = data.get("collected",{}).duplicate()
	spare = data.get("spare",false)
	torch = collected.has("torch")
	elapsed = data.get("elapsed",0.0)
	deaths = data.get("deaths",0)
	encounters = data.get("encounters",0)
	for key in items:
		items[key].visible = not collected.has(key)
	active = true
	_sync()

func _seen(e: Entity) -> void:
	if active and e.visible and not finished and not w.over:
		encounters += 1
		last_entity = elapsed
		last_event = elapsed
		next_entity = randf_range(29,51)*float([1.3,1.0,0.76][Settings.values.intensity])
		shock = 1.0

func _door_sound(opening: bool,door: ApartmentDoor) -> void:
	if active and door.global_position.distance_to(w.player.global_position)<5.0:
		noise = 0.82 if opening else 1.0
		last_sound = door.global_position
		sound_age = 0.0
		heard = true


func emit_noise(strength: float) -> void:
	if strength >= noise:
		noise = strength
		last_sound = w.player.global_position
		sound_age = 0.0
		heard = true

func _step(_surface: StringName) -> void:
	var strength:=.09 if w.player.crouching else (1. if w.player.velocity.length()>3.3 else .4)
	emit_noise(strength*(1.17 if _surface==&"metal" else .65 if _surface==&"soft" else 1.))

func notify(key: String) -> void:
	message = key
	info = 3.0

func _near(at: Vector3, radius: float) -> bool:
	var p := w.player.global_position
	return Vector2(p.x-at.x,p.z-at.z).length()<radius and absf(p.y)<0.6

func context() -> String:
	if glass.visible:
		return "back"
	if hidden:
		return "leave"
	if safe_run or w.entity.chasing or not w.player.input_enabled:
		return ""
	var id := w.story.checkpoint
	if id=="ch1" and _near(Vector3(-1.26,0,8.2),1.35) and not w.building.doors["a3"].is_open and not w.double.visible and not w.entity.visible and not w.phone.raised and w.player.forward().x< -0.45:
		return "lens"
	if id == "ch2" and _near(COVER,0.83) and w.story.flags.has("courier"):
		return "hide"
	if id in ["ch4_room","ch4_after","ch5"] and _near(Vector3(3.9,0,17.),.71):return "hide"
	if id in ["ch4","ch4_room","ch4_after","ch5","hunt"]:
		if _near(Vector3(9.2,0,21.94),0.84):
			return "hide"
		if not torch and _near(GEAR,1.32):
			return "torch"
		if not collected.has("cell") and _near(CELL,1.29):
			return "cell"
		if not collected.has("bank") and _near(BANK,1.4):
			return "bank"
	return ""

func use_item(key: String) -> void:
	if key=="lens":
		open_lens()
		return
	if key=="back":
		close_lens()
		return
	if key in ["hide","leave"]:
		w.reach.perform(key)
		hidden = key=="hide"
		behavior = "investigate" if hidden else "hidden"
		if not hidden:
			_stop_visit()
		hide_time = 0.0
		w.player.covered = hidden
		Audio.play("wrapping",-23,0.69)
		if hidden:
			w.phone.set_raised(false)
			Audio.play("six_air",-24,0.8)
			w.phone.set_flashlight(false)
			emit_noise(0.48)
		return
	if not items.has(key) or collected.has(key):
		return
	collected[key] = true
	items[key].hide()
	match key:
		"torch": torch = true
		"cell": spare = true
		"bank":
			phone_power = minf(100,phone_power+45)
			w.phone.handle_item()
			Audio.play("clasp",-13)
	notify("P4_GOT_"+key.to_upper())
	Audio.play("button",-12.0)
	_sync()
	w.story.mark(w.story.checkpoint)

func replace_cell() -> void:
	if torch and spare and charge<99:
		spare = false
		charge = 100
		swapping = 0.42
		w.phone.handle_item()
		Audio.play("clasp",-11,0.85)
		Audio.play("switch",-12.0)
		notify("P4_FULL")
		w.story.mark(w.story.checkpoint)

func _unhandled_input(e: InputEvent) -> void:
	if not active or finished or w.player.riding or not w.player.input_enabled or w.over:
		return
	if glass.visible:
		if e.is_action_pressed("gear") or e.is_action_pressed("interact") or e.is_action_pressed("phone"):
			close_lens()
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("gear"):
		use_item(context())
	elif e.is_action_pressed("replace_cell"):
		replace_cell()
	elif e.is_action_pressed("interact"):
		if hidden:
			use_item("leave")
		emit_noise(0.77)
		phone_power = maxf(0,phone_power-0.045) if w.phone.raised else phone_power

func drain(dt: float, running: bool, screen: bool, camera: bool, light: bool) -> void:
	var d: int = Settings.values.difficulty
	sprint_time = sprint_time+dt if running else 0.0
	if running:
		stamina = maxf(0,stamina-dt/float([16,14,11][d]))
	else:
		stamina = minf(1,stamina+dt/float([5,6,7][d]))
	var previous := phone_power
	phone_power = maxf(0,phone_power-dt*((0.075 if screen else 0.005)+(0.145 if camera else 0.0)+(0.085 if light and not torch else 0.0)))
	if previous>10 and phone_power<=10:
		notify("P4_LOW")
	if torch and light:
		var old := charge
		charge = maxf(0,charge-dt*float([.16,.205,.26][d]))
		if old>12 and charge<=12:
			notify("P4_DIM")

func _sync() -> void:
	var percent := ceili(phone_power)
	if percent!=last_percent:
		last_percent = percent
		w.phone.battery = percent
		w.phone.update_status()

func _physics_process(dt: float) -> void:
	if not active or finished or w.player.riding or w.over:
		panel.hide()
		return
	elapsed += dt
	if glass.visible:
		lens_time += dt
		if lens_time>2.5 or not _near(Vector3(-1.26,0,8.2),1.46) or w.story.checkpoint!="ch1" or w.phone.raised or not w.player.input_enabled:
			close_lens()
		elif checks==2 and lens_time>0.56 and not lens_entity:
			lens_entity = true
			w.double.appear(Vector3(-0.52,0,8.2),Vector3(-1.3,0,8.2),"peer",Entity.Seen.CAMERAS_ONLY)
			Audio.play("p4_rush",-12)
		elif lens_entity and lens_time>1.12:
			close_lens()
	var p := w.player
	var ph := w.phone
	var running := p.velocity.length()>3.1 and Input.is_action_pressed("sprint") and p.input_enabled
	var danger := w.entity.chasing or safe_run
	if hidden and (not p.covered or danger or not p.input_enabled or not (_near(COVER,1.1) or _near(Vector3(3.9,0,17.),.92) or _near(Vector3(9.2,0,21.94),1.15)) or w.story.checkpoint not in ["ch2","ch4","ch4_room","ch4_after","ch5","hunt"]):
		use_item("leave")
	if hidden:
		var old := hide_time
		hide_time += dt
		if old<1 and hide_time>=1:
			Audio.reaction("RX_HIDE","six_air",-21)
			Audio.play_at(w,"p4_step%d"%randi_range(0,2),p.global_position-p.forward()*1.8,-9)
		if old<2.5 and hide_time>=2.5 and not collected.has("seen"):
			collected.seen = true
			ph.add_message("SPK_CUSTOMER","P4_HIDE_MSG")
		if w.story.checkpoint!="hunt" and old<3.2 and hide_time>=3.2 and not w.entity.visible and not w.double.visible:
			var at := Vector3(0,0,5.0) if _near(COVER,1.1) else (Vector3(5.7,0,18.2) if _near(Vector3(3.9,0,17.),.92) else Vector3(7.3,0,20.7))
			w.double.appear(at,p.global_position,"peer")
			w.double.rig.watch = p.head.global_position
			shadow_visit = true
		if old<4.0 and hide_time>=4 and w.story.checkpoint!="hunt":
			behavior = "search"
			if not w.rules.holding and w.double.visible:
				w.double.rig.play("search",false)
				if Settings.values.difficulty>0: w.strike.hit("ghost")
			Audio.play_at(w,"p4_rasp",p.global_position+p.forward()*1.1,-14)
		if hide_time>=5.4:
			_stop_visit()
		if hide_time>=6:
			behavior = "hidden"
	still = still+dt if p.velocity.length()<0.12 else 0.0
	sound_age += dt
	noise = maxf(0,noise-dt*0.43)
	if noise<=0: heard = false
	shock = maxf(0,shock-dt*0.135)
	quiet = maxf(0,quiet-dt)
	info = maxf(0,info-dt)
	drain(dt,running,ph.raised,ph.raised and ph.page==Phone.Page.CAMERA,ph.has_flashlight())
	p.sprint_factor = 1. if safe_run else lerpf(.91,1.,smoothstep(0.,.18,stamina)) if danger or w.story.checkpoint in ["ch4_chase","ch6","ch6_stairs"] else lerpf(0.68,1.0,smoothstep(0.0,0.21,stamina))
	var near := 0.0
	if w.entity.visible:
		near = clampf(1.0-w.entity.position.distance_to(p.global_position)/10.0,0,1)
	var goal := maxf(shock*0.76,maxf(near,(1-stamina)*0.83))
	if danger or hidden:
		goal = maxf(goal,0.94 if danger else 0.52)
	stress = move_toward(stress,goal,dt*(0.86 if goal>stress else 0.15))
	tension = 4 if danger else (3 if near>0.25 or hidden else (2 if shock>0.1 else (5 if stress>0.3 else int(noise>0.4))))
	_sound(dt)
	swapping = maxf(0,swapping-dt)
	held.visible = torch and ph.has_flashlight() and not ph.raised
	if held.visible:
		held.rotation.z = float(Settings.values.motion)*(.028*sin(elapsed*3.2)+.065*float(running)*sin(elapsed*6.))
		held.position.y = -0.123-0.065*sin(swapping*7.45)+float(Settings.values.motion)*(0.0018*stress*sin(elapsed*29)+0.007*float(running)*sin(elapsed*12))
	var power := charge if torch else phone_power
	var energy := (4.2 if torch else 2.9) if power>0 else 1.62
	if power<12 and power>0 and not Settings.values.reduce_flashing:
		energy *= 0.91+0.09*sin(elapsed*4)
	ph._light.light_energy = energy
	ph._light.spot_range = 19 if torch and power>0 else 15
	cooldown -= dt
	if cooldown<=0:
		cooldown = 0.16
		_sync()
		_display()

func _display() -> void:
	var rows := PackedStringArray()
	if hidden and hide_time<5.4 and w.goals.id!="slip":
		rows.append(tr("P9_GASP" if w.rules.winded else "P9_HOLD")+"  %d%%"%roundi(w.rules.lungs*100))
	if w.rules.gate:rows.append(tr("P9_PEEK"))
	if w.rules.close_enough():rows.append(["E","T","Y"][clampi(Settings.values.pickup9,0,2)]+" · "+tr("P9_PICK"))
	var key := context()
	if key:
		rows.append(tr("P4_"+key.to_upper()))
	if hidden:
		rows.append(tr("P4_CLEAR" if (hide_time>6 and w.story.checkpoint!="hunt") or w.goals.id=="slip" else "P4_WAIT"))
	if info>0:
		rows.append(tr(message))
	if Settings.values.meter and stamina<0.99:
		rows.append(tr("P4_STAMINA")+"  %d%%" % roundi(stamina*100))
	if torch and (w.phone.raised or w.phone.has_flashlight()):
		rows.append(tr("P4_LAMP")+"  %d%%" % ceili(charge)+("   [R] +1" if spare else ""))
	if (torch and charge<=0 or not torch and phone_power<=0) and w.phone.has_flashlight():
		rows.append(tr("P4_RESERVE"))
	panel.text = "\n".join(rows)
	panel.visible = not rows.is_empty() and w.player.input_enabled

func _sound(dt: float) -> void:
	breath -= dt
	beat -= dt
	if stress>0.34 and quiet<=0 and breath<=0 and not (hidden and hide_time<2.7):
		breath = lerpf(4.7,2.35,stress)+randf_range(0.1,0.7)+(1.1 if hidden else 0.0)
		last_air = (last_air+1+randi_range(0,3))%5
		var voice := ["six_air","p4_air1","six_out","p4_air2","p4_air0"][last_air] as String
		Audio.reaction("RX_PANT" if stamina<0.32 or (last_air<2 and not hidden) else "RX_EXHALE",voice,-31+15*stress,0.86+0.33*stress)
	var target_db := -64.0
	if quiet<=0 and (w.entity.chasing or w.story.checkpoint=="hunt"):
		target_db = -32.0+stress*10.0 if w.entity.chasing else -38.0
	pursuit.volume_db = move_toward(pursuit.volume_db,target_db,dt*20)
	if target_db> -60 and not pursuit.playing: pursuit.play()
	if target_db< -60 and pursuit.volume_db< -60: pursuit.stop()
	if stress>0.48 and beat<=0 and quiet<=0:
		beat = lerpf(1.12,0.57,stress)
		Audio.play("p4_pulse",-28+12*stress,0.96+0.19*stress)
	var db := -64.0 if tension<2 or tension==5 or quiet>0 else -36.0+stress*12
	hum.volume_db = move_toward(hum.volume_db,db,dt*16)
	if not hum.playing and db> -60:
		hum.play()
	if hum.playing and hum.volume_db< -60:
		hum.stop()


func _stop_visit() -> void:
	if shadow_visit:
		w.double.vanish()
		shadow_visit = false


func open_lens() -> void:
	if glass.visible:
		return
	checks += 1
	lens_time = 0
	var c := w.cam(&"stray")
	c.set_caption("")
	c.camera.look_at_from_position(Vector3(-1.17,1.67,8.2),Vector3(0.6,1.5,8.2))
	c.camera.reset_physics_interpolation()
	c.sees_entity = true
	c.viewers = 1
	glass.texture = c.texture()
	glass.show()
	Audio.play("handle",-20)


func close_lens() -> void:
	if not glass.visible:
		return
	var c := w.cam(&"stray")
	c.viewers = 0
	c.sees_entity = false
	glass.hide()
	glass.texture = null
	if lens_entity:
		w.double.vanish()
		lens_entity = false
