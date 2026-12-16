class_name CctvScreen
extends Node3D
## One monitor face. Shows a camera, big text, interference, or nothing.

var camera: CctvCamera
var powered := false

var _mat := ShaderMaterial.new()
var _text: Label3D
var _glow: OmniLight3D
var _glitch: Tween


static func create(parent: Node3D, pos: Vector3, yaw_deg: float, size: Vector2, glow := 0.0) -> CctvScreen:
	var s := CctvScreen.new()
	parent.add_child(s)
	s.position = pos
	s.rotation_degrees.y = yaw_deg
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.layers = Kit.VISUAL_HELD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._mat.shader = load("res://shaders/cctv.gdshader")
	mi.material_override = s._mat
	s.add_child(mi)
	s._text = Kit.label(s, "", Vector3(0, 0, 0.004), size.y * 0.5, Color(0.9, 0.12, 0.08), false)
	if glow > 0.0:
		s._glow = OmniLight3D.new()
		s._glow.position = Vector3(0, 0, 0.45)
		s._glow.light_color = Color(0.62, 0.8, 0.76)
		s._glow.light_energy = glow
		s._glow.omni_range = 3.2
		s._glow.visible = false
		s.add_child(s._glow)
	return s


func show_camera(cam: CctvCamera, noise := 0.07) -> void:
	_release()
	camera = cam
	cam.screens.append(self)
	cam.viewers += 1
	_text.text = ""
	_mat.set_shader_parameter(&"feed", cam.texture())
	_mat.set_shader_parameter(&"noise_amount", noise)
	_set_power(true)


func show_static(noise := 1.0) -> void:
	_release()
	_text.text = ""
	_mat.set_shader_parameter(&"noise_amount", noise)
	_set_power(true)


func show_text(text: String) -> void:
	show_static(0.12)
	_mat.set_shader_parameter(&"feed", null)
	_text.text = text


func turn_off() -> void:
	_release()
	_text.text = ""
	_set_power(false)


## Interference that peaks and settles again.
func glitch(time := 0.5, rest := 0.07) -> void:
	if _glitch:
		_glitch.kill()
	var set_noise := func(v: float) -> void: _mat.set_shader_parameter(&"noise_amount", v)
	_glitch = create_tween()
	_glitch.tween_method(set_noise, 0.95, rest, time)


func _release() -> void:
	if _glitch:
		_glitch.kill()
	if camera:
		camera.screens.erase(self)
		camera.viewers -= 1
		camera = null


func _set_power(on: bool) -> void:
	powered = on
	_mat.set_shader_parameter(&"power", 1.0 if on else 0.0)
	if _glow:
		_glow.visible = on
