@tool
class_name Plan
extends RefCounted
## Turns a set of touching rectangles into floor, ceiling and walls. Walls are
## only raised where no other rectangle continues; openings are cut for doors.

const THICKNESS := 0.1

var batch: MeshBatch
var walls: StaticBody3D
var floors: StaticBody3D
var wall_mat: Material
var floor_mat: Material
var ceiling_mat: Material
var height := 2.7
var y := 0.0
var skirting := true
## Grid size of the visible wall faces. Small cells let the wall shader bend them.
var cell := 4.0


func _init(b: MeshBatch, walls_body: StaticBody3D, floor_body: StaticBody3D, wall: Material, ground: Material, ceiling: Material) -> void:
	batch = b
	walls = walls_body
	floors = floor_body
	wall_mat = wall
	floor_mat = ground
	ceiling_mat = ceiling


## openings: [along axis (0 = x, 2 = z), fixed coordinate, centre, width, height]
## neighbours: rectangles built elsewhere that this plan opens into.
func build(rects: Array[Rect2], openings: Array = [], neighbours: Array[Rect2] = []) -> void:
	var others := rects + neighbours
	for r in rects:
		var c := r.get_center()
		var at := Vector3(c.x, y, c.y)
		if floor_mat:
			batch.box(floor_mat, at + Vector3(0, -0.05, 0), Vector3(r.size.x, 0.1, r.size.y))
			Kit.collider(floors, at + Vector3(0, -0.25, 0), Vector3(r.size.x + 0.3, 0.5, r.size.y + 0.3))
		if ceiling_mat:
			batch.box(ceiling_mat, at + Vector3(0, height + 0.05, 0), Vector3(r.size.x, 0.1, r.size.y))
			Kit.collider(walls, at + Vector3(0, height + 0.15, 0), Vector3(r.size.x, 0.3, r.size.y))
		for side: Array in [
			[2, r.position.x, 1.0, r.position.y, r.end.y], [2, r.end.x, -1.0, r.position.y, r.end.y],
			[0, r.position.y, 1.0, r.position.x, r.end.x], [0, r.end.y, -1.0, r.position.x, r.end.x]]:
			for span in _free_spans(r, side, others):
				var cuts := []
				for o: Array in openings:
					if o[0] == side[0] and absf(o[1] - side[1]) < 0.3 and o[2] > span.x and o[2] < span.y:
						cuts.append(Vector3(o[2], o[3], o[4]))
				wall(side[0], side[1], side[2], span.x, span.y, cuts)


## A straight wall. `inward` is the side (+1/-1) the room is on.
func wall(along: int, fixed: float, inward: float, from: float, to: float, cuts: Array = []) -> void:
	cuts.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.x < q.x)
	var cursor := from
	for o: Vector3 in cuts:
		_piece(along, fixed, inward, cursor, o.x - o.y * 0.5, 0.0, height)
		_piece(along, fixed, inward, o.x - o.y * 0.5, o.x + o.y * 0.5, o.z, height)
		cursor = o.x + o.y * 0.5
	_piece(along, fixed, inward, cursor, to, 0.0, height)


## A free-standing wall across a passage with one door opening.
func partition(along: int, fixed: float, from: float, to: float, cut: Vector3) -> void:
	for s: float in [1.0, -1.0]:
		wall(along, fixed + s * THICKNESS, s, from, to, [cut])


func _piece(along: int, fixed: float, inward: float, a: float, z: float, y0: float, y1: float) -> void:
	if z - a < 0.005 or y1 - y0 < 0.005:
		return
	var across := 2 if along == 0 else 0
	var c := Vector3(0, y + (y0 + y1) * 0.5, 0)
	c[along] = (a + z) * 0.5
	c[across] = fixed - inward * (THICKNESS * 0.5 + 0.004)
	var s := Vector3(0, y1 - y0, 0)
	s[along] = z - a
	s[across] = THICKNESS - 0.008
	batch.box(wall_mat, c, s)
	var origin := Vector3(0, y + y0, 0)
	origin[along] = a
	origin[across] = fixed
	var u := Vector3.ZERO
	u[along] = z - a
	var n := Vector3.ZERO
	n[across] = inward
	batch.panel(wall_mat, origin, u, Vector3(0, y1 - y0, 0), n, cell)
	c[across] = fixed - inward * THICKNESS * 0.5
	s[across] = THICKNESS
	Kit.collider(walls, c, s)
	if skirting and y0 == 0.0:
		c[across] = fixed + inward * 0.006
		c.y = y + 0.05
		s[across] = 0.018
		s.y = 0.1
		batch.box(Kit.painted(Color(0.075, 0.07, 0.065), 0.12), c, s, 0.005)


func _free_spans(r: Rect2, side: Array, others: Array[Rect2]) -> Array[Vector2]:
	var spans: Array[Vector2] = [Vector2(side[3], side[4])]
	var probe: float = side[1] - side[2] * 0.05
	for o in others:
		if o == r:
			continue
		var lo := o.position.x if side[0] == 2 else o.position.y
		var hi := o.end.x if side[0] == 2 else o.end.y
		if probe <= lo or probe >= hi:
			continue
		var from := o.position.y if side[0] == 2 else o.position.x
		var to := o.end.y if side[0] == 2 else o.end.x
		var next: Array[Vector2] = []
		for s in spans:
			if to <= s.x or from >= s.y:
				next.append(s)
				continue
			if from - s.x > 0.005:
				next.append(Vector2(s.x, from))
			if s.y - to > 0.005:
				next.append(Vector2(to, s.y))
		spans = next
	return spans
