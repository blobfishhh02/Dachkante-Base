extends RefCounted
## Baukasten fuer die Effekte der Waffen-Skins (scripts/skins/).

const Driver := preload("res://scripts/skin_driver.gd")

## Leuchtendes Material ohne Licht. add = additiv.
static func mat(color: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func ball(radius: float, segments := 6) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = maxi(2, segments / 2)
	return m


## Ring in der XZ-Ebene (Achse = Y).
static func torus(inner: float, outer: float, segments := 14) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = segments
	m.ring_segments = 4
	return m


static func cone(bottom: float, top: float, height: float, segments := 6) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m


static func quad(size: Vector2) -> QuadMesh:
	var m := QuadMesh.new()
	m.size = size
	return m


static func add(parent: Node, mesh: Mesh, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = pos
	parent.add_child(node)
	return node


## Setzt node (schon im Baum) an eine Stelle der Welt, die Y-Achse entlang dir.
static func aim(node: Node3D, pos: Vector3, dir: Vector3) -> void:
	var up := dir.normalized()
	var s := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	node.global_transform = Transform3D(Basis(s, up, s.cross(up)), pos)


## Zwei Richtungen quer zu dir.
static func sides(dir: Vector3) -> Array:
	var up := dir.normalized()
	var s := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return [s, s.cross(up).normalized()]


## Strich von a nach b (Weltkoordinaten).
static func beam(parent: Node, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node := add(parent, cone(radius, radius, maxf(a.distance_to(b), 0.001), 5), material)
	aim(node, (a + b) * 0.5, b - a if a != b else Vector3.UP)
	return node


## Punkte entlang der Schussbahn; die ersten skip Meter bleiben frei, hoechstens limit Punkte.
static func along(from: Vector3, to: Vector3, step: float, skip := 1.0, limit := 48) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var length := from.distance_to(to)
	if length <= skip:
		skip = length * 0.3
	var dir := (to - from) / maxf(length, 0.001)
	step = maxf(step, (length - skip) / limit)
	var at := skip
	while at < length and result.size() < limit:
		result.append(from + dir * at)
		at += step
	return result


## Blendet aus und raeumt node weg. move = Weg in der Zeit, grow = Endgroesse, turn = Drehung (rad).
static func fade(node: Node3D, material: StandardMaterial3D, time: float, move := Vector3.ZERO,
		grow := 1.0, turn := Vector3.ZERO, delay := 0.0) -> void:
	var tween := node.create_tween().set_parallel()
	tween.tween_property(material, "albedo_color:a", 0.0, time).set_delay(delay).set_ease(Tween.EASE_IN) \
			.set_trans(Tween.TRANS_QUAD)
	if move != Vector3.ZERO:
		tween.tween_property(node, "position", node.position + move, time + delay)
	if grow != 1.0:
		tween.tween_property(node, "scale", node.scale * maxf(grow, 0.01), time + delay)
	if turn != Vector3.ZERO:
		tween.tween_property(node, "rotation", node.rotation + turn, time + delay)
	tween.chain().tween_callback(node.queue_free)


## Kleine Partikel am Modell. cfg: amount, lifetime, mesh, color, color_end, dir, spread, speed [min, max],
## gravity, size [min, max], shrink (bool), box (Vector3, Ausdehnung der Quelle), add (bool), spin [min, max],
## explosiveness, orbit [min, max].
static func particles(parent: Node3D, pos: Vector3, cfg: Dictionary) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.position = pos
	node.local_coords = true
	node.amount = cfg.get("amount", 8)
	node.lifetime = cfg.get("lifetime", 0.8)
	node.explosiveness = cfg.get("explosiveness", 0.0)
	var mesh: PrimitiveMesh = cfg.get("mesh", box(Vector3.ONE * 0.008))
	var material := mat(Color.WHITE, cfg.get("add", false))
	material.vertex_color_use_as_albedo = true
	mesh.material = material
	node.mesh = mesh
	var ramp := Gradient.new()
	var color: Color = cfg.get("color", Color.WHITE)
	var color_end: Color = cfg.get("color_end", Color(color, 0.0))
	ramp.set_color(0, color)
	ramp.set_color(1, color_end)
	node.color_ramp = ramp
	node.direction = cfg.get("dir", Vector3.UP)
	node.spread = cfg.get("spread", 20.0)
	var speed: Array = cfg.get("speed", [0.02, 0.05])
	node.initial_velocity_min = speed[0]
	node.initial_velocity_max = speed[1]
	node.gravity = cfg.get("gravity", Vector3.ZERO)
	var size: Array = cfg.get("size", [0.6, 1.0])
	node.scale_amount_min = size[0]
	node.scale_amount_max = size[1]
	if cfg.get("shrink", true):
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(1, 0.1))
		node.scale_amount_curve = curve
	if cfg.has("box"):
		node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		node.emission_box_extents = cfg.box
	if cfg.has("spin"):
		node.particle_flag_rotate_y = true
		node.angle_min = 0.0
		node.angle_max = 360.0
	if cfg.has("orbit"):
		node.particle_flag_disable_z = false
		node.tangential_accel_min = cfg.orbit[0]
		node.tangential_accel_max = cfg.orbit[1]
	parent.add_child(node)
	return node


## Eigenes Muendungsfeuer: leerer Knoten an pos, der Aufrufer haengt Formen hinein.
static func flash(d: Driver, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	node.visible = false
	node.set_meta("skin_fx", true)
	d.nodes.Waffe.add_child(node)
	d.flash = node
	return node
