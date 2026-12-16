class_name Hud
extends CanvasLayer
## In-game overlay: prompts, subtitles, notifications, paper reader, keypad,
## title card, fade and film grain.

signal reader_closed
signal keypad_done(code: String)

const DOT_IDLE := Color(1, 1, 1, 0.16)
const SPEAKER_COLORS := {
	"SPK_ME": Color(0.83, 0.8, 0.72), "SPK_CUSTOMER": Color(0.95, 0.55, 0.16), "SPK_SECURITY": Color(0.5, 0.72, 0.9),
	"SPK_UNKNOWN": Color(0.65, 0.7, 0.68), "SPK_ENTITY": Color(0.78, 0.13, 0.08)}

var reading := false
var keypad: Keypad

var _root: Control
var _dot: Panel
var _prompt: Label
var _target: Interactable
var _action := ""
var _line: Label
var _speaker: Label
var _line_tween: Tween
var _hint: Label
var _hint_tween: Tween
var _toasts: VBoxContainer
var _card: Label
var _paper: Control
var _paper_text: Label
var _paper_art: VBoxContainer
var _fade: ColorRect
var _fade_tween: Tween


func _ready() -> void:
	layer = 1
	_root = _full(Control.new(), self)
	_root.theme = UiKit.theme()
	var film := _full(ColorRect.new(), _root) as ColorRect
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/film.gdshader")
	film.material = mat

	_dot = Panel.new()
	var round_style := StyleBoxFlat.new()
	round_style.set_corner_radius_all(4)
	_dot.add_theme_stylebox_override("panel", round_style)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_dot.offset_left = -3
	_dot.offset_top = -3
	_dot.offset_right = 3
	_dot.offset_bottom = 3
	_root.add_child(_dot)
	_prompt = _centered(UiKit.label("", 25, UiKit.BONE, 2), 0.5, 42)
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 12)
	_root.add_child(_toasts)
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_toasts.offset_left = -520
	_toasts.offset_right = -48
	_toasts.offset_top = 48

	_paper = _full(Control.new(), _root)
	var shade := _full(ColorRect.new(), _paper) as ColorRect
	shade.color = Color(0, 0, 0, 0.72)
	var center := _full(CenterContainer.new(), _paper)
	var sheet := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.66, 0.62, 0.5)
	style.set_content_margin_all(56)
	style.shadow_color = Color(0, 0, 0, 0.7)
	style.shadow_size = 26
	sheet.add_theme_stylebox_override("panel", style)
	center.add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 30)
	sheet.add_child(column)
	_paper_art = VBoxContainer.new()
	column.add_child(_paper_art)
	_paper_text = UiKit.label("", 27, Color(0.12, 0.1, 0.08), 0)
	_paper_text.custom_minimum_size.x = 620
	_paper_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_paper_text)
	column.add_child(UiKit.label("UI_CLOSE", 20, Color(0.35, 0.3, 0.22), 1))
	_paper.hide()

	keypad = Keypad.new()
	_full(keypad, _root)
	keypad.finished.connect(keypad_done.emit)

	_fade = _full(ColorRect.new(), _root) as ColorRect
	_fade.color = Color.BLACK
	# Subtitles and the title card stay readable over a black screen.
	_card = _centered(UiKit.label("", 120, UiKit.BONE, 26), 0.5, -90)
	_card.modulate.a = 0.0
	_hint = _centered(UiKit.label("", 22, UiKit.DIM, 1), 0.94, 0)
	_hint.modulate.a = 0.0
	_speaker = _centered(UiKit.label("", 19, UiKit.DIM, 3), 0.83, -14)
	_line = _centered(UiKit.label("", 29, UiKit.BONE, 1), 0.85, 0)
	for l: Label in [_line, _speaker, _hint]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_outline_size", 8)
	_line.modulate.a = 0.0
	_speaker.modulate.a = 0.0
	set_target(null)


func set_target(target: Interactable) -> void:
	_target = target
	_refresh_prompt()


## A contextual action that needs no object, e.g. taking the photo.
func set_action(key: String) -> void:
	_action = key
	_refresh_prompt()


func _refresh_prompt() -> void:
	(_dot.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(1, 1, 1, 0.75) if _target else DOT_IDLE
	var key := _action if _action else (_target.prompt if _target else "")
	_prompt.text = ("[E / A]  " if not Input.get_connected_joypads().is_empty() else "[E]  ") + tr(key) if key else ""


func say(key: String, duration: float, speaker := "") -> void:
	if _line_tween:
		_line_tween.kill()
	_line.add_theme_font_size_override("font_size",roundi(29*float(Settings.values.sub_scale)))
	_line.text = key
	_speaker.text = speaker
	_speaker.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, UiKit.DIM))
	_line_tween = create_tween()
	_line_tween.tween_property(_line, "modulate:a", 1.0, 0.2)
	_line_tween.parallel().tween_property(_speaker, "modulate:a", 1.0 if speaker else 0.0, 0.2)
	_line_tween.tween_interval(duration)
	_line_tween.tween_property(_line, "modulate:a", 0.0, 0.5)
	_line_tween.parallel().tween_property(_speaker, "modulate:a", 0.0, 0.5)


func hint(key: String, duration := 7.0) -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hint.text = key
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.4)
	_hint_tween.tween_interval(duration)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.8)


func toast(sender: String, text: String) -> void:
	while _toasts.get_child_count() > 2:
		var oldest := _toasts.get_child(0)
		_toasts.remove_child(oldest)
		oldest.queue_free()
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.045, 0.055, 0.9)
	style.border_color = SPEAKER_COLORS.get(sender, Phone.ACCENT)
	style.border_width_left = 4
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_child(UiKit.label(sender, 18, UiKit.DIM, 2))
	var body := UiKit.label(text, 25, UiKit.BONE, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 420
	column.add_child(body)
	_toasts.add_child(panel)
	var t := panel.create_tween()
	panel.modulate.a = 0.0
	t.tween_property(panel, "modulate:a", 1.0, 0.2)
	t.tween_interval(5.5)
	t.tween_property(panel, "modulate:a", 0.0, 0.8)
	t.tween_callback(panel.queue_free)


func title_card(text: String, hold: float) -> void:
	_card.text = text
	var t := create_tween()
	t.tween_property(_card, "modulate:a", 1.0, 1.6)
	t.tween_interval(hold)
	t.tween_property(_card, "modulate:a", 0.0, 1.8)


## Shows a sheet of paper. `art` is an optional control drawn above the text.
func read(key: String, art: Control = null) -> void:
	for c in _paper_art.get_children():
		_paper_art.remove_child(c)
		c.queue_free()
	if art:
		_paper_art.add_child(art)
	_paper_text.text = key
	_paper.show()
	reading = true


func close_reader() -> void:
	_paper.hide()
	reading = false
	reader_closed.emit()


func fade_to(alpha: float, duration: float) -> void:
	if _fade_tween:
		_fade_tween.kill()
	if duration <= 0.0:
		_fade.color.a = alpha
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "color:a", alpha, duration)


## Hides gameplay elements but keeps grain and fade (title, ending).
func set_gameplay(on: bool) -> void:
	_dot.visible = on
	_prompt.visible = on
	for t: Tween in [_line_tween, _hint_tween]:
		if t:
			t.kill()
	for l: Label in [_line, _speaker, _hint, _card]:
		l.modulate.a = 0.0
	for c in _toasts.get_children():
		c.queue_free()
	set_action("")
	if keypad.visible:
		keypad.close()
	if reading:
		close_reader()


func _full(c: Control, parent: Node) -> Control:
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _centered(l: Label, anchor_y: float, offset: float) -> Label:
	_root.add_child(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_top = offset
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
