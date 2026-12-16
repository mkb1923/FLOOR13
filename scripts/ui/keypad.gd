class_name Keypad
extends Control
## Four-digit keypad used by the intercom and the service exit. Digits can be
## typed or clicked. The world keeps running and the phone stays usable.

signal finished(code: String)

const LENGTH := 4

var code := ""

var _display: Label
var _title: Label
var _busy := false
var first: Button


func _ready() -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.052, 0.056, 0.95)
	style.border_color = Color(0.2, 0.2, 0.2)
	style.set_border_width_all(2)
	style.set_content_margin_all(34)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -520
	panel.offset_right = -130
	panel.offset_top = -330
	panel.offset_bottom = 330
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	_title = UiKit.label("", 20, UiKit.DIM, 3)
	column.add_child(_title)
	_display = UiKit.label("", 62, Color(0.95, 0.5, 0.12), 14)
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_display)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for key: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "←"]:
		var b := Button.new()
		b.text = key
		if key=="1":
			first = b
		b.custom_minimum_size = Vector2(100, 78)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(press.bind(key))
		grid.add_child(b)
	column.add_child(UiKit.label("HINT_KEYPAD", 18, UiKit.DIM, 0))
	hide()


func open(title: String) -> void:
	_title.text = title
	code = ""
	_busy = false
	_refresh()
	show()
	if not Input.get_connected_joypads().is_empty():
		first.grab_focus()


## Leaves without entering a code.
func close() -> void:
	if visible:
		hide()
		finished.emit("")


func press(key: String) -> void:
	if _busy or not visible:
		return
	Audio.ui("keypad")
	if key == "C":
		code = ""
	elif key == "←":
		code = code.left(-1)
	else:
		code += key
	_refresh()
	if code.length() == LENGTH:
		_busy = true
		await get_tree().create_timer(0.25, false).timeout
		if visible:
			hide()
			finished.emit(code)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var k := (event as InputEventKey).physical_keycode
	if k >= KEY_0 and k <= KEY_9:
		press(str(k - KEY_0))
	elif k >= KEY_KP_0 and k <= KEY_KP_9:
		press(str(k - KEY_KP_0))
	elif k == KEY_BACKSPACE:
		press("←")
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh() -> void:
	_display.text = code.rpad(LENGTH, "·")
