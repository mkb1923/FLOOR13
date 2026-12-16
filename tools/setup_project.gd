extends SceneTree
## One-off: writes input map, autoloads and project settings to project.godot.

func _init() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C], "interact": [KEY_E], "pause": [KEY_ESCAPE],
	}
	for action: String in keys:
		var events := []
		for k: Key in keys[action]:
			var e := InputEventKey.new()
			e.device = -1
			e.physical_keycode = k
			events.append(e)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": events})
	var values := {
		"application/run/main_scene": "res://main.tscn",
		"application/boot_splash/bg_color": Color.BLACK,
		"application/boot_splash/show_image": false,
		"application/config/description": "First-person psychological horror. Phase 1 demo.",
		"autoload/Settings": "*res://scripts/core/settings.gd",
		"autoload/Audio": "*res://scripts/core/audio_manager.gd",
		"display/window/size/viewport_width": 1920,
		"display/window/size/viewport_height": 1080,
		"display/window/size/window_width_override": 1600,
		"display/window/size/window_height_override": 900,
		"physics/common/physics_interpolation": true,
		"layer_names/3d_physics/layer_1": "world",
		"layer_names/3d_physics/layer_2": "player",
		"layer_names/3d_physics/layer_3": "interactable",
		"internationalization/locale/translations": PackedStringArray([
			"res://localization/strings.en.translation", "res://localization/strings.tr.translation"]),
		"internationalization/locale/fallback": "en",
		"rendering/environment/defaults/default_clear_color": Color.BLACK,
		"rendering/environment/volumetric_fog/volume_size": 96,
	}
	for k: String in values:
		ProjectSettings.set_setting(k, values[k])
	print(error_string(ProjectSettings.save()))
	quit()
