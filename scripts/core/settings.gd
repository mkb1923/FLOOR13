extends Node
## Autoload "Settings": persisted player options. Emits `changed` after edits.

signal changed

enum Quality { LOW, MEDIUM, HIGH, ULTRA }

const PATH := "user://settings.cfg"
const RESOLUTIONS := [Vector2i(1280,720), Vector2i(1600,900), Vector2i(1920,1080), Vector2i(2560,1440)]
const DEFAULTS := {
	"drop9":0,"pickup9":0,
	"volume_monster":0.9,"volume_ui":0.8,"volume_self":0.85,"dub":0,
	"guidance":2,"goal_alpha":0.88,"goal_scale":1.0,"sub_scale":1.0,
	"meter":false, "pad_speed":2.5, "deadzone":0.2, "intensity":1,
	"volume_air":0.75, "volume_pulse":0.6, "volume_scare":0.8,
	"difficulty": 0, "gamma": 1.0, "borderless": false, "resolution": 1, "limit": 0,
	"volume_voice": 0.9, "volume_music": 0.75, "volume_horror": 0.72,
	"night": false, "fov": 74.0, "motion": 1.0, "bob_amount": 1.0,
	"quality": Quality.HIGH,
	"fullscreen": false,
	"vsync": true,
	"brightness": 1.0,
	"volume_master": 0.9,
	"volume_ambience": 0.9,
	"volume_effects": 0.9,
	"sensitivity": 1.0,
	"head_bob": true,
	"reduce_flashing": false,
	"language": "",
}

var values: Dictionary = DEFAULTS.duplicate()
## Tests switch this off so they never touch the player's own settings.
var persist := true


func _ready() -> void:
	_controls()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key: String in DEFAULTS:
			var v: Variant = file.get_value("settings", key, DEFAULTS[key])
			if typeof(v) == typeof(DEFAULTS[key]):
				values[key] = v
	for key: String in ["quality", "resolution", "difficulty"]:
		values[key] = clampi(values[key], 0, 2 if key == "difficulty" else 3)
	if values.limit not in [0, 60, 90, 120, 144]:
		values.limit = 0
	values.gamma = clampf(values.gamma, 0.75, 1.4)
	values.fov = clampf(values.fov, 65.0, 90.0)
	if values.language not in ["tr", "en"]:
		values.language = "tr" if OS.get_locale_language() == "tr" else "en"
	values.dub = clampi(values.dub,0,2)
	values.guidance = clampi(values.guidance,0,2)
	values.goal_alpha = clampf(values.goal_alpha,0.3,1)
	values.goal_scale = clampf(values.goal_scale,0.75,1.3)
	values.sub_scale = clampf(values.sub_scale,0.8,1.35)
	values.intensity = clampi(values.intensity,0,2)
	values.deadzone = clampf(values.deadzone,0.05,0.5)
	TranslationServer.set_locale(values.language)
	_apply_window()
	_bind9()

func _bind9()->void:
	for id:String in ["drop9","pickup9","mute9","breath9","peek9"]:
		if not InputMap.has_action(id):InputMap.add_action(id)
		InputMap.action_erase_events(id)
		var e:=InputEventKey.new()
		var choices: Array={"drop9":[KEY_G,KEY_J,KEY_U],"pickup9":[KEY_E,KEY_T,KEY_Y],"mute9":[KEY_M],"breath9":[KEY_B],"peek9":[KEY_V]}[id]
		e.physical_keycode=choices[clampi(int(values.get(id,0)),0,choices.size()-1)]
		InputMap.action_add_event(id,e)

func set_value(key: String, value: Variant) -> void:
	assert(DEFAULTS.has(key), "Unknown setting: " + key)
	if values[key] == value:
		return
	values[key] = value
	if key in ["drop9","pickup9"]:_bind9()
	if key == "language":
		TranslationServer.set_locale(value)
	elif key in ["fullscreen", "vsync", "resolution", "limit", "borderless"]:
		_apply_window()
	changed.emit()


func save() -> void:
	if not persist:
		return
	var file := ConfigFile.new()
	for key: String in values:
		file.set_value("settings", key, values[key])
	file.save(PATH)


func _apply_window() -> void:
	Engine.max_fps = values.limit
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if not values.fullscreen:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, values.borderless)
		var area := DisplayServer.screen_get_usable_rect()
		var size: Vector2i = RESOLUTIONS[values.resolution]
		size = size.min(area.size - Vector2i(20, 54))
		if size.x >= 640 and size.y >= 360 and DisplayServer.window_get_size() != size:
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(area.position + (area.size - size) / 2)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)


## Applies the quality preset to an environment and viewport.
func apply_graphics(env: Environment, viewport: Viewport) -> void:
	var q: int = values.quality
	env.ssao_enabled = q >= Quality.MEDIUM
	env.ssil_enabled = q >= Quality.HIGH
	env.ssr_enabled = q == Quality.ULTRA
	env.volumetric_fog_enabled = q >= Quality.HIGH
	env.fog_enabled = q < Quality.HIGH
	env.adjustment_enabled = true
	env.adjustment_brightness = values.brightness
	if env.get_meta(&"gamma", 0.0) != values.gamma:
		env.set_meta(&"gamma", values.gamma)
		var lut := GradientTexture1D.new()
		lut.gradient = Gradient.new()
		for i in range(1, 32):
			var x := i / 32.0
			var y := pow(x, 1.0 / float(values.gamma))
			lut.gradient.add_point(x, Color(y, y, y))
		env.adjustment_color_correction = lut if values.gamma != 1.0 else null
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q == Quality.LOW else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = 0.77 if q == Quality.LOW else 1.0
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q <= Quality.MEDIUM else Viewport.SCREEN_SPACE_AA_SMAA
	viewport.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	for quadrant in 4:
		viewport.set_positional_shadow_atlas_quadrant_subdiv(quadrant,
			Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4 if quadrant < 3 else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	RenderingServer.positional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	viewport.get_tree().call_group(&"quality_lights", &"apply_quality", q)


func _controls() -> void:
	for key in ["gear","replace_cell","next_page","look_l","look_r","look_u","look_d"]:
		if not InputMap.has_action(key):
			InputMap.add_action(key)
	for pair in [["gear",KEY_H],["replace_cell",KEY_R]]:
		var k := InputEventKey.new()
		k.physical_keycode = pair[1]
		InputMap.action_add_event(pair[0],k)
	for pair in [["interact",JOY_BUTTON_A],["sprint",JOY_BUTTON_LEFT_SHOULDER],["crouch",JOY_BUTTON_RIGHT_SHOULDER],["phone",JOY_BUTTON_Y],["flashlight",JOY_BUTTON_X],["pause",JOY_BUTTON_START],["gear",JOY_BUTTON_DPAD_DOWN],["replace_cell",JOY_BUTTON_DPAD_UP],["next_page",JOY_BUTTON_DPAD_RIGHT]]:
		var b := InputEventJoypadButton.new()
		b.button_index = pair[1]
		InputMap.action_add_event(pair[0],b)
	var axes := ["move_left","move_right","move_forward","move_back","look_l","look_r","look_u","look_d"]
	for i in axes.size():
		var m := InputEventJoypadMotion.new()
		m.axis = (i>>1) as JoyAxis
		m.axis_value = -1.0 if i%2==0 else 1.0
		InputMap.action_add_event(axes[i],m)
