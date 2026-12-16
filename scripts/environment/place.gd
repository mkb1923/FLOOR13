@tool
class_name Place
extends Node3D
## A location: reports zones the player walks into and things they use.

signal zone_entered(zone: StringName)
signal used(what: StringName)

## Named interactables that chapters enable, disable and relabel.
var items: Dictionary[String, Interactable] = {}


func item(id: String, prompt: String, center: Vector3, size: Vector3, parent: Node3D = null) -> Interactable:
	var it := Interactable.create(parent if parent else self, "Item_" + id, prompt, center, size)
	it.interacted.connect(used.emit.bind(StringName(id)))
	items[id] = it
	return it


func zone(id: String, center: Vector3, size: Vector3) -> Area3D:
	var area := Kit.zone(self, "Zone_" + id, center, size)
	area.body_entered.connect(func(_b: Node3D) -> void: zone_entered.emit(StringName(id)))
	return area


func _group(n: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	add_child(g)
	return g
