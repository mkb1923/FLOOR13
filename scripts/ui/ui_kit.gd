class_name UiKit
extends RefCounted
## Shared look of every screen: thin, spaced lettering on near-black.

const BONE := Color(0.83, 0.8, 0.72)
const DIM := Color(0.5, 0.48, 0.43)
const RED := Color(0.72, 0.09, 0.05)

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font(1)
	t.default_font_size = 28
	t.set_color("font_color", "Label", BONE)
	for type: String in ["Button", "OptionButton", "CheckButton"]:
		t.set_color("font_color", type, DIM)
		t.set_color("font_hover_color", type, BONE)
		t.set_color("font_focus_color", type, BONE)
		t.set_color("font_hover_pressed_color", type, BONE)
		t.set_color("font_pressed_color", type, BONE)
		for s: String in ["normal", "pressed", "disabled", "hover", "focus", "hover_pressed"]:
			t.set_stylebox(s, type, _line(RED if s in ["hover", "focus"] else Color.TRANSPARENT))
	t.set_stylebox("slider", "HSlider", _bar(Color(1, 1, 1, 0.13)))
	t.set_stylebox("grabber_area", "HSlider", _bar(Color(0.55, 0.52, 0.46)))
	t.set_stylebox("grabber_area_highlight", "HSlider", _bar(RED))
	_theme = t
	return t


static func font(spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.spacing_glyph = spacing
	return f


static func label(text: String, size: int, color := BONE, spacing := 1) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(spacing))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 32)
	b.custom_minimum_size = Vector2(380, 58)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func() -> void: Audio.ui("ui_move"))
	b.pressed.connect(func() -> void:
		Audio.ui("ui_click")
		action.call())
	return b


static func _line(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color.TRANSPARENT
	s.border_color = color
	s.border_width_left = 3
	s.content_margin_left = 20
	s.content_margin_right = 12
	return s


static func _bar(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s
