extends Node
## Reference screenshots, rendered in an off-screen window without focus:
##   godot --path . --position 5000,5000 res://tests/shots.tscn -- <dir> [filter]

## name: [corridor state, position, yaw, pitch, extra]
const G := World.GROUND_AT
const SHOTS := {
	"street_start": [0, G + Vector3(4.1, 0.1, 10.6), 20.0, 2.0, "rain"],
	"street_wide": [0, G + Vector3(-3.5, 0.1, 17.4), -28.0, 3.0, "rain"],
	"street_across": [0, G + Vector3(0.0, 0.1, 10.4), 180.0, 3.0, "rain"],
	"street_bike": [0, G + Vector3(2.4, 0.1, 13.9), -62.0, -14.0, "rain"],
	"street_intercom": [0, G + Vector3(2.1, 0.1, 9.5), 0.0, -4.0, "rain"],
	"lobby_in": [0, G + Vector3(-0.6, 0.1, 7.3), -12.0, -5.0, "rain"],
	"lobby_desk": [0, G + Vector3(0.7, 0.1, 5.6), -95.0, -14.0, "cctv"],
	"lobby_back": [0, G + Vector3(3.6, 0.1, 5.4), 68.0, -16.0, "cctv"],
	"ch1_hall": [0, Vector3(0.1, 0, 3.0), 180.0, -2.0, ""],
	"ch1_1301": [0, Vector3(0.6, 0, 14.0), 125.0, -12.0, "parcel"],
	"ch2_hall": [1, Vector3(0.1, 0, 8.0), 180.0, -3.0, "bag"],
	"ch2_flat": [1, Vector3(1.8, 0, 5.1), -78.0, -14.0, "flat4"],
	"ch2_wardrobe": [1, Vector3(3.9, 0, 4.9), -24.0, -5.0, "flat4 wardrobe"],
	"ch2_panel": [1, Vector3(4.5, 0, 20.7), 180.0, -2.0, "emergency"],
	"ch2_monitor": [1, Vector3(3.3, 0, 20.3), 165.0, 3.0, "monitor"],
	"ch2_silhouette": [1, Vector3(0.0, 0, -1.2), 180.0, 0.0, "silhouette"],
	"ch3_flat": [2, Vector3(1.9, 0, 12.3), -78.0, -6.0, "flat2"],
	"ch3_tv": [2, Vector3(3.2, 0, 11.9), 22.0, -10.0, "flat2"],
	"ch3_sign": [2, Vector3(-0.3, 0, 15.5), 190.0, 4.0, "sign"],
	"ch4_shed": [3, Vector3(9.2, 0, 21.4), -62.0, -8.0, ""],
	"ch4_fuse": [3, Vector3(10.6, 0, 21.3), 180.0, -4.0, ""],
	"ch4_room": [3, Vector3(5.2, 0, 18.4), 8.0, -4.0, "security"],
	"ch4_plan": [3, Vector3(4.4, 0, 17.0), 88.0, -30.0, "security"],
	"ch4_passage": [3, Vector3(8.45, 0, 12.5), 0.0, -3.0, ""],
	"ch4_chase": [3, Vector3(11.75, 0, 12.6), 0.0, 0.0, "chase"],
	"ch6_endless": [5, Vector3(4.0, 0, 20.7), -90.0, 0.0, "collapse"],
	"ch6_service": [5, Vector3(0.3, 0, 19.2), 185.0, -2.0, "collapse"],
	"ch6_lift": [5, Vector3(0.0, 0, 13.0), 0.0, 0.0, "collapse"],
	"stairs_top": [5, World.STAIRS_AT + Vector3(0.2, 0, 0.6), 168.0, -22.0, ""],
	"stairs_label": [5, World.STAIRS_AT + Vector3(-0.8, -0.6, 2.6), 190.0, -12.0, ""],
	"stairs_up": [5, World.STAIRS_AT + Vector3(0.6, -4.0, 4.5), 12.0, 42.0, "peer"],
	"stairs_chase": [5, World.STAIRS_AT + Vector3(0, -10.8, -8.0), 180.0, -4.0, "crawl"],
	"vacant": [0, G + Vector3(0, 0.1, 10.6), 0.0, 0.0, "vacant"],
	"false_end": [0, G + Vector3(3.4, 0.1, 11.4), 40.0, 0.0, "false"],
}

var main: Main


func _ready() -> void:
	Settings.persist = false
	Progress.persist = false
	Progress.warned = true
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://"
	var only := args[1] if args.size() > 1 else ""
	main = load("res://main.tscn").instantiate()
	main.pause_on_focus_loss = false
	main.capture_mouse = false
	add_child(main)
	if only == "" or "ui" in only.split(","):
		await _interface(out)
	if only == "" or "photo" in only.split(","):
		await _photos(out)
	for shot: String in SHOTS:
		if only and not Array(only.split(",")).any(func(f: String) -> bool: return shot.contains(f)):
			continue
		var s: Array = SHOTS[shot]
		main.start_game("ch1")
		var w := main.world
		w.story.chapter.queue_free()
		w.story.chapter = null
		w.phone.set_raised(false)
		w.phone.set_parcel(false)
		w.loops.enter(s[0])
		w.elevator.snap(true)
		main.hud.fade_to(0.0, 0.0)
		w.player.input_enabled = false
		w.player.teleport(s[1], deg_to_rad(s[2]))
		w.player.pitch = deg_to_rad(s[3])
		w.player.process_mode = Node.PROCESS_MODE_DISABLED
		w.set_outdoors(s[1].x > 100.0)
		_dress(w, s[4])
		await _settle(70)
		_save(out, shot)
	get_tree().quit()


func _dress(w: World, extra: String) -> void:
	var b := w.building
	var r := b.rooms
	for word in extra.split(" "):
		match word:
			"cctv":
				w.ground.monitors[0].show_camera(w.cam(&"street"))
				w.ground.monitors[1].show_camera(w.cam(&"lobby"))
			"parcel": b.set_parcel(true)
			"bag": b.set_old_bag(true)
			"flat4":
				b.doors["a4"].swing(76.0)
				r.set_lost_phone(true)
				w.phone.set_flashlight(true)
			"wardrobe": r.open_wardrobe()
			"emergency":
				for l in b.lamps:
					l.set_mode(CeilingLamp.Mode.OFF)
				b.set_emergency(true)
				w.phone.set_flashlight(true)
			"monitor":
				r.wall_monitor.show_camera(w.cam(&"side"))
				w.cam(&"side").sees_entity = true
				w.entity.appear(Vector3(4.6, 0, 20.1), w.player.global_position, "stare", Entity.Seen.CAMERAS_ONLY)
			"silhouette":
				w.entity.set_darkness(0.9)
				w.entity.appear(Vector3(0.15, 0, 19.2), Vector3.ZERO, "stare")
				b.lamps[4].set_mode(CeilingLamp.Mode.STEADY)
			"flat2":
				b.doors["a2"].swing(80.0)
				r.tv.show_camera(w.cam(&"corridor"), 0.14)
				w.cam(&"corridor").sees_entity = true
				w.entity.appear(Vector3(0.4, 0, 15.0), Vector3(0.4, 0, 5), "walk", Entity.Seen.CAMERAS_ONLY)
			"sign":
				r.set_security_sign(true)
				b.lamps[4].set_mode(CeilingLamp.Mode.STEADY)
			"security":
				r.security_light.visible = true
				r.desk_lamp.visible = true
				var i := 0
				for id: StringName in [&"lobby", &"street", &"corridor", &"lift", &"side", &"room"]:
					r.monitors[i].show_camera(w.cam(id))
					i += 1
				w.cam(&"side").sees_entity = true
				w.entity.appear(Vector3(5.6, 0, 20.5), Vector3(5.6, 0, 17), "stare", Entity.Seen.CAMERAS_ONLY)
			"chase":
				w.entity.decay = 0.65
				w.entity.appear(Vector3(11.7, 0, 9.6), w.player.global_position, "sprint")
				w.entity.rig.ground_speed = 4.0
				w.phone.set_flashlight(true)
			"collapse":
				preload("res://scripts/story/chapter_5.gd").collapse_look(w)
				b.set_warp(1.0)
				b.set_exit_sign(Color(0.05, 0.85, 0.28), 2.2)
				w.elevator.set_light(1.0)
				w.entity.decay = 0.85
				w.entity.appear(Vector3(13.0, 0, 20.4), w.player.global_position, "stare")
				for at: Vector3 in [Vector3(18.2, 0, 19.9), Vector3(19.8, 0, 21.3), Vector3(21.6, 0, 20.5)]:
					var c := Courier.new()
					w.add_child(c)
					c.become_silhouette()
					c.stand(at, -PI * 0.5, false)
			"peer":
				w.double.decay = 0.85
				w.double.appear(World.STAIRS_AT + Vector3(0, -Stairs.STOREY, 1.05), World.STAIRS_AT + Vector3(0, 0, 4.6), "peer")
				w.phone.set_flashlight(true)
			"crawl":
				w.stairs.set_lamps(CeilingLamp.Mode.OFF)
				w.entity.decay = 0.85
				w.entity.appear(World.STAIRS_AT + Vector3(0, -10.8, -5.2), w.player.global_position, "crawl")
				w.entity.rig.ground_speed = 3.5
				w.entity.rig.watch = w.player.head.global_position
				w.phone.set_flashlight(true)
			"vacant":
				w.ground.set_rain(false)
				w.ground.set_vacant(true)
				w.environment.background_color = Color(0.022, 0.03, 0.048)
				w.ground_lift.visible = false
			"false":
				w.ground.set_rain(false)
				w.ground.set_entrance(true, true)
				w.entity.appear(World.GROUND_AT + Vector3(0, 0, 7.3), w.player.global_position, "stare")


## The two photographs the story takes of the player.
func _photos(out: String) -> void:
	main.start_game("ch3")
	var w := main.world
	w.story.chapter.queue_free()
	w.story.chapter = null
	w.loops.enter(2)
	w.place(Vector3(0, 0.02, 8), 0.0)
	await _settle(30)
	var c: Array = preload("res://scripts/story/chapter_3.gd").PHOTO
	(await w.picture(c[0], c[1], c[2], c[3])).get_image().save_png(out.path_join("photo_flat.png"))
	(await w.picture(G + Vector3(-1.6, 2.6, 8.9), G + Vector3(3.4, 0.9, 11.6), G + Vector3(2.6, 0, 10.4), -2.2)).get_image().save_png(out.path_join("photo_street.png"))


func _interface(out: String) -> void:
	await _settle(150)
	_save(out, "ui_title")
	main.menus.open(Menus.Screen.WARNING)
	await _settle(8)
	_save(out, "ui_warning")
	main.menus.open(Menus.Screen.SETTINGS)
	await _settle(8)
	_save(out, "ui_settings")
	main.start_game("ch3")
	var w := main.world
	w.story.chapter.queue_free()
	w.story.chapter = null
	w.loops.enter(2)
	w.place(Vector3(0.2, 0.02, 8.0), PI)
	main.hud.fade_to(0.0, 0.0)
	w.phone.restore(Story.default_phone("ch3"))
	for m: Array in [["SPK_CUSTOMER", "C1_CUSTOMER_1"], ["SPK_ME", "C1_ME_3"], ["SPK_CUSTOMER", "C1_CUSTOMER_2"], ["SPK_ME", "C1_ME_4"], ["SPK_CUSTOMER", "C3_CUSTOMER_2"]]:
		w.phone.add_message(m[0], m[1], m[0] == "SPK_ME")
	main.hud.say("C3_CALL_5", 6.0, "SPK_UNKNOWN")
	w.phone.set_raised(true)
	await _settle(60)
	_save(out, "ui_phone_messages")
	for n: String in ["NOTE_COURIER", "NOTE_PLAN", "NOTE_CODE"]:
		w.phone.add_note(n)
	main.hud.keypad.open("KEYPAD_EXIT")
	main.hud.keypad.press("0")
	await _settle(30)
	_save(out, "ui_notes_keypad")
	main.hud.keypad.close()
	w.phone.open_page(Phone.Page.DELIVERY)
	await _settle(10)
	_save(out, "ui_phone_delivery")
	w.phone.set_raised(false)
	main.hud.read("DOC_PLAN", FloorPlan.new())
	await _settle(30)
	_save(out, "ui_plan")
	main.hud.close_reader()
	var shot := await w.picture(G + Vector3(-1.6, 2.6, 8.9), G + Vector3(3.4, 0.9, 11.6), G + Vector3(2.6, 0, 10.4), -2.2)
	main.hud.read("DOC_PACKAGE", CourierCard.create(shot))
	await _settle(10)
	_save(out, "ui_package")
	main.hud.close_reader()
	main.menus.show_ending("true_escape")
	await get_tree().create_timer(16.0).timeout
	_save(out, "ui_ending")
	main.show_title()


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(dir: String, shot: String) -> void:
	get_viewport().get_texture().get_image().save_png(dir.path_join(shot + ".png"))
	print("shot ", shot)
