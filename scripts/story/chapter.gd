class_name Chapter
extends Node
## Base of every chapter: a script made of coroutines plus the vocabulary
## they share. Freed when the story moves on, which silently ends whatever
## was still waiting.

## Never emitted: parks coroutines of a world that has just been replaced.
signal gone

const ME := "SPK_ME"
const CUSTOMER := "SPK_CUSTOMER"
const ENTITY := "SPK_ENTITY"
const SECURITY := "SPK_SECURITY"
const UNKNOWN := "SPK_UNKNOWN"
const LIFT := Vector3(0, 0, -1.3)

var story: Story
var world: World
var player: Player
var phone: Phone
var building: Building
var rooms: Rooms
var ground: Ground
var stairs: Stairs
var entity: Entity
var lift: Elevator
var haunt: Haunting
## Item id -> line key for things that only deserve a comment.
var remarks: Dictionary[String, String] = {}
var refusal := ""

var _owned: Array[StringName] = []
## Event id -> the moment from which a use still counts.
var _unused := {}


func start(s: Story, entry: String, fresh: bool) -> void:
	story = s
	world = s.world
	player = world.player
	phone = world.phone
	building = world.building
	rooms = building.rooms
	ground = world.ground
	stairs = world.stairs
	entity = world.entity
	lift = world.elevator
	haunt = Haunting.new()
	haunt.world = world
	add_child(haunt)
	haunt.route_memory()
	disable_all()
	if fresh:
		world.reset_trail()
	@warning_ignore("redundant_await")
	await run(entry, fresh)


## Overridden by each chapter.
func run(_entry: String, _fresh: bool) -> void:
	pass


# --- Waiting ----------------------------------------------------------------

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
	if not is_inside_tree():
		await gone


func tick() -> void:
	await get_tree().physics_frame
	if not is_inside_tree():
		await gone


## Waits for any of the events (or "" after `timeout`). A zone the player is
## already standing in counts at once, and so does an object that was used
## since it was offered: pressing E during a line of dialogue is never lost.
func until(ids: Array, timeout := 0.0) -> StringName:
	var since := story.mark_now()
	var left := timeout
	while true:
		for id: String in ids:
			if story.seen_since(id, _unused.get(id, since)) or (id.begins_with("zone:") and inside(id.trim_prefix("zone:"))):
				if _unused.has(id):
					_unused[id] = story.mark_now()
				return StringName(id)
		await tick()
		if timeout > 0.0:
			left -= get_physics_process_delta_time()
			if left <= 0.0:
				return &""
	return &""


func inside(zone: String) -> bool:
	for place: Place in [building, ground, stairs]:
		if place.has_node("Zone_" + zone):
			return (place.get_node("Zone_" + zone) as Area3D).has_overlapping_bodies()
	push_error("Unknown zone: " + zone)
	return false


# --- Looking ----------------------------------------------------------------

func distance(point: Vector3) -> float:
	var d := point - player.global_position
	return Vector2(d.x, d.z).length()


func facing(point: Vector3, strict := 0.8) -> bool:
	var d := point - player.global_position
	d.y = 0.0
	return d.normalized().dot(player.forward()) > strict


func behind(metres: float) -> Vector3:
	return player.global_position - player.forward() * metres


# --- Things -----------------------------------------------------------------

func disable_all() -> void:
	for place: Place in [building, ground, stairs]:
		for id: String in place.items:
			place.items[id].enabled = false
	for id in Building.FLATS:
		building.items[id].enabled = true
		building.items[id].prompt = "PROMPT_DOOR"
	building.items["notice"].enabled = true


func thing(id: String) -> Interactable:
	for place: Place in [building, ground, stairs]:
		if place.items.has(id):
			return place.items[id]
	push_error("Unknown item: " + id)
	return null


## Makes an object usable. The chapter then answers for it.
func offer(id: String, prompt := "") -> void:
	var it := thing(id)
	it.enabled = true
	if prompt:
		it.prompt = prompt
	_unused["use:" + id] = story.mark_now()
	if StringName(id) not in _owned:
		_owned.append(StringName(id))


func withdraw(id: String) -> void:
	thing(id).enabled = false
	_owned.erase(StringName(id))


func remark(id: String, line_key: String, prompt := "PROMPT_LOOK") -> void:
	remarks[id] = line_key
	offer(id, prompt)


## Called by the story; false lets the corridor data answer instead.
func handles(what: StringName) -> bool:
	if remarks.has(String(what)):
		line(remarks[String(what)])
		return true
	return what in _owned


func on_refused(_where: StringName) -> void:
	if refusal:
		line(refusal)


## A contextual action. Completes when the player presses E while `allowed`.
func action(prompt: String, allowed := Callable()) -> void:
	var shown := false
	while true:
		await tick()
		var ok: bool = player.input_enabled and (not allowed.is_valid() or allowed.call())
		if ok != shown:
			shown = ok
			player.interactor.active = not ok
			world.action_changed.emit(prompt if ok else "")
		if ok and Input.is_action_just_pressed(&"interact"):
			break
	world.action_changed.emit("")
	player.interactor.active = true


func keypad(title: String) -> String:
	player.input_enabled = false
	world.keypad_requested.emit(title)
	var code: String = await story.keypad_result
	player.input_enabled = not world.over
	return code


func read(key: String, art: Control = null) -> void:
	world.read_requested.emit(key, art)
	await story.reader_closed


# --- Speech and messages ----------------------------------------------------

## Fire and forget: the courier thinking aloud.
func line(key: String, speaker := ME) -> void:
	world.line_requested.emit(key, Audio.speak(key, "", read_time(key)), speaker)


## Waits until the line is over.
func say(key: String, speaker := ME, kind := "", at: Node3D = null, pitch := 1.0) -> void:
	var time := Audio.speak(key, kind, read_time(key), at, pitch)
	world.line_requested.emit(key, time, speaker)
	await wait(time + 0.35)


## The entity using the courier's own voice.
func imitate(key: String, at: Node3D = null) -> void:
	await say(key, ENTITY, "entity", at, 1.1)


static func read_time(key: String) -> float:
	return clampf(0.9 + TranslationServer.translate(key).length() * 0.058, 1.7, 7.5)


func message(key: String, sender := CUSTOMER) -> void:
	phone.add_message(sender, key)


## The courier types an answer.
func reply(key: String) -> void:
	phone.add_message(ME, key, true)
	await say(key)


func hint(key: String, time := 7.0) -> void:
	world.hint_requested.emit(key, time)


# --- Places -----------------------------------------------------------------

func enter_corridor(index: int) -> void:
	if world.loops.index != index:
		world.loops.enter(index)


## Fresh starts after a ride begin inside the lift with closed doors.
func start_in_lift() -> void:
	world.place(lift.global_position + LIFT, PI)
	lift.snap(false)
	lift.set_light(1.0)
	lift.set_display("13")


## Returns once the doors are shut with the player inside. With `by_itself`
## the lift does not wait for a button.
func seal(which: Elevator, by_itself: bool) -> void:
	which.panel_enabled = not by_itself
	var held := 0.0
	while not (which.state == Elevator.State.CLOSED and which.has_player()):
		await tick()
		if which.state == Elevator.State.CLOSED and not which.call_enabled and not which.has_player():
			which.open()
		if by_itself and which.state == Elevator.State.OPEN and which.has_player() and not which.is_doorway_blocked():
			held += get_physics_process_delta_time()
			if held > 1.1:
				held = 0.0
				which.close()
		else:
			held = 0.0


func count_floors(which: Elevator, floors: Array, every: float) -> void:
	for f: Variant in floors:
		which.set_display(str(f))
		await wait(every)


func lamps(mode: CeilingLamp.Mode, which := []) -> void:
	for i in building.lamps.size():
		if which.is_empty() or i in which:
			building.lamps[i].set_mode(mode)


## Darkness that rolls in lamp by lamp.
func fail_lamps(which: Array, every := 0.18) -> void:
	for i: int in which:
		building.lamps[i].fail()
		await wait(every)


func glitch_flash(time: float) -> void:
	if not Settings.values.reduce_flashing:
		world.fade_requested.emit(0.85, 0.0)
		world.fade_requested.emit(0.0, time)


## Footsteps that approach from behind and stop when the player turns.
func follow_steps(from: Vector3, to: Vector3, surface := "bare") -> void:
	var steps := int(from.distance_to(to) / 0.8)
	for i in steps:
		var p := from.lerp(to, float(i) / steps)
		if facing(p, 0.35) or distance(p) < 1.6:
			return
		Audio.play_at(building, "step_%s_%d" % [surface, i % 4], p, 3.0, randf_range(0.8, 0.95))
		await wait(randf_range(0.42, 0.6))

# Same beats in the recorded future and the occupied room.
func shift_beats(preview: bool) -> void:
	var chair := rooms.desk_chair
	var speaker: Node3D = rooms.wall_monitor if preview else chair
	rooms.security_light.visible = true
	Audio.play_at(speaker,"switch",Vector3.ZERO,-10)
	await wait(0.78)
	rooms.security_light.visible = false
	await wait(0.16)
	rooms.security_light.visible = true
	var t := chair.create_tween().set_parallel()
	t.set_trans(Tween.TRANS_SINE)
	t.tween_property(chair,"position:z",16.36,0.84)
	t.tween_property(chair,"rotation:y",-0.76,1.03)
	Audio.play_at(speaker,"scratch",Vector3.ZERO,-13,0.75)
	await wait(1.13)
	for i in 2:
		Audio.play_at(speaker,"knock",Vector3.ZERO,-8-i*3,0.88+i*0.08)
		await wait(0.32)
	await wait(0.7)
	if preview:
		chair.position.z = 15.75
		chair.rotation.y = 0
		rooms.security_light.visible = false
	else:
		story.flags["shift_return"] = true

func preview_shift(screen: CctvScreen) -> void:
	world.avatar_follows = false
	world.avatar.stand(Vector3(5.95,0,17.64),PI,false)
	world.avatar.reset_physics_interpolation()
	world.avatar.walk_speed = 1.1
	var t := world.avatar.create_tween()
	t.tween_property(world.avatar,"position:z",16.51,1.09)
	t.tween_callback(func(): world.avatar.walk_speed = 0)
	t.tween_property(world.avatar,"rotation:y",5.45,0.76).set_trans(Tween.TRANS_SINE)
	world.cam(&"room").set_caption(tr("S8_CAM"))
	screen.show_camera(world.cam(&"room"))
	screen.glitch(0.15)
	await shift_beats(true)
	screen.turn_off()
	world.cam(&"room").set_caption("CAM 06")
	world.avatar_follows = true
	story.flags["shift_preview"] = true
	phone.add_message("S8_CAM","S8_ECHO",true)
