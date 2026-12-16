@tool
class_name SegmentDisplay
extends Node3D
## Seven-segment LED readout. Faces +Z.

const GLYPHS := {
	"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc",
	"7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g", "E": "afged", "r": "eg", "H": "fbgec", " ": "", "_": "d",
}

var text := "":
	set(value):
		text = value
		_refresh()

var _digits: Array[Dictionary] = []
var _on: StandardMaterial3D
var _off: StandardMaterial3D


static func create(parent: Node3D, pos: Vector3, height: float, digits: int, color := Color(1.0, 0.03, 0.01), colon := false) -> SegmentDisplay:
	var d := SegmentDisplay.new()
	d.position = pos
	parent.add_child(d)
	d._build(height, digits, color, colon)
	return d


func set_power(energy: float) -> void:
	_on.emission_energy_multiplier = energy


func _build(h: float, count: int, color: Color, colon: bool) -> void:
	_on = Kit.emissive(color, 1.0, color * 0.1)
	_off = Kit.plain(Color(0.035, 0.012, 0.01), 0.5)
	var w := h * 0.5
	var t := h * 0.1
	var pitch := w + h * 0.24
	var total := pitch * count + (h * 0.18 if colon else 0.0) - h * 0.24
	var b := MeshBatch.new()
	b.box(Kit.plain(Color(0.008, 0.008, 0.008), 0.35), Vector3(0, 0, -0.004), Vector3(total + h * 0.4, h * 1.4, 0.008), 0.002)
	b.commit(self, "Backing")
	for i in count:
		var x := -total * 0.5 + w * 0.5 + i * pitch
		if colon and i >= 2:
			x += h * 0.18
		var layout := {
			"a": [Vector3(0, h * 0.5, 0), true], "g": [Vector3.ZERO, true], "d": [Vector3(0, -h * 0.5, 0), true],
			"b": [Vector3(w * 0.5, h * 0.25, 0), false], "c": [Vector3(w * 0.5, -h * 0.25, 0), false],
			"f": [Vector3(-w * 0.5, h * 0.25, 0), false], "e": [Vector3(-w * 0.5, -h * 0.25, 0), false],
		}
		var segments := {}
		for key: String in layout:
			var size := Vector3(w - t * 1.15, t, 0.003) if layout[key][1] else Vector3(t, h * 0.5 - t * 1.15, 0.003)
			segments[key] = _segment(Vector3(x, 0, 0.001) + layout[key][0], size)
		_digits.append(segments)
	if colon:
		for s: float in [-0.2, 0.2]:
			_segment(Vector3(0, s * h, 0.001), Vector3(t, t, 0.003)).material_override = _on
	_refresh()


func _segment(pos: Vector3, size: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _refresh() -> void:
	var padded := text.lpad(_digits.size())
	for i in _digits.size():
		var lit: String = GLYPHS.get(padded[i], "")
		for key: String in _digits[i]:
			(_digits[i][key] as MeshInstance3D).material_override = _on if lit.contains(key) else _off
