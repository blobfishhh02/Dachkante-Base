extends SceneTree
## Alle Skins: laden, Teile und Drehpunkte, eigene Effekte, Zuruecksetzen, Grenzen im Netzwerk.

const Skins := preload("res://scripts/skins.gd")
const Fx := preload("res://scripts/skin_fx.gd")
const Avatar := preload("res://scripts/avatar.gd")
const Match := preload("res://scripts/match.gd")
const BASE := ["pistole", "sniper", "messer"]
const NEW := 25

var failed := 0


func _initialize() -> void:
	_run()


func _check(label: String, ok: bool, info := "") -> void:
	if not ok:
		print("FEHLER  ", label, "  ", info)
		failed += 1


func _meshes(model: Node) -> int:
	return model.find_children("*", "MeshInstance3D", true, false).size()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	for weapon in [1, 2, 3]:
		var set_script: GDScript = Fx.of(weapon)
		var count := Skins.count(weapon)
		_check("Waffe %d: 9 + 25 Skins" % weapon, count == Skins.LIST.size() + NEW, str(count))
		_check("Waffe %d: je ein Shader" % weapon, set_script.SHADERS.size() == NEW)
		var names := {}
		for i in count:
			names[Skins.skin_name(weapon, i)] = true
		_check("Waffe %d: Namen eindeutig" % weapon, names.size() == count, str(names.size()))
		var codes := {}
		for code: String in set_script.SHADERS:
			codes[code.strip_edges()] = true
		_check("Waffe %d: Shader verschieden" % weapon, codes.size() == NEW, str(codes.size()))

		var model: Node3D = load("res://models/weapons/%s.glb" % BASE[weapon - 1]).instantiate()
		world.add_child(model)
		var original := {}
		var origins := {}
		for part: String in Fx.PARTS[weapon - 1]:
			var node: MeshInstance3D = model.find_child(part, true, false)
			original[part] = node.mesh
			origins[part] = node.position
		var base_count := _meshes(model)
		var shapes := {}
		for i in count:
			Skins.apply(model, i, weapon)
			var label := "Waffe %d Skin %d %s" % [weapon, i, Skins.skin_name(weapon, i)]
			for part: String in Fx.PARTS[weapon - 1]:
				var node: MeshInstance3D = model.find_child(part, true, false)
				_check(label + ": Teil " + part, node != null and node.mesh != null)
				_check(label + ": Drehpunkt " + part, node.position.is_equal_approx(origins[part]), str(node.position))
			if i < Skins.LIST.size():
				_check(label + ": Originalmodell", model.find_child("Waffe", true, false).mesh == original.Waffe
						and _meshes(model) == base_count and Fx.driver(model) == null)
				continue
			_check(label + ": eigene Datei", ResourceLoader.exists(Fx.model_path(weapon, i - Skins.LIST.size())))
			var driver := Fx.driver(model)
			_check(label + ": Treiber", driver != null)
			# Form als Summe aller Eckpunkte; keine zwei Skins duerfen gleich sein.
			var shape := PackedStringArray()
			var triangles := 0
			for part: String in Fx.PARTS[weapon - 1]:
				var mesh: Mesh = model.find_child(part, true, false).mesh
				_check(label + ": neues Modell " + part, mesh != original[part])
				shape.append(str(mesh.get_aabb()))
				for s in mesh.get_surface_count():
					var arrays := mesh.surface_get_arrays(s)
					triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					shape.append(str((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			shapes["".join(shape)] = true
			_check(label + ": wenig Dreiecke", triangles < 2500, str(triangles))
			var file := FileAccess.open(Fx.model_path(weapon, i - Skins.LIST.size()), FileAccess.READ)
			if file:
				_check(label + ": kleine Datei", file.get_length() < 150000, str(file.get_length()))
			# Effekte laufen lassen: Teile bewegen, schiessen oder schlagen.
			driver.fire()
			for f in 3:
				await process_frame
			if weapon < 3:
				_check(label + ": eigene Schussspur", Skins.shot(world, weapon, i, Vector3.ZERO, Vector3(0, 1, -30)))
			else:
				for f in 4:
					driver.set_script_ref.swing(driver, driver.number, world, Vector3(0.1 - f * 0.05, 0, -0.5),
							Vector3(0.1, -0.05, -0.45), 1.0 / 60.0)
					await process_frame
		_check("Waffe %d: Formen verschieden" % weapon, shapes.size() == NEW, str(shapes.size()))
		Skins.apply(model, 0, weapon)
		await process_frame
		_check("Waffe %d: zurueck zum Original" % weapon, _meshes(model) == base_count
				and model.find_child("Waffe", true, false).mesh == original.Waffe)
		model.queue_free()
		print("OK      Waffe %d: %d Skins geprueft" % [weapon, count])

	var game := Match.new()
	var look: Dictionary = game._clean_look({"skins": [999, -3, 33], "figur": 0})
	_check("Netz: Grenzen je Waffe", look.skins == [Skins.count(1) - 1, 0, 33], str(look.skins))
	game.free()

	var avatar := Avatar.new()
	avatar.skins = [Skins.LIST.size(), Skins.count(2) - 1, Skins.LIST.size() + 7]
	world.add_child(avatar)
	await process_frame
	for weapon in [1, 2, 3]:
		_check("Mitspieler: Skin an Waffe %d" % weapon, Fx.driver(avatar._weapons[weapon]) != null)
		avatar.fire(weapon)
	# Ausstehende Ausblendungen und Partikel noch ein paar Bilder laufen lassen.
	for i in 90:
		await process_frame
	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)
