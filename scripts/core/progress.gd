extends Node
## Autoload "Progress": discovered endings and the last checkpoint. Kept apart
## from the settings so either file can be lost without harming the other.

## Tests point this at a scratch file.
var path := "user://progress.cfg"
const ENDINGS: Array[String] = ["false_escape", "true_escape"]

signal achieved(id: String)
var badges := {}
var records := {}
var endings: Array[String] = []
## {"checkpoint": id, "story": {...}} or empty.
var saved: Dictionary = {}
var warned := false
## Tests switch this off so they never touch the player's own progress.
var persist := true


func _ready() -> void:
	read()


func read() -> void:
	badges.clear()
	records.clear()
	endings.clear()
	saved = {}
	warned = false
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for key in ["badges","records"]:
		var value: Variant = file.get_value("progress",key,{})
		if value is Dictionary:
			set(key,value)
	var known: Variant = file.get_value("progress", "endings", [])
	if not known is Array:
		known = []
	for id: Variant in known:
		if id is String and id in ENDINGS and id not in endings:
			endings.append(id)
	var data: Variant = file.get_value("progress", "saved", {})
	if data is Dictionary and Story.CHECKPOINTS.has(data.get("checkpoint", "")) and valid_story(data.get("story")):
		saved = data
	warned = file.get_value("progress", "warned", false) == true


static func valid_story(data: Variant) -> bool:
	if not data is Dictionary or not data.get("flags", {}) is Dictionary:
		return false
	var s: Variant = data.get("survival",{})
	if not s is Dictionary or not s.get("collected",{}) is Dictionary or not s.get("spare",false) is bool:
		return false
	for key in ["phone","charge","elapsed","deaths","encounters"]:
		if typeof(s.get(key,0)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(s.get(key,0))):
			return false
	var p: Variant = data.get("phone", {})
	if not p is Dictionary or not p.get("notes", []) is Array or not p.get("messages", []) is Array:
		return false
	for note in p.get("notes", []):
		if not note is String:
			return false
	for msg in p.get("messages", []):
		if not msg is Dictionary or not msg.get("from") is String or not msg.get("key") is String:
			return false
	var order: Variant = p.get("delivery", {})
	if not order is Dictionary:
		return false
	if order:
		for key in ["address","reward","note","status"]:
			if not order.get(key) is String:
				return false
	return p.get("time", "") is String and p.get("reception", 0) is int and p.get("parcel", false) is bool and p.get("flashlight", false) is bool


func earn(id: String) -> void:
	if not badges.has(id):
		badges[id] = true
		achieved.emit(id)
		mirror_badge(id)


func unlock(ending: String) -> void:
	earn(ending)
	if ending not in endings:
		endings.append(ending)
	if endings.size()==2:
		earn("both")
	saved = {}
	write()


func store(checkpoint: String, story: Dictionary) -> void:
	saved = {"checkpoint": checkpoint, "story": story}
	write()


func mark_warned() -> void:
	warned = true
	write()


func write() -> void:
	if not persist:
		return
	var file := ConfigFile.new()
	file.set_value("progress", "endings", endings)
	file.set_value("progress", "saved", saved)
	file.set_value("progress","badges",badges)
	file.set_value("progress","records",records)
	file.set_value("progress", "warned", warned)
	var full := ProjectSettings.globalize_path(path)
	if file.save(full + ".tmp") != OK:
		push_warning("Cannot stage checkpoint")
		return
	if FileAccess.file_exists(full) and not FileAccess.file_exists(full + ".original"):
		if DirAccess.copy_absolute(full, full + ".original") != OK:
			push_warning("Cannot preserve original checkpoint")
			return
	if DirAccess.rename_absolute(full + ".tmp", full) != OK:
		push_warning("Cannot replace checkpoint")

# Optional bridge for an already initialised GodotSteam singleton.
func mirror_badge(id:String)->bool:
	if not persist or not "--steam-achievements" in OS.get_cmdline_user_args(): return false
	if not Engine.has_singleton("Steam"): return false
	var steam:=Engine.get_singleton("Steam")
	for method in ["getSteamID","setAchievement","storeStats"]:
		if not steam.has_method(method): return false
	if int(steam.call("getSteamID"))<=0: return false
	if not steam.call("setAchievement","F13_"+id.to_upper()): return false
	return bool(steam.call("storeStats"))
