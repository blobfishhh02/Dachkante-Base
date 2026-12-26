extends Node3D
## Ein Mitspieler: seine Figur mit Waffe in der Hand, Namensschild und Trefferzonen.
## Der Ursprung ist wie beim Spieler die Koerpermitte.

const Skins := preload("res://scripts/skins.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Characters := preload("res://scripts/characters.gd")
const BodyPose := preload("res://scripts/body_pose.gd")
const Outline := preload("res://scripts/outline.gd")

const COLORS := [Color(0.35, 0.9, 0.5), Color(0.25, 0.85, 1.0), Color(1.0, 0.45, 0.75), Color(1.0, 0.75, 0.2)]
const FEET := -0.9            # die Figur steht mit den Fuessen im Ursprung, der Avatar ist die Koerpermitte

# Trefferzonen: [Knochen, Anfang, Ende (beides in Ruhehaltung), Radius, Art]. Sie haengen am Skelett und
# sind rundum ein paar Zentimeter groesser als die Figur. Bei gleichem Anfang und Ende eine Kugel.
const ZONES := [
	["Head", Vector3(0, 1.71, 0), Vector3(0, 1.71, 0), 0.235, "head"],
	["Torso", Vector3(-0.09, 1.3, 0), Vector3(0.09, 1.3, 0), 0.25, "body"],
	["Hips", Vector3(0, 0.98, 0), Vector3(0, 1.2, 0), 0.24, "body"],
	["ArmL", Vector3(-0.25, 1.42, 0), Vector3(-0.285, 1.15, 0), 0.1, "limb"],
	["ArmR", Vector3(0.25, 1.42, 0), Vector3(0.285, 1.15, 0), 0.1, "limb"],
	["ForearmL", Vector3(-0.285, 1.15, 0), Vector3(-0.31, 0.85, 0), 0.095, "limb"],
	["ForearmR", Vector3(0.285, 1.15, 0), Vector3(0.31, 0.85, 0), 0.095, "limb"],
	["LegL", Vector3(-0.09, 0.9, 0), Vector3(-0.1, 0.5, 0), 0.135, "limb"],
	["LegR", Vector3(0.09, 0.9, 0), Vector3(0.1, 0.5, 0), 0.135, "limb"],
	["ShinL", Vector3(-0.1, 0.5, 0), Vector3(-0.1, 0.06, -0.03), 0.115, "limb"],
	["ShinR", Vector3(0.1, 0.5, 0), Vector3(0.1, 0.06, -0.03), 0.115, "limb"],
]
const TAG_SIZE := 0.0066      # Meter je Pixel der Schrift, aus der Naehe
const TAG_NEAR := 11.0        # ab hier waechst das Schild mit, damit es lesbar bleibt
const SIGHT_INTERVAL := 0.1

var peer := 0
var look_index := 0
var display_name := ""
var skins := [0, 0, 0]
var figur := 0

var alive := true
var target_position := Vector3.ZERO
var velocity := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var slot := 0
var airborne := false
var sliding := false
var anchor: Variant = null

var _model: Node3D
var _anim: AnimationPlayer
var _pose: BodyPose
var _weapons := {}
var _rope: MeshInstance3D
var _areas: Array[Area3D] = []
var _label: Label3D
var _outlines: Array[MeshInstance3D] = []
var _sight := false
var _sight_wait := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10       # nach den Animationen, um die Arme an die Waffe zu fuehren
	_model = load(Characters.model_path(figur)).instantiate()
	add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false)
	_model.position.y = FEET
	var skeleton: Skeleton3D = _model.find_child("Skeleton3D", true, false)
	_pose = BodyPose.new(skeleton)
	for index in Weapons.DATA:
		var weapon: Node3D = load("res://models/weapons/%s.glb" % Weapons.DATA[index].model).instantiate()
		hide_hands(weapon)
		Skins.apply(weapon, skins[index - 1], index)
		skeleton.add_child(weapon)
		_weapons[index] = weapon
	_outlines = Outline.add_to(_model)

	_label = Label3D.new()
	_label.text = display_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font = PixelFont.regular()
	_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_label.font_size = 40
	_label.outline_size = 12
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.modulate = COLORS[look_index]
	_label.visible = false
	add_child(_label)

	for zone in ZONES:
		_add_area(zone)

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.02
	cylinder.bottom_radius = 0.02
	cylinder.height = 1.0
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS[look_index]
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cylinder.material = material
	_rope = MeshInstance3D.new()
	_rope.mesh = cylinder
	_rope.top_level = true
	_rope.visible = false
	add_child(_rope)
	position = target_position


## Effekte des Skins beim Schuss eines Mitspielers.
func fire(weapon: int) -> void:
	var fx := Skins.Fx.driver(_weapons[weapon]) if _weapons.has(weapon) else null
	if fx:
		fx.fire()


## Die Arme der Ich-Ansicht braucht die Figur nicht, sie hat eigene.
static func hide_hands(weapon: Node) -> void:
	for part in ["Arm", "Linke", "Faust"]:
		var node: Node3D = weapon.find_child(part, true, false)
		if node:
			node.visible = false


func _add_area(zone: Array) -> void:
	var length: float = zone[1].distance_to(zone[2])
	var shape: Shape3D
	if length > 0.0:
		shape = CapsuleShape3D.new()
		shape.radius = zone[3]
		shape.height = length + zone[3] * 2.0
	else:
		shape = SphereShape3D.new()
		shape.radius = zone[3]
	var area := Area3D.new()
	area.collision_layer = Weapons.HITBOX_MASK
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("peer", peer)
	area.set_meta("head", zone[4] == "head")
	area.set_meta("limb", zone[4] == "limb")
	var node := CollisionShape3D.new()
	node.shape = shape
	area.add_child(node)
	add_child(area)
	_areas.append(area)


## Trefferzonen dorthin, wo die Knochen gerade sind.
func _place_areas() -> void:
	for i in ZONES.size():
		var zone: Array = ZONES[i]
		var from := _pose.point(zone[0], zone[1])
		var to := _pose.point(zone[0], zone[2])
		var up := (to - from).normalized() if from.distance_to(to) > 0.001 else Vector3.UP
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		_areas[i].transform = _model.transform * Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)


## Netze der Figur und ihrer Waffen, ohne die Umrisse.
func body_meshes() -> Array:
	return _model.find_children("*", "MeshInstance3D", true, false).filter(func(m): return not m in _outlines)


## Ist zwischen Kamera und Kopf oder Brust freie Sicht?
func _in_sight(camera: Camera3D) -> bool:
	var space := get_world_3d().direct_space_state
	for height in [0.8, 0.35]:
		var at := global_position + Vector3(0, height, 0)
		if not camera.is_position_in_frustum(at):
			continue
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, at, Weapons.WORLD_MASK)
		if not space.intersect_ray(query):
			return true
	return false


## Namensschild: nur bei freier Sicht, und in der Ferne waechst es mit.
func _update_label(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	_sight_wait -= delta
	if _sight_wait <= 0.0:
		_sight_wait = SIGHT_INTERVAL
		_sight = alive and _in_sight(camera)
	_label.visible = _sight
	# Im Zielfernrohr ist alles schon vergroessert.
	var distance := camera.global_position.distance_to(global_position) * tan(deg_to_rad(camera.fov * 0.5)) / 0.81
	_label.pixel_size = TAG_SIZE * maxf(1.0, distance / TAG_NEAR)
	_label.position.y = 1.12


## Steht "from" hinter diesem Spieler? (Messer in den Ruecken)
func is_behind(from: Vector3) -> bool:
	var forward := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var to := from - global_position
	to.y = 0.0
	return forward.dot(to.normalized()) < -0.45


func set_alive(value: bool) -> void:
	alive = value
	visible = value
	for area in _areas:
		area.collision_layer = Weapons.HITBOX_MASK if value else 0


## Neue Position ohne Gleiten (nach dem Wiedereinstieg).
func teleport(pos: Vector3) -> void:
	target_position = pos
	position = pos
	velocity = Vector3.ZERO
	_sight_wait = 0.0


func _process(delta: float) -> void:
	target_position += velocity * delta * 0.5
	position = position.lerp(target_position, minf(1.0, delta * 16.0))
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, minf(1.0, delta * 18.0))

	var speed := Vector2(velocity.x, velocity.z).length()
	var animation := "idle"
	var rate := 1.0
	if airborne:
		animation = "run"
		rate = 0.15
	elif speed > 8.0:
		animation = "run"
		rate = clampf(speed / 9.0, 0.8, 1.8)
	elif speed > 0.5:
		animation = "walk"
		rate = speed / 1.65
	if _anim.current_animation != animation:
		_anim.play(animation, 0.15)
	_anim.speed_scale = rate

	for index in _weapons:
		_weapons[index].visible = index == slot
	_pose.apply(slot, pitch)
	if _weapons.has(slot):
		_weapons[slot].transform = _pose.weapon_place.scaled_local(Vector3.ONE * BodyPose.HOLDS[slot].scale)
	_place_areas()
	for mesh in _outlines:
		mesh.visible = Outline.enabled()
	_update_label(delta)

	_rope.visible = anchor != null and alive
	if _rope.visible:
		var start := global_position + Vector3(0, 0.3, 0)
		var span: Vector3 = anchor - start
		var length := maxf(span.length(), 0.01)
		var up := span / length
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		_rope.global_transform = Transform3D(Basis(side, up * length, side.cross(up)), start + span * 0.5)
