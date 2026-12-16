@tool
class_name Interactable
extends Area3D
## A thing the player can look at and use. `prompt` is a translation key.

signal interacted

@export var prompt := "PROMPT_USE"
@export var enabled := true


static func create(parent: Node3D, node_name: String, prompt_key: String, center: Vector3, size: Vector3) -> Interactable:
	var it := Interactable.new()
	it.name = node_name
	it.prompt = prompt_key
	it.collision_layer = Kit.LAYER_INTERACT
	it.collision_mask = 0
	it.monitoring = false
	it.position = center
	parent.add_child(it)
	Kit.collider(it, Vector3.ZERO, size)
	return it


func interact() -> void:
	if enabled:
		interacted.emit()
