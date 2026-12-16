@tool
class_name MeshBatch
extends RefCounted
## Collects primitives per material and commits them as one multi-surface mesh,
## so a whole building part costs one node and a handful of draw calls.

var _tools: Dictionary[Material, SurfaceTool] = {}


func box(mat: Material, center: Vector3, size: Vector3, bevel := 0.0, basis := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	var xf := Transform3D(basis, center)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = s * h[axis]
				p[u] = c.x * (h[u] - b)
				p[v] = c.y * (h[v] - b)
				q.append(xf * p)
			_quad(mat, q, basis * n)
			if b <= 0.0:
				continue
			# Chamfer between this face and the next axis' face.
			for t: float in [-1.0, 1.0]:
				var e: Array[Vector3] = []
				for w: float in [-1.0, 1.0]:
					for k: int in ([0, 1] if w < 0.0 else [1, 0]):
						var p := Vector3.ZERO
						p[axis] = s * (h[axis] - (b if k == 1 else 0.0))
						p[u] = t * (h[u] - (0.0 if k == 1 else b))
						p[v] = w * (h[v] - b)
						e.append(xf * p)
				var en := Vector3.ZERO
				en[axis] = s
				en[u] = t
				_quad(mat, e, (basis * en).normalized())
	if b > 0.0:
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_tri(mat,
						xf * Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)),
						xf * Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)),
						xf * Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z),
						(basis * Vector3(sx, sy, sz)).normalized())


func cylinder(mat: Material, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 14, caps := true) -> void:
	if r1 < 0.0:
		r1 = r0
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := axis.cross(side)
	for i in sides:
		var d0 := side * cos(TAU * i / sides) + other * sin(TAU * i / sides)
		var d1 := side * cos(TAU * (i + 1) / sides) + other * sin(TAU * (i + 1) / sides)
		var slope := axis * (r0 - r1) / maxf(a.distance_to(b), 0.001)
		_quad_smooth(mat, [a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1],
			[(d0 + slope).normalized(), (d1 + slope).normalized(), (d1 + slope).normalized(), (d0 + slope).normalized()])
		if caps:
			_tri(mat, a, a + d0 * r0, a + d1 * r0, -axis)
			_tri(mat, b, b + d0 * r1, b + d1 * r1, axis)


## Ring around `axis` (unit vector), e.g. tyres and rims.
func torus(mat: Material, c: Vector3, axis: Vector3, radius: float, tube: float, sides := 24, rings := 8) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	for i in sides:
		for j in rings:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * (i + k.x) / sides
				var b := TAU * (j + k.y) / rings
				var out := u * cos(a) + v * sin(a)
				var d := out * cos(b) + axis * sin(b)
				n.append(d)
				p.append(c + out * radius + d * tube)
			_quad_smooth(mat, p, n)


## Flat rectangle split into cells, so vertex shaders can bend it.
func panel(mat: Material, origin: Vector3, u: Vector3, v: Vector3, normal: Vector3, cell := 0.5) -> void:
	var nu := maxi(1, ceili(u.length() / cell))
	var nv := maxi(1, ceili(v.length() / cell))
	for i in nu:
		for j in nv:
			_quad(mat, [origin + u * i / nu + v * j / nv, origin + u * (i + 1) / nu + v * j / nv,
				origin + u * (i + 1) / nu + v * (j + 1) / nv, origin + u * i / nu + v * (j + 1) / nv], normal)


func sphere(mat: Material, c: Vector3, r: float, squash := Vector3.ONE, rings := 8, sides := 14) -> void:
	for i in rings:
		for j in sides:
			var n: Array[Vector3] = []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var th := PI * (i + k.x) / rings
				var ph := TAU * (j + k.y) / sides
				n.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)))
			var p: Array[Vector3] = []
			for d in n:
				p.append(c + d * squash * r)
			_quad_smooth(mat, p, n)


func commit(parent: Node, node_name: String, shadows := true) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for mat: Material in _tools:
		_tools[mat].index()
		_tools[mat].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	_tools.clear()
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _tool(mat: Material) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	return _tools[mat]


func _tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	_tri_smooth(mat, [a, b, c], [n, n, n])


func _quad(mat: Material, p: Array[Vector3], n: Vector3) -> void:
	_tri(mat, p[0], p[1], p[2], n)
	_tri(mat, p[0], p[2], p[3], n)


func _quad_smooth(mat: Material, p: Array[Vector3], n: Array[Vector3]) -> void:
	_tri_smooth(mat, [p[0], p[1], p[2]], [n[0], n[1], n[2]])
	_tri_smooth(mat, [p[0], p[2], p[3]], [n[0], n[2], n[3]])


func _tri_smooth(mat: Material, p: Array[Vector3], n: Array[Vector3]) -> void:
	var face := (p[1] - p[0]).cross(p[2] - p[0])
	if face.length_squared() < 1e-14:
		return
	# Godot front faces are clockwise, so a CCW triangle is flipped.
	var order := [0, 2, 1] if face.dot(n[0] + n[1] + n[2]) > 0.0 else [0, 1, 2]
	var st := _tool(mat)
	for i: int in order:
		st.set_normal(n[i])
		st.add_vertex(p[i])
