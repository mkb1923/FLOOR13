extends Node3D
# Camera-local left hand. All segments use the held layer so CCTV never sees them.
var digits: Array[Node3D] = []
var tips:Array[Node3D]=[]
var elapsed := 0.
var duration := .43
var action := ""

func mount(batch:MeshBatch,parent:Node3D)->void:
	var part:=batch.commit(parent,"Glove",false)
	part.layers=Kit.VISUAL_HELD

func _ready()->void:
	var gum:=Kit.plain(Color("272728"),.68)
	var cloth:=Kit.plain(Color("141719"),.89)
	var b:=MeshBatch.new()
	b.cylinder(cloth,Vector3(-.079,-.135,.25),Vector3(0,0,.044),.061,.043)
	b.cylinder(gum,Vector3(0,0,.05),Vector3.ZERO,.044,.034)
	b.torus(cloth,Vector3(0,0,.024),Vector3.BACK,.039,.004)
	b.sphere(gum,Vector3(0,0,-.034),.045,Vector3(1,.52,1.18))
	for i in 3:
		b.box(cloth,Vector3(.019*(i-1),.018,-.04),Vector3(.015,.009,.042),.004)
	var seam:=Kit.plain(Color("594e41"),.85)
	for k in 11:
		var a:=k*PI/11.
		b.cylinder(seam,Vector3(cos(a)*.044,sin(a)*.044,.017),Vector3(cos(a+.14)*.044,sin(a+.14)*.044,.017),.0009,-1,4)
	b.box(cloth,Vector3(0,.042,.041),Vector3(.057,.011,.027),.004)
	b.box(seam,Vector3(-.016,.048,.041),Vector3(.017,.002,.014))
	mount(b,self)
	for i in 5:
		var joint:=Node3D.new()
		add_child(joint)
		digits.append(joint)
		joint.position=Vector3(-.029+i*.019,0,-.07) if i<4 else Vector3(.036,-.009,-.022)
		joint.rotation.y=-.82 if i==4 else (.12-.075*i)
		var length:float=[.047,.063,.076,.07,.055][i]
		var finger:=MeshBatch.new()
		var mid:=Vector3(0,0,-length*.54)
		var tip:=Vector3(0,-.012,-length)
		finger.cylinder(gum,Vector3.ZERO,mid,.011,.009,8)
		finger.sphere(cloth,mid,.010,Vector3.ONE,4,8)
		mount(finger,joint)
		var knuckle:=Node3D.new()
		joint.add_child(knuckle)
		knuckle.position=mid
		tips.append(knuckle)
		var pad:=MeshBatch.new()
		pad.cylinder(gum,Vector3.ZERO,tip-mid,.009,.008,8)
		pad.sphere(gum,tip-mid,.008,Vector3.ONE,4,8)
		mount(pad,knuckle)
	hide()
	set_process(false)

func perform(key:String)->void:
	action=key
	duration=.33 if key=="tap" else (.66 if key in ["hide","leave","wardrobe","fusebox"] else .46)
	elapsed=0
	show()
	set_process(true)
	_process(0)

func _process(dt:float)->void:
	elapsed+=dt
	var t:=elapsed/duration
	if t>=1:
		hide()
		set_process(false)
		return
	var e:=smoothstep(0,.44,t)*(1.-smoothstep(.59,1.,t))
	var tap:=action=="tap"
	var point:=tap or action.begins_with("switch") or action=="fusebox"
	var wide:=action in ["hide","leave","wardrobe"]
	var target:=Vector3(.007,-.064,-.119) if tap else Vector3(-.19 if wide else -.08,-.072,-.36)
	if action in ["drop","pick"]:target=Vector3(-.09,-.138,-.31)
	if action=="mount":target=Vector3(-.22,-.15,-.39)
	if action=="door":target=Vector3(-.027,-.08,-.34+.074*smoothstep(.41,.78,t))
	position=Vector3(-.18,-.32,-.16).lerp(target,e)
	position.x+=.044*sin(t*TAU)*e
	rotation=Vector3(.28+.16*e,.08 if wide else (-.55 if tap else -.42),-.29-e*(.22 if point else .8))
	for i in 5:
		var flex:=smoothstep(.24+.019*i,.55+.023*i,t)
		if action=="drop":flex=1.-flex
		if point and i==3:flex=.02
		digits[i].rotation.x=-.08-flex*(.76 if i<4 else .31)
		tips[i].rotation.x=-flex*(.54 if i<4 else .35)
