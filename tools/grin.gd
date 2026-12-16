extends SceneTree
func _initialize():
	var file:=FileAccess.open("res://tools/face.bin",FileAccess.READ)
	var count:=file.get_32()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var uv:=PackedVector2Array()
	for i in count:
		v.append(Vector3(file.get_float(),file.get_float(),file.get_float()))
		n.append(Vector3(file.get_float(),file.get_float(),file.get_float()).normalized())
		c.append(Color(file.get_float(),file.get_float(),file.get_float(),file.get_float()))
		uv.append(Vector2(file.get_float(),file.get_float()))
	a[0]=v
	a[1]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=file.get_buffer(file.get_length()-file.get_position()).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var result:=ResourceSaver.save(mesh,"res://assets/meshes/grin.res",ResourceSaver.FLAG_COMPRESS)
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://tools/face.bin"))
	quit(result)
