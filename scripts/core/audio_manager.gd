extends Node
## Autoload "Audio": bus layout, cached streams, 2D/3D one-shots, loops and
## crossfaded ambience. Any file in res://assets/audio is playable by name.

const DIR := "res://assets/audio/"
## Optional recordings: assets/voice/<language>/<LINE_KEY>.ogg|wav|mp3
const VOICE_DIR := "res://assets/voice/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const SILENT_DB := -60.0

var _streams: Dictionary[String, AudioStream] = {}
var _ambience: Dictionary[String, AudioStreamPlayer] = {}
var _ui: AudioStreamPlayer
var _duck: Tween
var _hush: Tween


func _ready() -> void:
	_add_bus(&"Ambience", &"Master")
	_add_bus(&"Effects", &"Master")
	_add_bus(&"World", &"Effects")
	_add_bus(&"Interface", &"Effects")
	_add_bus(&"Voice", &"Master")
	_add_bus(&"Music", &"Master")
	_add_bus(&"Horror", &"Master")
	_add_bus(&"Air",&"Master")
	_add_bus(&"Pulse",&"Master")
	_add_bus(&"Scare",&"Horror")
	_add_bus(&"Monster",&"Horror")
	_add_bus(&"Rider",&"Effects")
	var tail := AudioEffectReverb.new()
	tail.wet = 0.15
	tail.room_size = 0.76
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Monster"),tail)
	for channel: StringName in [&"Handset",&"Tape",&"Mimic",&"RoomVoice"]:
		_add_bus(channel,&"Voice")
		var index := AudioServer.get_bus_index(channel)
		if channel in [&"Handset",&"Tape"]:
			var high := AudioEffectHighPassFilter.new()
			high.cutoff_hz = 260 if channel==&"Handset" else 150
			var low := AudioEffectLowPassFilter.new()
			low.cutoff_hz = 3900 if channel==&"Handset" else 5100
			AudioServer.add_bus_effect(index,high)
			AudioServer.add_bus_effect(index,low)
		else:
			var room := AudioEffectReverb.new()
			room.wet = 0.29 if channel==&"Mimic" else 0.11
			AudioServer.add_bus_effect(index,room)
	var compressor := AudioEffectCompressor.new()
	compressor.threshold = -17.0
	compressor.ratio = 3.0
	AudioServer.add_bus_effect(0, compressor)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.5
	AudioServer.add_bus_effect(0, limiter)
	_add_bus(&"Sources", &"World")
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.62
	reverb.damping = 0.55
	reverb.wet = 0.2
	reverb.hipass = 0.15
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"World"), reverb)
	_ui = AudioStreamPlayer.new()
	_ui.bus = &"Interface"
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	Settings.changed.connect(apply_volumes)
	apply_volumes()


func _add_bus(bus: StringName, send: StringName) -> void:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, bus)
	AudioServer.set_bus_send(i, send)


func apply_volumes() -> void:
	AudioServer.set_bus_effect_enabled(0, 0, Settings.values.night)
	for pair: Array in [[&"Monster","volume_monster"],[&"Rider","volume_self"],[&"Interface","volume_ui"],[&"Air","volume_air"],[&"Pulse","volume_pulse"],[&"Scare","volume_scare"],[&"Voice", "volume_voice"], [&"Music", "volume_music"], [&"Horror", "volume_horror"], [&"Master", "volume_master"], [&"Ambience", "volume_ambience"], [&"Effects", "volume_effects"]]:
		var v: float = Settings.values[pair[1]]
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), linear_to_db(maxf(v, 0.0001)))


## Returns null (with a warning) for unknown names instead of failing.
func stream(sound: String) -> AudioStream:
	if sound=="shriek": sound = "m6_wail"
	if _streams.has(sound):
		return _streams[sound]
	if sound.begins_with("p9_") or sound.begins_with("m6_") or sound.begins_with("p4_step") or sound.begins_with("step_bare_") or sound in ["p4_crawl","p4_rasp","p4_joint"]:
		for ext in ["wav","ogg","mp3"]:
			var replacement: String = "res://assets/monster/"+sound+"."+ext
			if ResourceLoader.exists(replacement):
				_streams[sound] = load(replacement)
				return _streams[sound]
	var found: AudioStream = null
	for ext in EXTENSIONS:
		var path := DIR + sound + "." + ext
		if ResourceLoader.exists(path):
			found = load(path)
			break
	if found == null:
		push_warning("Missing sound: " + sound)
	elif sound.begins_with("loop_") or sound=="p4_undertow":
		if found is AudioStreamWAV:
			found.loop_mode = AudioStreamWAV.LOOP_FORWARD
			found.loop_begin = 0
			found.loop_end = int(found.get_length() * found.mix_rate)
		else:
			found.set(&"loop", true)
	_streams[sound] = found
	return found


func ui(sound: String) -> void:
	_ui.stream = stream(sound)
	_ui.play()


## Non-positional one-shot, e.g. stingers.
func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream(sound)
	p.volume_db = minf(volume_db, -11.0) if sound == "shriek" else minf(volume_db, 0.0)
	p.pitch_scale = pitch
	p.bus = &"Horror" if sound=="bang" else &"Effects"
	if sound in ["p9_bite","p9_split","p9_mount"]: p.bus=&"Scare"
	if sound=="p9_pulse": p.bus=&"Music"
	if sound in ["shriek","stinger","p4_rush","p4_pressure"]:
		p.bus = &"Scare"
	elif sound in ["clasp","wrapping","starter","brakes"]:
		p.bus = &"Rider"
	elif sound.begins_with("p4_air"):
		p.bus = &"Air"
	elif sound=="p4_pulse":
		p.bus = &"Pulse"
	if sound.begins_with("m6_") or sound=="shriek": p.bus = &"Monster"
	if sound in ["six_home","six_return"]: p.bus = &"Music"
	if sound in ["six_air","six_out"]: p.bus = &"Air"
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func play_at(parent: Node3D, sound: String, at: Vector3, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var p := _make_3d(parent, sound, at, volume_db, pitch)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## Looping positional source. The caller owns it and may fade its volume.
func loop_at(parent: Node3D, sound: String, at: Vector3, volume_db := 0.0, reach := 9.0) -> AudioStreamPlayer3D:
	var p := _make_3d(parent, sound, at, volume_db, 1.0)
	p.bus = &"Sources"
	p.max_distance = reach
	p.unit_size = 1.4
	p.autoplay = true
	if p.stream:
		p.play(randf() * p.stream.get_length())
	return p


func _make_3d(parent: Node3D, sound: String, at: Vector3, volume_db: float, pitch: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	if sound.begins_with("p4_"):
		p.add_to_group("p4_spatial")
		var voices := get_tree().get_nodes_in_group("p4_spatial")
		if voices.size()>=6:
			voices[0].stop()
			voices[0].queue_free()
	p.stream = stream(sound)
	p.volume_db = minf(volume_db, -11.0) if sound == "shriek" else minf(volume_db, 0.0)
	p.pitch_scale = pitch
	p.bus = &"Horror" if sound in ["shriek","radio_burst","bang"] or sound.begins_with("step_bare") else &"World"
	if sound.begins_with("p4_"):
		p.bus = &"Scare" if sound in ["p4_rush","p4_pressure"] else &"Horror"
		p.max_distance = 23.0
	if sound.begins_with("m6_") or sound in ["shriek","p4_rasp","p4_crawl","p4_joint"] or sound.begins_with("p4_step"):
		p.bus = &"Monster"
	elif sound.begins_with("step_") and parent is Player:
		p.bus = &"Rider"
	if sound.begins_with("m6_"):
		p.max_distance = 27
		p.add_to_group("creature_sounds")
		var active := get_tree().get_nodes_in_group("creature_sounds")
		if active.size()>=5:
			active[0].stop()
			active[0].queue_free()
	p.unit_size = 4.0
	p.max_db = 1.0
	p.attenuation_filter_cutoff_hz = 4200.0
	p.attenuation_filter_db = -18.0
	parent.add_child(p)
	p.position = at
	if p.bus==&"Monster" or sound.begins_with("step_bare"):
		_track_source(p)
	return p

var _spatial: Array[Dictionary] = []
var _ray_clock := 0.
func _track_source(src:AudioStreamPlayer3D)->void:
	if _spatial.size()>=12: return
	_spatial.append({"source":weakref(src),"cut":src.attenuation_filter_cutoff_hz,"loss":0.})

func _physics_process(dt:float)->void:
	if _spatial.is_empty(): return
	_ray_clock-=dt
	if _ray_clock>0: return
	_ray_clock=.055
	for i in mini(3,_spatial.size()):
		var item:Dictionary=_spatial.pop_front()
		var src:= (item.source as WeakRef).get_ref() as AudioStreamPlayer3D
		if not src or not src.is_inside_tree() or not src.playing: continue
		_spatial.append(item)
		var listener:=src.get_viewport().get_camera_3d()
		if not listener: continue
		var start:=listener.global_position
		var end:=src.global_position+Vector3.UP*.12
		var wall:=false
		if start.distance_squared_to(end)>3.:
			var ray:=PhysicsRayQueryParameters3D.create(start,end,Kit.LAYER_WORLD)
			wall=not src.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		var loss:=move_toward(float(item.loss),4.5 if wall else 0.,1.5)
		src.volume_db+=float(item.loss)-loss
		item.loss=loss
		src.attenuation_filter_cutoff_hz=lerpf(item.cut,1450.,loss/4.5)

func set_ambience(bed: Dictionary, fade := 3.0) -> void:
	for sound: String in bed:
		if not _ambience.has(sound):
			var p := AudioStreamPlayer.new()
			p.stream = stream(sound)
			p.bus = &"Music" if sound.begins_with("loop_drone") else &"Ambience"
			p.volume_db = SILENT_DB
			add_child(p)
			p.play()
			_ambience[sound] = p
	for sound: String in _ambience.keys():
		var p := _ambience[sound]
		var t := p.create_tween()
		if bed.has(sound):
			t.tween_property(p, "volume_db", float(bed[sound]), fade).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		else:
			_ambience.erase(sound)
			t.tween_property(p, "volume_db", SILENT_DB, fade)
			t.tween_callback(p.queue_free)


## Timed silence: ducks the ambience bus, then lets it creep back.
func silence(hold: float, fade_out := 0.25, fade_in := 3.0) -> void:
	if _duck:
		_duck.kill()
	var bus := AudioServer.get_bus_index(&"Ambience")
	var full := linear_to_db(maxf(Settings.values.volume_ambience, 0.0001))
	var set_db := func(db: float) -> void: AudioServer.set_bus_volume_db(bus, db)
	_duck = create_tween()
	_duck.tween_method(set_db, AudioServer.get_bus_volume_db(bus), SILENT_DB, fade_out)
	_duck.tween_interval(hold)
	_duck.tween_method(set_db, -40.0, full, fade_in)


## Fades every looping source in the world (hums, vents, clocks) in or out.
func hush(on: bool, time := 3.0) -> void:
	if _hush:
		_hush.kill()
	var bus := AudioServer.get_bus_index(&"Sources")
	_hush = create_tween()
	_hush.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(bus, db), AudioServer.get_bus_volume_db(bus), SILENT_DB if on else 0.0, time)


## Speaks a dialogue line and returns how long it lasts. Uses a recording if
## one exists. Missing recordings leave subtitles alone.
func reaction(key: String, fallback: String, level: float, pitch := 1.0) -> void:
	var take := voice_recording(key)
	if take:
		_play_take(take,"",null,1.0,level)
	else:
		play(fallback,level,pitch)

func speak(key: String, _kind: String, duration: float, at: Node3D = null, pitch := 1.0) -> float:
	var recording := voice_recording(key)
	if recording:
		return _play_take(recording,_kind,at,pitch)
	return duration

func _play_take(sound: AudioStream,_kind: String,at: Node3D,pitch: float,level := 0.0) -> float:
	var duration := sound.get_length()/maxf(pitch,0.1)
	var p: Node
	if at:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 3.0
		p3.max_db = 0.0
		p3.max_distance = 24.0
		p3.attenuation_filter_cutoff_hz = 5000
		p = p3
	else:
		p = AudioStreamPlayer.new()
	p.set(&"stream", sound)
	p.set(&"bus", {"phone":"Handset","radio":"Tape","entity":"Mimic"}.get(_kind,"RoomVoice" if at else "Voice"))
	p.set(&"pitch_scale", pitch)
	p.add_to_group("story_voice")
	p.set(&"volume_db", minf(level,-1.5))
	(at if at else self as Node).add_child(p)
	p.call(&"play", 0.0)
	if p is AudioStreamPlayer3D: _track_source(p)
	var t := p.create_tween()
	t.tween_interval(duration)
	t.tween_property(p, "volume_db", SILENT_DB, 0.15)
	t.tween_callback(p.queue_free)
	return duration


func dub_language() -> String:
	return [TranslationServer.get_locale().left(2),"tr","en"][Settings.values.dub]

var _takes: Dictionary = {}
func voice_recording(key: String) -> AudioStream:
	var signature := dub_language()+"/"+key
	if _takes.has(signature): return _takes[signature]
	for ext in EXTENSIONS:
		var path := "%s%s/%s.%s" % [VOICE_DIR, dub_language(), key, ext]
		if ResourceLoader.exists(path):
			if _takes.size()>=28: _takes.erase(_takes.keys()[0])
			_takes[signature] = load(path)
			return _takes[signature]
	if _takes.size()>=28: _takes.erase(_takes.keys()[0])
	_takes[signature] = null
	return null


## Stops everything that belongs to a play session.
func stop_sources(root: Node) -> void:
	for source in root.find_children("*", "AudioStreamPlayer3D", true, false):
		source.stop()
		source.stream = null


func reset() -> void:
	_spatial.clear()
	for take in get_tree().get_nodes_in_group("story_voice"):
		take.call("stop")
		take.queue_free()
	for t: Tween in [_duck, _hush]:
		if t:
			t.kill()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Sources"), 0.0)
	_ambience.clear()
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
		if child != _ui:
			child.queue_free()
	apply_volumes()
