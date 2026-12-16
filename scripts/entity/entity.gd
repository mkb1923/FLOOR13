class_name Entity
extends Node3D
## The entity: atmospheric appearances, scripted moves and lethal pursuit.
## Pursuit follows the trail the player actually walked, so it can never cut
## through walls or reach a place the player could not.

signal caught
## The pursuit ran into a door the player barred.
signal shut_out

enum Seen { EVERYWHERE, CAMERAS_ONLY, SHADOW_ONLY }

const CATCH_DISTANCE := 0.95
const TRAIL_STEP := 0.3
const DOOR_DELAY := 0.75

var rig: RigAnimator
var chasing := false
## Pursuit pace. Always a little slower than a sprinting player up close.
var chase_speed := 4.0
var chase_clip := "sprint"
var decay := 0.3:
	set(value):
		decay = value
		if _skin:
			_skin.set_shader_parameter(&"decay", value)
			rig.jaw = 0.1 + value * 0.55

var visage:=preload("res://scripts/entity/grin.gd").new()
var _skin: ShaderMaterial
var _coat := ShaderMaterial.new()
var _hair: ShaderMaterial
var _meshes: Array[GeometryInstance3D] = []
var _tween: Tween
var _player: Player
var _trail: Array[Vector3] = []
var _door_wait := 0.0
var _frozen := 0.0
var _step := 0.0
var _last := Vector3.ZERO
var final_sprint:=false
var _corner_load:=0.
var _ramp := 0.0


func _ready() -> void:
	rig = RigAnimator.new()
	add_child(rig)
	rig.setup(Rig.ENTITY)
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://shaders/skin.gdshader")
	_skin.set_shader_parameter("pores",load("res://assets/textures/dermis_normal.png"))
	_skin.set_shader_parameter("grain",load("res://assets/textures/dermis_rough.png"))
	_skin.set_shader_parameter(&"noise_tex", load("res://assets/textures/surface_noise.res"))
	var body := MeshInstance3D.new()
	body.mesh = load("res://assets/meshes/entity.res")
	body.material_override = _skin
	body.extra_cull_margin = 1.5
	rig.skeleton.add_child(body)
	body.skin = rig.skeleton.create_skin_from_rest_transforms()
	body.skeleton = body.get_path_to(rig.skeleton)
	_meshes.append(body)
	var apron := MeshInstance3D.new()
	apron.mesh = preload("res://assets/meshes/keeper_coat.res")
	_coat.shader = preload("res://shaders/keeper.gdshader")
	_coat.set_shader_parameter("grain",preload("res://assets/textures/dermis_rough.png"))
	apron.material_override = _coat
	apron.extra_cull_margin = 1.5
	rig.skeleton.add_child(apron)
	apron.skin = body.skin
	apron.skeleton = apron.get_path_to(rig.skeleton)
	_meshes.append(apron)
	_grow_hair()
	var skull:=BoneAttachment3D.new()
	skull.bone_name="head"
	rig.skeleton.add_child(skull)
	skull.add_child(visage)
	visage.position=Vector3(0,.097,.042)
	visage.visibility_range_end=19.
	_meshes.append(visage)
	_fingers()
	decay = decay
	set_physics_process(false)
	hide()


func _process(_delta: float) -> void:
	if visible:
		visage.pose(.93 if rig.clip=="lurch" else .48 if chasing else .08+.14*sin(rig.age*2.2),rig.age)
		var head := rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(rig.skeleton.find_bone("head"))
		var fall := Vector3.DOWN - global_basis.z * minf(rig.ground_speed * 0.12, 0.7)
		_hair.set_shader_parameter(&"fall", head.basis.orthonormalized().inverse() * fall.normalized())


# --- Appearances ------------------------------------------------------------

func appear(at: Vector3, look_at_point: Vector3, clip := "stare", seen := Seen.EVERYWHERE) -> void:
	_stop()
	position = at
	_last = at
	face(look_at_point)
	set_seen(seen)
	rig.play(clip)
	rig.ground_speed = 0.0
	reset_physics_interpolation()
	show()


func vanish() -> void:
	_stop()
	rig.watch = null
	hide()


func face(point: Vector3) -> void:
	var d := point - position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = atan2(d.x, d.z)


func set_seen(seen: Seen) -> void:
	for m in _meshes:
		m.layers = Kit.VISUAL_GHOST if seen == Seen.CAMERAS_ONLY else 1
		m.cast_shadow = {
			Seen.EVERYWHERE: GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			Seen.CAMERAS_ONLY: GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			Seen.SHADOW_ONLY: GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY}[seen]


## 0 natural skin, 1 a black cut-out for distant silhouettes.
func set_darkness(value: float) -> void:
	_skin.set_shader_parameter(&"darkness", value)
	_coat.set_shader_parameter(&"darkness",value)
	visage.mat.set_shader_parameter("shade",value)


func move_to(to: Vector3, time: float, clip: String) -> void:
	if _tween:
		_tween.kill()
	face(to)
	rig.play(clip,false)
	rig.ground_speed = position.distance_to(to) / maxf(time, 0.01)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "position", to, time)


## A crossing that is over almost before it registers (0.3-0.7 s).
func dart(from: Vector3, to: Vector3, time: float, seen := Seen.EVERYWHERE) -> void:
	appear(from, to, "dart", seen)
	move_to(to, time, "dart")
	await get_tree().create_timer(time, false).timeout
	if not chasing:
		vanish()


# --- Pursuit ----------------------------------------------------------------

## `route` leads from the entity to where the player is now.
func chase(player: Player, route: Array[Vector3], speed: float, clip := "sprint") -> void:
	_stop()
	set_seen(Seen.EVERYWHERE)
	set_darkness(0.0)
	_player = player
	_vocal = 0.2
	chase_speed = speed * [.94,1.,1.06][Settings.values.difficulty]
	if speed>=3.5 and clip=="sprint":
		chase_speed=Player.SPRINT_SPEED*float([1.1,1.145,1.2][Settings.values.difficulty])
	chase_clip = clip
	position = route[0]
	_last = position
	_trail = route.slice(1)
	_trail.append(player.global_position)
	_door_wait = 0.0
	_frozen = 0.0
	chasing = true
	rig.play(clip,not visible)
	reset_physics_interpolation()
	show()
	_ramp = 0.0
	set_physics_process(true)


func stop_chase() -> void:
	_stop()


## Holds the pursuit in place for a scripted beat.
func freeze(seconds: float) -> void:
	_frozen = seconds


func distance_to_player() -> float:
	return global_position.distance_to(_player.global_position) if _player else INF


## Remaining distance along the trail.
func trail_length() -> float:
	var total := 0.0
	var from := position
	for p in _trail:
		total += from.distance_to(p)
		from = p
	return total


func _stop() -> void:
	if _tween:
		_tween.kill()
	chasing = false
	_trail.clear()
	set_physics_process(false)



var left_step := false
var _last_tone := ""
var _vocal := 0.0

func _physics_process(delta: float) -> void:
	var target := _player.global_position
	if _trail.is_empty() or _trail.back().distance_to(target) > TRAIL_STEP:
		_trail.append(target)
	if not _player.input_enabled:
		return
	if _frozen > 0.0:
		_frozen -= delta
		return
	var gap := global_position.distance_to(target)
	_vocal -= delta
	if _vocal<=0 and gap<19:
		var open := _line_clear(target)
		var tone := "m6_near" if gap<3.3 else ("m6_pursuit" if gap<10 else "m6_far")
		if tone==_last_tone:
			tone = "m6_stalk" if gap>7 or not open else "m6_growl"
		_last_tone = tone
		var voice := Audio.play_at(self,tone,Vector3.UP,-6 if open else -14,randf_range(0.87,1.09))
		if not open:
			voice.attenuation_filter_cutoff_hz = 1200
		_vocal = randf_range(4.0,6.5)
	var clear := gap < 3.5 and _line_clear(target)
	if gap < CATCH_DISTANCE and clear:
		_stop()
		caught.emit()
		return
	if clear and gap < 3.5 and absf(target.y - position.y) < 0.3 and _wide_clear(target):
		_trail = [target]
	var next := _trail[0]
	if _blocked_by_door(next, delta):
		rig.ground_speed = 0.0
		return
	# Falls behind when close, catches up when the player is far ahead.
	var remaining := trail_length()
	var pace := chase_speed
	var turn:=absf(wrapf(atan2(next.x-position.x,next.z-position.z)-rotation.y,-PI,PI))
	# Sharp changes of bearing cost momentum. Straight segments regain full speed.
	_corner_load=move_toward(_corner_load,0.,delta*1.15)
	if turn>.95 and gap>1.7 and not final_sprint:_corner_load=1.
	pace*=1.-.54*_corner_load
	if chase_clip=="crawl": pace*=lerpf(.84,1.33,smoothstep(3.,17.,remaining))
	if not final_sprint and not clear and remaining>gap+1.7: pace*=.88
	if not clear and remaining<6.0 and _player.crouching:
		pace *= 0.79
	var compressed:=_low_ceiling()
	if compressed:pace=minf(pace,1.38 if chase_clip=="sprint" else 1.25)
	rig.play("crawl" if compressed else chase_clip, false)
	_ramp = minf(_ramp + delta * 2.4, 1.0)
	pace *= lerpf(0.45, 1.0, _ramp)
	rig.ground_speed = pace
	var travel := pace * delta
	while travel > 0.0 and not _trail.is_empty():
		next = _trail[0]
		var d := position.distance_to(next)
		if d <= travel:
			position = next
			_trail.pop_front()
			travel -= d
		else:
			var dir := (next - position) / d
			position += dir * travel
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-14.0 * delta))
			travel = 0.0
	rig.watch = _player.head.global_position if clear else next+Vector3.UP*1.45
	_step += position.distance_to(_last)
	_last = position
	if _step > (0.75 if chase_clip == "crawl" else 1.25):
		_step = 0.0
		left_step = not left_step
		var contact := "m6_crawl" if rig.clip=="crawl" else ("m6_left" if left_step else "m6_right")
		Audio.play_at(get_parent(),contact,position,-7,randf_range(0.9,1.08))


func _wide_clear(target: Vector3) -> bool:
	var right := (target-global_position).cross(Vector3.UP).normalized()*0.21
	for side: float in [-1.,1.]:
		var offset := Vector3.UP+right*side
		var query := PhysicsRayQueryParameters3D.create(global_position+offset,target+offset,Kit.LAYER_WORLD)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return false
	return true

func _line_clear(target: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.0, target + Vector3.UP * 0.7, Kit.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _low_ceiling() -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.UP * 1.7, Kit.LAYER_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _blocked_by_door(next: Vector3, delta: float) -> bool:
	var dir := (next - position)
	dir.y = 0.0
	if dir.length() < 0.001:
		return false
	var from := global_position + Vector3.UP
	var q := PhysicsRayQueryParameters3D.create(from, from + dir.normalized() * 0.8, Kit.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	if not (hit.collider as Node).has_meta(&"door"):
		return from.distance_to(hit.position) < minf(dir.length(), 0.15)
	var door: ApartmentDoor = (hit.collider as Node).get_meta(&"door")
	if door.barred:
		_stop()
		shut_out.emit()
		return true
	if _door_wait <= 0.0:
		rig.play("lurch",false)
		_door_wait = (1.44 if door.slot.begins_with("passage") else DOOR_DELAY)*float([1.,.93,.89][Settings.values.difficulty])
		Audio.play_at(get_parent(), "m6_door", position + Vector3.UP, -5.0, 1.1)
	_door_wait -= delta
	if _door_wait <= 0.0:
		door.burst()
	return true


# --- Hair -------------------------------------------------------------------

## Wet strands rooted on the skull; enough to hide half of the face.
func _grow_hair() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	_hair = ShaderMaterial.new()
	_hair.shader = load("res://shaders/hair.gdshader")
	var origin: Vector3 = Rig.ENTITY["head"][1]
	var skull := Vector3(0, 2.09, 0.04) - origin
	var size := Vector3(0.083, 0.098, 0.101)
	var b := MeshBatch.new()
	for i in 236:
		var angle := rng.randf_range(-PI, PI)
		var front := cos(angle)
		# Leave one side of the face and a few patches of scalp bare.
		if (front > 0.55 and sin(angle) > 0.12) or sin(angle * 5.0 + 1.0) > 0.86:
			continue
		var start := rng.randf_range(0.12, 0.75)
		var p := skull + Vector3(sin(angle) * sin(start), cos(start), cos(angle) * sin(start)) * size
		var length := rng.randf_range(0.19, 0.47) * (1.28 if sin(angle) < -0.3 else 0.74)
		var width := rng.randf_range(0.0007, 0.0029)
		var bend := Vector3(rng.randf_range(-0.012, 0.012), 0, rng.randf_range(-0.01, 0.014))
		for k in 8:
			var t := (k + 1) / 8.0
			var polar := lerpf(start, 1.75, minf(t * 2.2, 1.0))
			var q := skull + Vector3(sin(angle) * sin(polar), cos(polar), cos(angle) * sin(polar)) * (size + Vector3.ONE * 0.006)
			if t > 0.45:
				q = p + Vector3(-sin(angle) * 0.004, -length / 5.0, -cos(angle) * 0.002) + bend
			b.cylinder(_hair, p, q, width * (1.0 - t * 0.75) + 0.0003, width * (1.0 - t * 0.9) + 0.0002, 4, false)
			p = q
	var attach := BoneAttachment3D.new()
	attach.bone_name = "head"
	rig.skeleton.add_child(attach)
	_meshes.append(b.commit(attach, "Hair"))
	_meshes[-1].visibility_range_end = 14


func _fingers() -> void:
	var nail := Kit.plain(Color(0.105,0.084,0.071),0.44)
	for side in ["_l","_r"]:
		var s := 1.0 if side=="_l" else -1.0
		var socket := BoneAttachment3D.new()
		socket.bone_name = "hand"+side
		rig.skeleton.add_child(socket)
		var batch := MeshBatch.new()
		var tendon := Kit.plain(Color("493933"),0.57)
		batch.cylinder(tendon,Vector3(.032*s,-.077,.013),Vector3(-.029*s,-.13,.05),.017,.011)
		batch.cylinder(nail,Vector3(-.029*s,-.13,.05),Vector3(-.012*s,-.192,.061),.012,.002)
		for finger in 4:
			var root := Vector3(0.076*s,-0.17,-0.018+finger*0.021)
			var knuckle := root+Vector3(0.039*s,-0.083-0.012*sin(finger),0.006)
			var tip := knuckle+Vector3(-0.013*s,-0.053,0.018)
			var base := Vector3(s*0.03,-0.073,root.z*0.62)
			batch.cylinder(tendon,base,root,0.006,0.01,7)
			batch.sphere(tendon,knuckle,0.0095,Vector3(1,1.25,1),4,7)
			batch.cylinder(nail,root,knuckle,0.009,0.007,6)
			batch.cylinder(nail,knuckle,tip,0.007,0.0035,7)
			batch.cylinder(nail,tip,tip+Vector3(-0.012*s,-0.015+0.002*finger,0.013),0.004,0.0007,6)
		_meshes.append(batch.commit(socket,"Digits"))
		_meshes[-1].visibility_range_end = 13
