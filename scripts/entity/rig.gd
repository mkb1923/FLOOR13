class_name Rig
extends RefCounted
## Bone layout shared by the mesh baker and the runtime skeletons.
## Characters face +Z. Every rest basis is identity, so bone rotations are
## plain rotations around the model axes.

## name: [parent, head, tail, radius]. The left side is +X and is mirrored.
const ENTITY := {
	"hips": ["", Vector3(0, 1.14, 0), Vector3(0, 1.26, -0.01), 0.1],
	"spine": ["hips", Vector3(0, 1.26, -0.01), Vector3(0, 1.45, -0.02), 0.08],
	"chest": ["spine", Vector3(0, 1.45, -0.02), Vector3(0, 1.7, -0.01), 0.12],
	"neck": ["chest", Vector3(0, 1.73, 0.0), Vector3(0, 1.91, 0.045), 0.04],
	"head": ["neck", Vector3(0, 1.91, 0.045), Vector3(0, 2.14, 0.06), 0.09],
	"jaw": ["head", Vector3(0, 1.985, 0.06), Vector3(0, 1.9, 0.12), 0.03],
	"arm": ["chest", Vector3(0.17, 1.68, -0.01), Vector3(0.41, 1.336, -0.015), 0.035],
	"fore": ["arm", Vector3(0.41, 1.336, -0.015), Vector3(0.64, 0.938, 0.01), 0.028],
	"hand": ["fore", Vector3(0.64, 0.938, 0.01), Vector3(0.75, 0.69, 0.03), 0.03],
	"thigh": ["hips", Vector3(0.085, 1.1, 0), Vector3(0.13, 0.6, 0.015), 0.055],
	"shin": ["thigh", Vector3(0.13, 0.6, 0.015), Vector3(0.16, 0.09, -0.02), 0.035],
	"foot": ["shin", Vector3(0.16, 0.09, -0.02), Vector3(0.175, 0.02, 0.17), 0.035],
}
const COURIER := {
	"hips": ["", Vector3(0, 0.95, 0), Vector3(0, 1.05, 0), 0.13],
	"spine": ["hips", Vector3(0, 1.05, 0), Vector3(0, 1.2, 0), 0.13],
	"chest": ["spine", Vector3(0, 1.2, 0), Vector3(0, 1.42, 0), 0.16],
	"neck": ["chest", Vector3(0, 1.45, 0), Vector3(0, 1.55, 0.01), 0.06],
	"head": ["neck", Vector3(0, 1.55, 0.01), Vector3(0, 1.75, 0.02), 0.13],
	"jaw": ["head", Vector3(0, 1.6, 0.04), Vector3(0, 1.56, 0.09), 0.02],
	"arm": ["chest", Vector3(0.19, 1.4, 0), Vector3(0.35, 1.16, 0), 0.06],
	"fore": ["arm", Vector3(0.35, 1.16, 0), Vector3(0.49, 0.95, 0.02), 0.05],
	"hand": ["fore", Vector3(0.49, 0.95, 0.02), Vector3(0.55, 0.83, 0.03), 0.04],
	"thigh": ["hips", Vector3(0.1, 0.92, 0), Vector3(0.12, 0.5, 0.01), 0.08],
	"shin": ["thigh", Vector3(0.12, 0.5, 0.01), Vector3(0.13, 0.1, 0), 0.06],
	"foot": ["shin", Vector3(0.13, 0.1, 0), Vector3(0.14, 0.04, 0.16), 0.05],
}
const PAIRED: Array[String] = ["arm", "fore", "hand", "thigh", "shin", "foot"]


## Flat list of [name, parent index, head, tail, radius]; pairs get _l / _r.
static func bones(layout: Dictionary) -> Array:
	var out := []
	var index := {}
	for key: String in layout:
		var b: Array = layout[key]
		for side: String in (["_l", "_r"] if key in PAIRED else [""]):
			var flip := Vector3(-1, 1, 1) if side == "_r" else Vector3.ONE
			var parent: String = b[0] + (side if b[0] in PAIRED else "")
			index[key + side] = out.size()
			out.append([key + side, index.get(parent, -1), b[1] * flip, b[2] * flip, b[3]])
	return out


static func build_skeleton(layout: Dictionary) -> Skeleton3D:
	var skeleton := Skeleton3D.new()
	var list := bones(layout)
	for i in list.size():
		skeleton.add_bone(list[i][0])
		var origin: Vector3 = list[i][2]
		if list[i][1] >= 0:
			skeleton.set_bone_parent(i, list[i][1])
			origin -= list[list[i][1]][2]
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, origin))
	skeleton.reset_bone_poses()
	return skeleton
