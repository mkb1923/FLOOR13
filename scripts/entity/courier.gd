class_name Courier
extends Node3D
## A delivery courier. Never visible to the player's own eyes: it stands in
## for the player, and for those before them, on cameras and photographs.

var rig: RigAnimator
var walk_speed := 0.0:
	set(value):
		walk_speed = value
		rig.ground_speed = value
var _tween: Tween
var _package: MeshInstance3D
var _body: MeshInstance3D


func _ready() -> void:
	rig = RigAnimator.new()
	rig.unnatural = 0.0
	add_child(rig)
	rig.setup(Rig.COURIER)
	rig.play("carry")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/courier.gdshader")
	var body := MeshInstance3D.new()
	body.mesh = load("res://assets/meshes/courier.res")
	body.material_override = mat
	body.extra_cull_margin = 1.0
	rig.skeleton.add_child(body)
	_body = body
	body.skin = rig.skeleton.create_skin_from_rest_transforms()
	body.skeleton = body.get_path_to(rig.skeleton)
	var b := MeshBatch.new()
	b.box(Kit.cardboard(), Vector3(0, 1.1, 0.36), Vector3(0.34, 0.24, 0.26), 0.006)
	_package = b.commit(self, "Package")
	for m: GeometryInstance3D in [body, _package]:
		m.layers = Kit.VISUAL_CCTV
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func stand(at: Vector3, yaw: float, carrying := true) -> void:
	if _tween:
		_tween.kill()
	walk_speed = 0.0
	position = at
	rotation.y = yaw
	reset_physics_interpolation()
	carry(carrying)
	show()


func carry(on: bool) -> void:
	_package.visible = on
	rig.play("carry" if on else "walk")


## A shape at the end of a corridor, for the player's own eyes.
func become_silhouette() -> void:
	_body.layers = 1
	_package.layers = 1
	_body.material_override = Kit.plain(Color(0.004, 0.004, 0.005), 1.0)


func walk(from: Vector3, to: Vector3, time: float) -> void:
	stand(from, atan2(to.x - from.x, to.z - from.z))
	walk_speed = from.distance_to(to) / time
	_tween = create_tween()
	_tween.tween_property(self, "position", to, time)
	await get_tree().create_timer(time, false).timeout
	walk_speed = 0.0
