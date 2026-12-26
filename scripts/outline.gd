extends RefCounted
## Farbiger Umriss um die Gegner, wie in Taktik-Shootern: gleich dick auf jede Entfernung, nur um die
## Silhouette und nur, wo man den Gegner auch sieht.
##
## Jedes Netz bekommt eine unsichtbare Kopie. Ihr erster Durchgang merkt sich im Stencil, wo die Figur
## ist, der zweite zeichnet sie etwas breiter, aber nur daneben.

const Settings := preload("res://scripts/settings.gd")

# [Name, Farbe]; der erste Eintrag schaltet den Umriss aus.
const COLORS := [
	["Off", Color.TRANSPARENT],
	["Red", Color("ff2b3d")],
	["Pink", Color("ff40c8")],
	["Purple", Color("b04dff")],
	["Cyan", Color("26f0ff")],
	["Green", Color("3dff5a")],
	["Yellow", Color("fff02e")],
	["Orange", Color("ff8a1f")],
	["White", Color("ffffff")],
]
const NODE := "Umriss"
const WIDTH := 3.2            # Pixel bei 1080 Zeilen

const MASK := "
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
stencil_mode write, compare_always, 1;
void vertex() {
	// Eine Spur naeher an die Kamera, genau auf dem Sehstrahl, damit nichts mit der Figur flimmert.
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.998, 1.0);
}
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }
"
const LINE := "
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, cull_disabled;
stencil_mode read, compare_not_equal, 1;
uniform vec4 color : source_color = vec4(1.0);
uniform float width = 2.6;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 side = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy * VIEWPORT_SIZE;
	float pixels = max(width * VIEWPORT_SIZE.y / 1080.0, 1.4);
	clip.xy += side / max(length(side), 0.0001) * pixels * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}
void fragment() { ALBEDO = color.rgb; ALPHA = color.a; }
"

static var _line: ShaderMaterial
static var _mask: ShaderMaterial
static var _smooth := {}         # Netz -> dasselbe Netz mit weichen Normalen


## Farbe aus den Einstellungen uebernehmen, wirkt sofort bei allen.
static func refresh() -> void:
	_material().set_shader_parameter("color", color())


static func color() -> Color:
	return COLORS[clampi(int(Settings.values.outline), 0, COLORS.size() - 1)][1]


static func enabled() -> bool:
	return color().a > 0.0


static func _material() -> ShaderMaterial:
	if not _line:
		_line = ShaderMaterial.new()
		_line.shader = Shader.new()
		_line.shader.code = LINE
		_line.render_priority = 2
		_line.set_shader_parameter("width", WIDTH)
		_mask = ShaderMaterial.new()
		_mask.shader = Shader.new()
		_mask.shader.code = MASK
		_mask.render_priority = 1
		_mask.next_pass = _line
	return _mask.next_pass


## Umriss fuer alle Netze unterhalb von node anlegen.
static func add_to(node: Node) -> Array[MeshInstance3D]:
	refresh()
	var result: Array[MeshInstance3D] = []
	for source: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if _is_glow(source):
			continue
		var copy := MeshInstance3D.new()
		copy.name = NODE
		copy.mesh = _smoothed(source.mesh)
		copy.material_override = _mask
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.skin = source.skin
		source.add_child(copy)
		if source.skin:
			copy.skeleton = copy.get_path_to(source.get_node(source.skeleton))
		result.append(copy)
	return result


## Leuchteffekte der Waffen-Skins (Muendungsfeuer, Strahlen, Durchsichtiges) bekommen keinen Umriss.
static func _is_glow(source: MeshInstance3D) -> bool:
	if not source.mesh or source.mesh is PrimitiveMesh:
		return true
	for i in source.mesh.get_surface_count():
		var material := source.get_active_material(i)
		if material is ShaderMaterial and material.shader.code.contains("ALPHA"):
			return true
		if material is BaseMaterial3D and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
	return false


## Die Modelle haben harte Kanten; auseinandergeschobene Flaechen liessen an den Ecken Luecken. Darum
## bekommen alle Punkte an derselben Stelle dieselbe gemittelte Normale.
static func _smoothed(mesh: Mesh) -> ArrayMesh:
	if _smooth.has(mesh):
		return _smooth[mesh]
	var points := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var sums := {}
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(from.size()))
		var skinned: bool = arrays[Mesh.ARRAY_BONES] != null
		for i in order:
			points.append(from[i])
			var key := from[i].snappedf(0.0005)
			# Jede Richtung nur einmal zaehlen, egal wie viele Dreiecke eine Flaeche hat.
			if not sums.has(key):
				sums[key] = {}
			sums[key][normals[i].snappedf(0.05)] = normals[i]
			if skinned:
				for k in 4:
					bones.append(arrays[Mesh.ARRAY_BONES][i * 4 + k])
					weights.append(arrays[Mesh.ARRAY_WEIGHTS][i * 4 + k])
	var smooth := PackedVector3Array()
	for p in points:
		var sum := Vector3.ZERO
		for n: Vector3 in sums[p.snappedf(0.0005)].values():
			sum += n
		smooth.append(sum.normalized() if sum.length() > 0.01 else Vector3.UP)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = smooth
	if bones:
		data[Mesh.ARRAY_BONES] = bones
		data[Mesh.ARRAY_WEIGHTS] = weights
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	_smooth[mesh] = result
	return result
