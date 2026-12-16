extends SceneTree
## Bakes the skinned entity and courier meshes from signed distance fields.
## UV = bind pose x,y; UV2 = bind pose z, cavity. Shaders use them because
## VERTEX is already skinned when it reaches the shader.
## Run: godot --headless --path . -s tools/bake_rigs.gd

const Layout := preload("res://scripts/entity/rig.gd")
const BLOCK := 4

var _skin := FastNoiseLite.new()


func _init() -> void:
	_skin.frequency = 9.0
	_skin.fractal_octaves = 3
	_bake("entity", Layout.ENTITY, Vector3(-0.86, -0.02, -0.24), Vector3(0.86, 2.24, 0.28), 0.0061, _entity)
	if "--creature" in OS.get_cmdline_user_args():
		quit()
		return
	_bake("courier", Layout.COURIER, Vector3(-0.64, -0.02, -0.28), Vector3(0.64, 1.84, 0.28), 0.015, _courier)
	quit()


func _cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var h := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * h) - lerpf(ra, rb, h)


func _blob(p: Vector3, c: Vector3, r: Vector3) -> float:
	return (((p - c) / r).length() - 1.0) * minf(r.x, minf(r.y, r.z))


func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


func _cut(a: float, b: float, k: float) -> float:
	return -_smin(-a, b, k)


func _entity(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	# The bell keeper. A pleated scapular mantle grows from the neck,
	# asymmetric across the two sides. Folds continue under the sternum.
	var d := 10.0
	if p.y>1.32 and p.y<1.94 and q.x<0.31:
		var t := clampf((1.864-p.y+0.057*p.x)/0.43,0,1)
		var w := 0.071+0.20*smoothstep(0,0.54,t)-0.058*t
		var theta := atan2((p.z+0.044)/0.124,p.x/w)
		var pleat := sin(17*theta+sin(4*theta)*0.92+2.2*t)
		var rim := 1.51+0.084*sin(5*theta+0.5)+0.046*pleat+0.046*sin(11*theta)
		var shell := (Vector2(p.x/w,(p.z+0.044)/(0.073+0.075*t)).length()-1)*0.105
		var cloth := absf(shell+0.008*pleat)-0.009
		cloth = maxf(cloth,maxf(p.y-1.855,rim-p.y))
		cloth = maxf(cloth,minf(p.z-0.025,q.x-0.062-0.063*t))
		d = _smin(d,cloth,0.012)
		for i in 4:
			var u := float(i)/3.0
			var a := Vector3(0.058+0.038*u,1.69,-0.056)
			var b := Vector3(0.094+0.117*u,1.89-0.088*u+0.19*p.x,-0.14+0.04*u)
			d = _smin(d,_cone(q,a,b,0.025,0.004),0.013)
	if p.y > 0.98 and q.x < 0.34:
		# Pelvis with hip bones, hollow belly, wasted waist.
		d = _smin(d,_blob(p, Vector3(0, 1.12, -0.01), Vector3(0.115, 0.085, 0.075)),0.018)
		d = _smin(d, _cone(q, Vector3(0.085, 1.2, 0.035), Vector3(0.115, 1.16, 0.0), 0.02, 0.028), 0.03)
		d = _smin(d, _cone(p, Vector3(0, 1.12, -0.015), Vector3(0, 1.42, -0.03), 0.078, 0.076), 0.07)
		# Ribcage: an egg with ribs pressed through the skin.
		var cage := _blob(p, Vector3(0, 1.545, -0.015), Vector3(0.16, 0.21, 0.115))
		var slope := p.y + q.x * 0.35 - p.z * 0.25
		var ribs := 0.5 + 0.5 * sin(slope * TAU / 0.043)
		cage -= ribs * 0.009 * smoothstep(0.018, 0.06, q.x) * smoothstep(1.36, 1.42, p.y) * (1.0 - smoothstep(1.62, 1.7, p.y))
		d = _smin(d, cage, 0.05)
		d = _cut(d, _blob(p, Vector3(0, 1.32, 0.1), Vector3(0.085, 0.1, 0.042)), 0.08)
		# Collar bones, shoulder blades, knotted spine.
		d = _smin(d, _cone(q, Vector3(0.015, 1.69, 0.055), Vector3(0.175, 1.715, 0.0), 0.011, 0.014), 0.018)
		d = _smin(d, _cone(q, Vector3(0.05, 1.5, -0.105), Vector3(0.13, 1.68, -0.075), 0.012, 0.022), 0.03)
		d = _smin(d, _cone(q, Vector3(0.0, 1.66, -0.02), Vector3(0.17, 1.685, -0.012), 0.055, 0.042), 0.05)
		var knot := Vector3(p.x, fposmod(p.y, 0.042) - 0.021, p.z + 0.1 + 0.012 * sin((p.y - 1.2) * 7.0))
		if p.y > 1.14 and p.y < 1.72:
			d = _smin(d, knot.length() - 0.013, 0.02)
	if p.y > 1.64 and p.y < 2.24 and q.x < 0.16:
		# Neck with standing tendons.
		d = _smin(d, _cone(p, Vector3(0, 1.69, -0.015), Vector3(0, 1.93, 0.035), 0.044, 0.034), 0.05)
		d = _smin(d, _cone(q, Vector3(0.018, 1.7, 0.045), Vector3(0.048, 1.93, 0.03), 0.008, 0.01), 0.016)
		d = _smin(d, _head(p, q), 0.028)
	if q.x > 0.12 and p.y > 0.6 and p.y < 1.76:
		d = _smin(d, _cone(q, Vector3(0.17, 1.685, -0.01), Vector3(0.41, 1.336, -0.015), 0.037, 0.024), 0.035)
		d = _smin(d, _blob(q, Vector3(0.41, 1.336, -0.02), Vector3(0.032, 0.036, 0.034)), 0.025)
		d = _smin(d, _cone(q, Vector3(0.41, 1.336, -0.015), Vector3(0.64, 0.938, 0.01), 0.027, 0.017), 0.02)
		d = _smin(d, _cone(q, Vector3(0.44, 1.28, 0.0), Vector3(0.55, 1.09, 0.005), 0.024, 0.016), 0.03)
		# Raised extensor cords and serrated elbow flanges.
		for j in 3:
			var u := j*0.012
			d = _smin(d,_cone(q,Vector3(0.418+u,1.336,-0.024),Vector3(0.61,0.996,0.029-u),0.011,0.005),0.008)
			d = _smin(d,_cone(q,Vector3(0.42+u,1.33-u*2,-0.016),Vector3(0.46+u,1.38-u*4,-0.123+u*2),0.016,0.003),0.012)
		if q.x > 0.56:
			d = _smin(d, _hand(q), 0.014)
	if p.y < 1.16 and q.x > 0.005:
		d = _smin(d, _cone(q, Vector3(0.085, 1.1, 0), Vector3(0.13, 0.6, 0.015), 0.062, 0.036), 0.05 if p.y > 0.95 else 0.02)
		d = _smin(d, _blob(q, Vector3(0.131, 0.6, 0.024), Vector3(0.042, 0.05, 0.044)), 0.025)
		d = _smin(d, _cone(q, Vector3(0.13, 0.58, 0.012), Vector3(0.16, 0.09, -0.02), 0.033, 0.021), 0.02)
		d = _smin(d, _cone(q, Vector3(0.137, 0.5, -0.02), Vector3(0.15, 0.3, -0.028), 0.028, 0.016), 0.03)
		d = _smin(d, _cone(q, Vector3(0.16, 0.045, -0.06), Vector3(0.172, 0.028, 0.1), 0.028, 0.026), 0.03)
		for t in 5:
			var x := 0.145 + t * 0.0155
			d = _smin(d, _cone(q, Vector3(x, 0.024, 0.09), Vector3(x + 0.004, 0.012, 0.175 - t * 0.011), 0.011, 0.007), 0.008)
	return d - _skin.get_noise_3dv(p) * 0.0035 - _skin.get_noise_3dv(p * 3.1) * 0.0012


func _head(p: Vector3, q: Vector3) -> float:
	var d := _blob(p, Vector3(0, 2.085, 0.04), Vector3(0.08, 0.1, 0.098))
	d = _smin(d, _cone(p, Vector3(0, 2.03, 0.075), Vector3(0, 1.97, 0.08), 0.06, 0.048), 0.05)
	# Brow, cheekbones, what is left of a nose.
	d = _smin(d, _cone(q, Vector3(0.012, 2.072, 0.128), Vector3(0.055, 2.068, 0.1), 0.014, 0.014), 0.02)
	d = _smin(d, _cone(q, Vector3(0.048, 2.012, 0.108), Vector3(0.072, 2.03, 0.06), 0.013, 0.012), 0.022)
	d = _smin(d, _cone(p, Vector3(0, 2.05, 0.135), Vector3(0, 2.008, 0.147), 0.008, 0.011), 0.014)
	d = _cut(d, _blob(q, Vector3(0.032, 2.042, 0.138), Vector3(0.02, 0.0175, 0.032)), 0.012)
	d = _cut(d, _blob(q, Vector3(0.058, 1.985, 0.11), Vector3(0.018, 0.035, 0.03)), 0.03)
	# The jaw hangs a little too low.
	var jaw := _cone(q, Vector3(0.056, 1.985, 0.045), Vector3(0.022, 1.892, 0.118), 0.017, 0.015)
	jaw = _smin(jaw, _cone(p, Vector3(-0.02, 1.888, 0.12), Vector3(0.02, 1.888, 0.12), 0.017, 0.017), 0.015)
	d = _smin(d, jaw, 0.022)
	d = _cut(d, _blob(p, Vector3(0, 1.938, 0.135), Vector3(0.03, 0.034, 0.05)), 0.01)
	# Two torn facial plates, asymmetric brow slits, open throat.
	var skew := p.y+0.115*p.x
	var crown := _blob(Vector3(q.x,skew,p.z),Vector3(0.039,2.083,0.068),Vector3(0.063,0.108,0.099))
	var fluting := sin(atan2(p.x,p.z-0.056)*19+skew*17)
	crown += 0.0037*fluting*smoothstep(2.067,2.145,skew)
	d = _smin(d,_blob(p,Vector3(0,2.126,0.036),Vector3(0.088,0.086,0.099)),0.016)
	d = _smin(d,crown,0.016)
	# A diagonal comb of hollow auditory slits below the temple.
	for n in 3:
		var slash := _cone(q,Vector3(0.061,2.013-n*0.014,0.129),Vector3(0.104,2.042-n*0.011,0.08),0.005,0.008)
		d = _cut(d,slash,0.004)
	var seam := absf(p.x+0.011*sin((p.y-2.06)*31.0))
	d = _cut(d,maxf(seam-0.008-0.053*maxf(0,p.y-2.09),0.102-p.z),0.009)
	var eye := _blob(Vector3(q.x,skew-0.23*q.x,p.z),Vector3(0.052,2.041,0.153),Vector3(0.046,0.014,0.037))
	d = _cut(d,eye,0.006)
	var mouth := _blob(Vector3(q.x,skew,p.z),Vector3(0,1.959,0.148),Vector3(0.049,0.082,0.085))
	d = _cut(d,mouth,0.009)
	for j in 4:
		var u := j/3.0
		d = _smin(d,_cone(q,Vector3(0.048+0.021*u,2.01+0.011*u,0.115-0.035*u),Vector3(0.027+0.009*u,1.89-0.035*u,0.123-0.031*u),0.009,0.005),0.005)
		d = _smin(d,_cone(q,Vector3(0.008+0.011*u,2.034-0.029*u,0.119),Vector3(0.006+0.013*u,1.995-0.042*u+0.006*sin(j*7),0.147),0.009,0.003),0.003)
	return d


func _hand(q: Vector3) -> float:
	var w := Vector3(0.64, 0.938, 0.01)
	var d := _cone(q, w, Vector3(0.675, 0.86, 0.018), 0.019, 0.026)
	for f in 4:
		var s := (f - 1.5) * 0.019
		var root := Vector3(0.682, 0.85, 0.018 + s)
		var mid := root + Vector3(0.032, -0.085, 0.006 + s * 0.35)
		var tip := mid + Vector3(0.016, -0.085 + 0.008 * absf(f - 1.5), 0.02 + s * 0.2)
		d = _smin(d, _cone(q, root, mid, 0.0105, 0.0085), 0.01)
		d = _smin(d, _cone(q, mid, tip, 0.0095, 0.0055), 0.005)
	var thumb := Vector3(0.665, 0.885, 0.045)
	d = _smin(d, _cone(q, Vector3(0.655, 0.91, 0.025), thumb, 0.013, 0.011), 0.012)
	return _smin(d, _cone(q, thumb, Vector3(0.682, 0.81, 0.075), 0.0105, 0.006), 0.006)


## Helmet, padded jacket, trousers, boots. Only ever seen on screens.
func _courier(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	var d := _blob(p, Vector3(0, 1.66, 0.01), Vector3(0.135, 0.15, 0.155))
	d = _cut(d, _blob(p, Vector3(0, 1.665, 0.15), Vector3(0.1, 0.045, 0.06)), 0.01)
	d = _smin(d, _cone(p, Vector3(0, 1.4, 0), Vector3(0, 1.54, 0), 0.08, 0.07), 0.02)
	var torso := _blob(p, Vector3(0, 1.24, 0), Vector3(0.21, 0.27, 0.15))
	torso -= 0.006 * sin(p.y * 70.0) * smoothstep(0.98, 1.05, p.y)
	d = _smin(d, torso, 0.04)
	d = _smin(d, _cone(q, Vector3(0.05, 1.39, 0), Vector3(0.19, 1.39, 0), 0.085, 0.075), 0.05)
	d = _smin(d, _cone(q, Vector3(0.19, 1.4, 0), Vector3(0.35, 1.16, 0), 0.075, 0.06), 0.03)
	d = _smin(d, _cone(q, Vector3(0.35, 1.16, 0), Vector3(0.49, 0.95, 0.02), 0.06, 0.05), 0.02)
	d = _smin(d, _cone(q, Vector3(0.49, 0.95, 0.02), Vector3(0.54, 0.85, 0.03), 0.045, 0.035), 0.01)
	d = _smin(d, _blob(p, Vector3(0, 0.95, 0), Vector3(0.16, 0.11, 0.12)), 0.05)
	d = _smin(d, _cone(q, Vector3(0.095, 0.92, 0), Vector3(0.12, 0.5, 0.01), 0.088, 0.066), 0.03)
	d = _smin(d, _cone(q, Vector3(0.12, 0.5, 0.01), Vector3(0.13, 0.13, 0), 0.066, 0.056), 0.02)
	d = _smin(d, _cone(q, Vector3(0.13, 0.05, -0.05), Vector3(0.14, 0.045, 0.13), 0.052, 0.047), 0.02)
	return d


# --- Surface nets over a sparse field, plus automatic bone weights ----------

func _bake(name: String, layout: Dictionary, lo: Vector3, hi: Vector3, step: float, sdf: Callable) -> void:
	var start := Time.get_ticks_msec()
	var n := Vector3i(((hi - lo) / step / BLOCK).ceil()) * BLOCK
	var field := PackedFloat32Array()
	field.resize(n.x * n.y * n.z)
	var sy := n.x
	var sz := n.x * n.y
	var reach := step * BLOCK * 0.87 + 0.035
	for bz in n.z / BLOCK:
		for by in n.y / BLOCK:
			for bx in n.x / BLOCK:
				var at := Vector3i(bx, by, bz) * BLOCK
				var mid: float = sdf.call(lo + (Vector3(at) + Vector3.ONE * (BLOCK - 1) * 0.5) * step)
				var near := absf(mid) < reach
				for z in BLOCK:
					for y in BLOCK:
						for x in BLOCK:
							var c := at + Vector3i(x, y, z)
							field[c.x + c.y * sy + c.z * sz] = sdf.call(lo + Vector3(c) * step) if near else mid
	var stride := Vector3i(1, sy, sz)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var cell := {}
	var e := step * 0.7
	for z in n.z - 1:
		for y in n.y - 1:
			var row := y * sy + z * sz
			for x in n.x - 1:
				var base := x + row
				var f := field[base]
				if absf(f) > step * 2.5:
					continue
				var sum := Vector3.ZERO
				var count := 0
				for axis in 3:
					var u := (axis + 1) % 3
					var v := (axis + 2) % 3
					for c in 4:
						var o := Vector3i.ZERO
						o[u] = c & 1
						o[v] = c >> 1
						var i0 := base + o.x + o.y * sy + o.z * sz
						var a := field[i0]
						var b := field[i0 + stride[axis]]
						if (a < 0.0) != (b < 0.0):
							var point := Vector3(o)
							point[axis] += a / (a - b)
							sum += point
							count += 1
				if count == 0:
					continue
				var pos := lo + (Vector3(x, y, z) + sum / count) * step
				var normal := Vector3(
					sdf.call(pos + Vector3(e, 0, 0)) - sdf.call(pos - Vector3(e, 0, 0)),
					sdf.call(pos + Vector3(0, e, 0)) - sdf.call(pos - Vector3(0, e, 0)),
					sdf.call(pos + Vector3(0, 0, e)) - sdf.call(pos - Vector3(0, 0, e))).normalized()
				cell[base] = verts.size()
				verts.append(pos)
				norms.append(normal)
				uv.append(Vector2(pos.x, pos.y))
				uv2.append(Vector2(pos.z, clampf(float(sdf.call(pos + normal * 0.03)) / 0.03, 0.0, 1.0)))
	for base: int in cell:
		for axis in 3:
			if (field[base] < 0.0) == (field[base + stride[axis]] < 0.0):
				continue
			var du := stride[(axis + 1) % 3]
			var dv := stride[(axis + 2) % 3]
			var quad := [cell.get(base - du - dv), cell.get(base - dv), cell[base], cell.get(base - du)]
			if quad.has(null):
				continue
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: int = quad[t[0]]
				var b: int = quad[t[1]]
				var c: int = quad[t[2]]
				if (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(norms[a] + norms[b] + norms[c]) > 0.0:
					index.append_array([a, c, b])
				else:
					index.append_array([a, b, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = index
	_add_weights(arrays, Layout.bones(layout))
	var mesh := ArrayMesh.new()
	if name=="entity":
		var reducer := ImporterMesh.new()
		reducer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		reducer.generate_lods(35,60,[])
		var levels := {}
		for level in mini(reducer.get_surface_lod_count(0),5):
			var ids := reducer.get_surface_lod_indices(0,level)
			print("detail ",level," triangles ",ids.size()/3)
			levels[reducer.get_surface_lod_size(0,level)] = ids
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels)
	else:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var err := ResourceSaver.save(mesh, "res://assets/meshes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("rig %s %s verts=%d tris=%d %.1fs" % [name, error_string(err), verts.size(), index.size() / 3, (Time.get_ticks_msec() - start) / 1000.0])


func _add_weights(arrays: Array, bones: Array) -> void:
	var ids := PackedInt32Array()
	var weights := PackedFloat32Array()
	var jaw := -1
	var head := -1
	for i in bones.size():
		if bones[i][0] == "jaw":
			jaw = i
		elif bones[i][0] == "head":
			head = i
	var pivot: Vector3 = bones[jaw][2]
	for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var best := []
		for i in bones.size():
			if i == jaw:
				continue
			var side: String = bones[i][0].right(2)
			if (side == "_l" and p.x < -0.004) or (side == "_r" and p.x > 0.004):
				continue
			var d := maxf(_cone(p, bones[i][2], bones[i][3], bones[i][4], bones[i][4]), 0.0) + 0.012
			best.append([1.0 / pow(d, 4.0), i])
		best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		# The chin follows the jaw bone.
		var chin := smoothstep(0.0, 0.03, pivot.y - 0.045 - p.y) * smoothstep(0.03, 0.06, p.z) * smoothstep(0.14, 0.1, pivot.y - p.y)
		if best[0][1] == head and chin > 0.0:
			best = [[1.0 - chin, head], [chin, jaw]]
		var total := 0.0
		for k in 4:
			total += best[k][0] if k < best.size() else 0.0
		for k in 4:
			ids.append(best[k][1] if k < best.size() else 0)
			weights.append(best[k][0] / total if k < best.size() else 0.0)
	arrays[Mesh.ARRAY_BONES] = ids
	arrays[Mesh.ARRAY_WEIGHTS] = weights
