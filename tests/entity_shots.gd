extends Node3D
## Contact sheet of every entity clip. Off-screen window, no input capture:
##   godot --path . --position 5000,5000 res://tests/entity_shots.tscn -- <dir>

func _ready() -> void:
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.022, 0.025)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.3, 0.32, 0.36)
	env.environment.ambient_light_energy = 0.25
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment.ssao_enabled = true
	add_child(env)
	var light := SpotLight3D.new()
	light.position = Vector3(2.5, 4.5, 5)
	light.look_at_from_position(light.position, Vector3(0, 1, 0))
	light.spot_range = 20
	light.spot_angle = 60
	light.light_energy = 14
	light.shadow_enabled = true
	add_child(light)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 12)
	ground.mesh = plane
	ground.material_override = Kit.plain(Color(0.12, 0.12, 0.12))
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	var i := 0
	for clip: String in ["stare", "walk", "sprint", "dart", "crawl", "peer", "lurch"]:
		var f := Entity.new()
		add_child(f)
		f.decay = i / 6.0
		f.appear(Vector3(-5.1 + i * 1.55, 0, 0), Vector3(-5.1 + i * 1.55 + (4.0 if clip in ["sprint", "dart", "crawl"] else 0.6), 0, 5), clip)
		f.rig.ground_speed = 3.0
		i += 1
	var c := Courier.new()
	add_child(c)
	c.position = Vector3(5.75, 0, 0)
	c.walk_speed = 1.0
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "user://"
	for shot: Array in [["rigs", Vector3(0.3, 1.5, 10.2), Vector3(0.3, 1.0, 0)], ["face", Vector3(-4.95, 1.95, 1.0), Vector3(-5.05, 1.9, 0)], ["lurch", Vector3(4.35, 1.75, 1.5), Vector3(4.25, 1.7, 0)], ["crawl", Vector3(2.6, 0.7, 2.1), Vector3(1.4, 0.65, 0.1)]]:
		cam.look_at_from_position(shot[1], shot[2])
		for k in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(shot[0] + ".png"))
	get_tree().quit()
