@tool
class_name Kit
extends RefCounted
## Shared materials plus small helpers for colliders, zones and signs.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_INTERACT := 4
## Visual layer seen by security cameras and photographs, not by the player.
const VISUAL_HELD := 1 << 2
const VISUAL_CCTV := 1 << 10
## The entity when only cameras can see it.
const VISUAL_GHOST := 1 << 11

static var _cache: Dictionary[String, Material] = {}


static func wall() -> ShaderMaterial:
	return _shader("wall", "wall")


static func floor_tile() -> ShaderMaterial:
	return _shader("floor", "terrazzo")


static func concrete() -> ShaderMaterial:
	return _shader("concrete", "concrete", {"boards": 0.62})


static func wallpaper() -> ShaderMaterial:
	return _shader("wallpaper", "wall", {
		"upper_color": Color(0.36, 0.3, 0.2), "lower_color": Color(0.2, 0.115, 0.06), "dado_height": 0.85, "decay": 0.75})


static func parquet() -> ShaderMaterial:
	return _shader("parquet", "wood", {"base_color": Color(0.2, 0.115, 0.06), "planks": 0.09, "wear": 0.7})


static func steel() -> ShaderMaterial:
	return _shader("steel", "metal", {"base_color": Color(0.46, 0.46, 0.45), "rust": 0.02, "metallic_amount": 0.85})


static func dark_steel() -> ShaderMaterial:
	return _shader("dark_steel", "metal", {
		"base_color": Color(0.2, 0.195, 0.19), "rust": 0.1, "metallic_amount": 0.7, "roughness_base": 0.42})


static func painted(color: Color, rust := 0.2) -> ShaderMaterial:
	return _shader("painted_%s_%.2f" % [color.to_html(), rust], "metal", {
		"base_color": color, "rust": rust, "metallic_amount": 0.0, "roughness_base": 0.45, "brushed": 0.1})


static func wood(color: Color, offset := 0.0, wear := 0.3) -> ShaderMaterial:
	return _shader("wood_%s_%.2f" % [color.to_html(), offset], "wood", {"base_color": color, "offset": offset, "wear": wear})


static func plain(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var key := "plain_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		_cache[key] = m
	return _cache[key]


static func brass() -> StandardMaterial3D:
	return plain(Color(0.52, 0.38, 0.17), 0.36, 0.8)


static func cardboard() -> ShaderMaterial:
	return _shader("cardboard", "metal", {
		"base_color": Color(0.33, 0.22, 0.12), "rust": 0.06, "metallic_amount": 0.0, "roughness_base": 0.82, "brushed": 0.25})


## Not cached: emissive parts are animated individually.
static func emissive(color: Color, energy: float, albedo := Color(0.05, 0.05, 0.05)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.4
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func set_decay(value: float) -> void:
	for mat: ShaderMaterial in [wall(), floor_tile(), concrete()]:
		mat.set_shader_parameter(&"decay", value)


static func _shader(key: String, shader: String, params := {}) -> ShaderMaterial:
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		m.set_shader_parameter(&"noise_tex", load("res://assets/textures/surface_noise.res"))
		if shader in ["metal","concrete","wall","wood"]:
			m.set_shader_parameter("patina",load("res://assets/textures/patina.png"))
		if shader == "terrazzo":
			m.set_shader_parameter(&"chip_tex", load("res://assets/textures/terrazzo.res"))
		for p: String in params:
			m.set_shader_parameter(p, params[p])
		_cache[key] = m
	return _cache[key] as ShaderMaterial


# --- Node helpers -----------------------------------------------------------

static func static_body(parent: Node, node_name: String, surface := "tile") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.set_meta(&"surface", surface)
	parent.add_child(body)
	return body


static func collider(body: CollisionObject3D, center: Vector3, size: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = center
	body.add_child(node)
	return node


static func zone(parent: Node, node_name: String, center: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.name = node_name
	area.collision_layer = 0
	area.collision_mask = LAYER_PLAYER
	area.position = center
	parent.add_child(area)
	collider(area, Vector3.ZERO, size)
	return area


static func label(parent: Node, text: String, pos: Vector3, height: float, color: Color, shaded := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = height / 70.0
	l.modulate = color
	l.shaded = shaded
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = pos
	parent.add_child(l)
	return l


# --- Shared props -----------------------------------------------------------

## A taped cardboard box standing on the origin.
static func build_parcel(b: MeshBatch) -> void:
	b.box(cardboard(), Vector3(0, 0.12, 0), Vector3(0.34, 0.24, 0.26), 0.006)
	b.box(plain(Color(0.45, 0.36, 0.2), 0.3), Vector3(0, 0.1215, 0), Vector3(0.344, 0.24, 0.05), 0.006)
	b.box(plain(Color(0.66, 0.65, 0.6), 0.7), Vector3(0.07, 0.2405, 0.07), Vector3(0.12, 0.003, 0.08))
	for i in 3:
		b.box(plain(Color(0.05, 0.05, 0.05), 0.8), Vector3(0.06, 0.2425, 0.05 + i * 0.016), Vector3(0.085 - i * 0.02, 0.001, 0.005))


## Insulated delivery bag, the kind worn on the back.
static func build_courier_bag(b: MeshBatch) -> void:
	var cloth := painted(Color(0.15, 0.045, 0.025), 0.35)
	b.box(cloth, Vector3(0, 0.2, 0), Vector3(0.42, 0.4, 0.4), 0.03)
	b.box(plain(Color(0.4, 0.4, 0.36), 0.6), Vector3(0, 0.24, 0), Vector3(0.426, 0.035, 0.406), 0.01)
	b.box(cloth, Vector3(0.03, 0.43, 0.06), Vector3(0.42, 0.03, 0.38), 0.012, Basis(Vector3.RIGHT, -0.28))
	for s: float in [-0.12, 0.12]:
		b.box(plain(Color(0.02, 0.02, 0.02), 0.9), Vector3(s, 0.22, -0.215), Vector3(0.05, 0.34, 0.025), 0.008)
