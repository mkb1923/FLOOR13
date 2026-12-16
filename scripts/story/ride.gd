extends Node3D
## Distance along the avenue is physical X. Steering moves across its curved lane.
signal delivered
const START := 157.0
var w: World
var p: Player
var g: Ground
var bike: Node3D
var x := START
var speed := 0.0
var lateral := 0.0
var steer := 0.0
var phase := "dispatch"
var timer := 0.0
var signal_loss := 0.0
var cooldown := 0.0
var engine: AudioStreamPlayer3D
var spray: AudioStreamPlayer3D
var lamps: Array[OmniLight3D] = []
var cars: Array[Vector2] = []
var stops := 0
var needle:Node3D
var grips: Node3D
var wrist: Node3D
var dash: Label3D
var throttle := 0.0
var fork := 0.0
var compression := 0.0
var drive: AudioStreamPlayer3D
var elapsed_drive := 0.0
var parking := 0.0

func center(a: float) -> float:
	var u := maxf(0,a-22)
	return 15.4+7*(1-cos(u/32))+2*(1-cos(u/14))

func start(world: World, parked := false) -> void:
	w = world
	g = world.ground
	p = w.player
	bike = g.get_node("Motorcycle")
	g.gate.set_deferred("disabled",true)
	p.add_collision_exception_with(bike.get_node("BikeBody"))
	p.riding = true
	p.interactor.active = false
	w.phone.enabled = false
	w.phone.set_parcel(false)
	w.phone.open_page(Phone.Page.DELIVERY)
	if parked:
		x = Ground.BIKE.x
		lateral = -2.9
		g.set_headlight(false)
		w.place(g.to_global(Ground.BIKE),PI/2)
		_state("off")
		return
	w.phone.set_raised(true)
	w.phone.buzz()
	w.notified.emit("PHONE_APP","V5_ORDER")
	g.set_headlight(false)
	_grips()
	_city()
	w.place(g.to_global(Vector3(x,0,center(x))),PI/2)
	p.pitch = -0.15
	_state("dispatch")
	w.story.mark("dispatch")

func _state(id: String) -> void:
	timer = 0
	phase = id
	w.goals.task(id)
	w.action_changed.emit("" if id in ["drive","step"] else "G_"+id)

func _physics_process(dt: float) -> void:
	if not w: return
	if grips: grips.visible = phase in ["drive","park"]
	timer += dt
	var use := Input.is_action_just_pressed("interact") and timer>0.35
	match phase:
		"dispatch":
			if use:
				w.phone.set_raised(false)
				_state("start")
		"start":
			if use:
				Audio.play("starter",-9)
				engine = Audio.loop_at(bike,"loop_motor",Vector3.UP*0.45,-18,8)
				spray = Audio.loop_at(bike,"loop_spray",Vector3.ZERO,-55,8)
				drive = Audio.loop_at(bike,"loop_transmission",Vector3.UP*0.4,-40,8)
				drive.bus = &"Rider"
				engine.bus = &"Rider"
				spray.bus = &"Rider"
				g.set_headlight(true)
				_state("drive")
		"drive":
			_ride(dt)
		"park":
			if use:
				drive.stop()
				engine.stop()
				spray.stop()
				g.set_headlight(false)
				Audio.play("clasp",-10)
				w.story.mark("arrival")
				_state("off")
		"off":
			if use: _state("step")
		"step":
			parking = smoothstep(0,1,timer)
			if timer>=1: _state("parcel")
		"parcel":
			if use:
				Audio.play("wrapping",-8)
				w.phone.set_parcel(true)
				if grips: grips.queue_free()
				p.riding = false
				p.interactor.active = true
				p.remove_collision_exception_with(bike.get_node("BikeBody"))
				p.lean = 0
				p.pitch = -0.08
				p.yaw = 0.35
				p.velocity = Vector3.ZERO
				g.gate.set_deferred("disabled",false)
				g._rain.back().position = Vector3(1,7,15)
				w.phone.enabled = true
				w.action_changed.emit("")
				w.goals.detail = ""
				w.reset_trail()
				delivered.emit()
				queue_free()
				return
	var angle := atan((center(x+1)-center(x-1))*0.5)
	var seat := Vector3(x,-0.06+compression,center(x)+lateral)
	bike.position = seat
	bike.rotation = Vector3(0,-PI/2-angle-steer*0.13,-p.lean*1.7)
	g._rain.back().position = seat+Vector3(-4,7,0)
	p.yaw = lerpf(PI/2-angle+steer*0.13,TAU-2.4,parking)
	var motion := float(Settings.values.motion)
	p.pitch = -0.21-parking*0.14
	if phase=="drive":
		p.pitch += motion*(compression*0.72+0.0009*sin(timer*51)+0.0035*sin(x*0.68)*speed/9+0.026*speed/9)
		if timer<0.82: p.pitch -= motion*0.035*sin(timer*PI/0.82)
	if phase=="step" and motion==0:
		p.yaw = PI/2 if parking<0.5 else TAU-2.4
	var target := g.to_global(seat+Vector3(-0.65,0,-1.26)*parking)
	p.velocity = (target-p.global_position)/dt
	p.velocity.y = -2
	p.move_and_slide()

func _ride(dt: float) -> void:
	elapsed_drive += dt
	var gas := Input.get_action_strength("move_forward")
	var brake := Input.get_action_strength("move_back")
	var turn := Input.get_axis("move_left","move_right")
	var recover := Input.is_action_pressed("crouch")
	cooldown -= dt
	signal_loss -= dt
	var old := x
	var cap := minf(9.0,sqrt(6.0*maxf(x-Ground.BIKE.x,0)))
	throttle = move_toward(throttle,gas*(1-brake),dt*(5 if gas>throttle else 10))
	var before := speed
	var force := 9.5*brake if brake>0 else (4.5-speed*0.12-0.009*speed*speed if throttle>0 else 1.18+speed*0.055)
	speed = move_toward(speed,cap*throttle,dt*force)
	speed = minf(speed,cap)
	steer = lerpf(steer,turn*(1-speed*0.022),1-exp(-(11-speed*0.36)*dt))
	var bend := (center(x-5)+center(x+5)-2*center(x))/25.0
	p.lean = lerpf(p.lean,clampf(-steer*speed*0.018+bend*speed*0.34,-0.19,0.19),1-exp(-7*dt))
	# Mild outward drift. Correct with steering or use the centring assist.
	if x>28:
		lateral -= bend*speed*speed*dt*0.24
	x = maxf(Ground.BIKE.x,x-speed*dt)
	lateral -= steer*dt*minf(3.65,speed*0.72)
	if recover: lateral = move_toward(lateral,0,dt*5)
	var hit := absf(lateral)>3.15
	lateral = clampf(lateral,-3.15,3.15)
	for car in cars:
		if absf(car.x-x)<3.3 and absf(car.y-lateral)<1.34:
			hit = true
			lateral = car.y-signf(car.y)*1.35
	if hit and x>24:
		speed = minf(speed,2.8)
		if cooldown<0:
			fork = -0.31
			stops += 1
			cooldown = 1.3
			Audio.play("brakes",-14)
			p.shake(0.2)
	if x<24:
		lateral = lerpf(lateral,-2.9,smoothstep(0,1,(24-x)/17)*minf(1,dt*5))
		if x<7: lateral = -2.9
	if brake>0.5 and speed>4 and cooldown<0:
		Audio.play("brakes",-19,0.9)
		cooldown = 2.0
	if old>=91 and x<91:
		signal_loss = 2.6
		w.phone.buzz()
		Audio.play("radio_burst",-23)
		w.story.chapter.line("V6_RIDE")
	if old>=45 and x<45:
		w.phone.add_message("SPK_CUSTOMER","V5_TEXT")
	if speed>0.5: w.goals.idle = 0
	var nav := "↖" if bend>0.006 else ("↗" if bend< -0.006 else "↑")
	w.goals.detail = tr("V5_LOST") if signal_loss>0 else "%s     %02d km/h"%[nav,roundi(speed*3.6)]
	var load := clampf((speed-before)/dt,-9,5)*0.003+sin(x*2.6)*speed*0.0006
	fork += (152*(load-compression)-19*fork)*dt
	compression += fork*dt
	for wheel in g.wheels: wheel.rotate_x(speed*dt/0.31)
	g._bike_light.rotation.y = PI-steer*0.19
	wrist.rotation.x = throttle*0.29
	var gear := 1 if speed<4.2 else (2 if speed<7.2 else 3)
	dash.text = "%02d km/h   %d"%[roundi(speed*3.6),gear]
	var rev := 0.74+speed*0.132+throttle*0.15-(gear-1)*0.2
	engine.pitch_scale = lerpf(engine.pitch_scale,rev,1-exp(-7*dt))
	drive.pitch_scale = engine.pitch_scale*0.93
	drive.volume_db = -42+speed*1.18+throttle*4
	engine.volume_db = lerpf(engine.volume_db,-21+throttle*4+speed*0.17,1-exp(-6*dt))
	needle.quaternion=Quaternion(Vector3(0,.58,-.815).normalized(),clampf((rev-.74)*3.-2.25,-2.25,2.25))
	grips.rotation.z = -steer*0.048
	grips.position.y = compression*0.31
	g._bike_light.rotation.x = -0.105+compression*0.78
	g._bike_light.light_energy = 4.6+0.45*throttle
	if x<65 and x>62 and not Settings.values.reduce_flashing:
		g._bike_light.light_energy *= 0.72+0.2*sin(timer*36)
	spray.volume_db = -44+speed*2.23
	spray.pitch_scale = 0.82+speed*0.038
	for i in lamps.size():
		var a := floorf(x/24)*24+(i-2)*24+12
		lamps[i].position = Vector3(a,4.4,center(a)-3.7)
		lamps[i].visible = a>22 and (a!=84 or signal_loss<=0)
	if x<=5.21:
		x = Ground.BIKE.x
		speed = 0
		steer = 0
		p.lean = 0
		w.goals.detail = ""
		Audio.play("brakes",-12)
		if OS.is_debug_build(): print("Ride completed %.1f s" % timer)
		_state("park")

func _grips() -> void:
	grips = Node3D.new()
	bike.add_child(grips)
	dash = Kit.label(grips,"00 km/h   1",Vector3(0,1.15,0.46),0.023,Color("a8ffee"),false)
	dash.rotation = Vector3(-0.62,PI,0)
	var panel := MeshBatch.new()
	panel.box(Kit.plain(Color("10151a")),Vector3(0,1.125,0.494),Vector3(0.207,0.079,0.047),0.011)
	var alloy := Kit.steel()
	var graphite := Kit.plain(Color("272829"),0.33,0.67)
	var amber := Kit.emissive(Color("e8964a"),1.25)
	for side: float in [-1.,1.]:
		var root := Vector3(side*0.21,1.058,0.31)
		panel.cylinder(graphite,root,root+Vector3(side*0.043,0,0),0.036)
		panel.box(amber,root+Vector3(0,0.015,-0.035),Vector3(0.024,0.009,0.007),0.002)
		panel.cylinder(alloy,root,root+Vector3(0,0.008,0.076),0.01)
		panel.cylinder(alloy,root+Vector3(0,0.008,0.076),root+Vector3(side*0.17,-0.014,0.044),0.008,0.006)
		panel.sphere(alloy,root+Vector3(side*0.17,-0.014,0.044),0.012)
		var prev := root
		for i in 9:
			var u := float(i+1)/9
			var v := root+Vector3(-side*0.17*u,-0.125*sin(u*2.4),0.185*u)
			panel.cylinder(graphite,prev,v,0.004,-1,6)
			prev = v
		for n in 3:
			panel.box(amber,Vector3(side*(0.045+n*0.012),1.099,0.465),Vector3(0.008,0.003,0.003))
	var dial:=Vector3(-.146,1.13,.456)
	var normal:=Vector3(0,.58,-.815).normalized()
	var tangent:=Vector3(0,.815,.58).normalized()
	panel.cylinder(graphite,dial-normal*.044,dial,.044,.046,24)
	panel.torus(alloy,dial,normal,.044,.003,24,6)
	for i in 13:
		var angle:=lerpf(-2.25,2.25,i/12.)
		var d:=Vector3.RIGHT*sin(angle)+tangent*cos(angle)
		panel.cylinder(amber,dial+normal*.001+d*.032,dial+normal*.001+d*.039,.0011,-1,5)
	var pointer:=MeshBatch.new()
	pointer.cylinder(amber,-tangent*.007,tangent*.03,.002,.0006,6)
	pointer.cylinder(alloy,Vector3.ZERO,normal*.003,.004,-1,9)
	needle=pointer.commit(grips,"Tachometer",false)
	needle.position=dial+normal*.003
	panel.commit(grips,"Instrument",false)
	var leather := Kit.plain(Color("201f1f"),0.47)
	var jacket := Kit.plain(Color("363e47"),0.72)
	var seam := Kit.plain(Color("b49359"),0.5)
	for side: float in [-1.0,1.0]:
		var b := MeshBatch.new()
		var hand := Vector3(side*0.30,1.088,0.30)
		b.sphere(leather,hand,0.055,Vector3(1.03,0.68,1.08))
		for i in 4:
			var finger := hand+Vector3((i-1.5)*0.022,0,0.037)
			b.cylinder(leather,finger,finger+Vector3(0,-0.046,0.009),0.012,0.01,8)
		var cuff := hand+Vector3(0,-0.025,-0.062)
		b.cylinder(jacket,cuff,Vector3(side*0.36,0.947,0.012),0.052,0.072)
		b.cylinder(seam,cuff,cuff+Vector3(0,-0.006,-0.015),0.054)
		if side<0:
			wrist = Node3D.new()
			grips.add_child(wrist)
			wrist.position = hand
			b.commit(wrist,"ThrottleHand",false).position = -hand
		else: b.commit(grips,"ClutchHand",false)
	grips.hide()

func _city() -> void:
	Kit.collider(Kit.static_body(self,"Road","tile"),Vector3(118,-0.31,20),Vector3(192,0.5,70))
	var stone := Kit.plain(Color("343538"),0.78)
	var glass := Kit.plain(Color("101922"),0.19)
	var sodium := Kit.emissive(Color("ffba74"),2.3)
	var white := Kit.emissive(Color("afc9cf"),0.5)
	var red := Kit.emissive(Color("fb3827"),1.7)
	var walls := [stone,Kit.plain(Color("60504b"),0.85),Kit.plain(Color("364753"),0.8)]
	for i in 3:
		var light := OmniLight3D.new()
		light.light_color = Color("ffbb73")
		light.light_energy = 5
		light.omni_range = 10
		add_child(light)
		lamps.append(light)
	for j in range(22,214,48):
		var b := MeshBatch.new()
		for a in range(j+2,j+48,4):
			var angle := -atan((center(a+2)-center(a-2))/4)
			var basis := Basis(Vector3.UP,angle)
			var o := Vector3(a-j,0,center(a))
			b.box(g._road,o+Vector3.DOWN*0.11,Vector3(4.36/cos(angle),0.098,8),0,basis)
			if a%8==0: b.box(white,o+Vector3.DOWN*0.052,Vector3(2.2,0.01,0.08),0,basis)
			for side in [-1,1]:
				b.box(stone,o+basis*Vector3(0,-0.1,side*5.7),Vector3(5,0.24,3.5),0,basis)
				b.box(white,o+basis*Vector3(0,-0.05,side*3.6),Vector3(4.2,0.01,0.045),0,basis)
				if a%16==0:
					b.box(glass,o+basis*Vector3(0,0.015,side*3.36),Vector3(0.86,0.032,0.28),0,basis)
					for slit in 7:
						b.box(stone,o+basis*Vector3(slit*0.115-0.35,0.034,side*3.36),Vector3(0.027,0.014,0.26),0,basis)
				if a%12==0:
					var h := 10+posmod(a/12+side,3)*3
					var front := o+Vector3(0,0,side*7.5)
					b.box(walls[posmod(a/12+side,3)],front+Vector3(0,h/2.0,side*3),Vector3(12,h,6))
					b.box(glass,front+Vector3(0,1.35,-side*0.05),Vector3(9,2.7,0.1))
					b.box(stone,front+Vector3(0,2.85,-side*0.5),Vector3(10,0.15,1))
					for jx in 6:
						b.box(walls[0],front+Vector3(jx*1.8-4.5,1.35,-side*0.125),Vector3(0.065,2.7,0.09))
					b.cylinder(stone,front+Vector3(5,0,-side*0.25),front+Vector3(5,h,-side*0.25),0.09)
					for k in 4:
						for row in 3:
							b.box(stone,front+Vector3(k*2.6-4,3.25+row*2.5,-side*0.14),Vector3(1.62,0.11,0.36))
							var window:=front+Vector3(k*2.6-4,4+row*2.5,-side*.122)
							b.box(stone,window,Vector3(.052,1.42,.036))
							if (a/12+k+row)%4==0:
								b.box(stone,window+Vector3(0,-.65,-side*.35),Vector3(1.88,.12,.79))
								b.box(stone,window+Vector3(0,.11,-side*.72),Vector3(1.88,.035,.035))
								for post in 6:
									b.box(stone,window+Vector3(post*.356-.89,-.265,-side*.72),Vector3(.026,.75,.026))
							var lit: bool = (a/12+k*3+row*5+side)%9==0
							b.box((sodium if k%2 else white) if lit else glass,front+Vector3(k*2.6-4,4+row*2.5,-side*0.05),Vector3(1.3,1.42,0.12))
			if a%52==0:
				for cross in 7:
					b.box(white,o+basis*Vector3(0,-0.049,cross-3),Vector3(2.7,0.009,0.45),0,basis)
				var shop := Kit.label(self,["ECZANE","FIRIN","MARKET","BÜFE"][a/52%4],Vector3(a,3.16,center(a)-6.88),0.44,Color(0.96,0.61,0.35),false)
				shop.visibility_range_end = 65
			if a%24==12:
				b.box(stone,o+Vector3(0,2.5,-4.45),Vector3(0.12,5,0.12))
				b.box(sodium,o+Vector3(0,5,-3.85),Vector3(0.32,0.09,1.35))
			if a%40==0:
				var z := 2.67 if a%80 else -2.67
				cars.append(Vector2(a,z))
				var car := o+basis*Vector3(0,0,z)
				b.box(walls[a/40%3],car+Vector3.UP*0.54,Vector3(4,0.8,1.72),0.14,basis)
				b.box(walls[a/40%3],car+Vector3.UP*1.402,Vector3(2.12,.067,1.37),.032,basis)
				for side:float in [-1.,1.]:
					b.box(stone,car+basis*Vector3(.08,1.13,.79*side),Vector3(.085,.53,.034),0,basis)
					b.box(walls[a/40%3],car+basis*Vector3(-.98,.96,.945*side),Vector3(.23,.112,.19),.038,basis)
				b.box(glass,car+Vector3.UP*1,Vector3(2.5,0.82,1.59),0.19,basis)
				for s in [-1,1]:
					b.box(red,car+basis*Vector3(2,0.63,s*0.56),Vector3(0.05,0.16,0.36),0,basis)
					for u in [-1,1]:
						b.cylinder(glass,car+basis*Vector3(u*1.35,0.25,s*0.67),car+basis*Vector3(u*1.35,0.25,s*0.91),0.31)
		var chunk := b.commit(self,"Block%d"%j,false)
		chunk.position.x = j
		chunk.visibility_range_end = 140
