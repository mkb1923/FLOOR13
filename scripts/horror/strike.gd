extends Node3D
# The near rig never participates in collisions or in CCTV.
var face:=preload("res://scripts/entity/grin.gd").new()
var kind:=""
var last:=""
var age:=0.
var duration:=0.
var cooldown:=0.
var hits:=0
var mount_frame:=-1
var strike_frame:=-1
var previous:=-1
var variant:=0
var camera:Camera3D
var base_fov:=74.
var impact_count:=0
var fatal_count:=0
func _ready():
	camera=get_parent()
	add_child(face)
	face.layers=Kit.VISUAL_HELD
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.mat.set_shader_parameter("exposure",1.)
	hide()
	for id in ["bite","split","mount","laugh","receiver","pulse"]:
		Audio.stream("p9_"+id)

func hit(mode:String)->bool:
	if mode=="ghost" and (cooldown>0 or kind!=""):return false
	if kind.is_empty(): base_fov=camera.fov
	mode=mode if mode in ["ghost","mount","fatal"] else "ghost"
	kind=mode
	last=mode
	age=0.
	hits+=1
	cooldown=randf_range(28.,48.)*[1.25,1.,.82][Settings.values.intensity]
	variant=3 if mode=="mount" else (previous+randi_range(1,2)+3)%3
	if variant!=3: previous=variant
	duration=.34 if mode=="mount" else (.46 if mode=="fatal" else .31)
	strike_frame=Engine.get_process_frames()
	if mode=="fatal":fatal_count+=1
	if mode=="mount":impact_count+=1
	show()
	_animate()
	reset_physics_interpolation()
	Audio.play("p9_"+("mount" if variant==3 else ("bite" if variant==0 else "split")),-6.5,1. if mode=="mount" else randf_range(.92,1.08))
	return true

func _process(dt:float):
	cooldown=maxf(0,cooldown-dt)
	if kind=="":return
	age+=dt
	if age>=duration:
		hide()
		camera.fov=base_fov
		kind=""
		return
	_animate()

func _animate():
	var t:=age/duration
	var drive:=1.-pow(1.-minf(age/(.054 if variant==3 else .098),1.),3.)
	var side:float=[-1.,1.,0.,-.32][variant]
	var kick:=sin(age*73.)*exp(-age*6.)
	var start:float=[.82,.66,.96,.237][variant]
	var distance:=lerpf(start,.196 if variant==3 else .218,drive)
	if kind=="ghost": distance+=.29*smoothstep(.8,1.,t)
	position=Vector3(side*(1.-drive)*(.014 if variant==3 else .195)+.008*kick,.016+.022*drive+(.16 if variant==2 else -.036)*(1.-drive),-distance)
	rotation=Vector3(.26*(1.-drive)+.064*sin(age*44.),side*.48*(1.-drive)+.052*kick,.11*sin(age*39.)+side*(.43-.34*drive))
	face.pose(.12+.86*smoothstep(.01,.25,t)-.25*smoothstep(.49,.68,t)+.23*smoothstep(.69,.84,t),age+variant)
	camera.fov=base_fov+float(Settings.values.motion)*(6.*kick-3.*drive)
