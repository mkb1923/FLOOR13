class_name Menus
extends CanvasLayer
## Warning, title, pause, settings, endings. Emits intent; Main decides.

signal start_pressed
signal continue_pressed
signal checkpoint_pressed
signal resume_pressed
signal title_pressed
signal quit_pressed

enum Screen { NONE, WARNING, TITLE, PAUSE, SETTINGS, ENDING, ENDINGS, CREDITS, EXTRA, BADGES, GUIDE }

var screen := Screen.NONE

var _screens: Dictionary[int, Control] = {}
var _return_to := Screen.TITLE
var cover: ColorRect
var opening: Tween
var _continue: Button
var _endings: Button
var _ending_body: VBoxContainer
var _ending_tween: Tween
var _list: VBoxContainer
var _awards: VBoxContainer


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_warning()
	_build_title()
	_build_pause()
	var credits := _screen(Screen.CREDITS, 0.92)
	credits.add_child(UiKit.label("FLOOR 13", 76, UiKit.BONE, 12))
	credits.add_child(UiKit.label("P3_ART", 30, UiKit.DIM))
	credits.add_child(UiKit.label("Godot Engine   /   Jolt Physics", 26, UiKit.DIM))
	credits.add_child(UiKit.button("UI_BACK", back))
	_build_settings()
	var extra := _screen(Screen.EXTRA,0.92)
	extra.add_child(UiKit.label("P4_EXTRA",45,UiKit.BONE,4))
	_choice(extra,"P4_INT","intensity",{0:"P4_MILD",1:"P9_NORMAL",2:"P4_HEAVY"})
	_slider(extra,"P4_AIR","volume_air",0,1)
	_slider(extra,"P4_PULSE","volume_pulse",0,1)
	_slider(extra,"P4_JUMP","volume_scare",0,1)
	_toggle(extra,"P4_STAMINA","meter")
	_slider(extra,"P4_PAD","pad_speed",0.5,5)
	_slider(extra,"P4_DEAD","deadzone",0.05,0.5)
	extra.add_child(UiKit.button("V5_SETTINGS",open.bind(Screen.GUIDE)))
	var g := _screen(Screen.GUIDE,0.93)
	g.add_child(UiKit.label("V5_SETTINGS",40,UiKit.BONE,4))
	_choice(g,"V5_GUIDE","guidance",{0:"V5_OFF",1:"V5_TASK",2:"V5_HELP"})
	_slider(g,"V5_ALPHA","goal_alpha",0.3,1.0)
	_slider(g,"V5_SCALE","goal_scale",0.75,1.3)
	_slider(g,"V5_SUB","sub_scale",0.8,1.35)
	_choice(g,"V5_LANG","dub",{0:"V5_AUTO",1:"Türkçe",2:"English"})
	_slider(g,"V5_ENTITY","volume_monster",0,1)
	_slider(g,"V5_SELF","volume_self",0,1)
	_slider(g,"V5_UI","volume_ui",0,1)
	g.add_child(UiKit.button("UI_BACK",back))
	extra.add_child(UiKit.button("UI_BACK",back))
	_build_ending()
	_build_endings()
	_awards = _screen(Screen.BADGES,0.93)
	open(Screen.NONE)


func open(which: Screen) -> void:
	screen = which
	if which==Screen.BADGES:
		_fill_awards()
	if which == Screen.TITLE:
		_continue.visible = not Progress.saved.is_empty()
		_endings.visible = not Progress.endings.is_empty()
	elif which == Screen.ENDINGS:
		_fill_endings()
	for key: int in _screens:
		_screens[key].visible = key == which
	if opening: opening.kill()
	if which != Screen.NONE:
		var panel := _screens[which]
		panel.modulate.a = 0.42
		opening = create_tween()
		opening.tween_property(panel,"modulate:a",1.0,0.55 if which==Screen.TITLE else 0.18)
		if which in [Screen.TITLE,Screen.ENDING]:
			var mat := panel.get_child(0).material as ShaderMaterial
			mat.set_shader_parameter("motion",float(Settings.values.motion))
			mat.set_shader_parameter("pulse",0.0 if Settings.values.reduce_flashing else 1.0)
		var first := _screens[which].find_next_valid_focus()
		if first:
			first.grab_focus()


## Returns true if the key press was used inside the menus.
func back() -> bool:
	if screen in [Screen.ENDINGS, Screen.CREDITS, Screen.BADGES]:
		open(Screen.TITLE)
		return true
	if screen==Screen.GUIDE:
		open(Screen.EXTRA)
		return true
	if screen==Screen.EXTRA:
		open(Screen.SETTINGS)
		return true
	if screen != Screen.SETTINGS:
		return false
	Settings.save()
	open(_return_to)
	return true


func _open_settings() -> void:
	_return_to = screen
	open(Screen.SETTINGS)


func _screen(which: Screen, shade: float) -> VBoxContainer:
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, shade)
	root.theme = UiKit.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screens[which] = root
	var margin := MarginContainer.new()
	root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 170)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	return column


func _gap(column: Control, height: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = height
	column.add_child(c)


func _build_title() -> void:
	var c := _screen(Screen.TITLE, 0.3)
	cover = _poster(Screen.TITLE)
	c.get_parent().offset_right = -950
	c.get_parent().add_theme_constant_override("margin_left",156)
	c.add_theme_constant_override("separation",9)
	c.add_child(UiKit.label("03   /   13     ──────     618",19,Color("c18b68"),3))
	_gap(c,46)
	_continue = UiKit.button("UI_CONTINUE", continue_pressed.emit)
	c.add_child(_continue)
	c.add_child(UiKit.button("UI_START", start_pressed.emit))
	_endings = UiKit.button("UI_ENDINGS", open.bind(Screen.ENDINGS))
	c.add_child(_endings)
	c.add_child(UiKit.button("P4_BADGES",open.bind(Screen.BADGES)))
	c.add_child(UiKit.button("P3_CREDITS", open.bind(Screen.CREDITS)))
	c.add_child(UiKit.button("UI_SETTINGS", _open_settings))
	c.add_child(UiKit.button("UI_EXIT", quit_pressed.emit))
	_gap(c, 60)
	c.add_child(UiKit.label("UI_HEADPHONES", 21, UiKit.DIM, 1))
	for child in c.get_children():
		if child is Button:
			var btn := child as Button
			btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			btn.custom_minimum_size = Vector2(478,64)
			btn.add_theme_font_override("font",UiKit.font(2))
			btn.add_theme_font_size_override("font_size",29)
			btn.add_theme_color_override("font_color",Color("aaa998"))
			btn.add_theme_color_override("font_focus_color",Color("fff5dc"))
			for state in ["normal","hover","focus","pressed"]:
				var style := StyleBoxFlat.new()
				style.bg_color = Color(0.49,0.18,0.08,0.16 if state!="normal" else 0.0)
				style.border_width_left = 3
				style.border_color = Color("cd5738") if state!="normal" else Color("393d37")
				style.content_margin_left = 24
				btn.add_theme_stylebox_override(state,style)

func _poster(which: Screen) -> ColorRect:
	var node := ColorRect.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cover.gdshader")
	mat.set_shader_parameter("poster",load("res://assets/cover.webp"))
	node.material = mat
	var parent := _screens[which]
	parent.add_child(node)
	parent.move_child(node,0)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node

func _build_pause() -> void:
	var c := _screen(Screen.PAUSE, 0.78)
	c.add_child(UiKit.label("UI_PAUSED", 58, UiKit.BONE, 12))
	_gap(c, 50)
	c.add_child(UiKit.button("UI_RESUME", resume_pressed.emit))
	c.add_child(UiKit.button("UI_CHECKPOINT", checkpoint_pressed.emit))
	c.add_child(UiKit.button("UI_RESTART", start_pressed.emit))
	c.add_child(UiKit.button("UI_SETTINGS", _open_settings))
	c.add_child(UiKit.button("UI_TITLE", title_pressed.emit))


func _build_warning() -> void:
	var c := _screen(Screen.WARNING, 0.96)
	c.add_child(UiKit.label("WARN_TITLE", 46, UiKit.BONE, 6))
	_gap(c, 24)
	var text := UiKit.label("WARN_TEXT", 27, UiKit.DIM, 0)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 1100
	c.add_child(text)
	_gap(c, 30)
	_toggle(c, "UI_REDUCE_FLASHING", "reduce_flashing")
	_gap(c, 30)
	c.add_child(UiKit.button("UI_UNDERSTOOD", func() -> void:
		Progress.mark_warned()
		Settings.save()
		open(Screen.TITLE)))


## Two beats: the ending itself, then the closing line with the buttons.
func _build_ending() -> void:
	_ending_body = _screen(Screen.ENDING, 1.0)
	_poster(Screen.ENDING)


func show_ending(id: String) -> void:
	var c := _ending_body
	for child in c.get_children():
		c.remove_child(child)
		child.queue_free()
	var number := Progress.ENDINGS.find(id) + 1
	(_screens[Screen.ENDING].get_child(0).material as ShaderMaterial).set_shader_parameter("ending",float(number))
	var parts: Array[Control] = [
		UiKit.label((tr("END_LABEL") % number)+"     ·     "+tr("S8_TRUE" if number==2 else "S8_FALSE"), 23, UiKit.RED, 3), UiKit.label("END_%d_NAME" % number, 74, UiKit.BONE, 10),
		UiKit.label("END_%d_TEXT" % number, 34, UiKit.DIM, 1), UiKit.label("S7_LAST_"+str(number),29,UiKit.BONE,1), UiKit.label("END_TAGLINE", 27, UiKit.DIM, 1)]
	if Progress.records.has(id):
		var r: Dictionary = Progress.records[id]
		var diff := tr(["P3_STORY","P3_NORMAL","P3_HARD"][r.difficulty])
		var torch := ("%d%%" % int(r.charge)) if r.torch else "—"
		parts.append(UiKit.label(tr("P4_RESULT") % [int(r.elapsed/60),int(r.elapsed)%60,diff,r.deaths,r.encounters,r.clues,int(r.phone),torch,Progress.endings.size(),Progress.badges.size()],22,UiKit.DIM,0))
	var buttons := VBoxContainer.new()
	buttons.add_child(UiKit.button("UI_TITLE", title_pressed.emit))
	buttons.add_child(UiKit.button("UI_REPLAY", start_pressed.emit))
	parts.append(buttons)
	for i in parts.size():
		c.add_child(parts[i])
		if i in [2, 4]:
			_gap(c, 60)
		parts[i].modulate.a = 0.0
	open(Screen.ENDING)
	if _ending_tween:
		_ending_tween.kill()
	_ending_tween = create_tween()
	for i in parts.size():
		_ending_tween.tween_interval([0.8, 0.5, 1.0, 2.4, 0.8, 1.0, 0.4][i])
		_ending_tween.tween_property(parts[i], "modulate:a", 1.0, 1.1)


func _build_endings() -> void:
	var c := _screen(Screen.ENDINGS, 0.75)
	c.add_child(UiKit.label("UI_ENDINGS", 58, UiKit.BONE, 8))
	_gap(c, 40)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	c.add_child(_list)
	_gap(c, 30)
	c.add_child(UiKit.button("UI_BACK", back))


func _fill_endings() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for i in Progress.ENDINGS.size():
		var known := Progress.ENDINGS[i] in Progress.endings
		_list.add_child(UiKit.label("%d/2" % (i + 1), 22, UiKit.RED, 4))
		_list.add_child(UiKit.label("END_%d_NAME" % (i + 1) if known else "? ? ?", 40, UiKit.BONE if known else UiKit.DIM, 4))
		_list.add_child(UiKit.label("END_%d_TEXT" % (i + 1) if known else "UI_UNDISCOVERED", 24, UiKit.DIM, 0))
		_gap(_list, 24)


func _build_settings() -> void:
	var root := _screen(Screen.SETTINGS, 0.92)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 70)
	root.add_child(cols)
	var c := VBoxContainer.new()
	cols.add_child(c)
	c.add_child(UiKit.label("UI_SETTINGS", 58, UiKit.BONE, 8))
	_gap(c, 30)
	_choice(c, "UI_LANGUAGE", "language", {"en": "English", "tr": "Türkçe"})
	_choice(c, "UI_QUALITY", "quality", {0: "UI_QUALITY_0", 1: "UI_QUALITY_1", 2: "UI_QUALITY_2", 3: "UI_QUALITY_3"})
	_slider(c, "UI_BRIGHTNESS", "brightness", 0.7, 1.5)
	_toggle(c, "UI_FULLSCREEN", "fullscreen")
	_toggle(c, "UI_VSYNC", "vsync")
	_toggle(c, "P3_BORDER", "borderless")
	_choice(c, "P3_RES", "resolution", {0:"1280 × 720",1:"1600 × 900",2:"1920 × 1080",3:"2560 × 1440"})
	_choice(c, "P3_LIMIT", "limit", {0:"∞",60:"60",90:"90",120:"120",144:"144"})
	_slider(c, "Gamma", "gamma", 0.75, 1.4)
	_slider(c, "P3_FOV", "fov", 65.0, 90.0)
	_choice(c, "P3_DIFF", "difficulty", {0:"P3_STORY",1:"P3_NORMAL",2:"P3_HARD"})
	c.add_child(UiKit.button("P4_EXTRA",open.bind(Screen.EXTRA)))
	c = VBoxContainer.new()
	cols.add_child(c)
	c.add_child(UiKit.label("P3_SOUND", 36, UiKit.BONE, 4))
	_gap(c, 30)
	_slider(c, "P3_VOICE", "volume_voice", 0.0, 1.0)
	_slider(c, "P3_MUSIC", "volume_music", 0.0, 1.0)
	_slider(c, "P3_HORROR", "volume_horror", 0.0, 1.0)
	_toggle(c, "P3_NIGHT", "night")
	_slider(c, "P3_MOTION", "motion", 0.0, 1.0)
	_choice(c,"P9_DROP","drop9",{0:"G",1:"J",2:"U"})
	_choice(c,"P9_PICK","pickup9",{0:"E",1:"T",2:"Y"})
	_slider(c, "P3_BOB", "bob_amount", 0.0, 1.0)
	_slider(c, "UI_MASTER", "volume_master", 0.0, 1.0)
	_slider(c, "UI_AMBIENCE", "volume_ambience", 0.0, 1.0)
	_slider(c, "UI_EFFECTS", "volume_effects", 0.0, 1.0)
	_slider(c, "UI_SENSITIVITY", "sensitivity", 0.2, 3.0)
	_toggle(c, "UI_HEAD_BOB", "head_bob")
	_toggle(c, "UI_REDUCE_FLASHING", "reduce_flashing")
	_gap(c, 30)
	c.add_child(UiKit.button("UI_BACK", back))


func _row(column: Control, text: String, editor: Control) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 45
	var l := UiKit.label(text, 26, UiKit.DIM)
	l.custom_minimum_size.x = 420
	row.add_child(l)
	editor.custom_minimum_size.x = 300
	editor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(editor)
	column.add_child(row)


func _slider(column: Control, text: String, key: String, lo: float, hi: float) -> void:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = Settings.values[key]
	s.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
	_row(column, text, s)


func _toggle(column: Control, text: String, key: String) -> void:
	var b := CheckButton.new()
	b.button_pressed = Settings.values[key]
	b.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	_row(column, text, b)


func _choice(column: Control, text: String, key: String, options: Dictionary) -> void:
	var o := OptionButton.new()
	for value: Variant in options:
		o.add_item(options[value])
		o.set_item_metadata(o.item_count - 1, value)
		if Settings.values[key] == value:
			o.select(o.item_count - 1)
	o.item_selected.connect(func(i: int) -> void: Settings.set_value(key, o.get_item_metadata(i)))
	_row(column, text, o)


func _fill_awards() -> void:
	for old in _awards.get_children():
		_awards.remove_child(old)
		old.queue_free()
	_awards.add_child(UiKit.label("P4_BADGES",48,UiKit.BONE,5))
	_gap(_awards,25)
	for id: String in ["ch1","ch2","courier","ch4","ch4_after","ch5_collapse","false_escape","true_escape","both","clean"]:
		var earned := Progress.badges.has(id)
		var entry := "BADGE_"+id.to_upper() if earned else "·   ·   ·"
		_awards.add_child(UiKit.label(entry,28,UiKit.BONE if earned else UiKit.DIM))
	_gap(_awards,25)
	_awards.add_child(UiKit.button("UI_BACK",back))
