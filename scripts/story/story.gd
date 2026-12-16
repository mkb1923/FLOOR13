class_name Story
extends Node
## Runs one chapter at a time and remembers what the player has found out.
## Everything that happens in the world arrives here as an event id such as
## "zone:mid", "use:telephone" or "call:pressed".

signal keypad_result(code: String)
signal reader_closed

const CHECKPOINTS := {
	"arrival": ["res://scripts/story/prologue.gd", "arrival"],
	"dispatch": ["res://scripts/story/prologue.gd", "dispatch"],
	"prologue": ["res://scripts/story/prologue.gd", "start"],
	"ch1": ["res://scripts/story/chapter_1.gd", "start"],
	"ch2": ["res://scripts/story/chapter_2.gd", "start"],
	"ch3": ["res://scripts/story/chapter_3.gd", "start"],
	"ch3_security": ["res://scripts/story/chapter_3.gd", "security"],
	"rescue": ["res://scripts/story/return_ticket.gd","lead"],
	"archive": ["res://scripts/story/return_ticket.gd","archive"],
	"misdial": ["res://scripts/story/return_ticket.gd","exit"],
	"ch4": ["res://scripts/story/chapter_4.gd", "start"],
	"ch4_room": ["res://scripts/story/chapter_4.gd", "room"],
	"ch4_chase": ["res://scripts/story/chapter_4.gd", "chase"],
	"ch4_after": ["res://scripts/story/chapter_4.gd", "after"],
	"hunt": ["res://scripts/story/hunt.gd","search"],
	"ch5": ["res://scripts/story/chapter_5.gd", "start"],
	"ch5_collapse": ["res://scripts/story/chapter_5.gd", "collapse"],
	"ch6": ["res://scripts/story/chapter_6.gd", "start"],
	"ch6_stairs": ["res://scripts/story/chapter_6.gd", "stairs"],
}

var world: World
var chapter: Chapter
var checkpoint := ""
## Discoveries and facts that outlive a chapter, e.g. "plan", "code".
var flags: Dictionary = {}

## Event id -> running number, so nothing is missed between two frames.
var _seen: Dictionary[StringName, int] = {}
var _count := 0


func setup(w: World) -> void:
	world = w
	for place: Place in [world.building, world.ground, world.stairs]:
		place.zone_entered.connect(func(zone: StringName) -> void:
			post("zone:" + zone)
			world.loops.fire("zone:" + zone))
		place.used.connect(_on_used)
	for lift: Elevator in [world.elevator, world.ground_lift]:
		lift.call_pressed.connect(post.bind("call:pressed"))
		lift.panel_pressed.connect(post.bind("panel:pressed"))
		lift.refused.connect(func(where: StringName) -> void:
			post("refused:" + where)
			if chapter:
				chapter.on_refused(where))
		lift.obstructed.connect(world._respond.bind(&"obstruction", "LINE_OBSTRUCTED"))


## Starts at a checkpoint, optionally with saved knowledge.
func begin(id: String, saved := {}) -> void:
	if saved:
		flags = (saved.get("flags", {}) as Dictionary).duplicate()
		world.phone.restore(saved.get("phone", {}))
	elif id not in ["arrival","dispatch","prologue"]:
		world.phone.restore(default_phone(id))
	checkpoint = id
	_run(id, true)


## Moves on without a break in the world and remembers the new position.
func advance(id: String) -> void:
	if id in ["ch1","ch2","ch4","ch6"]:
		Progress.earn(id)
	checkpoint = id
	Progress.store(id, save())
	_run(id, false)


## Same chapter, safer restart point.
func mark(id: String) -> void:
	if id in ["ch4_after","ch5_collapse"]:
		Progress.earn(id)
	checkpoint = id
	Progress.store(id, save())


func save() -> Dictionary:
	return {"rules":world.rules.snapshot(),"flags": flags.duplicate(), "phone": world.phone.save(), "survival":world.survival.save()}


func finish(ending: String) -> void:
	if chapter:
		chapter.queue_free()
		chapter = null
	world.goals.task("")
	world.ended.emit(ending)


func discover(flag: String, note: String) -> void:
	if not flags.has(flag):
		flags[flag] = true
		if flag=="courier":
			Progress.earn("courier")
		world.phone.add_note(note)
		Progress.store(checkpoint, save())


func post(id: StringName) -> void:
	_count += 1
	_seen[id] = _count


func mark_now() -> int:
	return _count


func seen_since(id: StringName, since: int) -> bool:
	return _seen.get(id, -1) > since


func _run(id: String, fresh: bool) -> void:
	if chapter:
		chapter.queue_free()
	var entry: Array = CHECKPOINTS[id]
	chapter = (load(entry[0]) as GDScript).new()
	chapter.name = "Chapter_" + id
	add_child(chapter)
	world.goals.task(id)
	chapter.start(self, entry[1], fresh)


func _on_used(what: StringName) -> void:
	world.reach.perform(String(what))
	world.survival.emit_noise(0.85 if world.building.doors.has(String(what)) else 0.56)
	post("use:" + what)
	if chapter == null or not chapter.handles(what):
		world.loops.use(what)


## A plausible phone for jumping straight to a checkpoint (development only).
static func default_phone(id: String) -> Dictionary:
	var order := CHECKPOINTS.keys().find(id)
	return {"time": "03:13", "reception": 0, "parcel": id in ["rescue","archive","misdial","hunt","ch1", "ch2", "ch3", "ch3_security", "ch4", "ch4_room", "ch4_chase", "ch4_after", "ch5", "ch5_collapse"],
		"delivery": {"address": "PHONE_ADDRESS_1301", "status": "PHONE_STATUS_ACTIVE", "note": "PHONE_NOTE", "reward": "PHONE_REWARD"},
		"flashlight": order >= CHECKPOINTS.keys().find("ch3")}
