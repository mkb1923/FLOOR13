extends Node
## Measures frame times at fixed spots with V-Sync off.
##   godot --path . --resolution 1920x1080 res://tests/benchmark.tscn

const SPOTS := {
	"street": [0, World.GROUND_AT + Vector3(-3.5, 0.1, 17.4), -28.0], "lobby": [0, World.GROUND_AT + Vector3(-0.6, 0.1, 7.3), -12.0],
	"corridor": [1, Vector3(0.3, 0, 17.5), 0.0], "flat": [2, Vector3(1.9, 0, 12.3), -78.0],
	"security": [3, Vector3(5.2, 0, 18.4), 8.0], "stairs": [3, World.STAIRS_AT + Vector3(-0.8, 0.02, 0.8), 180.0], "passage": [3, Vector3(8.45, 0, 12.5), 0.0],
}


func _ready() -> void:
	Settings.persist = false
	Progress.persist = false
	Progress.warned = true
	if "--live" in OS.get_cmdline_user_args():
		_live()
		return
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	var main: Main = load("res://main.tscn").instantiate()
	main.pause_on_focus_loss = false
	main.capture_mouse = false
	add_child(main)
	Settings.values.vsync = false
	Engine.max_fps = 0
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("window %s on %s" % [DisplayServer.window_get_size(), RenderingServer.get_video_adapter_name()])
	if "--probe" in OS.get_cmdline_user_args():
		await _probe(main)
		get_tree().quit()
		return
	for q: String in Settings.Quality:
		Settings.set_value("quality", Settings.Quality[q])
		for spot: String in SPOTS:
			var s: Array = SPOTS[spot]
			main.start_game("ch1")
			main.world.story.chapter.queue_free()
			main.world.story.chapter = null
			main.world.loops.enter(s[0])
			main.world.player.process_mode = Node.PROCESS_MODE_DISABLED
			main.world.set_outdoors(s[1].x > 100.0)
			main.world.ground.set_rain(spot == "street")
			if spot == "stairs":
				main.world.stairs.set_lamps(CeilingLamp.Mode.STEADY)
			if spot == "passage":
				main.world.building.rooms.set_passage_lamps(CeilingLamp.Mode.STEADY)
				main.world.entity.appear(Vector3(8.45, 0, 7), s[1], "sprint")
			if spot == "security":
				main.world.building.rooms.security_light.visible = true
				main.world.cam(&"stray").camera.look_at_from_position(Vector3(12.7, 2.4, 22.3), Vector3(9.5, 0.7, 20.0))
				var i := 0
				for id: StringName in [&"lobby", &"street", &"corridor", &"lift", &"side", &"stray"]:
					main.world.building.rooms.monitors[i].show_camera(main.world.cam(id))
					i += 1
			main.world.player.teleport(s[1], deg_to_rad(s[2]))
			main.hud.fade_to(0.0, 0.0)
			for i in 60:
				await get_tree().process_frame
			var times: Array[float] = []
			var cpu := 0.0
			var gpu := 0.0
			var requests := 0
			for cam in main.world.cameras.values():
				requests -= cam.updates
			for i in 600:
				var t := Time.get_ticks_usec()
				await get_tree().process_frame
				times.append((Time.get_ticks_usec() - t) / 1000.0)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			for cam in main.world.cameras.values():
				requests += cam.updates
			times.sort()
			var total := 0.0
			for t in times:
				total += t
			var worst := 0.0
			for i in 6:
				worst += times[599 - i]
			print("%s %s | avg %.1f FPS | 1%% low %.1f | p50/p95/p99 %.2f/%.2f/%.2f ms | render CPU/GPU %.2f/%.2f ms | VRAM %.0f MiB | CCTV %d" % [q, spot, 600000.0 / total, 6000.0 / worst, times[299], times[569], times[593], cpu / 600.0, gpu / 600.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, requests]) 
	Audio.stop_sources(main.world)
	main.queue_free()
	Audio.reset()
	await get_tree().process_frame
	OS.delay_msec(180)
	for i in 8:
		await get_tree().process_frame
	get_tree().quit()


## Where the time goes in the corridor: GPU time with parts switched off.
func _probe(main: Main) -> void:
	Settings.set_value("quality", Settings.Quality.HIGH)
	main.start_game("ch1")
	var w := main.world
	w.story.chapter.queue_free()
	w.story.chapter = null
	w.loops.enter(1)
	w.player.teleport(SPOTS.corridor[1], 0.0)
	w.player.process_mode = Node.PROCESS_MODE_DISABLED
	main.hud.fade_to(0.0, 0.0)
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var measure := func(label: String) -> void:
		for i in 40:
			await get_tree().process_frame
		var gpu := 0.0
		var t := Time.get_ticks_usec()
		for i in 100:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(v)
		print("%-22s %5.1f ms frame, %5.1f ms gpu, %d draws, %d k tris" % [label, (Time.get_ticks_usec() - t) / 100000.0, gpu / 100.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	await measure.call("everything")
	for part: Node3D in [w.ground, w.stairs, w.ground_lift, w.building.rooms, w.entity, w.avatar]:
		part.visible = false
		await measure.call("- " + part.name)
	w.phone.visible = false
	await measure.call("- phone")
	for l in w.building.lamps:
		l.light.shadow_enabled = false
	await measure.call("- lamp shadows")
	var e := w.environment
	for p: String in ["ssil_enabled", "ssr_enabled", "ssao_enabled", "volumetric_fog_enabled", "glow_enabled"]:
		e.set(p, false)
		await measure.call("- " + p)
	get_viewport().scaling_3d_scale = 0.5
	await measure.call("half resolution")


## Rehearse a real chase without writing player progress. Report blocks of
## 120 frames. Raw wall-clock time includes hitches hidden by clamped delta.
func _live() -> void:
	var game: Main = load("res://main.tscn").instantiate()
	add_child(game)
	var id := "ch4_room"
	if "--fold" in OS.get_cmdline_user_args():
		id = "ch5_collapse"
	elif "--stairs" in OS.get_cmdline_user_args():
		id = "ch6_stairs"
	elif "--chase" in OS.get_cmdline_user_args():
		id = "ch4_chase"
	game.start_game(id)
	if "--empty" in OS.get_cmdline_user_args():
		game.world.survival.phone_power = 0
		game.world.survival.charge = 0
		game.world.survival.stamina = 0
		game.world.phone.set_flashlight(true)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	var cpu := 0.0
	var gpu := 0.0
	var prior := ""
	print("LIVE ", DisplayServer.window_get_size(), " ", RenderingServer.get_video_adapter_name(), " quality ", Settings.values.quality)
	while is_instance_valid(game):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if game.mode != Main.Mode.PLAYING or get_tree().paused:
			prior = ""
			continue
		var w := game.world
		var tag := w.story.checkpoint + (" pursuit" if w.entity.chasing else " explore")
		if tag != prior:
			prior = tag
			times.clear()
			cpu = 0.0
			gpu = 0.0
			continue
		times.append(ms)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		if times.size() == 120:
			times.sort()
			print("%s | %.1f FPS | p95 %.2f ms | max %.2f ms | render CPU/GPU %.2f/%.2f ms | calls %d | VRAM %.0f MiB" % [tag, 120000.0 / times.reduce(func(a: float,b: float) -> float: return a+b, 0.0), times[113], times.back(), cpu/120, gpu/120, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
			times.clear()
			cpu = 0.0
			gpu = 0.0
