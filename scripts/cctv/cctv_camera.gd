class_name CctvCamera
extends Node3D
## A security camera. Renders into its own small viewport a few times a second,
## and only while a screen is showing it. Couriers and the entity can be
## visible to cameras alone; `sees_entity` decides that per camera.

const FRAME_TIME := 1.0 / 12.0
const SIZE := Vector2i(320, 200)

var viewport: SubViewport
var camera: Camera3D
var sees_entity := false:
	set(value):
		sees_entity = value
		camera.set_cull_mask_value(12, value)
var viewers := 0:
	set(value):
		viewers = maxi(value, 0)
		set_process(viewers>0)
		if viewers == 0 and viewport:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_next = 0.0
			_pending.erase(self)

# FIFO distributes the six screens across frames, even after a stall.
static var _pending: Array[CctvCamera] = []
static var _frame := -1
var screens: Array[Node3D] = []
var updates := 0
static var _budget_frame := -1
static var _credit := 1.0
static var _debt := 0.0
var _profile := -1

func _fit_monitor() -> void:
	var q := int(Settings.values.quality)
	if q == _profile: return
	_profile = q
	viewport.size = [Vector2i(160,100),Vector2i(192,120),Vector2i(240,150),SIZE][q]
	_caption.add_theme_font_size_override("font_size",[10,11,13,16][q])
	_caption.position = Vector2(7,4)
	camera.far = 32.0
	viewport.mesh_lod_threshold = 3.0 if q<2 else 2.0
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.use_taa = false
	viewport.use_occlusion_culling = false

func _admit(delta: float) -> bool:
	var frame := Engine.get_process_frames()
	if _budget_frame != frame:
		_budget_frame = frame
		_debt = clampf(_debt+(0.075 if delta>0.024 else -0.016),0,1)
		var rate := float([42,45,48,54][Settings.values.quality])
		_credit = minf(1.95,_credit+delta*rate*(1.0-0.54*_debt))
	if screens.is_empty(): return true
	if _credit<1.0: return false
	_credit -= 1.0
	return true

func _exit_tree() -> void:
	_pending.erase(self)

func wanted() -> bool:
	if viewers <= 0:
		return false
	if screens.is_empty():
		return true
	var eye := get_viewport().get_camera_3d()
	if eye:
		for screen in screens:
			var offset := eye.global_position - screen.global_position
			if screen.is_visible_in_tree() and offset.length_squared() < 100.0 and offset.dot(screen.global_basis.z) > 0 and eye.is_position_in_frustum(screen.global_position):
				return true
	return false


var _next := 0.0
var _caption: Label

static var _env: Environment


static func create(parent: Node3D, caption: String, pos: Vector3, look: Vector3, fov := 78.0) -> CctvCamera:
	var c := CctvCamera.new()
	parent.add_child(c)
	c.set_process(false)
	c.position = pos
	c.viewport = SubViewport.new()
	c.viewport.size = SIZE
	c.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	c.viewport.positional_shadow_atlas_size = 0
	c.add_child(c.viewport)
	c.camera = Camera3D.new()
	c.camera.fov = fov
	c.camera.far = 42.0
	c.camera.cull_mask = 1 | Kit.VISUAL_CCTV
	c.camera.environment = _night_vision()
	c.viewport.add_child(c.camera)
	c.camera.look_at_from_position(c.global_position, parent.to_global(look))
	c._caption = UiKit.label("", 16, Color(0.9, 1.0, 0.95), 1)
	c._caption.position = Vector2(14, 10)
	c.viewport.add_child(c._caption)
	c.set_caption(caption)
	return c


func set_caption(text: String) -> void:
	_caption.text = text


func texture() -> ViewportTexture:
	return viewport.get_texture()


## One still picture, e.g. for the delivery photo. Null when nothing is drawn.
func snapshot() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	# Cut, do not glide: whatever was just placed must be where it belongs.
	camera.reset_physics_interpolation()
	await get_tree().physics_frame
	await get_tree().physics_frame
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in 3:
		await get_tree().process_frame
	var image := viewport.get_texture().get_image()
	return ImageTexture.create_from_image(image) if image and not image.is_empty() else null


func _process(delta: float) -> void:
	if not wanted():
		_pending.erase(self)
		if viewers > 0 and viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_next -= delta
	if _next > 0.0:
		return
	if not _pending.has(self):
		_pending.append(self)
	if _frame == Engine.get_process_frames() or _pending.front() != self:
		return
	if not _admit(delta): return
	if not screens.is_empty(): _fit_monitor()
	_frame = Engine.get_process_frames()
	_pending.pop_front()
	updates += 1
	_next = maxf(_next + (0.1 if Settings.values.quality == 0 else FRAME_TIME), 0.001)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


static func _night_vision() -> Environment:
	if not _env:
		_env = Environment.new()
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0.01, 0.012, 0.014)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.6, 0.65, 0.65)
		_env.ambient_light_energy = 0.38
		_env.tonemap_mode = Environment.TONE_MAPPER_AGX
		_env.tonemap_exposure = 1.5
	return _env
