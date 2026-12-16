class_name RigAnimator
extends Node3D
## Drives a Rig skeleton with procedural clips. Time is sampled in uneven
## steps and joints overshoot, which keeps the motion from ever looking human.

## Distance covered by one full stride, so feet match the ground speed.
const STRIDE := {"stalk":1.04,"withdraw":2.9,"walk": 1.35, "sprint": 2.33, "dart": 3.4, "crawl": 2.1}
const DOWN: Array[String] = ["arm", "fore", "hand", "thigh", "shin", "foot"]

var skeleton: Skeleton3D
var clip := "stare"
## 0 hangs slightly open, 1 is unhinged.
var jaw := 0.15
## Uneven sampling and random joint snaps. 0 for ordinary people.
var unnatural := 1.0
var ground_speed := 0.0
## World position the head strains towards, or null.
var watch: Variant = null

var age := 0.0
var _time := 0.0
var _since_sample := 0.0
var _phase := 0.0
var _sample := 0.0
var _index: Dictionary[String, int] = {}
var _pose: Dictionary[String, Vector3] = {}
var _tips: Array = []
var _snap := Vector3.ZERO
var _snap_left := 0.0
var _next_snap := 2.0


func setup(layout: Dictionary) -> void:
	skeleton = Rig.build_skeleton(layout)
	add_child(skeleton)
	for b: Array in Rig.bones(layout):
		_index[b[0]] = skeleton.find_bone(b[0])
		if b[0].begins_with("foot") or b[0].begins_with("hand"):
			_tips.append([_index[b[0]], b[3] - b[2], b[0].begins_with("foot")])
	advance(0.0, true)


func play(new_clip: String, instant := true) -> void:
	if clip != new_clip:
		clip = new_clip
		age = 0
		if instant: _phase = randf()
		if instant and skeleton:
			advance(0.0, true)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		advance(delta)


func advance(delta: float, instant := false) -> void:
	age += delta
	_time += delta
	_phase = fmod(_phase + ground_speed * delta / STRIDE.get(clip, 1.0), 1.0)
	_since_sample += delta
	_sample -= delta
	if _sample > 0.0 and not instant:
		return
	# 10-30 samples a second, never evenly spaced.
	_sample = randf_range(0.03, 0.1) * unnatural if clip != "stare" else 0.0
	if clip in ["sprint", "crawl","dart","lurch"]:
		_sample = minf(_sample, 0.033)
	_twitch(delta)
	_pose.clear()
	call("_clip_" + clip, _phase * TAU, _time)
	var inhale := pow(maxf(0.0,sin(_time*2.9+sin(_time*0.8))),3.0)
	var reach := 0.0 if clip!="lurch" else 1.0
	_set_mid("jaw", jaw*30.0+unnatural*(inhale*7.0+reach*16.0))
	if unnatural>0:
		var chest: Vector3 = _pose.get("chest",Vector3.ZERO)
		chest.x -= inhale*2.7
		if clip in ["walk","stalk","sprint","crawl"]:
			chest.y += sin(_phase*TAU-.41)*(9.0 if clip=="crawl" else 4.0)
			chest.z += sin(_phase*TAU+.26)*3.5
		elif clip in ["search","stare","peer"]:
			chest.z += sin(_time*1.46)*2.8
		elif clip=="lurch":
			chest.x += 11.*sin(minf(age*6.,PI))
		_pose["chest"] = chest
		if clip=="crawl" or clip=="sprint":
			var beat:=_phase*TAU
			_pose["head"].z += 8.0*sin(beat+0.52)
			_pose["head"].x += (10. if clip=="crawl" else 5.)*sin(beat*2.-.53)
			_pose["head"].y -= 6.*sin(beat-.12)
		if clip=="dart":
			_pose["head"].z -= 23.*exp(-5.*_time)
			_pose["head"].x += 12.*sin(_phase*TAU)
	var blend := 1.0 if instant else 1.-exp(-_since_sample*lerpf(10.,27.,smoothstep(0,.19,age)))
	_since_sample = 0.
	for bone: String in _index:
		var deg: Vector3 = _pose.get(bone, Vector3.ZERO)
		var goal := Quaternion.from_euler(deg * PI / 180.0)
		var i := _index[bone]
		skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(goal, blend))
	if watch != null:
		_aim_head()
	_ground()


func _twitch(delta: float) -> void:
	_next_snap -= delta
	_snap_left -= delta
	if _snap_left <= 0.0:
		_snap = Vector3.ZERO
	if _next_snap <= 0.0 and unnatural > 0.0:
		_next_snap = randf_range(0.5, 3.6)
		_snap_left = randf_range(0.06, 0.4)
		_snap = Vector3(randf_range(-14, 10), randf_range(-38, 38), randf_range(-34, 34)) * unnatural


## Keeps the lowest foot (or hand, when crawling) on the floor.
func _ground() -> void:
	var low := INF
	for tip: Array in _tips:
		if tip[2] or clip == "crawl":
			var t := skeleton.get_bone_global_pose(tip[0])
			low = minf(low, minf((t * (tip[1] as Vector3)).y, t.origin.y - 0.07))
	skeleton.position.y = -low - 0.01


func _aim_head() -> void:
	var i := _index["head"]
	var parent := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(i))
	var at := (skeleton.global_transform * skeleton.get_bone_global_pose(i)).origin
	var local := parent.basis.orthonormalized().inverse() * ((watch as Vector3) - at).normalized()
	var yaw := clampf(atan2(local.x, local.z), -1.3, 1.3)
	var pitch := clampf(-asin(clampf(local.y, -1.0, 1.0)), -1.3, 0.9)
	var tilt: float = deg_to_rad(_pose.get("head", Vector3.ZERO).z)
	var goal := Quaternion.from_euler(Vector3(pitch,yaw,tilt))
	skeleton.set_bone_pose_rotation(i,skeleton.get_bone_pose_rotation(i).slerp(goal,0.83 if clip=="lurch" else 0.64))


func _set_mid(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	_pose[bone] = Vector3(x, y, z)


## side +1 left, -1 right. z > 0 lifts a limb outwards.
func _limb(bone: String, side: float, x: float, y := 0.0, z := 0.0) -> void:
	_pose[bone + ("_l" if side > 0.0 else "_r")] = Vector3(x, y * side, z * side)


# --- Clips. Up-pointing bones bend forwards with +x, limbs swing forwards with -x.

func _clip_stare(_p: float, t: float) -> void:
	var breath := sin(t * 0.9) * 1.2
	_set_mid("spine", 9.0 + breath)
	_set_mid("chest", 13.0 + breath, 0.0, 4.0)
	_set_mid("neck", 20.0 + _snap.x * 0.4, _snap.y * 0.4, 9.0)
	_set_mid("head", -24.0 + _snap.x, _snap.y, 21.0 + _snap.z + 7.0*tanh(sin(t*1.7)*4.0))
	for s: float in [1.0, -1.0]:
		_limb("arm", s, 4.0 if s > 0.0 else -7.0, 0.0, -31.0)
		_limb("fore", s, -9.0 if s > 0.0 else -3.0, 0.0, 3.0)
		_limb("hand", s, -12.0, 0.0, 6.0 + 2.0 * sin(t * 7.0 + s))
		_limb("thigh", s, -5.0 if s > 0.0 else 3.0, 0.0, 0.0)
		_limb("shin", s, 8.0 if s > 0.0 else 3.0)
		_limb("foot", s, -4.0)


func _clip_walk(p: float, t: float) -> void:
	var odd := unnatural
	_set_mid("hips", 2.0, 5.0 * sin(p), 4.0 * cos(p) * (1.0 + odd))
	_set_mid("spine", 5.0 + 9.0 * odd, -4.0 * sin(p))
	_set_mid("chest", 4.0 + 10.0 * odd, -6.0 * sin(p), -5.0 * odd * cos(p))
	_set_mid("neck", 3.0 + 14.0 * odd + _snap.x * 0.4, _snap.y * 0.3, 8.0 * odd * sin(p))
	_set_mid("head", -4.0 - 18.0 * odd + _snap.x, _snap.y, 14.0 * odd * sin(p + 0.8) + _snap.z)
	for s: float in [1.0, -1.0]:
		var q := p if s > 0.0 else p + PI
		# The right leg drags on the entity.
		var limp := 1.0 - 0.45 * odd * (1.0 if s < 0.0 else 0.0)
		_limb("thigh", s, (-6.0 - 25.0 * sin(q)) * limp, 0.0, 0.0)
		_limb("shin", s, (10.0 + 34.0 * maxf(0.0, sin(q + 1.9))) * limp)
		_limb("foot", s, -8.0 * sin(q) * limp)
		_limb("arm", s, 18.0 * sin(q) * (1.0 - 0.6 * odd), 0.0, -30.0 + 3.0 * odd * sin(t * 3.0 + s))
		_limb("fore", s, -14.0 - 6.0 * sin(q + 0.6))
		_limb("hand", s, -8.0 * odd)


func _clip_carry(p: float, t: float) -> void:
	_clip_walk(p, t)
	for s: float in [1.0, -1.0]:
		_limb("arm", s, -24.0, 0.0, -30.0)
		_limb("fore", s, -68.0, 20.0, -4.0)


func _clip_sprint(p: float, t: float) -> void:
	_set_mid("hips", 14.0, 12.0 * sin(p), 7.0 * cos(p))
	_set_mid("spine", 17.0 + 5.0 * sin(2.0 * p), -8.0 * sin(p))
	_set_mid("chest", 15.0, -14.0 * sin(p), 14.0 * sin(p + 0.5) + 4.0 * sin(3.0*t))
	_set_mid("neck", -16.0 + _snap.x, 10.0 * sin(p * 2.0 + 1.0) + _snap.y * 0.5, 12.0 * sin(p + 0.9))
	_set_mid("head", -18.0, _snap.y * 0.6, 13.0 * sin(p + 1.7) + 10.0 * tanh(4.0 * sin(t * 1.8)) + _snap.z)
	for s: float in [1.0, -1.0]:
		var q := p if s > 0.0 else p + PI + 0.35
		_limb("thigh", s, -26.0 - 52.0 * sin(q), 0.0, 4.0)
		_limb("shin", s, 24.0 + 72.0 * maxf(0.0, sin(q + 2.1)))
		_limb("foot", s, 16.0 * sin(q + 2.0))
		# One arm reaches, the other whips behind.
		if s > 0.0:
			_limb("arm", s, -78.0 + 26.0 * sin(q * 2.0), 0.0, -22.0 + 12.0 * sin(q))
			_limb("fore", s, -22.0 - 24.0 * sin(q + 0.5), 0.0, 8.0)
		else:
			_limb("arm", s, 22.0 + 62.0 * sin(q), 0.0, -4.0 + 16.0 * sin(q * 2.0))
			_limb("fore", s, -34.0 + 30.0 * sin(q + 0.8), 0.0, 14.0)
		_limb("hand", s, 34.0 * sin(q * 2.0 + t * 9.0), 0.0, 10.0)


func _clip_dart(p: float, t: float) -> void:
	_clip_sprint(p, t)
	_set_mid("spine", 34.0)
	_set_mid("chest", 24.0, 0.0, 12.0 * sin(p))
	_set_mid("neck", -30.0, _snap.y, 20.0)
	for s: float in [1.0, -1.0]:
		_limb("arm", s, 64.0 + 18.0 * sin(p + s), 0.0, -14.0)
		_limb("fore", s, -8.0 - 20.0 * sin(p * 2.0 + s))


## On all fours, spine level, face lifted towards the prey.
func _clip_crawl(p: float, t: float) -> void:
	_set_mid("hips", 74.0 + 5.0 * sin(2.0 * p), 10.0 * sin(p), 9.0 * cos(p))
	_set_mid("spine", 8.0 - 8.0 * sin(2.0 * p), 10.0 * sin(p))
	_set_mid("chest", 4.0, 13.0 * sin(p), 10.0 * cos(p))
	_set_mid("neck", -42.0 + _snap.x, 14.0 * sin(p * 2.0), 30.0 * sin(p + 0.6))
	_set_mid("head", -48.0, _snap.y * 0.5, 26.0 * sin(p * 0.5 + 0.4)+11.0*tanh(sin(3.5*t)*5.0) + _snap.z)
	for s: float in [1.0, -1.0]:
		var q := p if s > 0.0 else p + PI + 0.5
		# Elbows and knees splayed like a spider's, hands and feet planted.
		_limb("thigh", s, -98.0 - 34.0 * sin(q + PI), 0.0, 24.0)
		_limb("shin", s, 62.0 + 36.0 * maxf(0.0, sin(q + PI + 1.8)), 0.0, -14.0)
		_limb("foot", s, -30.0)
		_limb("arm", s, -86.0 - 36.0 * sin(q), 0.0, 22.0 + 10.0 * maxf(0.0, cos(q)))
		_limb("fore", s, -8.0 - 34.0 * maxf(0.0, sin(q + 1.6)), 0.0, -62.0)
		_limb("hand", s, -30.0 + 10.0 * sin(t * 11.0 + s), 0.0, 14.0)


## Folded over a railing, looking straight down.
func _clip_peer(_p: float, t: float) -> void:
	_set_mid("hips", 28.0)
	_set_mid("spine", 38.0)
	_set_mid("chest", 30.0 + 2.0 * sin(t * 1.3))
	_set_mid("neck", 18.0 + _snap.x, 0.0, 24.0)
	_set_mid("head", 6.0, _snap.y, 34.0 + _snap.z)
	for s: float in [1.0, -1.0]:
		_limb("thigh", s, -28.0)
		_limb("arm", s, -62.0 + 14.0 * s, 0.0, -16.0)
		_limb("fore", s, -16.0)
		_limb("hand", s, 40.0)


func _clip_lurch(_p: float, t: float) -> void:
	var grab := smoothstep(0.03,0.22,age)-0.56*smoothstep(0.24,0.47,age)
	_set_mid("hips", 4.0+grab*9.0)
	_set_mid("spine", 16.0)
	_set_mid("chest", 14.0, 0.0, 7.0)
	_set_mid("neck", 4.0, 0.0, 20.0)
	_set_mid("head", -24.0 + 4.0 * sin(t * 41.0), 5.0 * sin(t * 53.0), 30.0)
	for s: float in [1.0, -1.0]:
		_limb("arm", s, -51.0-grab*45 + 8.0 * s + 13.0*sin(t*12+s), 0.0, 4.0)
		_limb("fore", s, -26.0, 0.0, -18.0)
		_limb("hand", s, 26.0 + 8.0 * sin(t * 37.0 + s))
		_limb("thigh", s, -22.0 if s > 0.0 else 14.0)
		_limb("shin", s, 24.0)

func _clip_search(p: float,t: float) -> void:
	_clip_stare(p,t)
	var scan := tanh(3.4*sin(age*2.0))
	_set_mid("chest",24+sin(t*3),scan*17,8)
	_set_mid("neck",17,scan*25,-12)
	_set_mid("head",-18,19*tanh(4*sin(age*2.0+0.6)),12+scan*28)
	_limb("arm",1,-32+scan*14,17,-12)

func _clip_stalk(p: float,t: float) -> void:
	_clip_walk(p,t)
	_set_mid("spine",26,6*sin(p),-8)
	_set_mid("chest",17,11*sin(p+0.48),8)
	_set_mid("head",-41,10*sin(p*0.5),22)
	_limb("fore",-1,-42+18*cos(p),0,8)

func _clip_withdraw(p: float,t: float) -> void:
	_clip_dart(p,t)
	_set_mid("chest",29,-23,7)
	_set_mid("head",-28,57,22*sin(p))
