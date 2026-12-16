@tool
class_name CeilingLamp
extends Node3D
## Fluorescent fitting with its own light, buzz and failure modes.

enum Mode { OFF, STEADY, FLICKER, UNSTABLE }

const MODES := {"off": Mode.OFF, "steady": Mode.STEADY, "flicker": Mode.FLICKER, "unstable": Mode.UNSTABLE}

var light: OmniLight3D
var mode := Mode.STEADY
var energy := 1.6
## Every other lamp drops its shadow on the low preset.
var keeps_shadow := true
## Filler lamps in service areas never cast shadows.
var cheap := false

var _tube: StandardMaterial3D
var _buzz: AudioStreamPlayer3D
var _next := 0.0
var _level := 1.0


func _init() -> void:
	add_to_group(&"quality_lights")


func _ready() -> void:
	var b := MeshBatch.new()
	var enamel := Kit.painted(Color(0.55, 0.54, 0.48), 0.22)
	_tube = Kit.emissive(Color(1.0, 0.93, 0.78), 5.0, Color(0.7, 0.7, 0.66))
	b.box(enamel, Vector3(0, -0.03, 0), Vector3(0.16, 0.06, 1.28), 0.012)
	for s: float in [-1.0, 1.0]:
		b.box(enamel, Vector3(0, -0.085, s * 0.615), Vector3(0.05, 0.07, 0.035), 0.008)
		b.cylinder(Kit.plain(Color(0.4, 0.4, 0.4), 0.4, 0.7), Vector3(0, -0.095, s * 0.6), Vector3(0, -0.095, s * 0.57), 0.0145)
	b.commit(self, "Housing")
	b.cylinder(_tube, Vector3(0, -0.095, -0.575), Vector3(0, -0.095, 0.575), 0.013)
	b.commit(self, "Tube", false)
	light = OmniLight3D.new()
	light.position = Vector3(0, -0.2, 0)
	light.omni_range = 7.0
	light.omni_attenuation = 1.15
	light.light_size = 0.02
	light.light_color = Color(1.0, 0.9, 0.72)
	light.light_volumetric_fog_energy = 0.7
	light.shadow_enabled = not cheap
	light.shadow_bias = 0.03
	light.shadow_blur = 1.6
	light.shadow_normal_bias = 1.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.0
	light.distance_fade_shadow = 18.0
	add_child(light)
	if not Engine.is_editor_hint():
		_buzz = Audio.loop_at(self, "loop_buzz", Vector3(0, -0.1, 0), -31.0, 5.0)
	_set_level(1.0)
	set_process(false)


func set_look(color: Color, new_energy: float) -> void:
	light.light_color = color
	_tube.emission = color
	energy = new_energy
	_set_level(_level)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_next = randf_range(0.5, 3.0) if mode == Mode.FLICKER else 0.0
	set_process(mode == Mode.FLICKER or mode == Mode.UNSTABLE)
	_set_level(0.0 if mode == Mode.OFF else 1.0)


## Dies audibly and stays off.
func fail() -> void:
	if mode != Mode.OFF:
		Audio.play_at(self, "lamp_pop", Vector3.ZERO, -2.0, randf_range(0.85, 1.1))
		set_mode(Mode.OFF)


## Brief burst of light from a dead lamp.
func flash(duration := 0.12) -> void:
	_set_level(1.3)
	await get_tree().create_timer(duration, false).timeout
	_set_level(0.0 if mode == Mode.OFF else 1.0)


func apply_quality(quality: int) -> void:
	if light:
		light.shadow_enabled = not cheap and (quality >= 2 or keeps_shadow)
		light.distance_fade_shadow = [7.,10.,13.,17.][quality]
		light.distance_fade_begin = [15.,18.,22.,26.][quality]


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	if mode == Mode.FLICKER:
		# Long steady stretches broken by a short stutter.
		if _level < 1.0:
			_set_level(1.0)
			_next = randf_range(0.04, 0.12) if randf() < 0.6 else randf_range(2.5, 8.0)
		else:
			_set_level(randf_range(0.05, 0.45))
			_next = randf_range(0.03, 0.09)
	else:
		_set_level([0.0, 0.12, 0.35, 0.7, 1.0, 1.0][randi() % 6])
		_next = randf_range(0.04, 0.16) if randf() < 0.75 else randf_range(0.4, 1.6)
	if Settings.values.reduce_flashing:
		_set_level(lerpf(0.55, 0.9, _level))
		_next = maxf(_next, 0.7)


func _set_level(level: float) -> void:
	_level = level
	light.light_energy = energy * level
	light.visible = level > 0.0
	_tube.emission_energy_multiplier = 5.0 * level
	if _buzz:
		_buzz.volume_db = -31.0 + (4.0 if level < 1.0 else 0.0) if level > 0.0 else -80.0
