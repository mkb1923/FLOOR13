class_name LoopManager
extends Node
## Plays the loops described in res://data/loops.json.
## A loop has a `setup` (world state), `responses` (lines for plain
## interactions), `events` (trigger -> actions) and a `ride` (what happens in
## the lift before the next loop). New loops only need new data.

signal loop_started(index: int)
signal response(what: StringName, value: String)

const DATA_PATH := "res://data/loops.json"
const TRIGGERS: Array[String] = ["start", "zone", "use", "refused", "flag"]

var loops: Array = []
var defaults: Dictionary = {}
var index := -1
var flags: Dictionary[String, bool] = {}
var director: HorrorDirector

var _done: Dictionary[int, bool] = {}
## Bumped on every loop change so sequences from the previous loop stop.
var _generation := 0


func load_data(path := DATA_PATH) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("loops") is Array:
		push_error("Invalid loop data: " + path)
		return false
	loops = parsed.loops
	defaults = parsed.get("responses", {})
	return true


func current() -> Dictionary:
	return loops[index]


func has_next() -> bool:
	return index + 1 < loops.size()


## Applies a loop's world state. Call `begin` once the player can see it.
func enter(new_index: int) -> void:
	index = new_index
	_generation += 1
	flags.clear()
	_done.clear()
	director.apply_setup(current().setup)


func begin() -> void:
	loop_started.emit(index)
	fire("start")


func set_flag(flag: String) -> void:
	if not flags.has(flag):
		flags[flag] = true
		fire("flag:" + flag)


## Runs every event waiting for this trigger. Returns true if one matched.
func fire(trigger: String) -> bool:
	if index < 0:
		return false
	var matched := false
	var events: Array = current().events
	for i in events.size():
		var e: Dictionary = events[i]
		if e.on != trigger or not _allowed(e):
			continue
		if e.get("once", true):
			if _done.has(i):
				continue
			_done[i] = true
		matched = true
		run(e.do)
	return matched


func use(what: StringName) -> void:
	if fire("use:" + what):
		return
	var value: String = current().get("responses", {}).get(String(what), defaults.get(String(what), ""))
	if value:
		response.emit(what, value)


## Executes [name, args] steps in order; abandoned if the loop changes.
func run(steps: Array) -> void:
	var started := _generation
	for step: Array in steps:
		await director.perform(step[0], step[1] if step.size() > 1 else {})
		if started != _generation or not is_inside_tree():
			return


func run_ride() -> void:
	await run(current().get("ride", []))


func _allowed(e: Dictionary) -> bool:
	for f: String in e.get("requires", []):
		if not flags.has(f):
			return false
	for f: String in e.get("forbids", []):
		if flags.has(f):
			return false
	return true


## Static check used by the tests: returns a list of problems.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for i in loops.size():
		var loop: Dictionary = loops[i]
		for key: String in ["id", "setup", "events"]:
			if not loop.has(key):
				errors.append("loop %d: missing %s" % [i, key])
		var blocks: Array = [loop.get("ride", [])]
		for e: Dictionary in loop.get("events", []):
			if e.on.get_slice(":", 0) not in TRIGGERS:
				errors.append("loop %d: unknown trigger %s" % [i, e.on])
			blocks.append(e.do)
		for block: Array in blocks:
			for step: Array in block:
				if not director.has_action(step[0]):
					errors.append("loop %d: unknown action %s" % [i, step[0]])
	return errors
