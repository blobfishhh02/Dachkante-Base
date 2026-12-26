extends RefCounted
## Waffen-Skins. Nummern 0 bis 8: ein Shader mit Mustern ersetzt die Materialien "w_main" und
## "w_accent" (fuer alle Waffen gleich). Ab Nummer 9: je Waffe 25 eigene Modelle mit Effekten (skin_fx.gd).

const Fx := preload("res://scripts/skin_fx.gd")

enum Pattern { PLAIN, STRIPES, CAMO, FADE, GRID, SPLATTER }

# [Name, Muster, Farbe 1, Farbe 2, Farbe 3, Akzent, Metall, Rauheit, Leuchten]
const LIST := [
	["Standard", Pattern.PLAIN, "b9bec8", "b9bec8", "b9bec8", "3c4049", 0.45, 0.4, 0.0],
	["Dune", Pattern.CAMO, "c8ad7f", "9c7c4f", "e3d2a8", "5a4a34", 0.1, 0.8, 0.0],
	["Ranger", Pattern.CAMO, "3f5f33", "26331f", "8a8f55", "22261c", 0.1, 0.8, 0.0],
	["Neon Lines", Pattern.STRIPES, "15161f", "ff2e8c", "1ae6f2", "15161f", 0.3, 0.4, 1.0],
	["Sunset", Pattern.FADE, "ffd23f", "ff4d6d", "5b2a86", "2a1a33", 0.7, 0.25, 0.15],
	["Glacier", Pattern.CAMO, "d9f4ff", "6fbfe8", "2b6c9e", "1d3447", 0.6, 0.2, 0.05],
	["Gold", Pattern.PLAIN, "ffc53d", "ffc53d", "ffc53d", "6b4a12", 1.0, 0.18, 0.0],
	["City Grid", Pattern.GRID, "1b2233", "35e0c4", "1b2233", "10141f", 0.5, 0.35, 0.8],
	["Paint Splash", Pattern.SPLATTER, "ecebe4", "e8243c", "2457d6", "26272b", 0.2, 0.5, 0.0],
]
# Slot 1 bis 3 haben Skins (Slot 0 ist der Haken).
const KEYS := ["skin_pistole", "skin_sniper", "skin_messer"]

const CODE := "
shader_type spatial;
uniform int pattern = 0;
uniform vec3 color_a : source_color;
uniform vec3 color_b : source_color;
uniform vec3 color_c : source_color;
uniform float metal = 0.5;
uniform float rough = 0.4;
uniform float glow = 0.0;
varying vec3 p;

float hash(vec3 v) { return fract(sin(dot(v, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 v) {
	vec3 i = floor(v); vec3 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() { p = VERTEX; }

void fragment() {
	vec3 c = color_a;
	float lit = 0.0;
	if (pattern == 1) {
		float s = fract((p.z + p.y * 0.8) * 11.0);
		if (s < 0.12) { c = color_b; lit = 1.0; } else if (s > 0.5 && s < 0.56) { c = color_c; lit = 1.0; }
	} else if (pattern == 2) {
		float n = noise(p * 28.0);
		float m = noise(p * 41.0 + 7.0);
		c = n > 0.56 ? color_b : (m > 0.6 ? color_c : color_a);
	} else if (pattern == 3) {
		float t = clamp((p.z + 0.35) * 1.4 + p.y, 0.0, 1.0);
		c = t < 0.5 ? mix(color_a, color_b, t * 2.0) : mix(color_b, color_c, t * 2.0 - 1.0);
		lit = 1.0;
	} else if (pattern == 4) {
		vec3 g = abs(fract(p * 30.0) - 0.5);
		if (max(g.y, g.z) > 0.44) { c = color_b; lit = 1.0; }
	} else if (pattern == 5) {
		float n = noise(p * 34.0);
		if (n > 0.68) c = color_b; else if (noise(p * 26.0 + 13.0) > 0.7) c = color_c;
	}
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = c * glow * lit;
}
"

static var _shader: Shader
static var _materials := {}      # je Skin einmal; die Renderer-Seite braucht sie noch nach dem Wechsel


static func _material(color_a: String, color_b: String, color_c: String, pattern: int, metal: float,
		rough: float, glow: float) -> ShaderMaterial:
	if not _shader:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	var values := {"pattern": pattern, "color_a": Color(color_a), "color_b": Color(color_b),
		"color_c": Color(color_c), "metal": metal, "rough": rough, "glow": glow}
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m


## Anzahl der Skins einer Waffe (weapon: 1 Pistole, 2 Sniper, 3 Messer).
static func count(weapon: int) -> int:
	return LIST.size() + Fx.of(weapon).LIST.size()


static func skin_name(weapon: int, index: int) -> String:
	index = clampi(index, 0, count(weapon) - 1)
	return LIST[index][0] if index < LIST.size() else Fx.of(weapon).LIST[index - LIST.size()][0]


## Kurze Beschreibung fuer das Menue; die Farbmuster haben keine.
static func description(weapon: int, index: int) -> String:
	index = clampi(index, 0, count(weapon) - 1)
	return "" if index < LIST.size() else Fx.of(weapon).LIST[index - LIST.size()][1]


## Eigene Schussspur des Skins. false = keine, dann nimmt das Spiel die normale.
static func shot(parent: Node3D, weapon: int, index: int, from: Vector3, to: Vector3) -> bool:
	index = clampi(index, 0, count(weapon) - 1)
	if index < LIST.size():
		return false
	Fx.of(weapon).shot(parent, index - LIST.size(), from, to)
	return true


## Gibt dem Waffenmodell den Skin.
static func apply(node: Node3D, index: int, weapon: int) -> void:
	index = clampi(index, 0, count(weapon) - 1)
	Fx.remove(node)
	if index >= LIST.size():
		Fx.install(node, weapon, index - LIST.size())
		return
	var s: Array = LIST[index]
	if not _materials.has(index):
		_materials[index] = [_material(s[2], s[3], s[4], s[1], s[6], s[7], s[8]),
			_material(s[5], s[5], s[5], Pattern.PLAIN, s[6] * 0.7, minf(1.0, s[7] + 0.15), 0.0)]
	var main: ShaderMaterial = _materials[index][0]
	var accent: ShaderMaterial = _materials[index][1]
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i)
			if source and source.resource_name == "w_main":
				mesh.set_surface_override_material(i, main)
			elif source and source.resource_name == "w_accent":
				mesh.set_surface_override_material(i, accent)
