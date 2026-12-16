extends SceneTree
# Run once after bake_rigs, with the Phase 7 body.
func _initialize() -> void:
	var body := load("res://assets/meshes/entity.res") as ArrayMesh
	if not body.has_meta("tailored"):
		var a := body.surface_get_arrays(0)
		var v: PackedVector3Array = a[0]
		for i in v.size():
			var p := v[i]
			var x := absf(p.x)
			var f := smoothstep(.05,.114,p.z)
			p.z += f*(.012*bump(x,p.y,.04,2.056,.033,.013)-.014*bump(x,p.y,.041,2.028,.019,.014)+.012*bump(x,p.y,.056,2.004,.021,.016)+.009*bump(x,p.y,.012,1.918,.027,.02))
			p.x *= 1.+.074*bump(x,p.y,.16,1.66,.073,.078)-.085*bump(x,p.y,.063,1.962,.03,.026)
			p.z += .013*bump(x,p.y,.092,1.59,.05,.073)*signf(p.z)
			v[i] = p
		a[0] = v
		bake(a,"entity",5)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	for j in 49:
		var t := j/48.
		var y := 1.72-.89*t
		for i in 66:
			var u := i/65.
			var gap := .2+.34*(1.-smoothstep(.23,.45,t))
			var h := gap+u*(TAU-2.*gap)
			var w := .144+.106*exp(-pow((y-1.61)/.119,2))+.116*smoothstep(.4,1,t)
			var r := .125+.075*exp(-pow((y-1.59)/.117,2))+.053*smoothstep(.44,1,t)+.024*sin(PI*t)+(.006+.009*t)*sin(17*h+t*3)+.005*cos(31*h-t*6)
			var hem := pow(t,7)*(.089*sin(3*h)+.047*cos(11*h)+.032*sin(29*h))
			v.append(Vector3(w*sin(h)+.006*cos(23*h+t),y+hem,r*cos(h)-.016))
			uv.append(Vector2(u,t))
			var low := smoothstep(.56,.99,t)*.78
			var high := 1.-smoothstep(.21,.4,t)
			var mid := smoothstep(.21,.4,t)*(1.-smoothstep(.43,.55,t))
			bones.append_array([2,1,0,12 if sin(h)>0 else 13])
			weights.append_array([high,mid,1.-high-mid-low,low])
			if i>0 and j>0:
				var k := v.size()-1
				indices.append_array([k-67,k-66,k,k-67,k,k-1])
	a[0]=v
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=indices
	bake(a,"keeper_coat",4)
	quit()

func bump(x:float,y:float,c:float,d:float,w:float,h:float)->float:
	return exp(-Vector2((x-c)/w,(y-d)/h).length_squared())

func bake(a:Array,id:String,count:int)->void:
	var v:PackedVector3Array=a[0]
	var n:=PackedVector3Array()
	n.resize(v.size())
	var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	for k in range(0,ix.size(),3):
		var p:=ix[k]
		var q:=ix[k+1]
		var r:=ix[k+2]
		var normal:=(v[r]-v[p]).cross(v[q]-v[p])
		n[p]+=normal
		n[q]+=normal
		n[r]+=normal
	for i in n.size():
		n[i]=n[i].normalized()
	a[Mesh.ARRAY_NORMAL]=n
	var reducer:=ImporterMesh.new()
	reducer.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
	reducer.generate_lods(35,60,[])
	var lods:={}
	for i in mini(count,reducer.get_surface_lod_count(0)):
		var ids:=reducer.get_surface_lod_indices(0,i)
		lods[reducer.get_surface_lod_size(0,i)]=ids
		print(id," ",ids.size()/3)
	var m:=ArrayMesh.new()
	m.set_meta("tailored",true)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
	assert(ResourceSaver.save(m,"res://assets/meshes/"+id+".res",ResourceSaver.FLAG_COMPRESS)==OK)
