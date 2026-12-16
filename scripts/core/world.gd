class_name World
extends Node3D
## One play session. Owns the places, the lifts, the player, the phone, the
## cameras and the entity, and wires them to the story. Freed and
## re-instanced on every restart so no state can leak between attempts.

signal line_requested(key: String, duration: float, speaker: String)
signal hint_requested(key: String, duration: float)
signal action_changed(key: String)
signal notified(sender: String, text: String)
signal read_requested(key: String, art: Control)
signal keypad_requested(title: String)
signal card_requested(text: String, hold: float)
signal fade_requested(alpha: float, duration: float)
signal player_caught
signal ended(ending: String)

const GROUND_AT := Vector3(200, 0, 0)
const STAIRS_AT := Vector3(0, 0, 22.2)

@onready var player: Player = $Player
@onready var elevator: Elevator = $Elevator
@onready var ground_lift: Elevator = $GroundLift
@onready var building: Building = $Building
@onready var ground: Ground = $Ground
@onready var stairs: Stairs = $Stairs
@onready var loops: LoopManager = $LoopManager
@onready var director: HorrorDirector = $HorrorDirector
@onready var story: Story = $Story
@onready var title_camera: Camera3D = $TitleCamera

var environment: Environment
var rules:=preload("res://scripts/core/courier_rules.gd").new()
var strike:=preload("res://scripts/horror/strike.gd").new()
var reach := preload("res://scripts/player/reach.gd").new()
var phone: Phone
var entity: Entity
## Second body for glimpses while the first one is hunting.
var double: Entity
## Stands where the player stands, visible to cameras only.
var avatar: Courier
var cameras: Dictionary[StringName, CctvCamera] = {}
## Where the player has walked since `reset_trail`; pursuits follow it.
var trail: Array[Vector3] = []
var avatar_follows := true
## Set once the entity has reached the player; nothing may hand back control.
var over := false
var survival := Survival.new()


var goals := preload("res://scripts/ui/goals.gd").new()

func _ready() -> void:
	add_child(goals)
	goals.w = self
	environment = ($WorldEnvironment as WorldEnvironment).environment
	entity = Entity.new()
	add_child(entity)
	double = Entity.new()
	add_child(double)
	avatar = Courier.new()
	add_child(avatar)
	for c: Camera3D in [player.camera, title_camera]:
		c.cull_mask = 1 | Kit.VISUAL_HELD
	phone = Phone.new()
	player.camera.add_child(phone)
	player.camera.add_child(reach)
	player.camera.add_child(strike)
	phone.tapped.connect(reach.perform.bind("tap"))
	phone.notified.connect(notified.emit)
	_build_cameras()
	director.player = player
	director.elevator = elevator
	director.building = building
	director.environment = environment
	loops.director = director
	director.line_requested.connect(func(key: String, time: float) -> void: line_requested.emit(key, Audio.speak(key,"",time) if key.begins_with("LINE_") else time, ""))
	director.fade_requested.connect(fade_requested.emit)
	director.flag_raised.connect(loops.set_flag)
	loops.response.connect(_respond)
	ground_lift.approach = ["3", "2", "1", "0"]
	ground_lift.set_display("0")
	entity.caught.connect(_on_caught)
	Settings.changed.connect(_apply_graphics)
	_apply_graphics()
	loops.load_data()
	story.setup(self)
	add_child(survival)
	survival.setup(self)
	add_child(rules)
	rules.setup(self)


## Idle street behind the title screen. Gives nothing away.
func show_title() -> void:
	player.input_enabled = false
	phone.enabled = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	set_outdoors(true)
	ground.set_rain(true)
	Audio.set_ambience({"loop_rain": -13, "loop_city": -20}, 2.0)
	title_camera.make_current()
	title_camera.cull_mask = 0
	ground.set_rain(false)
	var t := create_tween().set_loops()
	t.tween_property(title_camera, "position:x", title_camera.position.x - 1.2, 30.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(title_camera, "position:x", title_camera.position.x, 30.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func start_game(checkpoint := "dispatch", saved := {}) -> void:
	player.camera.make_current()
	survival.restore(saved.get("survival",{}))
	story.begin(checkpoint, saved)
	if saved.get("rules") is Dictionary:rules.restore(saved.rules)


# --- Shared services --------------------------------------------------------

func set_outdoors(on: bool) -> void:
	if not on:
		for drops in ground._rain:
			drops.emitting = false
			drops.visible = false
	environment.background_color = Color(0.006, 0.008, 0.013) if on else Color.BLACK
	environment.ambient_light_color = Color(0.3, 0.38, 0.5) if on else Color(0.42, 0.47, 0.46)
	environment.ambient_light_energy = 0.51 if on else 0.335
	environment.volumetric_fog_density = 0.028 if on else 0.022
	environment.fog_density = 0.012


## Puts the player into the matching spot of the other lift, mid-ride.
func swap_lift(from: Elevator, to: Elevator) -> void:
	to.snap(false)
	to.begin_motion()
	to.set_light(1.0)
	player.teleport(player.global_position - from.global_position + to.global_position, player.yaw)
	reset_trail()
	from.snap(false)
	set_outdoors(to == ground_lift)


func place(at: Vector3, yaw: float) -> void:
	player.teleport(at, yaw)
	reset_trail()


func reset_trail() -> void:
	trail = [player.global_position]


func cam(id: StringName) -> CctvCamera:
	return cameras[id]


## A picture of the player taken by nobody.
func picture(from: Vector3, look: Vector3, stand: Vector3, yaw: float) -> Texture2D:
	avatar_follows = false
	avatar.stand(stand, yaw, phone.has_parcel())
	var c := cam(&"stray")
	c.camera.look_at_from_position(from, look)
	var result := await c.snapshot()
	avatar_follows = true
	return result


func _build_cameras() -> void:
	for c: Array in [
		[&"lobby", "CAM 01  LOBBY", GROUND_AT + Vector3(-3.7, 2.5, 0.5), GROUND_AT + Vector3(0.6, 0.7, 6.2)],
		[&"street", "CAM 02  ENTRANCE", GROUND_AT + Vector3(-2.6, 3.4, 8.6), GROUND_AT + Vector3(4.4, 0.4, 12.2)],
		[&"corridor", "CAM 03", Vector3(1.1, 2.55, 21.6), Vector3(-0.3, 0.7, 11.0)],
		[&"side", "CAM 04", Vector3(8.3, 2.5, 21.8), Vector3(3.4, 0.9, 20.2)],
		[&"lift", "CAM 05", Vector3(-1.15, 2.5, 5.6), Vector3(0.25, 0.8, 0.0)],
		[&"room", "CAM 06", Vector3(3.2, 2.5, 18.9), Vector3(5.6, 0.8, 15.6)],
		[&"stray", "", Vector3(2.0, 2.0, 13.0), Vector3(4.5, 1.0, 11.6)]]:
		cameras[c[0]] = CctvCamera.create(self, c[1], c[2], c[3])
	# The handset camera sees what the courier sees, not the courier.
	phone.camera = CctvCamera.create(self, "", Vector3.ZERO, Vector3.FORWARD, 62.0)
	phone.camera.viewport.size = Vector2i(480, 620)
	phone.camera.camera.cull_mask = 1


func _physics_process(_delta: float) -> void:
	if trail.is_empty() or trail.back().distance_to(player.global_position) > 0.4:
		trail.append(player.global_position)
		if trail.size() > 600:
			trail.remove_at(0)
	if avatar_follows:
		avatar.visible = true
		avatar.global_position = player.global_position
		avatar.rotation.y = player.yaw + PI
		avatar.walk_speed = Vector2(player.velocity.x, player.velocity.z).length()
		avatar.carry(phone.has_parcel())


func _apply_graphics() -> void:
	Settings.apply_graphics(environment, get_viewport())
	player.camera.fov = Settings.values.fov
	get_viewport().use_occlusion_culling = true
	if phone._light:
		phone._light.shadow_enabled = Settings.values.quality>0
		phone._light.shadow_normal_bias = 0.7
		phone._light.shadow_blur = 1.15 if Settings.values.quality>=2 else 0.8
	building.rooms.security_light.shadow_enabled = Settings.values.quality >= 2
	for drops in ground._rain:
		drops.amount_ratio = [0.32, 0.56, 0.8, 1.0][Settings.values.quality]


func _respond(what: StringName, value: String) -> void:
	if what == &"notice":
		read_requested.emit(value, null)
		return
	if building.doors.has(String(what)):
		Audio.play_at(player, "button", Vector3.UP, -6.0, 0.55)
	line_requested.emit(value, Audio.speak(value,"",Chapter.read_time(value)) if value.begins_with("LINE_") else 3.0, "")


func _on_caught() -> void:
	over = true
	survival.close_lens()
	survival.deaths += 1
	var snapshot := story.save()
	if Progress.saved.get("checkpoint","")==story.checkpoint:
		snapshot = Progress.saved.story.duplicate(true)
		snapshot.survival = survival.save()
	Progress.store(story.checkpoint,snapshot)
	player.input_enabled = false
	phone.enabled = false
	phone.set_raised(false)
	keypad_requested.emit("")
	entity.vanish()
	strike.hit("fatal")
	player.shake(.78)
	await get_tree().create_timer(.23,false).timeout
	Audio.reaction("RX_IMPACT","six_out",-14,1.08)
	await get_tree().create_timer(.16,false).timeout
	fade_requested.emit(1.,.055)
	var end:=CanvasLayer.new()
	end.layer=97
	add_child(end)
	var loss:=UiKit.label("P9_BADGE",23,UiKit.RED,5)
	end.add_child(loss)
	loss.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loss.modulate.a=0.
	var envelope:=loss.create_tween()
	envelope.tween_property(loss,"modulate:a",.87,.27)
	envelope.tween_interval(.53)
	envelope.tween_property(loss,"modulate:a",0.,.35)
	await get_tree().create_timer(1.3,false).timeout
	player_caught.emit()
