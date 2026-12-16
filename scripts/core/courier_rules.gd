extends Node3D
# Kept inside each World. Positions are world-space, independent of a chapter.
var w:World
var box:MeshInstance3D
var down:=false
var locked:=false
var landing:=Vector3.ZERO
var surface:="tile"
var fall:=-1.
var origin:=Vector3.ZERO
var muted:=false
var holding:=false
var lungs:=1.
var winded:=false
var call_left:=0.
var call_kind:=0
var caller:AudioStreamPlayer
var lamp:OmniLight3D
var checked:=0.
var gate:ApartmentDoor
var visit:=""
var last_checkpoint:=""
var hold_recall:=0.
var last_sound_event:=-20.
var threat:="dormant"
var door_uses:={}
var thought:=0.
var call_cd:=0.
var hand_lock:=0.
var hand_position:=0.
var breathing:=0.
const OPEN_CHAPTERS=["ch2","ch3","ch3_security","rescue","archive","misdial","ch4","ch4_room","ch4_after","hunt","ch5"]
func setup(world:World):
	w=world
	_make_glass()
	var b:=MeshBatch.new()
	Kit.build_parcel(b)
	box=b.commit(self,"Order618")
	box.hide()
	caller=AudioStreamPlayer.new()
	caller.bus=&"Handset"
	add_child(caller)
	lamp=OmniLight3D.new()
	lamp.light_color=Color("86afb7")
	lamp.light_energy=.22
	lamp.omni_range=.63
	lamp.position=Vector3(.1,-.06,-.22)
	w.player.camera.add_child(lamp)
	lamp.hide()

func snapshot()->Dictionary:
	return {"down":down,"at":landing,"surface":surface,"mute":muted,"cooldown":w.strike.cooldown,"ring_cd":call_cd,"used":door_uses.duplicate()}

func restore(state:Dictionary):
	last_checkpoint=w.story.checkpoint
	muted=state.get("mute")==true
	w.phone.silent=muted
	if state.get("used") is Dictionary:door_uses=state.used.duplicate()
	if typeof(state.get("cooldown")) in [TYPE_FLOAT,TYPE_INT]: w.strike.cooldown=clampf(state.cooldown,0,65)
	if typeof(state.get("ring_cd")) in [TYPE_FLOAT,TYPE_INT]: call_cd=clampf(state.ring_cd,0,120)
	var at:Variant=state.get("at")
	if state.get("down")==true and w.story.checkpoint in OPEN_CHAPTERS and at is Vector3 and at.is_finite() and absf(at.y)<2. and at.length()<80:
		down=true
		landing=at
		surface=str(state.get("surface","tile"))
		box.global_position=landing
		box.show()
		w.phone.set_parcel(false)
	elif state.get("down")==true and w.story.checkpoint in OPEN_CHAPTERS:
		w.phone.set_parcel(true)

func can_act()->bool:
	return w.survival.active and not w.over and not w.player.riding and w.player.input_enabled and not w.survival.hidden and not w.survival.glass.visible and not w.entity.chasing and not w.survival.safe_run

func ray(a:Vector3,b:Vector3)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(a,b,Kit.LAYER_WORLD)
	query.exclude=[w.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func drop()->bool:
	if not can_act() or locked or down or not w.phone.has_parcel() or w.story.checkpoint not in OPEN_CHAPTERS or w.phone.raised:return false
	var p:=w.player
	var dest:=p.global_position+p.forward()*.88
	if absf(dest.y)>1.5 or dest.length()>80:return false
	var hit:=ray(dest+Vector3.UP*.87,dest-Vector3.UP*.42)
	if hit.is_empty() or hit.normal.y<.88:return false
	var candidate:Vector3=hit.position
	for dx:float in [-.165,.165]:
		for dz:float in [-.125,.125]:
			var corner:=candidate+Vector3(dx,.29,dz)
			if not ray(p.head.global_position,corner).is_empty():return false
			var ground:=ray(corner,corner-Vector3.UP*.38)
			if ground.is_empty() or absf(ground.position.y-candidate.y)>.06:return false
	landing=candidate
	surface=str(hit.collider.get_meta("surface","tile"))
	down=true
	fall=0.
	origin=p.head.global_position+p.forward()*.38-Vector3.UP*.39
	box.global_position=origin
	box.show()
	w.phone.set_parcel(false)
	w.reach.perform("drop")
	w.survival.notify("P9_LEFT")
	return true

func close_enough()->bool:
	return down and fall<0 and w.player.global_position.distance_to(landing)<1.85 and ray(w.player.head.global_position,landing+Vector3.UP*.22).is_empty()

func retrieve(force:=false)->bool:
	if not down or (not force and (not can_act() or not close_enough())):return false
	box.hide()
	down=false
	fall=-1
	w.phone.set_parcel(true)
	if not force:
		w.reach.perform("pick")
		Audio.play("wrapping",-17.)
	else:w.survival.notify("P9_RETURN")
	return true

func _input(event:InputEvent):
	if not w or not w.survival.active or w.over or w.player.riding or not w.player.input_enabled:return
	if event.is_action_pressed("mute9"):
		muted=not muted
		w.phone.silent=muted
		if muted: caller.stop()
		w.survival.notify("P9_MUTE" if muted else "P9_RING")
	elif event.is_action_pressed("drop9"):
		if not down and not drop():w.survival.notify("P9_SPACE")
	elif event.is_action_pressed("pickup9") and not w.player.interactor.target and retrieve():
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("peek9") and gate and can_act():
		peek(gate)

func peek(d:ApartmentDoor)->bool:
	if not d or not d.is_visible_in_tree() or d.barred or d.is_obstructed(w.player.global_position) or d.slot not in ["security","maintenance","a3","a4"]:return false
	if not d.is_open and not d.manual:return false
	var uses:int=door_uses.get(d.slot,0)
	if uses>=4:return false
	door_uses[d.slot]=uses+1
	w.reach.perform("door")
	if d.is_open and d._pivot.rotation.y>.6:
		d.swing(0,.23,"slam")
	elif not d.is_open:
		d.swing(19.,.86)
		w.survival.noise=.14
		Audio.play_at(d,"creak",Vector3.UP,-22,.72)
	else:
		d.swing(86.,.67,"creak")
	if uses==3:d.swing(86.,.43,"creak")
	d.manual=uses<3
	return true

func begin_call(index:int)->bool:
	if not can_act() or call_left>0 or w.phone.raised or w.entity.visible or w.double.visible:return false
	call_kind=index
	call_left=4.7
	call_cd=randf_range(50,84)
	w.phone.incoming="P9_SELF" if index%2==0 else "P9_UNKNOWN"
	w.phone.add_message(w.phone.incoming,"P9_MSG"+str(index),true)
	w.notified.emit(w.phone.incoming,"P9_INCOMING")
	if not muted:
		w.survival.emit_noise(.81)
		sound("phone_buzz",.77)
	return true

func sound(id:String,pitch:float):
	caller.stream=Audio.stream(id)
	caller.pitch_scale=pitch
	caller.volume_db=-12.
	caller.play()

func disconnect_call():
	call_left=0
	lamp.hide()
	w.phone.rotation.z=0
	caller.stop()
	w.phone.incoming=""
	if w.phone.page==Phone.Page.MESSAGES:w.phone.refresh()

func call_tick(dt:float):
	if not can_act() or w.story.checkpoint!=last_checkpoint or w.entity.visible or w.phone.page in [Phone.Page.CAMERA,Phone.Page.CALL]:
		disconnect_call()
		return
	var old:=call_left
	call_left-=dt
	lamp.visible=w.phone.raised
	lamp.light_energy=.15+.07*sin(call_left*19.)
	if not muted:
		if old>3.7 and call_left<=3.7:
			if call_kind==0:sound("p9_laugh",.96)
			if call_kind==1:sound("p9_receiver",.8)
			if call_kind==2:
				caller.stream=Audio.voice_recording("P_ME_1")
				if caller.stream:
					caller.pitch_scale=.83
					caller.play()
		if old>1.54 and call_left<=1.54 and call_kind!=3:
			caller.stop()
			Audio.play_at(w,"p9_receiver" if call_kind==0 else "p9_laugh",w.player.global_position-w.player.forward()*2.+Vector3.UP,-13,.84)
			w.phone.glitch(.12)
	if call_left<=0:disconnect_call()

func _physics_process(dt:float):
	if not w or not w.survival.active:return
	call_cd=maxf(0,call_cd-dt)
	if call_left>0:call_tick(dt)
	if last_checkpoint!=w.story.checkpoint:
		last_checkpoint=w.story.checkpoint
		gate=null
		for door:ApartmentDoor in w.building.doors.values():
			if door.manual and not door.barred:door.swing(86.,.43,"creak")
		door_uses.clear()
		if last_checkpoint in ["ch2","ch3","ch4","ch5"] and not locked and not down and w.phone.has_parcel():w.survival.notify("P9_DROP")
		if down:
			if last_checkpoint not in OPEN_CHAPTERS:retrieve(true)
			else:w.phone.set_parcel(false)
	if w.over:return
	if w.phone.incoming!="" and not muted:
		w.phone.rotation.z=.018*sin(call_left*98.)*float(Settings.values.motion)
	if fall>=0:
		fall+=dt
		var f:=minf(1.,fall/.405)
		box.global_position=origin.lerp(landing,f)
		box.global_position.y+=(origin.y-landing.y)*(f-f*f)
		box.rotation.z=.12*sin(PI*f)
		if f>=1.:
			fall=-1.
			var floor_id:=surface if surface in ["soft","metal"] else "tile"
			Audio.play_at(w,"cardboard",landing,-9,.84)
			Audio.play_at(w,"step_"+floor_id+"_0",landing,-10,.81)
			w.survival.emit_noise(1. if floor_id=="metal" else .49 if floor_id=="soft" else .87)
			w.survival.last_sound=landing
	if down and w.phone.has_parcel():w.phone.set_parcel(false)
	if not down and w.phone.has_parcel() and not locked and w.story.checkpoint in OPEN_CHAPTERS:
		hand_position+=dt*(11. if w.player.velocity.length()>3.3 else 7.)
		w.phone._parcel.rotation.z=.042*float(Settings.values.motion)*sin(hand_position)*minf(1.,w.player.velocity.length()*.4)
	if down and Input.is_action_pressed("drop9") and can_act():
		hold_recall+=dt
		if hold_recall>1.65:retrieve(true)
	else:hold_recall=0
	var s:=w.survival
	holding=s.hidden and not winded and Input.is_action_pressed("breath9")
	lungs=clampf(lungs+dt*(-1./float([6.,5.,4.][Settings.values.difficulty]) if holding else .24),0,1)
	if lungs<=0 and not winded:
		winded=true
		s.emit_noise(.58)
		Audio.play("six_air",-15)
	if lungs>.55:winded=false
	if holding:s.breath=maxf(.3,s.breath)
	thought-=dt
	if thought>0:return
	thought=.14
	_glass_tick()
	gate=null
	if can_act() and w.story.checkpoint in ["ch2","ch3","ch4","ch4_room","ch5"]:
		for d:ApartmentDoor in w.building.doors.values():
			if d.slot in ["security","maintenance","a3","a4"] and d.is_visible_in_tree() and (d.is_open or d.manual) and d.global_position.distance_to(w.player.global_position)<1.48 and w.player.forward().dot((d.global_position-w.player.global_position).normalized())>.55:
				gate=d
				break
	if w.story.chapter and w.story.chapter.haunt and not w.story.chapter.haunt.blocked() and s.noise>.73 and s.sound_age<.23 and s.elapsed-last_sound_event>17.:
		last_sound_event=s.elapsed
		var director:=w.story.chapter.haunt
		if director._in_corridor() and director._heading()!=0 and not director._busy and s.elapsed-s.last_event>9.:
			director._fire("investigate")
	if w.strike.kind=="fatal":threat="attack"
	elif w.entity.chasing:threat="chase"
	elif s.hidden and w.double.visible:threat="search"
	elif w.double.visible:threat=s.behavior
	elif w.entity.visible:threat="observe"
	else:threat="dormant"

const GlassHead=preload("res://scripts/entity/grin.gd")
const GLASS=Vector3(4.41,1.43,13.265)
var reflection:=GlassHead.new()
var glance:=0
func _make_glass():
	var b:=MeshBatch.new()
	var rim:=Kit.dark_steel()
	var glint:=Kit.plain(Color("888579"),.26,.78)
	b.box(rim,GLASS+Vector3.BACK*.045,Vector3(.83,1.19,.07),.024)
	b.box(Kit.plain(Color("243235"),.135,.72),GLASS,Vector3(.764,1.125,.023),.009)
	for s:float in [-1.,1.]:
		b.box(glint,GLASS+Vector3(.387*s,0,-.009),Vector3(.009,1.14,.015))
		var a:=GLASS+Vector3(.38*s,.52*s,-.013)
		for j in 7:
			var end:=a+Vector3(-s*(.024+.031*sin(j*3.6)),-.042*s,0)
			b.cylinder(glint,a,end,.0014,-1,4)
			a=end
	b.commit(self,"Silvering",false)
	add_child(reflection)
	reflection.hide()
	reflection.rotation.y=PI
	reflection.scale=Vector3(.89,.89,.11)
	reflection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _glass_tick():
	if glance>=6:return
	var p:=w.player.global_position
	if w.story.checkpoint=="ch3" and p.x>1.65 and p.x<5.25 and p.z>9.66 and p.z<12.92 and can_act() and w.player.forward().dot((GLASS-w.player.head.global_position).normalized())>.75:
		glance+=1
		reflection.position=GLASS+Vector3(clampf((4.41-p.x)*.24,-.18,.18),.038,-.04)
		reflection.mat.set_shader_parameter("shade",.25+.11*glance)
		reflection.pose(glance*.14,glance*.14)
		reflection.visible=glance<6
	else:
		if glance>0:glance=6
		reflection.hide()
