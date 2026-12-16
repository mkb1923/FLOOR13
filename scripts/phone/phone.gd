class_name Phone
extends Node3D
## The courier's phone: a real object in the hand with a rendered screen.
## Holds delivery data, messages and notes, so everything the player learned
## survives in one place and can be saved with a checkpoint.

signal tapped
signal notified(sender: String, text: String)
signal hint_requested(key: String)

enum Page { DELIVERY, MESSAGES, NOTES, PHOTO, CAMERA, CALL }

const SCREEN := Vector2i(400, 820)
const LOWERED := Vector3(0.2, -0.62, -0.4)
const RAISED := Vector3(0.098, -0.02, -0.25)
const PAPER := Color(0.055, 0.06, 0.07)
const INK := Color(0.86, 0.88, 0.9)
const FAINT := Color(0.5, 0.54, 0.6)
const ACCENT := Color(0.95, 0.55, 0.16)

## Off on the title screen and while the story takes the phone away.
var enabled := true
var raised := false
var page := Page.DELIVERY
var time := "03:08"
var reception := 3
var battery := 65
var delivery: Dictionary = {}
var messages: Array[Dictionary] = []
var notes: Array[String] = []
var photo: Texture2D
var photo_caption := ""
var camera: CctvCamera

var _viewport: SubViewport
var _body: Node3D
var _root: VBoxContainer
var _status: Label
var _signal: Label
var _content: VBoxContainer
var _scroll := ScrollContainer.new()
var _tabs: Array[Label] = []
var _light: SpotLight3D
var _parcel: Node3D
var _static: ColorRect
var _tween: Tween


func _ready() -> void:
	_body = Node3D.new()
	_body.position = LOWERED
	add_child(_body)
	var b := MeshBatch.new()
	b.box(Kit.plain(Color(0.02, 0.02, 0.022), 0.3), Vector3.ZERO, Vector3(0.112, 0.226, 0.011), 0.005)
	b.box(Kit.plain(Color(0.12, 0.12, 0.13), 0.3, 0.8), Vector3(0.0565, 0.04, 0), Vector3(0.0015, 0.024, 0.004))
	# A gloved thumb and fingers keep it from floating.
	var glove := Kit.plain(Color(0.03, 0.031, 0.034), 0.9)
	b.cylinder(glove, Vector3(0.072, -0.1, 0.012), Vector3(0.05, -0.052, 0.014), 0.013, 0.01)
	b.sphere(glove, Vector3(0.05, -0.052, 0.014), 0.0105)
	for i in 4:
		b.cylinder(glove, Vector3(0.055, -0.078 + i * 0.025, -0.016), Vector3(-0.056, -0.07 + i * 0.026, -0.014), 0.01, 0.009)
	b.sphere(glove, Vector3(0.062, -0.1, -0.022), 0.045, Vector3(0.8, 1.3, 0.6))
	b.cylinder(glove, Vector3(0.07, -0.13, -0.02), Vector3(0.14, -0.32, 0.03), 0.034, 0.045)
	b.commit(_body, "Case", false)
	_viewport = SubViewport.new()
	_viewport.size = SCREEN
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_build_screen()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.103, 0.211)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _viewport.get_texture()
	mat.albedo_color = Color(0.9, 0.9, 0.9)
	var face := MeshInstance3D.new()
	face.mesh = quad
	face.material_override = mat
	face.position.z = 0.0062
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(face)
	_light = SpotLight3D.new()
	_light.position = Vector3(0.16, -0.12, 0.05)
	_light.light_color = Color(0.93, 0.96, 1.0)
	_light.light_energy = 2.9
	_light.spot_range = 15.0
	_light.spot_angle = 30.0
	_light.spot_angle_attenuation = 0.65
	_light.shadow_enabled = true
	_light.shadow_bias = 0.03
	_light.light_volumetric_fog_energy = 0.5
	_light.visible = false
	add_child(_light)
	_parcel = Node3D.new()
	_parcel.position = Vector3(-0.29, -0.48, -0.5)
	_parcel.rotation_degrees = Vector3(8, 24, 4)
	_parcel.scale = Vector3.ONE * 0.8
	add_child(_parcel)
	# The beam leaves from beside the hand and must not light it.
	_light.light_cull_mask = 1
	Kit.build_parcel(b)
	b.commit(_parcel, "Parcel", false)
	for holder: Node3D in [_body, _parcel]:
		for mesh in holder.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).layers = Kit.VISUAL_HELD
	_parcel.visible = false
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if raised and page!=Page.CAMERA and event.is_action_pressed("next_page"):
		open_page(((mini(page,2)+1)%3) as Page)
	elif event.is_action_pressed(&"phone"):
		set_raised(not raised)
	elif event.is_action_pressed(&"flashlight"):
		set_flashlight(not _light.visible)
	elif raised and page != Page.CAMERA and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by(330 if event.physical_keycode == KEY_PAGEDOWN else -330)
			return
		var digit: int = (event as InputEventKey).physical_keycode - KEY_1
		if digit >= 0 and digit < 3 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			open_page(digit as Page)
	elif raised and page != Page.CAMERA and event is InputEventMouseButton and event.pressed:
		if event.shift_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			_scroll_by(145 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -145)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			open_page(((mini(page, 2) + 1) % 3) as Page)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			open_page(((mini(page, 2) + 2) % 3) as Page)


func _scroll_by(pixels: int) -> void:
	_scroll.scroll_vertical += pixels
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(_delta: float) -> void:
	if page == Page.CAMERA and raised and camera:
		camera.camera.global_transform = get_parent_node_3d().global_transform
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Use --------------------------------------------------------------------

func set_raised(on: bool) -> void:
	if raised == on:
		return
	raised = on
	if camera and page == Page.CAMERA:
		camera.viewers = int(on)
	if on:
		refresh()
	Audio.play("phone_tick", -14.0)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_body, "position", RAISED if on else LOWERED, 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func open_page(p: Page) -> void:
	if raised: tapped.emit()
	if camera:
		camera.viewers = 1 if raised and p == Page.CAMERA else 0
	page = p
	refresh()


func set_flashlight(on: bool) -> void:
	if _light.visible != on:
		_light.visible = on
		Audio.play("phone_tick", -10.0, 0.8)


func has_flashlight() -> bool:
	return _light.visible


var handling: Tween
func handle_item() -> void:
	if handling: handling.kill()
	handling = create_tween()
	handling.tween_property(self,"rotation:z",0.12*float(Settings.values.motion),0.13)
	handling.tween_property(self,"rotation:z",0.0,0.24)

func set_parcel(on: bool) -> void:
	if on and not _parcel.visible and Settings.values.motion>0:
		var rest := Vector3(-0.29,-0.48,-0.5)
		_parcel.position = rest+Vector3(0.09,-0.33,0.1)
		var pickup := create_tween()
		pickup.tween_property(_parcel,"position",rest,0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_parcel.visible = on


func has_parcel() -> bool:
	return _parcel.visible


func shake_parcel(time_s: float) -> void:
	var home := _parcel.position
	var t := create_tween()
	for i in int(time_s / 0.04):
		t.tween_property(_parcel, "position", home + Vector3(randf_range(-0.006, 0.006), randf_range(-0.006, 0.006), 0), 0.04)
	t.tween_property(_parcel, "position", home, 0.05)


## A few seconds of failure. Nothing stored on the phone is ever lost.
func glitch(time_s: float) -> void:
	_static.visible = true
	refresh()
	await get_tree().create_timer(time_s, false).timeout
	_static.visible = false
	refresh()


# --- Contents ---------------------------------------------------------------

func set_delivery(address: String, status: String, note := "PHONE_NOTE", reward := "PHONE_REWARD") -> void:
	delivery = {"address": address, "status": status, "note": note, "reward": reward}
	refresh()


func set_status(status: String) -> void:
	if delivery:
		delivery.status = status
		refresh()


func clear_delivery() -> void:
	delivery = {}
	refresh()


## `sender` is a speaker key; SPK_ME puts the bubble on the right.
func add_message(sender: String, text: String, quiet := false) -> void:
	messages.append({"from": sender, "key": text, "time": time})
	if sender != "SPK_ME" and incoming.is_empty():
		buzz()
		if not quiet:
			notified.emit(sender, text)
	if page < Page.PHOTO:
		page = Page.MESSAGES
	refresh()


func add_note(id: String) -> void:
	if id not in notes:
		notes.append(id)
		Audio.play("phone_tick", -8.0, 1.2)
		notified.emit("PHONE_NOTE_SAVED", id + "_TITLE")
		if page < Page.PHOTO:
			page = Page.NOTES
		refresh()


func show_photo(texture: Texture2D, caption: String) -> void:
	photo = texture
	photo_caption = caption
	open_page(Page.PHOTO)


var incoming:=""
var silent:=false
func buzz() -> void:
	if silent:return
	Audio.play("phone_buzz", -15.0)


func save() -> Dictionary:
	return {"messages": messages.duplicate(true), "notes": notes.duplicate(), "delivery": delivery.duplicate(),
		"time": time, "reception": reception, "parcel": has_parcel(), "flashlight": has_flashlight()}


func restore(data: Dictionary) -> void:
	messages.assign(data.get("messages", []))
	notes.assign(data.get("notes", []))
	delivery = data.get("delivery", {})
	time = data.get("time", time)
	reception = data.get("reception", reception)
	set_parcel(data.get("parcel", false))
	_light.visible = data.get("flashlight", false)
	refresh()


# --- Screen -----------------------------------------------------------------

func _build_screen() -> void:
	var back := ColorRect.new()
	back.color = PAPER
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewport.add_child(back)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	_viewport.add_child(margin)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 14)
	margin.add_child(_root)
	var bar := HBoxContainer.new()
	_root.add_child(bar)
	_status = _label("", 26, INK)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_status)
	_signal = _label("", 19, FAINT)
	bar.add_child(_signal)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 16)
	_root.add_child(tabs)
	for t: String in ["PHONE_TAB_1", "PHONE_TAB_2", "PHONE_TAB_3"]:
		var l := _label(t, 19, FAINT)
		tabs.add_child(l)
		_tabs.append(l)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.1)
	line.custom_minimum_size.y = 2
	_root.add_child(line)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.clip_contents = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.add_child(_scroll)
	_scroll.add_child(_content)
	_static = ColorRect.new()
	_static.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/film.gdshader")
	_static.material = mat
	_static.color = Color(0.4, 0.45, 0.5)
	_static.visible = false
	_viewport.add_child(_static)


func update_status() -> void:
	_status.text = time+"   "+str(battery)+"%"
	_status.add_theme_color_override("font_color",ACCENT if battery<=10 else INK)
	if raised:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


var generation:=0
func refresh() -> void:
	generation+=1
	if not _content:
		return
	update_status()
	_signal.text = "PHONE_NO_SIGNAL" if reception <= 0 else "▂▄▆".left(reception)
	for i in 3:
		_tabs[i].add_theme_color_override("font_color", ACCENT if i == page else FAINT)
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	if page in [Page.MESSAGES, Page.NOTES]:
		_scroll_latest()
	match page:
		Page.DELIVERY: _draw_delivery()
		Page.MESSAGES: _draw_messages()
		Page.NOTES: _draw_notes()
		Page.PHOTO: _draw_picture(photo, photo_caption)
		Page.CAMERA: _draw_picture(camera.texture() if camera else null, "PHONE_CAMERA")
		Page.CALL:
			_add("PHONE_CALL", 22, FAINT)
			_add("PHONE_CALL_NAME", 34, INK)
			_add("555 0113", 30, ACCENT)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _scroll_latest() -> void:
	var expected := generation
	await get_tree().process_frame
	if generation == expected and is_inside_tree() and not is_queued_for_deletion():
		_scroll_by(100000)


func _draw_delivery() -> void:
	if not delivery:
		_add("PHONE_EMPTY", 24, FAINT)
		return
	for row: Array in [["PHONE_CUSTOMER", "PHONE_ANONYMOUS"], ["PHONE_ADDRESS", delivery.address], ["PHONE_REWARD_LABEL", delivery.reward], ["PHONE_NOTE_LABEL", delivery.note]]:
		if row[1]:
			_add(row[0], 18, FAINT)
			_add(row[1], 25, INK)
	_add(delivery.status, 22, ACCENT)


func _draw_messages() -> void:
	if incoming!="":
		_add(incoming,34,INK)
		_add("P9_INCOMING",26,ACCENT)
	if messages.is_empty():
		_add("PHONE_NO_MESSAGES", 24, FAINT)
	var shown := messages
	var sender := ""
	for m in shown:
		var mine: bool = m.from == "SPK_ME"
		if m.from != sender:
			var head := _add(m.from, 17, FAINT)
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mine else HORIZONTAL_ALIGNMENT_LEFT
			sender = m.from
		var l := _add(m.key, 23, INK)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.2, 0.26) if mine else Color(0.13, 0.135, 0.15)
		box.set_corner_radius_all(12)
		box.set_content_margin_all(12)
		l.add_theme_stylebox_override("normal", box)
		l.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
		l.custom_minimum_size.x = 285


func _draw_notes() -> void:
	if notes.is_empty():
		_add("PHONE_NO_NOTES", 24, FAINT)
	for id in notes:
		_add(id + "_TITLE", 22, ACCENT)
		_add(id + "_TEXT", 20, INK)


func _draw_picture(texture: Texture2D, caption: String) -> void:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = Vector2(356, 460)
	_content.add_child(r)
	_add(caption, 22, INK)


func _add(text: String, size: int, color: Color) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 350
	_content.add_child(l)
	return l


func _label(text: String, size: int, color: Color) -> Label:
	return UiKit.label(text, size, color, 0)
