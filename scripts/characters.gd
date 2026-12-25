extends RefCounted
## Spieler-Skins: Figur fuer die anderen und dazu passende Arme in der Ich-Ansicht.

# [Name, Datei, Aermel, Buendchen, Streifen, Handschuh, Metall]
const LIST := [
	["Astronaut", "astronaut", "eef0f5", "c9ced8", "fa7f14", "474f5c", 0.0],
	["Hacker", "hacker", "1d1f25", "101216", "33ff59", "101216", 0.0],
	["Pinguin", "pinguin", "14141a", "f2f2ee", "14141a", "14141a", 0.0],
	["Roboter", "roboter", "9ea8b8", "474f5c", "1ae6f2", "474f5c", 0.85],
	["Ninja", "ninja", "1a1c2b", "d91a1f", "d91a1f", "14151f", 0.0],
	["Wissenschaftler", "wissenschaftler", "f2f4f8", "dde0e8", "f2f4f8", "387aeb", 0.0],
]
const PARTS := ["arm_sleeve", "arm_cuff", "arm_trim", "arm_glove"]

static var _materials := {}


static func model_path(index: int) -> String:
	return "res://models/characters/%s.glb" % LIST[clampi(index, 0, LIST.size() - 1)][1]


## Faerbt alle Arme unterhalb von node passend zur Figur.
static func apply_arm(node: Node, index: int) -> void:
	index = clampi(index, 0, LIST.size() - 1)
	if not _materials.has(index):
		var colors := {}
		for i in PARTS.size():
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(LIST[index][i + 2])
			material.roughness = 0.6
			material.metallic = LIST[index][6]
			colors[PARTS[i]] = material
		_materials[index] = colors
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: MeshInstance3D in meshes:
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i)
			if source and _materials[index].has(source.resource_name):
				mesh.set_surface_override_material(i, _materials[index][source.resource_name])
