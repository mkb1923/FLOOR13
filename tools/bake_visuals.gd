extends SceneTree
## Regenerates the procedural textures and meshes in res://assets.
## Run: godot --headless --path . -s tools/bake_visuals.gd

const SIZE := 1024


func _init() -> void:
	_bake_surface_noise()
	_bake_terrazzo()
	_save_mesh("shoe", Vector3(-0.07, -0.02, -0.17), Vector3(0.07, 0.15, 0.17), 0.009, _shoe_sdf)
	quit()


func _noise(type: int, frequency: float, seed_value: int, octaves := 5) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = type as FastNoiseLite.NoiseType
	n.frequency = frequency
	n.seed = seed_value
	n.fractal_octaves = octaves
	return n


func _channel(n: FastNoiseLite) -> PackedByteArray:
	var img := n.get_seamless_image(SIZE, SIZE)
	img.convert(Image.FORMAT_L8)
	return img.get_data()


func _save_texture(name: String, r: PackedByteArray, g: PackedByteArray, b: PackedByteArray, a: PackedByteArray) -> void:
	var out := PackedByteArray()
	out.resize(SIZE * SIZE * 4)
	for i in SIZE * SIZE:
		out[i * 4] = r[i]
		out[i * 4 + 1] = g[i]
		out[i * 4 + 2] = b[i]
		out[i * 4 + 3] = a[i]
	var img := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, out)
	img.generate_mipmaps()
	var err := ResourceSaver.save(ImageTexture.create_from_image(img), "res://assets/textures/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("texture ", name, " ", error_string(err))


## R broad fbm, G fine grain, B crack distance (0 = on the crack), A blotches.
func _bake_surface_noise() -> void:
	var crack := _noise(FastNoiseLite.TYPE_CELLULAR, 0.008, 31)
	crack.fractal_type = FastNoiseLite.FRACTAL_NONE
	crack.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	crack.domain_warp_enabled = true
	crack.domain_warp_amplitude = 45.0
	crack.domain_warp_frequency = 0.012
	_save_texture("surface_noise",
		_channel(_noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.006, 7, 6)),
		_channel(_noise(FastNoiseLite.TYPE_SIMPLEX, 0.06, 11, 4)),
		_channel(crack),
		_channel(_noise(FastNoiseLite.TYPE_PERLIN, 0.014, 23, 3)))


## R chip tone, G distance to chip edge, B second chip tone, A fine grain.
func _bake_terrazzo() -> void:
	var tone := _noise(FastNoiseLite.TYPE_CELLULAR, 0.035, 3)
	tone.fractal_type = FastNoiseLite.FRACTAL_NONE
	tone.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var edge := tone.duplicate() as FastNoiseLite
	edge.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var small := tone.duplicate() as FastNoiseLite
	small.frequency = 0.085
	small.seed = 9
	_save_texture("terrazzo", _channel(tone), _channel(edge), _channel(small),
		_channel(_noise(FastNoiseLite.TYPE_SIMPLEX, 0.12, 5, 3)))


# --- Signed distance meshes -------------------------------------------------

func _cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var h := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * h) - lerpf(ra, rb, h)


func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


func _shoe_sdf(p: Vector3) -> float:
	var d := _cone(p, Vector3(0, 0.035, -0.105), Vector3(0.006, 0.028, 0.105), 0.036, 0.036)
	d = _smin(d, _cone(p, Vector3(0, 0.07, -0.1), Vector3(0.002, 0.045, 0.05), 0.037, 0.034), 0.03)
	d = maxf(d, -_cone(p, Vector3(0, 0.1, -0.1), Vector3(0, 0.1, -0.035), 0.03, 0.024))
	return maxf(d, -p.y)


func _save_mesh(name: String, lo: Vector3, hi: Vector3, step: float, sdf: Callable) -> void:
	var n := Vector3i(((hi - lo) / step).ceil()) + Vector3i.ONE
	var field := PackedFloat32Array()
	field.resize(n.x * n.y * n.z)
	var i := 0
	for z in n.z:
		for y in n.y:
			for x in n.x:
				field[i] = sdf.call(lo + Vector3(x, y, z) * step)
				i += 1
	var stride := Vector3i(1, n.x, n.x * n.y)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var index := PackedInt32Array()
	var cell := {}
	for z in n.z - 1:
		for y in n.y - 1:
			for x in n.x - 1:
				var base := x + y * stride.y + z * stride.z
				var sum := Vector3.ZERO
				var count := 0
				for axis in 3:
					var u := (axis + 1) % 3
					var v := (axis + 2) % 3
					for c in 4:
						var o := Vector3i.ZERO
						o[u] = c & 1
						o[v] = c >> 1
						var i0 := base + o.x + o.y * stride.y + o.z * stride.z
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
				cell[base] = verts.size()
				verts.append(pos)
				var e := step * 0.6
				norms.append(Vector3(
					sdf.call(pos + Vector3(e, 0, 0)) - sdf.call(pos - Vector3(e, 0, 0)),
					sdf.call(pos + Vector3(0, e, 0)) - sdf.call(pos - Vector3(0, e, 0)),
					sdf.call(pos + Vector3(0, 0, e)) - sdf.call(pos - Vector3(0, 0, e))).normalized())
	for z in range(1, n.z - 1):
		for y in range(1, n.y - 1):
			for x in range(1, n.x - 1):
				var base := x + y * stride.y + z * stride.z
				for axis in 3:
					if (field[base] < 0.0) == (field[base + stride[axis]] < 0.0):
						continue
					var du := stride[(axis + 1) % 3]
					var dv := stride[(axis + 2) % 3]
					var quad := [cell.get(base - du - dv), cell.get(base - dv), cell.get(base), cell.get(base - du)]
					if quad.has(null):
						continue
					for t: Array in [[0, 1, 2], [0, 2, 3]]:
						var a: int = quad[t[0]]
						var b: int = quad[t[1]]
						var c: int = quad[t[2]]
						# Godot front faces are clockwise.
						if (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(norms[a]) > 0.0:
							index.append_array([a, c, b])
						else:
							index.append_array([a, b, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var err := ResourceSaver.save(mesh, "res://assets/meshes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("mesh ", name, " ", error_string(err), " tris=", index.size() / 3)
