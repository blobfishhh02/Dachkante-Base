extends RefCounted
## Die 25 eigenen Skins je Waffe: eigenes Modell tauschen, Shader und Effekte anbringen.
## Der Baukasten fuer die Effekte steht in skin_kit.gd.
##
## Jede Datei in scripts/skins/ beschreibt eine Waffe:
##   const LIST := [[Name, kurze Beschreibung], ...]           # 25 Eintraege
##   const SHADERS := [Shader-Code, ...]                       # je Skin ein eigener fuer Material "fx"
##   const SHADERS2 := {Nummer: Shader-Code}                   # nur wer "fx2" nutzt
##   static func setup(d, n)                                   # einmalig: Partikel, Muendungsfeuer
##   static func tick(d, n, delta)                             # jedes Bild: Teile bewegen
##   static func shot(parent, n, from, to)                     # Pistole/Sniper: Schussspur (Weltkoordinaten)
##   static func swing(d, n, parent, tip, hilt, delta)         # Messer: waehrend des Schlags jedes Bild
## n ist 0..24, d ist der Treiber (skin_driver.gd). Positionen am Modell sind Godot-Koordinaten:
## Blender (x, y, z) wird zu Vector3(x, z, -y), vorne ist also -z.
##
## Shader: nur der Inhalt von fragment(). Vorhanden sind base (Farbe aus Blender), pulse (1 beim Schuss
## oder Schlag, klingt ab), ammo (0..1), p (Position am Teil) sowie hash(vec3) und noise(vec3).
## Beginnt der Code mit "//full", steht er unveraendert hinter dem Kopf (eigene vertex()/fragment(),
## dann in vertex() "p = VERTEX;" nicht vergessen). Eine erste Zeile "render_mode ...;" ist erlaubt.

const Driver := preload("res://scripts/skin_driver.gd")
const FILES := ["pistole", "sniper", "messer"]
const PARTS := [["Waffe", "Schlitten", "Magazin"], ["Waffe", "Kammer", "Magazin"], ["Waffe"]]

const HEAD := "
uniform vec4 base : source_color = vec4(1.0);
uniform float pulse = 0.0;
uniform float ammo = 1.0;
varying vec3 p;
float hash(vec3 v) { return fract(sin(dot(v, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 v) {
	vec3 i = floor(v); vec3 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
"

static var _shaders := {}


## Die Beschreibung einer Waffe. load() statt preload, die Dateien nutzen selbst den Baukasten.
static func of(weapon: int) -> GDScript:
	return load("res://scripts/skins/%s.gd" % FILES[weapon - 1])


static func model_path(weapon: int, n: int) -> String:
	return "res://models/weapons/skins/%s_%02d.glb" % [FILES[weapon - 1], n + 1]


static func driver(model: Node) -> Driver:
	return model.get_node_or_null("SkinDriver") as Driver


## Nimmt alles wieder weg, was ein eigener Skin angebracht hat.
static func remove(model: Node) -> void:
	for node: Node in model.find_children("*", "", true, false):
		if node.has_meta("skin_fx") and is_instance_valid(node) and node.get_parent():
			node.get_parent().remove_child(node)
			node.queue_free()
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta("orig_mesh"):
			node.mesh = node.get_meta("orig_mesh")
			node.remove_meta("orig_mesh")
			for i in node.get_surface_override_material_count():
				node.set_surface_override_material(i, null)


static func install(model: Node3D, weapon: int, n: int) -> void:
	var source: Node3D = load(model_path(weapon, n)).instantiate()
	var d := Driver.new()
	d.name = "SkinDriver"
	d.set_meta("skin_fx", true)
	d.weapon = weapon
	d.number = n
	d.set_script_ref = of(weapon)
	d.model = model
	for part: String in PARTS[weapon - 1]:
		var target: MeshInstance3D = model.find_child(part, true, false)
		var replacement: MeshInstance3D = source.find_child(part, true, false)
		target.set_meta("orig_mesh", target.mesh)
		target.mesh = replacement.mesh
		for i in target.get_surface_override_material_count():
			target.set_surface_override_material(i, null)
		d.nodes[part] = target
		_material(d, target)
		for extra: Node3D in replacement.get_children():
			replacement.remove_child(extra)
			extra.owner = null
			extra.set_meta("skin_fx", true)
			target.add_child(extra)
			_adopt(d, extra)
	source.free()
	for key in d.nodes:
		d.rest[key] = d.nodes[key].transform
	model.add_child(d)
	of(weapon).setup(d, n)
	for particles in model.find_children("*", "CPUParticles3D", true, false):
		particles.set_meta("skin_fx", true)


static func _adopt(d: Driver, node: Node3D) -> void:
	node.owner = null
	d.nodes[String(node.name)] = node
	if node is MeshInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_material(d, node)
	for child: Node3D in node.get_children():
		_adopt(d, child)


static func _material(d: Driver, mesh: MeshInstance3D) -> void:
	var set_script: GDScript = of(d.weapon)
	for i in mesh.mesh.get_surface_count():
		var source := mesh.mesh.surface_get_material(i) as BaseMaterial3D
		if not source or not source.resource_name in ["fx", "fx2"]:
			continue
		var second := source.resource_name == "fx2"
		var key := "%d_%d_%s" % [d.weapon, d.number, source.resource_name]
		if not d.mats.has(key):
			if not _shaders.has(key):
				var shader := Shader.new()
				shader.code = shader_code(set_script.SHADERS2[d.number] if second else set_script.SHADERS[d.number])
				_shaders[key] = shader
			var material := ShaderMaterial.new()      # je Waffe eigenes, damit pulse getrennt laeuft
			material.shader = _shaders[key]
			material.set_shader_parameter("base", source.albedo_color)
			d.mats[key] = material
		mesh.set_surface_override_material(i, d.mats[key])


static func shader_code(body: String) -> String:
	var mode := ""
	var text := body.strip_edges()
	if text.begins_with("render_mode"):
		var end := text.find(";") + 1
		mode = text.left(end) + "\n"
		text = text.substr(end).strip_edges()
	if text.begins_with("//full"):
		return "shader_type spatial;\n" + mode + HEAD + text
	return "shader_type spatial;\n" + mode + HEAD + "void vertex() { p = VERTEX; }\nvoid fragment() {\n" + text + "\n}\n"
