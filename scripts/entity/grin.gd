extends MeshInstance3D
var mat:=ShaderMaterial.new()
func _init():
	mesh=preload("res://assets/meshes/grin.res")
	mat.shader=preload("res://shaders/grin.gdshader")
	mat.set_shader_parameter("grain",preload("res://assets/textures/dermis_rough.png"))
	material_override=mat
	extra_cull_margin=.2
func pose(gape:float,t:float):
	mat.set_shader_parameter("gape",clampf(gape,0,1))
	var tick:=floorf(t*4.8)
	mat.set_shader_parameter("stare",Vector2(sin(tick*47.3),cos(tick*5.6))*.0034*(1.-.86*gape))
