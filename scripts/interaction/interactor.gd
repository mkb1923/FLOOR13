class_name Interactor
extends RayCast3D
## Looks for an Interactable in front of the camera and triggers it.

signal target_changed(target: Interactable)

const REACH := 2.1

var buffered := 0.0
var active := true:
	set(value):
		active = value
		if not value:
			buffered = 0.0
			if target:
				target = null
				target_changed.emit(null)
var target: Interactable


func _ready() -> void:
	target_position = Vector3.FORWARD * REACH
	collision_mask = Kit.LAYER_WORLD | Kit.LAYER_INTERACT
	collide_with_areas = true
	hit_from_inside = true


func _physics_process(_delta: float) -> void:
	var found: Interactable = null
	if active and is_colliding():
		found = get_collider() as Interactable
		if found and not found.enabled:
			found = null
	if found != target:
		target = found
		target_changed.emit(target)
	if buffered > 0.0:
		if target:
			buffered = 0.0
			target.interact()
		else:
			buffered = maxf(0.0, buffered - _delta)


func _unhandled_input(event: InputEvent) -> void:
	if active and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		buffered = 0.14
		force_raycast_update()
		_physics_process(0.0)
