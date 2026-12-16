class_name Main
extends Node
## Application flow: warning -> title -> playing <-> paused -> ending. Owns the
## World instance and is the only place that pauses the tree or grabs the mouse.
## Development shortcut: run with `-- --checkpoint=ch3` to start there.

enum Mode { TITLE, PLAYING, PAUSED, ENDING }

const WORLD := preload("res://scenes/world.tscn")

@onready var hud: Hud = $Hud
@onready var menus: Menus = $Menus

var mode := Mode.TITLE
var closing := false
var world: World
var pause_on_focus_loss := true
## Automated runs never take the mouse.
var capture_mouse := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	menus.start_pressed.connect(load_from_menu.bind(false))
	menus.continue_pressed.connect(load_from_menu.bind(true))
	menus.checkpoint_pressed.connect(continue_game)
	menus.resume_pressed.connect(resume)
	menus.title_pressed.connect(show_title)
	menus.quit_pressed.connect(_close_game)
	if get_parent()==get_tree().root:
		get_tree().auto_accept_quit = false
	hud.reader_closed.connect(_on_reader_closed)
	hud.keypad_done.connect(_on_keypad_done)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--checkpoint="):
			var id := arg.get_slice("=", 1)
			if Story.CHECKPOINTS.has(id):
				start_game(id)
				return
			push_error("Unknown checkpoint: " + id)
	show_title()
	if not Progress.warned:
		menus.open(Menus.Screen.WARNING)


func _unhandled_input(event: InputEvent) -> void:
	if closing: return
	if mode == Mode.PLAYING and hud.reading and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		hud.close_reader()
	elif mode == Mode.PLAYING and hud.keypad.visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		hud.keypad.close()
	elif event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if menus.back():
			return
		if mode == Mode.PLAYING:
			pause()
		elif mode == Mode.PAUSED:
			resume()


func _close_game() -> void:
	if closing: return
	closing = true
	Settings.save()
	get_tree().paused = true
	if is_instance_valid(world):
		Audio.stop_sources(world)
		world.process_mode = Node.PROCESS_MODE_DISABLED
	Audio.reset()
	# Let the mixer retire its last playback references before shutdown.
	var end := Time.get_ticks_msec()+210
	while Time.get_ticks_msec()<end:
		await get_tree().process_frame
	get_tree().quit()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and get_parent()==get_tree().root:
		_close_game()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_on_focus_loss and mode == Mode.PLAYING:
		pause()


func show_title() -> void:
	_new_world()
	mode = Mode.TITLE
	world.show_title()
	hud.set_gameplay(false)
	hud.fade_to(0.0, 2.5)
	menus.open(Menus.Screen.TITLE)
	_set_mouse(false)


func start_game(checkpoint := "dispatch", saved := {}) -> void:
	_new_world()
	mode = Mode.PLAYING
	menus.open(Menus.Screen.NONE)
	hud.set_gameplay(true)
	_set_mouse(true)
	world.start_game(checkpoint, saved)
	hud.fade_to(0.0, 3.0 if checkpoint == "prologue" else 1.2)


## From the last checkpoint, with everything found so far.
func continue_game() -> void:
	if Progress.saved:
		start_game(Progress.saved.checkpoint, Progress.saved.story)
	else:
		start_game()


func pause() -> void:
	mode = Mode.PAUSED
	get_tree().paused = true
	menus.open(Menus.Screen.PAUSE)
	_set_mouse(false)


func resume() -> void:
	mode = Mode.PLAYING
	menus.open(Menus.Screen.NONE)
	get_tree().paused = false
	_set_mouse(not hud.keypad.visible)


func _set_mouse(captured: bool) -> void:
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
	if is_instance_valid(world):
		Audio.stop_sources(world)


func _new_world() -> void:
	get_tree().paused = false
	var old := world
	world = null
	hud.set_gameplay(false)
	hud.fade_to(1.0, 0.0)
	hud.set_target(null)
	hud.set_action("")
	if old:
		Audio.stop_sources(old)
		remove_child(old)
		old.queue_free()
	Audio.reset()
	Kit.wall().set_shader_parameter(&"warp", 0.0)
	world = WORLD.instantiate()
	add_child(world)
	world.line_requested.connect(hud.say)
	world.hint_requested.connect(hud.hint)
	world.action_changed.connect(hud.set_action)
	world.notified.connect(hud.toast)
	world.card_requested.connect(hud.title_card)
	world.fade_requested.connect(hud.fade_to)
	world.read_requested.connect(_on_read)
	world.keypad_requested.connect(_on_keypad)
	world.player_caught.connect(continue_game)
	world.ended.connect(_on_ended)
	world.player.interactor.target_changed.connect(hud.set_target)


func _on_read(key: String, art: Control) -> void:
	world.player.input_enabled = false
	world.phone.set_raised(false)
	hud.read(key, art)


func _on_reader_closed() -> void:
	if world and mode == Mode.PLAYING:
		world.player.input_enabled = not world.over
		world.story.reader_closed.emit()


func _on_keypad(title: String) -> void:
	if title:
		hud.keypad.open(title)
		_set_mouse(false)
	else:
		hud.keypad.close()


func _on_keypad_done(code: String) -> void:
	if world and mode == Mode.PLAYING:
		_set_mouse(true)
		world.story.keypad_result.emit(code)


func _on_ended(ending: String) -> void:
	var run := world.survival
	run.finished = true
	run.panel.hide()
	run.hum.stop()
	var result := run.save()
	result.clues = world.phone.notes.size()
	result.difficulty = Settings.values.difficulty
	result.torch = run.torch
	Progress.records[ending] = result
	if run.deaths==0:
		Progress.earn("clean")
	Progress.unlock(ending)
	mode = Mode.ENDING
	hud.set_gameplay(false)
	menus.show_ending(ending)
	_set_mouse(false)

var loading := false
func load_from_menu(saved_game:bool)->void:
	if loading: return
	loading=true
	var overlay:=CanvasLayer.new()
	overlay.layer=115
	overlay.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	var veil:=ColorRect.new()
	veil.color=Color("0c0d0c")
	overlay.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var status:=UiKit.label("S8_LOAD",24,UiKit.BONE,2)
	veil.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var rail:=ColorRect.new()
	rail.color=Color("392c28")
	veil.add_child(rail)
	rail.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	rail.position+=Vector2(-120,38)
	rail.size=Vector2(240,2)
	var trace:=ColorRect.new()
	trace.color=Color("ba492e")
	rail.add_child(trace)
	trace.size=Vector2(48,2)
	trace.create_tween().tween_property(trace,"position:x",192.,.36).set_trans(Tween.TRANS_SINE)
	await get_tree().process_frame
	await get_tree().process_frame
	if saved_game: continue_game()
	else: start_game()
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var t:=veil.create_tween()
	t.tween_property(veil,"modulate:a",0.,.42)
	t.tween_callback(overlay.queue_free)
	loading=false
