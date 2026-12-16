extends Node
## Automated checks plus a bot that plays the demo through real input actions,
## physics and the interaction ray. Only looking around is set directly.
##   godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn
## Without --headless, `-- --capture=<dir>` also saves pictures of key moments.

const ACTIONS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch"]

var main: Main
var passed := 0
var failed := 0


func _ready() -> void:
	Settings.persist = false
	Progress.persist = false
	Progress.endings.clear()
	Progress.badges.clear()
	Progress.records.clear()
	Progress.saved = {}
	Progress.warned = true
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	_test_files()
	main = load("res://main.tscn").instantiate()
	main.pause_on_focus_loss = false
	main.capture_mouse = false
	add_child(main)
	await _frames(5)
	_check(main.mode == Main.Mode.TITLE and main.menus.screen == Menus.Screen.TITLE, "title screen opens")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			await call("_test_" + arg.get_slice("=", 1))
			if is_instance_valid(main):
				Audio.stop_sources(main.world)
				main.queue_free()
				Audio.reset()
				await _frames(12)
				OS.delay_msec(180)
				await _frames(8)
			print("\n%d passed, %d failed" % [passed, failed])
			get_tree().quit(1 if failed else 0)
			return
	_test_data()
	await _test_settings()
	await _test_player()
	await _test_elevator()
	await _test_pause()
	await _test_phone()
	await _test_keypad()
	await _test_cctv()
	await _test_doors()
	await _test_checkpoints()
	await _test_true_escape()
	await _test_false_escape()
	await _test_caught()
	await _test_progress()
	await _test_phase4()
	await _test_phase5()
	await _test_phase6()
	await _test_phase7()
	await _test_phase8()
	await _test_phase9()
	await _test_phase3()
	print("\n%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


## Reports anything that did not come from the bot.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		print("        outside input: ", event.as_text())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		print("        window focus ", "gained" if what == NOTIFICATION_APPLICATION_FOCUS_IN else "lost")


# --- Helpers ----------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("  ok    ", what)
		_picture(what)
	else:
		failed += 1
		print("  FAIL  ", what)
		if "--fast" in OS.get_cmdline_user_args():
			print("stopped at ", main.world.player.global_position if main and main.world else Vector3.ZERO, " in ", _cp())
			get_tree().quit(1)


## With `-- --capture=<dir>` every passed check leaves a picture behind.
func _picture(what: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			get_viewport().get_texture().get_image().save_png(
				arg.get_slice("=", 1).path_join("%03d_%s.png" % [passed, what.validate_filename().left(38).replace(" ", "_")]))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(condition: Callable, timeout: float) -> bool:
	var left := int(timeout * 60.0)
	while left > 0:
		if condition.call():
			return true
		left -= 1
		await get_tree().physics_frame
	return false


func _release() -> void:
	for a in ACTIONS:
		Input.action_release(a)


func _new_game(checkpoint := "dispatch", saved := {}) -> void:
	_release()
	main.start_game(checkpoint, saved)
	await _frames(10)


## A quiet corridor without a running chapter, for testing systems alone.
func _sandbox() -> void:
	await _new_game("ch1")
	var w := main.world
	w.story.chapter.queue_free()
	w.story.chapter = null
	await _frames(3)
	w.loops.enter(0)
	w.elevator.call_enabled = true
	w.elevator.panel_enabled = true
	w.elevator.snap(false)
	w.phone.set_raised(false)
	w.place(Vector3(0.35, 0.02, 17.2), 0.0)
	await _frames(5)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await _frames(3)


func _walk(x: float, z: float, sprint := false, crouch := false, timeout := 25.0) -> bool:
	var p := main.world.player
	if sprint:
		Input.action_press(&"sprint")
	if crouch:
		Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	var there := func() -> bool:
		var d := Vector2(x - p.global_position.x, z - p.global_position.z)
		p.yaw = atan2(-d.x, -d.y)
		return d.length() < 0.18
	var ok: bool = await _until(there, timeout)
	_release()
	await _frames(12)
	return ok


func _use(node: Interactable) -> bool:
	var p := main.world.player
	var d := node.global_position - p.camera.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await _frames(6)
	var ok := p.interactor.target == node
	if not ok:
		print("        target was ", p.interactor.target, " wanted ", node.name)
	await _press(&"interact")
	p.pitch = 0.0
	return ok


func _item(path: String) -> Interactable:
	return main.world.get_node(path) as Interactable


# --- Static -----------------------------------------------------------------

func _collect(dir: String, out: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and not d.begins_with("_"):
			_collect(dir.path_join(d), out)


func _test_files() -> void:
	print("[files]")
	var files := PackedStringArray()
	_collect("res://", files)
	var bad := PackedStringArray()
	var counts := {}
	for f in files:
		var ext := f.get_extension()
		if ext in ["gd", "tscn", "res", "gdshader", "wav", "svg"]:
			counts[ext] = counts.get(ext, 0) + 1
			var r := load(f)
			if r == null or (r is GDScript and not r.can_instantiate() and "static" not in r.source_code):
				bad.append(f)
	_check(bad.is_empty(), "all scripts, scenes and resources load %s %s" % [counts, bad])


func _test_data() -> void:
	print("[data]")
	var loops := main.world.loops
	_check(loops.loops.size() == 6, "six corridor states defined")
	var errors := loops.validate()
	_check(errors.is_empty(), "loop triggers and actions are valid %s" % errors)
	# Every localisation key mentioned anywhere must exist in both languages.
	var files := PackedStringArray()
	_collect("res://scripts", files)
	files.append(LoopManager.DATA_PATH)
	var key := RegEx.create_from_string("\"((?:UI|LINE|PROMPT|NOTICE|HINT|SIGN|END|WARN|SPK|PHONE|NOTE|DOC|PLAN|CARD|KEYPAD|P|C[1-6])_[A-Z0-9_]+)\"")
	var missing := PackedStringArray()
	var found := {}
	for f in files:
		if f.ends_with(".gd") or f.ends_with(".json"):
			for m in key.search_all(FileAccess.get_file_as_string(f)):
				found[m.get_string(1)] = true
	for k: String in ["NOTE_COURIER", "NOTE_PLAN", "NOTE_CODE"]:
		found.erase(k)
		found[k + "_TITLE"] = true
		found[k + "_TEXT"] = true
	for k: String in ["UI_UP", "P_ME", "P_CUSTOMER"]:
		found.erase(k)
	for locale: String in ["en", "tr"]:
		var t := TranslationServer.get_translation_object(locale)
		for k: String in found:
			if t.get_message(k) == &"":
				missing.append(locale + ":" + k)
	_check(missing.is_empty() and found.size() > 40, "%d text keys exist in en and tr %s" % [found.size(), missing])
	# The revelation is worded exactly as approved and never leaks early.
	var turkish := TranslationServer.get_translation_object("tr")
	_check(turkish.get_message("C5_SEC_5") == &"Bu binanın 13. katı yok.", "central line is exact in Turkish")
	var leaks := PackedStringArray()
	for k: String in found:
		if not (k.begins_with("C5_") or k.begins_with("C6_") or k.begins_with("END_")):
			var text := String(TranslationServer.get_translation_object("en").get_message(k)).to_lower()
			if "thirteenth floor" in text or "doesn't exist" in text or "twelve floors" in text:
				leaks.append(k)
	_check(leaks.is_empty(), "nothing before the call gives the revelation away %s" % leaks)
	var sounds := {}
	var names := RegEx.create_from_string("(?:\"name\": |Audio\\.(?:ui|play|play_at|loop_at)\\((?:[\\w.]+, )?)\"([a-z_]+)\"")
	for f in files:
		for m in names.search_all(FileAccess.get_file_as_string(f)):
			sounds[m.get_string(1)] = true
	for f: String in ["flag", "power", "sealed"]:
		sounds.erase(f)
	var silent := PackedStringArray()
	for s: String in sounds:
		if Audio.stream(s) == null:
			silent.append(s)
	_check(silent.is_empty() and sounds.size() > 15, "%d referenced sounds exist %s" % [sounds.size(), silent])


func _test_settings() -> void:
	print("[settings]")
	var before: Dictionary = Settings.values.duplicate()
	Settings.set_value("language", "tr")
	var tr_text := tr("UI_START")
	Settings.set_value("language", "en")
	_check(tr_text == "Oyuna Başla" and tr("UI_START") == "Start Game", "language switches at runtime")
	var env := main.world.environment
	Settings.set_value("quality", Settings.Quality.LOW)
	var low := not env.volumetric_fog_enabled and not env.ssao_enabled
	Settings.set_value("quality", Settings.Quality.HIGH)
	_check(low and env.volumetric_fog_enabled and env.ssil_enabled, "quality presets change the environment")
	Settings.set_value("volume_master", 0.5)
	_check(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01, "master volume reaches the bus")
	for k: String in before:
		Settings.set_value(k, before[k])
	await _frames(2)


# --- Systems ----------------------------------------------------------------

func _test_player() -> void:
	print("[player]")
	await _sandbox()
	var p := main.world.player
	_check(p.is_on_floor(), "player stands on the floor")
	var start := p.global_position
	p.yaw = 0.0
	Input.action_press(&"move_forward")
	await _seconds(1.5)
	var walk := Vector2(p.velocity.x, p.velocity.z).length()
	Input.action_press(&"sprint")
	await _seconds(1.0)
	var run := Vector2(p.velocity.x, p.velocity.z).length()
	_release()
	await _seconds(0.8)
	_check(p.global_position.z < start.z - 3.0, "W moves forward")
	_check(absf(walk - Player.WALK_SPEED) < 0.1 and absf(run - Player.SPRINT_SPEED) < 0.15, "walk %.2f / sprint %.2f m/s" % [walk, run])
	_check(p.velocity.length() < 0.05, "player comes to rest")
	var steps := [0]
	p.stepped.connect(func(_s: StringName) -> void: steps[0] += 1)
	for dir: float in [90.0, -90.0]:
		p.yaw = deg_to_rad(dir)
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		await _seconds(1.5)
		_release()
	_check(steps[0] > 0, "footsteps are emitted")
	_check(absf(p.global_position.x) < Building.HALF, "walls stop a sprinting player")
	Input.action_press(&"crouch")
	await _seconds(0.6)
	_check(p.crouching and p._capsule.height < 1.05, "crouch shrinks the collider")
	p.teleport(Vector3(15.05, 0.02, 8.4), 0.0)
	await _seconds(0.3)
	_release()
	await _seconds(0.5)
	_check(p.crouching and not p.has_headroom(), "cannot stand up under the duct")
	p.teleport(Vector3(0, 0.02, 12.0), 0.0)
	await _seconds(0.5)
	_check(not p.crouching and p._capsule.height > 1.75, "stands up once there is headroom")
	p.teleport(Vector3(15.05, 0.02, 11.5), 0.0)
	Input.action_press(&"move_forward")
	await _seconds(2.0)
	_release()
	_check(p.global_position.z > 9.6, "duct blocks a standing player")
	p.global_position = Vector3(40, -10, 0)
	await _frames(5)
	_check(p.global_position.y > -0.1 and p.global_position.x < 20.0, "falling out of the map recovers")
	print("  skip  mouse look (tests never capture the mouse)")


func _test_elevator() -> void:
	print("[elevator]")
	await _sandbox()
	var w := main.world
	var e := w.elevator
	var log: Array[int] = []
	e.state_changed.connect(func(s: Elevator.State) -> void: log.append(s))
	w.player.teleport(Vector3(0.5, 0.02, 1.2), 0.0)
	await _frames(5)
	e.snap(true)
	_check(not e.begin_motion() and e.state == Elevator.State.OPEN, "motion is refused while the doors are open")
	e.snap(false)
	log.clear()
	_check(await _use(_item("Elevator/CallButton")), "call button can be targeted")
	_check(await _until(func() -> bool: return e.state == Elevator.State.OPEN, 8.0), "call opens the doors")
	_check(log == [Elevator.State.OPENING, Elevator.State.OPEN], "state order closed > opening > open")
	w.player.teleport(Vector3(0, 0.02, -0.2), 0.0)
	await _frames(5)
	e.close()
	await _seconds(2.5)
	_check(e.state != Elevator.State.CLOSED and absf(w.player.global_position.z + 0.2) < 0.2, "doors never close on the player")
	w.player.teleport(Vector3(0, 0.02, 3.0), 0.0)
	await _until(func() -> bool: return e.state == Elevator.State.OPEN, 5.0)
	_check(await _until(func() -> bool: return e.state == Elevator.State.CLOSED, 14.0), "empty lift closes by itself")
	w.player.teleport(Vector3(0, 0.02, 1.0), 0.0)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _seconds(1.0)
	_release()
	_check(w.player.global_position.z > 0.0, "closed doors are solid")
	e.panel_enabled = false
	w.player.teleport(Vector3(0.1, 0.02, -1.2), 0.0)
	await _frames(5)
	await _use(_item("Elevator/CabinPanel"))
	_check(e.state == Elevator.State.CLOSED, "dead panel does not start the lift")


func _test_pause() -> void:
	print("[pause]")
	await _sandbox()
	var w := main.world
	await _press(&"pause")
	_check(get_tree().paused and main.menus.screen == Menus.Screen.PAUSE, "ESC pauses")
	var at := w.player.global_position
	Input.action_press(&"move_forward")
	await _seconds(0.5)
	_release()
	_check(w.player.global_position.is_equal_approx(at), "nothing moves while paused")
	main.menus._open_settings()
	await _press(&"pause")
	_check(main.menus.screen == Menus.Screen.PAUSE and get_tree().paused, "ESC leaves settings, stays paused")
	await _press(&"pause")
	_check(not get_tree().paused and main.mode == Main.Mode.PLAYING, "ESC resumes")
	w.player.teleport(Vector3(-0.3, 0.02, 2.0), 0.0)
	await _use(w.building.items["notice"])
	_check(main.hud.reading and not w.player.input_enabled, "notice opens and holds the player")
	await _press(&"interact")
	_check(not main.hud.reading and w.player.input_enabled, "notice closes with E")


# --- Phase 2 systems --------------------------------------------------------

func _test_phone() -> void:
	print("[phone]")
	await _sandbox()
	var ph := main.world.phone
	await _press(&"phone")
	_check(ph.raised, "Q raises the phone")
	await _press(&"phone")
	await _press(&"flashlight")
	_check(not ph.raised and ph.has_flashlight(), "Q lowers it, F switches the flashlight")
	ph.add_message("SPK_CUSTOMER", "P_CUSTOMER_2")
	main.world.story.discover("code", "NOTE_CODE")
	main.world.story.discover("code", "NOTE_CODE")
	_check(ph.messages.size() == 1 and ph.notes == (["NOTE_CODE"] as Array[String]), "messages and notes are stored once")
	var bad := PackedStringArray()
	for locale: String in ["tr", "en"]:
		Settings.set_value("language", locale)
		for page: Phone.Page in [Phone.Page.DELIVERY, Phone.Page.MESSAGES, Phone.Page.NOTES, Phone.Page.CALL]:
			ph.open_page(page)
			await _frames(2)
			if ph._content.get_child_count() == 0:
				bad.append("%s/%d" % [locale, page])
	_check(bad.is_empty(), "every phone page has content in both languages %s" % bad)
	var copy := ph.save()
	ph.restore({})
	ph.restore(copy)
	_check("NOTE_CODE" in ph.notes and ph.messages.size() == 1, "phone contents survive save and restore")
	ph.glitch(0.5)
	await _frames(5)
	_check(ph._static.visible and "NOTE_CODE" in ph.notes, "display failure keeps the notes")
	await _seconds(0.7)
	_check(not ph._static.visible, "display recovers")


func _enter_code(code: String) -> void:
	await _until(func() -> bool: return main.hud.keypad.visible, 3.0)
	for c in code:
		main.hud.keypad.press(c)
		await _frames(4)
	await _seconds(0.5)


func _test_keypad() -> void:
	print("[keypad]")
	var k := main.hud.keypad
	var got: Array[String] = []
	var listen := func(code: String) -> void: got.append(code)
	k.finished.connect(listen)
	k.open("KEYPAD_EXIT")
	for c: String in ["9", "←", "0", "7", "C", "0", "7", "1", "4", "4"]:
		k.press(c)
	await _seconds(0.5)
	_check(got == (["0714"] as Array[String]) and not k.visible, "digits, delete and clear work %s" % [got])
	k.open("KEYPAD_EXIT")
	k.press("1")
	k.close()
	_check(got.back() == "", "leaving returns no code")
	k.finished.disconnect(listen)


func _test_cctv() -> void:
	print("[cctv]")
	await _sandbox()
	var w := main.world
	var s := w.building.rooms.wall_monitor
	var c := w.cam(&"side")
	s.show_camera(c)
	_check(c.viewers == 1 and s.powered, "a screen wakes its camera")
	var mask_before := c.camera.cull_mask
	c.sees_entity = true
	_check(c.camera.cull_mask != mask_before and (c.camera.cull_mask & Kit.VISUAL_GHOST) != 0, "entity visibility is set per camera")
	w.entity.appear(Vector3(4, 0, 20.5), Vector3(8, 0, 20.5), "stare", Entity.Seen.CAMERAS_ONLY)
	var body := w.entity._meshes[0]
	_check((w.player.camera.cull_mask & Kit.VISUAL_GHOST) == 0 and body.layers == Kit.VISUAL_GHOST, "the player's own eyes never see a camera-only entity")
	w.entity.vanish()
	s.show_static()
	_check(c.viewers == 0, "static releases the camera")
	s.turn_off()
	_check(not s.powered, "screens switch off")


func _test_doors() -> void:
	print("[doors]")
	await _sandbox()
	var w := main.world
	var d := w.building.doors["passage_1"]
	d.swing(0.0)
	await _frames(5)
	w.player.teleport(Vector3(11.75, 0.02, 14.0), 0.0)
	w.entity.chase(w.player, [Vector3(11.75, 0, 5.0)] as Array[Vector3], 3.0)
	_check(await _until(func() -> bool: return d.is_open, 4.0), "a closed door only delays the pursuit")
	w.entity.stop_chase()
	d.swing(0.0)
	d.barred = true
	await _frames(5)
	var kept := [false]
	w.entity.shut_out.connect(func() -> void: kept[0] = true)
	w.entity.chase(w.player, [Vector3(11.75, 0, 5.0)] as Array[Vector3], 3.0)
	await _until(func() -> bool: return kept[0], 5.0)
	_check(kept[0] and not d.is_open and not w.entity.chasing, "a barred door ends it")
	w.entity.vanish()
	var flat := w.building.doors["a2"]
	flat.swing(0.0)
	w.player.teleport(Vector3(2.0, 0.02, 11.6), PI * 0.5)
	await _frames(5)
	flat.swing(86.0, 1.2, "creak")
	await _seconds(1.5)
	_check(await _walk(0.0, 11.6, false, false, 5.0), "a door opening onto the player does not trap them")


func _test_checkpoints() -> void:
	print("[checkpoints]")
	for id: String in Story.CHECKPOINTS:
		await _new_game(id)
		await _seconds(2.0)
		var w := main.world
		_check(w.story.checkpoint == id and w.player.is_on_floor() and w.player.input_enabled and not w.over, "%s starts on solid ground in control" % id)


# --- Bot ----------------------------------------------------------------------

func _cp() -> String:
	return main.world.story.checkpoint


func _reach(id: String, timeout := 90.0) -> bool:
	var t := Engine.get_physics_frames()
	var ok: bool = await _until(func() -> bool: return _cp() == id, timeout)
	_check(ok, "reaches %s  (waited %.0f s)" % [id, (Engine.get_physics_frames() - t) / 60.0])
	return ok


func _thing(id: String) -> Interactable:
	for p: Place in [main.world.building, main.world.ground, main.world.stairs]:
		if p.items.has(id):
			return p.items[id]
	return null


## Waits until an object is usable, then uses it through the ray.
func _do(id: String, timeout := 60.0) -> bool:
	var it := _thing(id)
	if not await _until(func() -> bool: return it.enabled and main.world.player.input_enabled, timeout):
		_check(false, "%s becomes usable" % id)
		return false
	var ok := await _use(it)
	if not ok:
		_check(false, "%s can be reached from %s" % [id, main.world.player.global_position])
	return ok


func _path(points: Array, sprint := false) -> bool:
	for p: Array in points:
		if not await _walk(p[0], p[1], sprint, p.size() > 2, 14.0):
			_check(false, "walks to %s, stuck at %s" % [p, main.world.player.global_position])
			return false
	return true


func _look(x: float, z: float) -> void:
	var d := Vector2(x, z) - Vector2(main.world.player.global_position.x, main.world.player.global_position.z)
	main.world.player.yaw = atan2(-d.x, -d.y)


func _close_reader() -> void:
	await _until(func() -> bool: return main.hud.reading, 6.0)
	await _frames(5)
	await _press(&"interact")


func _open_lift(e: Elevator, timeout := 30.0) -> void:
	await _until(func() -> bool: return e.state == Elevator.State.OPEN, timeout)


func _test_ride() -> void:
	await _new_game()
	await _drive(true)

func _drive(bump: bool) -> void:
	var w := main.world
	var r = w.ground.get_node("NightRide")
	await _seconds(1)
	_check(w.player.riding and w.phone.raised and not w.phone.has_parcel(),"dispatch and order")
	await _press("interact")
	await _seconds(0.55)
	await _press("interact")
	_check(r.phase=="drive","ignition")
	Input.action_press("move_forward")
	if bump:
		Input.action_press("move_left")
		await _seconds(4)
		Input.action_release("move_left")
		_check(r.stops>0,"curb contact")
		_check(w.ground.wheels.size()==2 and r.drive.playing and r.wrist.rotation.x>0.2 and "km/h" in r.dash.text,"drive train, throttle hand and instruments")
		Input.action_press("crouch")
		Input.action_press("move_back")
		await _seconds(1.3)
		_check(absf(r.lateral)<0.02 and r.speed<0.1,"braking and recenter")
		Input.action_release("move_back")
		Input.action_release("crouch")
		main.pause()
		var before: float = r.x
		await _frames(8)
		_check(before==r.x,"pause freezes ride")
		main.resume()
	Input.action_press("crouch")
	var arrived := await _until(func() -> bool: return r.phase=="park",145)
	Input.action_release("crouch")
	Input.action_release("move_forward")
	_check(r.elapsed_drive>=15 and r.elapsed_drive<=25 and not " m " in w.goals.detail,"short ride %.2f s"%r.elapsed_drive)
	_check(arrived and w.player.is_on_floor() and w.player.position.distance_to(World.GROUND_AT+Ground.BIKE)<0.25,"continuous road reaches bike bay")
	for stage in ["park","off","parcel"]:
		await _seconds(1.6)
		_check(r.phase==stage,"interaction "+stage)
		await _press("interact")
	_check(_cp()=="prologue" and w.phone.has_parcel() and not w.player.riding,"parcel and street checkpoint")

func _bot_prologue(clues: bool) -> void:
	var spoken: Array[String] = []
	main.world.line_requested.connect(func(key: String,_t: float,_s: String) -> void: spoken.append(key))
	await _drive(clues)
	await _path([[202.2, 9.5]])
	await _do("intercom")
	_check("V5_ME" in spoken and main.world.story.flags.has("manifest"),"delivery history and courier comment")
	await _enter_code("9999")
	_check(not main.world.ground.door_open, "a wrong apartment number does not open the entrance")
	await _do("intercom")
	await _enter_code("1301")
	_check(await _until(func() -> bool: return main.world.ground.door_open, 12.0), "1301 opens the entrance")
	await _path([[200.3, 9.6], [200.2, 6.9]])
	if clues:
		await _path([[203.5, 6.9], [203.5, 4.9]])
		await _do("lobby_cctv")
		_check(await _until(func() -> bool: return main.world.entity.visible, 8.0), "lobby recording shows who followed")
		_look(200.0, 4.0)
		_check(await _until(func() -> bool: return not main.world.entity.visible, 10.0), "nobody is there after turning round")
		await _path([[203.5, 6.9], [200.5, 6.8]])
	await _path([[200.5, 1.3]])
	await _use(main.world.get_node("GroundLift/CallButton"))
	await _open_lift(main.world.ground_lift)
	await _path([[200.0, 1.2], [200.0, -1.3]])
	await _reach("ch1", 60.0)
	_check(main.world.phone.time == "03:13" and main.world.phone.reception == 0, "it is 03:13 and the signal is gone")


func _bot_ch1() -> void:
	var w := main.world
	var lines: Array[String] = []
	w.line_requested.connect(func(key: String,_d: float,_s: String) -> void: lines.append(key))
	await _open_lift(w.elevator)
	await _path([[0, 1.5], [-0.1, 14.9]])
	await _do("a1")
	_check(not w.phone.has_parcel(), "the parcel is left at 1301")
	_look(-1.1, 15.2)
	await _until(func() -> bool: return main.hud._action != "", 8.0)
	await _press(&"interact")
	_check(await _until(func() -> bool: return w.phone.page == Phone.Page.PHOTO, 4.0) and not w.building.doors["a1"].is_open, "photo is taken, the real door is closed")
	await _until(func() -> bool: return w.elevator.panel_enabled, 40.0)
	await _path([[0.2, 9.0]])
	_check(await _until(func() -> bool: return w.building.doors["a3"].is_open, 5.0), "1303 opens a little")
	_check("V5_RESIDENT" in lines,"resident whisper at 1303")
	await _path([[0.0, 5.0], [0.3, 1.3]])
	if w.elevator.state == Elevator.State.CLOSED:
		await _use(w.get_node("Elevator/CallButton"))
	await _open_lift(w.elevator)
	await _path([[0.0, 1.0], [0.1, -1.2]])
	await _use(w.get_node("Elevator/CabinPanel"))
	await _reach("ch2", 60.0)
	_check(w.phone.has_parcel() and w.phone.time == "03:13", "the parcel is back and it is still 03:13")


func _bot_ch2(clues: bool) -> void:
	var w := main.world
	await _open_lift(w.elevator)
	await _path([[0, 1.5], [0, 10.0]])
	await _until(func() -> bool: return w.loops.index == 1, 10.0)
	await _seconds(2.0)
	await _path([[-0.2, 14.9]])
	_look(0, 2)
	_check(await _until(func() -> bool: return w.building.doors["a1"]._number.text == "1305", 8.0), "1301 has become 1305")
	await _until(func() -> bool: return w.building.doors["a4"].is_open, 12.0)
	await _seconds(2.0)
	if clues:
		await _path([[0.0, 5.0], [2.4, 4.9]])
		await _do("lost_phone")
		await _close_reader()
		await _frames(10)
		_check("NOTE_COURIER" in w.phone.notes, "the other courier's messages are saved to the notes")
		await _path([[3.0, 4.6]])
		await _do("wardrobe")
		await _path([[2.2, 4.9], [0.0, 5.0]])
	await _path([[0.3, 2.0]])
	if not clues:
		await _until(func() -> bool: return not w.elevator.call_enabled, 60.0)
	_check(await _until(func() -> bool: return w.building.emergency[0].visible, 40.0), "the power fails, emergency lights stay")
	await _path([[0, 19.0], [0.6, 20.6], [5.0, 21.0]])
	await _do("switch_elevator")
	await _seconds(1.0)
	_check(w.building.rooms._leds["elevator"].emission.r > 0.5, "wrong order trips the switches")
	await _do("switch_main")
	await _do("switch_lighting")
	await _do("switch_elevator")
	_check(await _until(func() -> bool: return w.building.rooms.wall_monitor.powered, 10.0), "power returns and the monitor wakes")
	_look(2.9, 21.8)
	_check(await _until(func() -> bool: return w.entity.visible and w.entity._meshes[0].layers == Kit.VISUAL_GHOST, 4.0), "only the camera sees what stands behind the player")
	_check(await _until(func() -> bool: return not w.building.rooms.wall_monitor.powered, 20.0), "the feed cuts")
	_check(w.story.flags.has("shift_preview") and w.avatar_follows,"CAM 06 preview completed before leaving")
	await _open_lift(w.elevator)
	await _path([[0.5, 20.6], [0, 19.0], [0.0, 1.0], [0.0, -1.3]])
	_look(0, 10)
	_check(await _until(func() -> bool: return w.entity.visible and w.entity._meshes[0].layers == 1, 4.0), "a silhouette stands at the far end")
	await _reach("ch3", 60.0)


func _bot_ch3(look_back: bool) -> void:
	var w := main.world
	await _open_lift(w.elevator)
	await _path([[0, 1.5], [0, 4.5]])
	await _until(func() -> bool: return not w.phone.messages.is_empty() and w.phone.messages.back().key == "C3_CUSTOMER_2", 20.0)
	if look_back:
		_look(0, -1.3)
		_check(await _until(func() -> bool: return w.entity.visible, 2.0), "looking back shows it in the lift")
	_check(await _until(func() -> bool: return w.elevator.state == Elevator.State.CLOSED, 10.0), "the lift slams shut")
	await _until(func() -> bool: return w.building.doors["a2"].is_open, 10.0)
	await _seconds(1.8)
	await _path([[0, 11.6], [2.2, 11.6], [4.2, 11.6]])
	await _do("telephone")
	await _seconds(22.0)
	if look_back:
		await _do("telephone")
	await _path([[3.4, 11.4]])
	_look(2.5, 9.8)
	_check(await _until(func() -> bool: return w.building.rooms.tv.powered, 12.0), "the television shows the corridor")
	_check(await _until(func() -> bool: return w.building.items["a2"].enabled, 40.0), "it knocks, speaks and tries the handle")
	await _path([[2.3, 11.6]])
	await _do("a2")
	await _seconds(1.4)
	await _path([[0.0, 11.6]])
	_check(not w.entity.visible, "the corridor is empty at first")
	Input.action_press(&"move_forward")
	w.player.yaw = 0.0 if look_back else PI
	_check(await _until(func() -> bool: return w.entity.visible, 6.0), "then it comes out of a doorway")
	_release()
	await _reach("ch3_security", 30.0)
	_check(w.phone.page == Phone.Page.PHOTO, "a photo of the player arrives")
	await _path([[0, 18.8], [0.5, 20.7], [5.4, 20.6]])
	await _do("security")
	await _do("status")
	await _reach("rescue", 30.0)
	await _escort()
	await _reach("ch4", 30.0)


func _bot_ch4(clues: bool) -> void:
	var w := main.world
	await _path([[7.4, 20.7]])
	await _do("maintenance")
	await _seconds(1.5)
	await _path([[9.7, 20.7], [10.6, 21.2]])
	await _do("fusebox")
	await _path([[11.2, 20.3]])
	await _do("fuse")
	await _path([[10.6, 21.3]])
	await _do("fusebox")
	await _seconds(1.0)
	await _do("fusebox")
	await _reach("ch4_room", 10.0)
	await _path([[9.7, 20.7], [7.6, 20.7], [5.6, 20.6]])
	await _do("security")
	await _seconds(1.4)
	await _path([[5.4, 17.6], [4.6, 16.6]])
	_check(await _until(func() -> bool: return w.entity.visible, 12.0), "camera 4 shows it outside the door")
	if w.story.flags.has("shift_preview"):
		_check(w.story.flags.has("shift_return"),"future scene repeated on entering security")
	_look(5.6, 20.0)
	await _until(func() -> bool: return not w.entity.visible, 14.0)
	if clues:
		await _path([[4.3, 17.0]])
		await _do("floor_plan")
		await _close_reader()
		await _frames(10)
		_check("NOTE_PLAN" in w.phone.notes, "the staircase location is saved to the notes")
	await _path([[4.8, 16.4]])
	await _reach("ch4_chase", 40.0)


const ESCAPE := [[6.9, 16.0], [8.5, 16.0], [8.45, 2.3], [11.75, 2.3], [11.65, 15.7], [15.05, 15.7], [15.05, 10.2], [15.05, 6.6, true], [15.05, 2.3],
	[18.35, 2.3], [18.45, 15.7], [21.5, 15.6], [21.4, 12.6], [21.8, 6.4], [21.65, 2.3], [24.95, 2.3], [24.75, 11.6], [24.85, 20.7], [13.9, 20.8], [12.0, 20.7]]


func _bot_chase() -> void:
	var w := main.world
	_check(await _until(func() -> bool: return w.entity.chasing, 30.0), "the pursuit begins")
	var t := Engine.get_physics_frames()
	var nearest := [INF]
	var watch := func() -> void:
		while is_instance_valid(w) and w.entity.chasing:
			nearest[0] = minf(nearest[0], w.entity.distance_to_player())
			if "--trace" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 30 == 0:
				print("        ", w.player.global_position.snappedf(0.1), " <- ", w.entity.global_position.snappedf(0.1), "  %.1f m" % w.entity.distance_to_player())
			await get_tree().physics_frame
	watch.call()
	await _run(ESCAPE)
	await _do("maintenance_back", 5.0)
	_check(w.building.doors["maintenance_back"].barred, "door barred after %.0f s, entity never closer than %.1f m" % [(Engine.get_physics_frames() - t) / 60.0, nearest[0]])
	await _reach("ch4_after", 20.0)


## Sprint through waypoints without stopping in between.
func _run(points: Array) -> bool:
	var p := main.world.player
	for point: Array in points:
		var crouch := point.size() > 2
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		if crouch:
			Input.action_press(&"crouch")
		var ok: bool = await _until(func() -> bool:
			var d := Vector2(point[0] - p.global_position.x, point[1] - p.global_position.z)
			p.yaw = atan2(-d.x, -d.y)
			return d.length() < 0.3 or main.world.over, 14.0)
		if crouch:
			Input.action_release(&"crouch")
		if not ok or main.world.over:
			_release()
			_check(false, "runs to %s, stopped at %s (caught: %s)" % [point, p.global_position, main.world.over])
			return false
	_release()
	return true


func _bot_after() -> void:
	var w := main.world
	_check(not w.entity.visible, "the pursuit is over")
	await _path([[9.7, 20.7]])
	await _do("maintenance", 40.0)
	await _seconds(1.4)
	await _path([[7.6, 20.7], [5.6, 20.6], [5.4, 17.6], [6.0, 16.0]])
	await _do("radio")
	await _reach("hunt",40.0)
	await _sneak()
	await _reach("ch5", 40.0)


func _bot_ch5(clues: bool) -> void:
	var w := main.world
	var lines: Array[String] = []
	w.line_requested.connect(func(key: String,_d: float,_s: String) -> void: lines.append(key))
	await _path([[5.5, 17.6], [5.6, 20.6]])
	if clues:
		await _path([[7.6, 20.7], [9.7, 20.7], [10.4, 20.2]])
		await _do("recorder")
		_check("NOTE_CODE" in w.phone.notes, "the code is saved to the notes")
		await _seconds(27.0)
		await _path([[9.7, 20.7], [7.0, 20.7]])
	await _path([[0.4, 20.6], [0.0, 17.0]])
	_check(await _until(func() -> bool: return main.hud._action == "PROMPT_CALL_SECURITY", 60.0), "reception returns")
	await _press(&"interact")
	await _reach("ch5_collapse", 80.0)
	_check(w.story.flags.get("revealed", false), "security has said it")
	_check("V5_SEC2" in lines and lines.find("V5_SEC2")<lines.find("C5_SEC_5"),"security contradiction precedes revelation")
	_check(("V5_TAPE" in lines)==clues,"optional tape matches route")


func _bot_collapse() -> void:
	var w := main.world
	_check(await _until(func() -> bool: return w.building.rooms.endless.visible, 10.0), "the side corridor loses its end")
	_check(await _until(func() -> bool: return w.survival.lap==1,30.0),"the folding corridor opens")
	var began := Engine.get_physics_frames()
	for i in 3:
		_check(await _until(func() -> bool: return w.survival.lap==i+1,3.0),"new section %d" % i)
		Input.action_press(&"sprint")
		Input.action_press(&"move_forward")
		w.player.yaw = PI*0.5
		_check(await _until(func() -> bool: return w.survival.lap!=i+1,18.0),"escape section %d" % i)
		_release()
	print("        fold %.1f s" % ((Engine.get_physics_frames()-began)/60.0))
	_check(await _until(func() -> bool: return main.hud._action == "PROMPT_OPEN_PACKAGE", 60.0), "the package wants to be opened")
	_check(w.building.rooms.wall_monitor.powered, "monitors show earlier couriers")
	await _press(&"interact")
	await _close_reader()
	await _reach("ch6", 20.0)


func _descend() -> bool:
	var points := [[-0.8, 23.2]]
	var ok := true
	for shaft in 2:
		for storey in 4:
			for q: Array in [[-0.8, 23.4], [-0.8, 26.7], [0.8, 26.8], [0.8, 23.2]]:
				if shaft == 0:
					points.append(q)
				else:
					points.append([7.25 - q[0], -8.2 - (q[1] - 22.2)])
		if shaft == 0:
			points.append_array([[0.0, 22.0], [0.0, 6.8], [7.25, 6.8], [7.25, -8.6]])
		else:
			points.append_array([[7.25, -7.6], [7.25, 5.2], [4.9, 5.25], [2.0, 5.25, true], [-0.25, 5.3], [-0.25, 16.9]])
	ok = await _run(points)
	return ok


func _test_true_escape() -> void:
	print("[full story, every clue, true escape]")
	var t := Engine.get_physics_frames()
	await _new_game()
	await _bot_prologue(true)
	await _bot_ch1()
	await _bot_ch2(true)
	await _bot_ch3(true)
	await _bot_ch4(true)
	await _late()
	print("        bot time %.1f min" % ((Engine.get_physics_frames() - t) / 3600.0))


func _late(partial := false) -> void:
	await _bot_chase()
	await _bot_after()
	await _bot_ch5(true)
	await _bot_collapse()
	await _staircase(partial)


func _staircase(partial: bool) -> void:
	var w := main.world
	_check(partial or w.phone.notes.size() == 3, "all three notes are still on the phone")
	await _path([[0.5, 20.9]])
	await _do("keypad")
	await _enter_code("1301")
	_check(_cp() == "ch6" and not w.building.doors["service"].is_open, "a wrong code keeps the exit shut")
	await _do("keypad")
	await _enter_code("0714")
	await _reach("ch6_stairs", 4.0)
	await _run([[0.0, 21.2], [0.0, 22.9]])
	await _down_and_out()


func _down_and_out() -> void:
	var w := main.world
	var began := Engine.get_physics_frames()
	await _descend()
	await _do("final_exit", 5.0)
	await _walk(-0.25, 18.9, true, false, 1.5)
	print("        staircase took %.0f s" % ((Engine.get_physics_frames() - began) / 60.0))
	_check(await _until(func() -> bool: return w.ground.vacant.visible, 8.0), "outside, the building is gone")
	_check(w.phone.time == "03:14" and w.phone.delivery.is_empty(), "it is 03:14 and the delivery history is erased")
	await _seconds(4.0)
	_picture("outside")
	_look(200, 0)
	await _seconds(1.2)
	_picture("vacant lot")
	_check(await _until(func() -> bool: return main.mode == Main.Mode.ENDING, 40.0), "ending 2/2 is shown")
	_check(Progress.records.has("true_escape") and Progress.badges.has("true_escape"),"ending statistics and award recorded")
	_check(Progress.endings == (["true_escape"] as Array[String]) and Progress.saved.is_empty(), "true escape is unlocked")
	_check(main.world.strike.impact_count==0 and main.world.strike.mount_frame<0,"no motorcycle attack in secret ending")
	await _seconds(9.0)


## Development aid: the second half only.
func _test_late() -> void:
	await _new_game("ch4")
	await _bot_ch4(true)
	await _late(true)


func _test_finale() -> void:
	await _new_game("ch5")
	await _bot_ch5(true)
	await _bot_collapse()
	await _staircase(true)


## Development aid: only the two ways out.
func _test_endings() -> void:
	await _new_game("ch6_stairs")
	await _down_and_out()
	_picture("ending two")
	await _new_game("ch6")
	await _lift_ending()
	await _seconds(9.0)
	_picture("ending one")


func _test_chase() -> void:
	await _new_game("ch4_chase")
	await _bot_chase()


func _test_false_escape() -> void:
	print("[full story, no clues, false escape]")
	var t := Engine.get_physics_frames()
	await _new_game()
	await _bot_prologue(false)
	await _bot_ch1()
	await _bot_ch2(false)
	await _bot_ch3(false)
	await _bot_ch4(false)
	await _bot_chase()
	await _bot_after()
	await _bot_ch5(false)
	await _bot_collapse()
	var w := main.world
	_check(w.phone.notes.is_empty(), "no clue is forced on the player")
	await _lift_ending()
	print("        bot time %.1f min" % ((Engine.get_physics_frames() - t) / 3600.0))


func _lift_ending() -> void:
	var w := main.world
	await _open_lift(w.elevator, 10.0)
	await _run([[0.0, 19.0], [0.0, 1.0], [0.0, -1.4]])
	_check(await _until(func() -> bool: return w.elevator.state == Elevator.State.MOVING, 12.0) and not w.over, "the doors close in time")
	await _open_lift(w.ground_lift, 40.0)
	await _path([[200.0, 1.5], [200.0, 7.0], [200.1, 10.0]])
	_check(w.phone.time == "03:14" and w.phone.delivery.status == "PHONE_STATUS_DONE", "03:14, delivery completed")
	await _path([[203.6, 10.8]])
	_check(await _until(func() -> bool: return w.phone.delivery.address == "PHONE_ADDRESS_HOME", 12.0), "a new order for the courier's own home")
	await _seconds(1.0)
	_picture("home address")
	_look(200, 7.3)
	await _seconds(0.5)
	_picture("inside the entrance")
	_check(await _until(func() -> bool: return main.mode == Main.Mode.ENDING, 40.0), "ending 1/2 is shown")
	_check("false_escape" in Progress.endings, "false escape is unlocked")
	_check(w.strike.impact_count==1 and w.strike.mount_frame>=0 and w.strike.mount_frame==w.strike.strike_frame and w.strike.last=="mount","only one impact, exactly on seat contact")


func _test_caught() -> void:
	print("[caught]")
	for id: String in ["ch4_chase", "ch5_collapse", "ch6", "ch6_stairs"]:
		await _new_game(id)
		var w := main.world
		var before := w.get_instance_id()
		w.story.discover("plan", "NOTE_PLAN")
		w.story.mark(id)
		if id == "ch6_stairs":
			await _run([[-0.8, 23.4], [-0.8, 26.7]])
		var hit: bool = await _until(func() -> bool: return main.world.over, 60.0)
		_check(hit, "%s: standing still is fatal" % id)
		_check(w.strike.fatal_count==1 and w.strike.last=="fatal","fatal jaw strike "+id)
		var back: bool = await _until(func() -> bool: return main.world.get_instance_id() != before and _cp() == id, 8.0)
		await _seconds(1.0)
		_check(main.world.survival.deaths==1,"capture count restored "+id)
		_check(main.world.goals.id==id,"objective after death "+id)
		_check(back and "NOTE_PLAN" in main.world.phone.notes and main.world.player.input_enabled, "%s: restarts at the checkpoint with notes kept" % id)


func _test_progress() -> void:
	print("[progress]")
	Progress.path = "user://test_progress.cfg"
	Progress.persist = true
	Progress.endings.assign(["false_escape"])
	Progress.store("ch4_chase", {"flags": {"plan": true}, "phone": {"notes": ["NOTE_PLAN"], "time": "03:13"}})
	Progress.endings.clear()
	Progress.saved = {}
	Progress.read()
	_check(Progress.endings == (["false_escape"] as Array[String]) and Progress.saved.checkpoint == "ch4_chase", "endings and checkpoint survive a restart")
	main.show_title()
	await _frames(5)
	_check(main.menus._endings.visible and main.menus._continue.visible, "menu offers Continue and Endings")
	main.menus.open(Menus.Screen.ENDINGS)
	var texts := []
	for l in main.menus._list.get_children():
		if l is Label:
			texts.append(l.text)
	_check("END_1_NAME" in texts and "END_2_NAME" not in texts and "? ? ?" in texts, "undiscovered endings stay hidden")
	main.continue_game()
	await _frames(10)
	_check(_cp() == "ch4_chase" and "NOTE_PLAN" in main.world.phone.notes, "Continue restores the checkpoint")
	FileAccess.open(Progress.path, FileAccess.WRITE).store_string("[progress]\nsaved={\"checkpoint\":\"nonsense\",\"story\":5}\nendings=[\"x\",3]\n")
	Progress.read()
	_check(Progress.saved.is_empty() and Progress.endings.is_empty(), "a damaged file is ignored")
	DirAccess.remove_absolute(Progress.path)
	Progress.persist = false
	main.show_title()
	await _frames(5)
	_check(not main.menus._endings.visible and not main.menus._continue.visible, "a new player sees neither")


func _test_phase5() -> void:
	print("[phase5]")
	var before := Settings.values.duplicate()
	await _new_game("arrival")
	var w := main.world
	var o := w.goals
	await _seconds(0.7)
	_check(o.id=="off" and not w.phone.has_parcel() and w.player.riding,"arrival checkpoint recovers before dismount")
	await _press("interact")
	await _seconds(1.6)
	_check(o.id=="parcel","get off before collecting")
	await _press("interact")
	_check(o.id=="prologue" and w.phone.has_parcel() and w.ground.gate.disabled==false,"street transition restores boundaries")
	Settings.set_value("guidance",2)
	Settings.set_value("difficulty",1)
	Settings.set_value("language","tr")
	Settings.set_value("dub",2)
	await _frames(3)
	_check(o.body.text=="Daireyi ara" and Audio.dub_language()=="en","Turkish HUD with English voice path")
	Settings.set_value("language","en")
	Settings.set_value("dub",1)
	o.idle = 21.0
	await _frames(3)
	_check(o.level()==2 and o.tip.text==tr("H_prologue") and Audio.dub_language()=="tr","hint level 2 and separate TR voice")
	o.idle = 46.0
	await _frames(3)
	_check(o.level()==3 and o.tip.text==tr("T_prologue") and "1301" not in o.tip.text,"last hint without keypad solution")
	Settings.set_value("difficulty",2)
	_check(o.level()==2,"difficulty updates hint delay")
	o.task("ch6")
	_check(o.idle==0 and o.level()==1,"transition resets hint timer")
	Settings.set_value("guidance",0)
	await _frames(3)
	_check(not o.card.visible,"objective visibility")
	for bus in ["Monster","Rider","Interface","RoomVoice","Handset","Tape","Mimic"]:
		_check(AudioServer.get_bus_index(bus)>0,"phase5 bus "+bus)
	Settings.set_value("volume_monster",0.43)
	_check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Monster"))-linear_to_db(0.43))<0.01,"monster slider reaches bus")
	var sample := Audio.stream("clasp")
	for pair in [["phone","Handset"],["radio","Tape"],["entity","Mimic"],["room","RoomVoice"]]:
		var span := Audio._play_take(sample,pair[0],w.player,0.8)
		var src := w.player.get_child(-1) as AudioStreamPlayer3D
		_check(src!=null and src.bus==pair[1] and is_equal_approx(span,sample.get_length()/0.8),"positional test signal and pitch timing "+pair[0])
		src.stop()
		src.queue_free()
	_check(Audio.speak("MISSING_TEST_TAKE","phone",2.45)==2.45,"missing take preserves timing")
	for key: String in before:
		Settings.set_value(key,before[key])

func _test_phase3() -> void:
	print("[phase3]")
	var before := Settings.values.duplicate()
	await _sandbox()
	var w := main.world
	Settings.set_value("language", "tr")
	var turkish := tr("P3_EXIT")
	Settings.set_value("language", "en")
	_check("Yeşil" in turkish and "green" in tr("P3_EXIT"), "bilingual escape hint")
	Settings.set_value("gamma", 1.2)
	Settings.set_value("fov", 82.0)
	_check(w.environment.adjustment_color_correction != null and w.player.camera.fov == 82.0, "gamma LUT and field of view")
	Settings.set_value("night", true)
	_check(AudioServer.is_bus_effect_enabled(0, 0) and AudioServer.get_bus_effect(0,1) is AudioEffectHardLimiter, "night compressor and output limiter")
	for bus in ["Voice","Horror","Music","Ambience","Effects"]:
		_check(AudioServer.get_bus_index(bus) > 0, "audio bus " + bus)
	var count := Audio.get_child_count()
	Audio.speak("C4_ENTITY_1", "entity", 1.0)
	_check(Audio.get_child_count() == count or Audio.voice_recording("C4_ENTITY_1") != null, "no generated murmur")
	_check(Progress.valid_story(w.story.save()) and not Progress.valid_story({"phone":{"messages":[3]}}), "reject malformed nested saves")
	var input := w.player.interactor
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	input._unhandled_input(event)
	_check(input.buffered > 0 and input.buffered <= 0.15, "brief interaction buffer")
	await _frames(12)
	_check(input.buffered == 0, "expired press is discarded")
	w.phone.open_page(Phone.Page.CAMERA)
	w.phone.set_raised(true)
	var live := w.phone.camera.viewers
	w.phone.set_raised(false)
	_check(live == 1 and w.phone.camera.viewers == 0, "lowering phone releases its feed")
	if DisplayServer.get_name() == "headless":
		Settings.set_value("fullscreen", true)
		Settings.set_value("borderless", true)
		_check(Settings.values.fullscreen and Settings.values.borderless, "window preferences retained in headless mode")
	var haunt := Haunting.new()
	w.add_child(haunt)
	haunt.world = w
	haunt.allowed = ["run"]
	haunt._walking = 2.5
	await _frames(3)
	_check(haunt._echoed, "stopping in corridor triggers delayed footsteps")
	haunt.queue_free()
	var speed := 0.0
	for d in 3:
		Settings.set_value("difficulty", d)
		w.entity.chase(w.player, [Vector3(0,0,10)] as Array[Vector3], 4.0)
		_check(w.entity.chase_speed > speed, "increasing difficulty %d" % d)
		speed = w.entity.chase_speed
	w.player.input_enabled = false
	var start := w.entity.position
	await _frames(20)
	_check(w.entity.position == start, "forced input lock protects player")
	w.entity.vanish()
	for key: String in before:
		Settings.set_value(key, before[key])
	await _new_game("ch4_chase")
	w = main.world
	var feeds := w.building.rooms.monitors
	var total := 0
	var peak := 0
	for screen in feeds:
		total += screen.camera.updates
	for i in 36:
		await get_tree().process_frame
		var now := 0
		for screen in feeds:
			now += screen.camera.updates
		peak = maxi(peak, now - total)
		total = now
	_check(peak == 1 and total >= 24, "one CCTV render request per frame, active bank")
	for screen in feeds:
		_check(screen.camera.updates > 0 and screen.camera.viewport.size.x <= 320 and screen.camera.viewport.positional_shadow_atlas_size == 0, "each camera scheduled without shadows")
	w.player.yaw = PI
	await _frames(4)
	var idle := feeds[0].camera.updates
	await _frames(12)
	_check(feeds[0].camera.updates == idle, "turned-away monitor stays idle")
	_check(await _until(func() -> bool: return w.entity.chasing, 22.0), "security pursuit starts")
	_check(w.entity._frozen > 1.0 and w.entity.distance_to_player() > 3.0 and w.building.rooms.security_light.visible, "illuminated reaction window and spawn separation")
	_check(w.cam(&"side").viewers == 0 and w.cam(&"side").viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "no live feed in chase")
	Audio.stop_sources(w)
	main.queue_free()
	Audio.reset()
	await _frames(12)
	# Allow the dummy mixer a real audio block even at uncapped test speed.
	OS.delay_msec(180)
	await _frames(8)


func _test_fold() -> void:
	await _new_game("ch5_collapse")
	_deplete()
	await _bot_collapse()


func _deplete() -> void:
	var run := main.world.survival
	run.stamina = 0
	run.phone_power = 0
	run.torch = true
	run.charge = 0
	main.world.phone.set_flashlight(true)


func _test_empty() -> void:
	await _new_game("ch4_chase")
	_deplete()
	await _bot_chase()
	await _new_game("ch6_stairs")
	_deplete()
	await _down_and_out()


func _test_phase4() -> void:
	print("[phase4]")
	seed(131304)
	await _sandbox()
	var w := main.world
	var run := w.survival
	var difficulty: int = Settings.values.difficulty
	Settings.set_value("difficulty",1)
	run.drain(14,true,false,false,false)
	_check(run.stamina==0 and run.sprint_time==14,"fourteen second normal sprint")
	run.drain(6,false,false,false,false)
	_check(run.stamina==1.0,"six second recovery")
	run.stamina = 0
	await _frames(18)
	_check(run.stress>0 and run.stamina>0 and w.player.sprint_factor<1,"exhaustion builds stress without locking controls")
	run.safe_run = true
	await _frames(2)
	_check(w.player.sprint_factor==1,"sprint reserve in mandatory pursuit")
	run.safe_run = false
	run.phone_power = 65
	run.drain(10,false,true,true,true)
	_check(run.phone_power<62.1 and run.charge==100,"phone camera and phone light draw power")
	run.phone_power = 9
	run.use_item("bank")
	run.use_item("bank")
	_check(run.phone_power==54 and not run.items.bank.visible,"power bank consumed exactly once")
	run.use_item("torch")
	run.use_item("cell")
	run.drain(100,false,false,false,true)
	_check(run.charge<84 and run.phone_power>53,"independent portable light")
	run.replace_cell()
	_check(run.charge==100 and not run.spare,"spare batteries spent once")
	_deplete()
	w.phone.set_raised(true)
	w.phone.add_note("NOTE_CODE")
	w.phone.open_page(Phone.Page.NOTES)
	await _frames(15)
	_check(w.phone.has_flashlight() and w.phone._light.light_energy>1.0 and w.phone._content.get_child_count()>=2,"emergency light and notes at zero")
	w.phone.open_page(Phone.Page.CALL)
	_check(w.phone._content.get_child_count()>0 and w.phone.battery==0,"call at zero charge")
	w.phone.glitch(0.12)
	await _frames(12)
	_check(not w.phone._static.visible and w.phone.page==Phone.Page.CALL,"corruption restores the app")
	var data := w.story.save()
	_check(Progress.valid_story(data) and Progress.valid_story({"flags":{}}) and not Progress.valid_story({"survival":{"phone":"bad"}}),"save compatibility and validation")
	await _new_game("ch1",data)
	w = main.world
	run = w.survival
	_check(run.torch and run.charge==0 and not run.items.bank.visible and run.phone_power==0,"checkpoint restores empty batteries and pickup flags")
	var h := w.story.chapter.haunt
	w.place(Vector3(0,0.03,8.2),PI*0.5)
	await _frames(5)
	run.open_lens()
	_check(run.glass.visible and w.cam(&"stray").viewers==1 and not run.lens_entity,"first inspection")
	run.close_lens()
	run.open_lens()
	await _frames(40)
	_check(run.lens_entity and w.double.visible and w.double._meshes[0].layers==Kit.VISUAL_GHOST,"second inspection has a camera-only visitor")
	await _frames(36)
	_check(not run.glass.visible and w.cam(&"stray").viewers==0 and not w.double.visible,"lens releases camera")
	w.player.yaw = PI
	w.phone.set_flashlight(false)
	h.allowed = ["cross","run"]
	run.history.clear()
	run.last_entity = run.elapsed-120
	_check(h.choose() in ["investigate","cross"],"overdue encounter in visible corridor")
	run.last_entity = run.elapsed
	_check(h.choose() not in ["investigate","cross"],"cooldown avoids immediate repeat")
	run.history.assign(["plumbing","joint","run"])
	_check(h.choose() not in run.history,"event history excludes repeats")
	run.quiet = 2
	_check(h.blocked(),"dialogue blocks dynamic encounters")
	run.quiet = 0
	run.noise = 0
	run.emit_noise(0.09)
	_check(not h.detects(Vector3(0,0,20)),"quiet footsteps stay below distant hearing threshold")
	run.emit_noise(1)
	_check(h.detects(Vector3(0,0,20)),"sprint heard using last noise position")
	await _new_game("ch4_room")
	w = main.world
	run = w.survival
	h = w.story.chapter.haunt
	w.place(Vector3(9.32,0.02,21.66),0)
	await _frames(6)
	_check(run.context()=="hide","maintenance cover reachable")
	await _press("gear")
	_check(run.hidden and w.player.covered and not h.detects(Vector3(0,0,10)),"cover blocks sight")
	await _frames(163)
	_check(run.collected.has("seen") and run.behavior=="investigate","hiding investigation sends a message")
	await _frames(90)
	_check(run.shadow_visit and w.double.visible and not w.entity.chasing,"visitor waits outside cover")
	await _frames(120)
	_check(not run.shadow_visit and not w.double.visible,"visitor retreats safely")
	await _press("gear")
	_check(not w.player.covered and w.player.input_enabled,"exit cover immediately")
	w.place(Vector3(0,0.02,9.0),PI)
	await h._do_cross()
	_check(not w.double.visible and run.encounters>0,"fast crossing ends and counts")
	await h._do_investigate()
	_check(run.behavior=="hidden" and not w.double.visible,"investigation retreats safely")
	w.player.pitch = 0.55
	await h._do_ceiling()
	_check(not w.double.visible and is_zero_approx(w.double.rig.rotation.z),"ceiling rig restored")
	for bus in ["Air","Pulse","Scare"]:
		_check(AudioServer.get_bus_index(bus)>0,"separate "+bus+" channel")
	_check(Audio.stream("p4_air0")!=Audio.stream("p4_air1") and Audio.stream("p4_crawl").get_length()>1,"new foley resources")
	for action in ["move_left","look_r","interact","sprint","crouch","phone","flashlight","pause","gear"]:
		var events := InputMap.action_get_events(action)
		_check(events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion or e is InputEventJoypadButton),"controller "+action)
	for locale in ["en","tr"]:
		var trn := TranslationServer.get_translation_object(locale)
		_check(trn.get_message("P4_HIDE_MSG")!=&"" and trn.get_message("P4_FOLD")!=&"" and trn.get_message("P4_RESULT")!=&"","new translations "+locale)
	Progress.earn("courier")
	var n := Progress.badges.size()
	Progress.earn("courier")
	_check(Progress.badges.size()==n and Progress.badges.has("courier"),"idempotent achievements")
	main.menus.open(Menus.Screen.BADGES)
	_check(main.menus._awards.get_child_count()>=10,"badge menu populated")
	main.menus.back()
	Settings.set_value("difficulty",difficulty)


# Deplete on the first active pursuit tick, after the pre-chase dialogue.
func _test_zero() -> void:
	for id: String in ["ch4_chase","ch5_collapse","ch6_stairs"]:
		await _new_game(id)
		var world := main.world
		var empty_at_start := [false]
		var strip := func() -> void:
			while is_instance_valid(world) and not world.entity.chasing:
				await get_tree().physics_frame
			if is_instance_valid(world):
				_deplete()
				empty_at_start[0] = world.survival.stamina==0 and world.survival.charge==0 and world.survival.phone_power==0
		strip.call()
		match id:
			"ch4_chase": await _bot_chase()
			"ch5_collapse": await _bot_collapse()
			"ch6_stairs": await _down_and_out()
		_check(empty_at_start[0],id+" empty on first active chase tick")

func _prompt6(key: String) -> void:
	var ready := await _until(func() -> bool: return main.hud._action==key,35)
	_check(ready,"new interaction "+key+" at "+str(main.world.player.position))
	if ready: await _press("interact")

func _escort() -> void:
	var w := main.world
	await _path([[0.3,20.6]])
	await _prompt6("V6_ASK")
	for z: float in [14.6,8.5,5.0]:
		await _path([[0.1,z]])
		if z>6: await _seconds(11.5)
	await _reach("archive",42)
	await _seconds(1.5)
	await _path([[2.33,5.0]])
	await _prompt6("G_archive")
	await _close_reader()
	await _path([[3.76,4.63]])
	await _prompt6("G_prints")
	await _close_reader()
	await _seconds(0.5)
	await _path([[3.85,5.01]])
	await _prompt6("G_tape")
	_look(0,5)
	await _reach("misdial",40)
	await _prompt6("V6_ANSWER")
	await _until(func() -> bool: return w.goals.id=="locate",32)
	await _path([[2.3,5],[0.1,5],[0.1,1.2]])
	await _open_lift(w.elevator,27)
	await _path([[0,-1.3]])
	await _open_lift(w.ground_lift,23)
	await _path([[200,1.4],[200,7.2],[200,9.43]])
	await _seconds(1.4)
	_check(w.player.position.x<2 and w.goals.id=="backdesk","false street loops back")
	await _path([[0,19],[0.4,20.7],[5.2,20.7]])

func _sneak() -> void:
	var w := main.world
	await _path([[5.55,17.9],[5.55,20.7],[7.65,20.7],[9.45,20.75],[9.25,21.82]])
	await _press("gear")
	_check(w.survival.hidden,"pipe cover")
	_check(await _until(func() -> bool: return w.goals.id=="slip",25),"search ends fairly")
	await _press("gear")
	await _path([[9.47,20.72,1],[7.65,20.7,1],[5.55,20.7,1],[5.55,17.6,1]])

func _test_interlude() -> void:
	await _new_game("rescue")
	await _escort()
	await _reach("ch4",30)
	await _new_game("hunt")
	await _sneak()
	await _reach("ch5",40)

func _test_phase6() -> void:
	print("[phase6]")
	var before := Settings.values.duplicate()
	Settings.set_value("guidance",2)
	Settings.set_value("difficulty",1)
	await _new_game("archive")
	await _seconds(0.55)
	var w := main.world
	var rig := w.double.rig
	var skin := rig.skeleton.get_child(0) as MeshInstance3D
	_check(rig.skeleton.get_bone_count()==18 and skin.mesh.resource_path.ends_with("entity.res"),"creature skin and 18 joint rig")
	var data := skin.mesh.surface_get_arrays(0)
	_check(data[Mesh.ARRAY_VERTEX].size()==97073 and data[Mesh.ARRAY_WEIGHTS].size()==97073*4 and data[Mesh.ARRAY_INDEX].size()==580272,"baked topology and skin influences")
	for pose: String in ["stalk","search","withdraw","crawl","sprint","lurch","stare"]:
		rig.play(pose,false)
		for i in 10: rig.advance(0.04)
		_check(rig.clip==pose and rig.skeleton.get_bone_global_pose(4).is_finite() and rig.age>0,"transition "+pose)
	for cue: String in ["stalk","growl","wail","pursuit","left","right","crawl","ceiling","scratch","door","near","attack","far","retreat"]:
		var clip := Audio.stream("m6_"+cue)
		_check(clip!=null and clip.get_length()>0,"monster "+cue)
	for contact: String in ["p4_joint","p4_rasp","p4_crawl","p4_step0","p4_step1","p4_step2","step_bare_0","step_bare_1","step_bare_2","step_bare_3"]:
		_check(Audio.stream(contact).get_length()>0,"foley "+contact)
	for lang: String in ["tr","en"]:
		Settings.set_value("language",lang)
		Settings.set_value("dub",0)
		w.goals.idle = 55
		await _frames(5)
		_check(w.goals.id=="archive" and w.goals.tip.text==tr("T_archive") and "1304" in w.goals.tip.text,"archive hint in "+lang)
		_check(Audio.dub_language()==lang and Audio.voice_recording("NO_TAKE_FIXTURE")==null and Audio.speak("NO_TAKE_FIXTURE","phone",2.75)==2.75,"missing take uses subtitle clock "+lang)
		var n := 0
		for key in ["V6_Q7","V5_FREE","V5_HOME"]:
			if Audio.voice_recording(key)!=null: n+=1
		print("  selected recordings present ",lang," ",n,"/3")
	for id: String in ["rescue","archive","misdial","hunt"]:
		await _new_game(id)
		var saved := main.world.story.save()
		await _new_game(id,saved)
		_check(_cp()==id and main.world.phone.has_parcel() and main.world.player.input_enabled,"checkpoint reload "+id)
	for key: String in before:
		Settings.set_value(key,before[key])

func _test_phase7() -> void:
	print("[phase7]")
	var prefs := Settings.values.duplicate()
	main.show_title()
	await _frames(4)
	var ui := main.menus
	var cover := (ui.cover.material as ShaderMaterial).get_shader_parameter("poster") as Texture2D
	_check(cover!=null and cover.get_width()*3==cover.get_height()*2 and ui.cover.is_visible_in_tree(),"title uses portrait artwork")
	ui._open_settings()
	_check(ui.screen==Menus.Screen.SETTINGS and ui.back() and ui.screen==Menus.Screen.TITLE,"settings return to poster")
	for lang in ["tr","en"]:
		Settings.set_value("language",lang)
		Settings.set_value("dub",0)
		var count := 0
		var dir := "res://assets/voice/"+str(lang)+"/"
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".wav"):
				var stream := Audio.voice_recording(file.get_basename())
				if stream and stream.resource_path==dir+file and stream.get_length()>0: count+=1
		_check(count>=92,"%s installed recordings %d"%[lang,count])
		var length := Audio.voice_recording("V6_RIDE").get_length()
		_check(absf(Audio.speak("V6_RIDE","phone",8,null,.9)-length/.9)<.01,"recording length clock "+lang)
		var keys_ok := true
		for k in ["S7_HIDE","S7_WAIT","S7_LEAVE","S7_DARK","S7_SCAN","S7_SHIFT","S7_DECOY","S7_LIGHT","S7_VOID","S7_LAST_1","S7_LAST_2"]:
			if tr(k)==k: keys_ok=false
		_check(keys_ok,"localized incident and hiding strings "+lang)
	for fx: String in ["attack","growl","near","pursuit","stalk","wail"]:
		_check(Audio.stream("m6_"+fx).resource_path=="res://assets/monster/m6_"+fx+".wav","external override "+fx)
	Settings.set_value("guidance",2)
	await _new_game("ch2")
	var w := main.world
	var h := w.story.chapter.haunt
	var s := w.survival
	_check(w.goals.card.position.x<64 and w.goals.card.position.y<64,"objective on upper left")
	_check(h.parcel!=null and h.locker!=null,"route memory props")
	w.place(Vector3(0,0.04,1.22),0)
	w.player.pitch = 0
	await _frames(3)
	h.witnessed = true
	_check(h.displace() and not h.displace() and s.collected.has("return618"),"unseen parcel shifts once")
	w.place(Vector3(0,0.04,10),PI)
	await _frames(2)
	s.noise = 0
	s.emit_noise(1)
	_check(s.audible(Vector3(0,0,17)) and not s.audible(Vector3(6.8,0,10)),"occluded sounds lose range")
	s.sound_age = 3
	_check(not s.audible(Vector3(0,0,11)),"old sounds expire")
	w.story.flags["courier"]=true
	w.place(Survival.COVER+Vector3.UP*.04,0)
	_check(w.goals.current_text()=="S7_HIDE","wardrobe action")
	s.use_item("hide")
	_check(w.goals.current_text()=="S7_WAIT" and not h.detects(w.player.position),"cover hides the player")
	s.hide_time = 6.2
	_check(w.goals.current_text()=="S7_LEAVE","clear cue releases cover")
	s.use_item("leave")
	var cam := w.cam(&"stray")
	for q in 4:
		Settings.set_value("quality",q)
		cam._fit_monitor()
		_check(cam.viewport.size.x==[160,192,240,320][q] and cam.viewport.positional_shadow_atlas_size==0,"monitor preset "+str(q))
	for key: String in prefs: Settings.set_value(key,prefs[key])

func _test_phase8()->void:
	print("[phase8]")
	main.show_title()
	main.menus.start_pressed.emit()
	_check(main.loading,"menu loads under a veil")
	await _frames(6)
	_check(not main.loading and main.mode==Main.Mode.PLAYING,"loading releases control")
	await _new_game("ch2")
	var w:=main.world
	var chair:=w.building.rooms.desk_chair
	var screen:=w.building.rooms.wall_monitor
	w.story.chapter.preview_shift(screen)
	await _seconds(.56)
	_check(screen.camera==w.cam(&"room") and not w.avatar_follows and w.avatar.walk_speed>0,"future courier in CAM 06")
	await _seconds(1.54)
	_check(chair.position.z>16.3 and w.building.rooms.security_light.visible,"chair moved after flicker")
	await _seconds(1.6)
	_check(not screen.powered and w.avatar_follows and w.story.flags.has("shift_preview") and is_equal_approx(chair.position.z,15.75),"feed releases courier and resets chair")
	await _new_game("ch4_room",w.story.save())
	w=main.world
	_check(w.story.flags.has("shift_preview"),"preview survives checkpoint")
	await w.story.chapter.shift_beats(false)
	_check(w.story.flags.has("shift_return") and is_equal_approx(w.building.rooms.desk_chair.position.z,16.36),"physical replay")
	var coat:=w.entity._meshes[1] as MeshInstance3D
	var data:=coat.mesh.surface_get_arrays(0)
	_check(coat.skin!=null and coat.mesh.has_meta("tailored") and data[Mesh.ARRAY_WEIGHTS].size()==3234*4,"skinned coat")
	for key in ["security","fusebox","hide","tap"]:
		w.reach.perform(key)
		await _frames(10)
		_check(w.reach.visible and w.reach.digits.size()==5,"hand "+key)
	await _seconds(.7)
	_check(not w.reach.is_processing() and not w.reach.visible,"hand sleeps")
	_check(not Progress.mirror_badge("test"),"no Steam requirement")
	_check(ResourceLoader.exists("res://assets/startup.png") and tr("S8_ECHO")!="S8_ECHO","startup art and message")
	w.ground.set_rain(true)
	w.set_outdoors(true)
	_check(w.ground._rain.back().visible,"outside preserves active rain")
	w.set_outdoors(false)
	_check(not w.ground._rain.back().visible,"interior disables rain")
	var source:=Audio.play_at(w,"m6_attack",w.player.global_position,-11.)
	_check(Audio._spatial.size()>0 and Audio._spatial.size()<=12,"spatial source tracking bounded")
	source.stop()
	await _frames(24)
	var retained:=false
	for item in Audio._spatial:
		if item.source.get_ref()==source: retained=true
	_check(not retained,"stopped source removed from queue")
	source.queue_free()

func _test_phase9()->void:
	print("[phase9]")
	await _new_game("ch2")
	var w:=main.world
	var r:=w.rules
	var attack:=w.strike
	_check(attack.face.mesh.surface_get_array_len(0)>30000 and w.entity.visage.mesh==attack.face.mesh,"shared sculpt on rig and attack")
	_check(attack.hit("ghost") and not attack.hit("ghost"),"nonfatal enforces spacing")
	await _frames(8)
	_check(attack.position.z>-.25 and float(attack.face.mat.get_shader_parameter("gape"))>.5,"rapid open jaw")
	await _seconds(.35)
	_check(not w.over and not attack.visible and w.player.input_enabled,"nonfatal releases without death")
	w.player.teleport(Vector3(.1,.02,9.1),0.)
	w.phone.set_raised(false)
	await _frames(5)
	w.phone.set_parcel(true)
	_check(r.drop() and not w.phone.has_parcel(),"G drops owned order")
	await _frames(31)
	_check(r.down and r.box.visible and r.fall<0 and w.survival.sound_age<.4,"parcel impact")
	var pos:=r.landing
	var state:=w.story.save()
	state.rules.mute=true
	await _new_game("ch2",state)
	w=main.world
	r=w.rules
	_check(r.down and r.box.visible and not w.phone.has_parcel() and pos.is_equal_approx(r.box.position),"restored parcel position and ownership")
	_check(r.muted and w.phone.silent and not r.retrieve(),"mute restored and pickup distance checked")
	w.player.teleport(pos+Vector3(0,.04,.85),0.)
	await _frames(4)
	_check(r.retrieve() and not r.retrieve() and w.phone.has_parcel(),"near pickup exactly once")
	_check(r.begin_call(1) and not r.caller.playing,"silent incoming event")
	r.disconnect_call()
	r.muted=false
	w.phone.silent=false
	_check(r.begin_call(2) and not r.begin_call(1),"one call at a time")
	r.disconnect_call()
	_check(r.call_left==0 and w.phone.incoming=="","call cleanup")
	w.survival.hidden=true
	Input.action_press("breath9")
	r._physics_process(.25)
	Input.action_release("breath9")
	_check(r.holding and r.lungs<1,"hold breath spends finite reserve")
	w.survival.hidden=false
	var door:=w.building.doors["a3"]
	door.swing(85)
	_check(r.peek(door) and not door.is_open,"close an open door")
	await _seconds(.32)
	_check(r.peek(door) and door.is_open,"partial opening")
	await _seconds(.92)
	_check(door._pivot.rotation.y<.4,"peek stops short")
	var old:int=Settings.values.difficulty
	for d in 3:
		Settings.set_value("difficulty",d)
		w.entity.chase(w.player,[Vector3(0,0,2)] as Array[Vector3],4.)
		var ratio:=w.entity.chase_speed/Player.SPRINT_SPEED
		_check(ratio>=1.099 and ratio<=1.201,"target sprint ratio %.3f"%ratio)
		w.entity.vanish()
	Settings.set_value("difficulty",old)
	for key in ["drop9","pickup9","breath9","mute9","peek9"]:
		_check(InputMap.action_get_events(key).size()==1,"mapped "+key)
	for fx in ["bite","mount","split","receiver","pulse","laugh"]:
		_check(Audio.stream("p9_"+fx).get_length()>.28,"audio "+fx)
	door.swing(0)
	_check(not r.peek(door),"script lock supersedes manual peek")
	await _new_game("ch3")
	w=main.world
	r=w.rules
	w.phone.set_raised(false)
	w.player.teleport(Vector3(4.3,.02,12.1),PI)
	await _frames(4)
	r._glass_tick()
	_check(r.reflection.visible,"mirror when facing glass")
	w.player.teleport(Vector3(4.3,.02,12.1),0.)
	r._glass_tick()
	_check(not r.reflection.visible and r.glance==6,"glance vanishes on turn")
	w.player.teleport(Vector3(4.3,.02,12.1),PI)
	r._glass_tick()
	_check(not r.reflection.visible,"mirror does not loop")
