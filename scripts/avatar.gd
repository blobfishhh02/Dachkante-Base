extends Node3D
## Ein Mitspieler: seine Figur mit Waffe in der Hand, Namensschild und Trefferzonen.
## Der Ursprung ist wie beim Spieler die Koerpermitte.

const Skins := preload("res://scripts/skins.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Characters := preload("res://scripts/characters.gd")

const COLORS := [Color(0.35, 0.9, 0.5), Color(0.25, 0.85, 1.0), Color(1.0, 0.45, 0.75), Color(1.0, 0.75, 0.2)]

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
var _arms := {}
var _weapons := {}
var _rope: MeshInstance3D
var _areas: Array[Area3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10       # nach den Animationen, um die Arme zu heben
	_model = load(Characters.model_path(figur)).instantiate()
	add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for part in ["ArmL", "ArmR", "ForearmL", "ForearmR"]:
		_arms[part] = _model.find_child(part, true, false)
	for index in Weapons.DATA:
		var weapon: Node3D = load("res://models/weapons/%s.glb" % Weapons.DATA[index].model).instantiate()
		hide_hands(weapon)
		Skins.apply(weapon, skins[index - 1], index)
		_arms.ForearmR.add_child(weapon)
		weapon.position = Vector3(0, -0.3, 0)
		weapon.rotation.x = -PI / 2
		_weapons[index] = weapon

	var label := Label3D.new()
	label.text = display_name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.005
	label.font = PixelFont.regular()
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.font_size = 40
	label.outline_size = 10
	label.modulate = COLORS[look_index]
	label.position.y = 1.2
	add_child(label)

	_add_area(SphereShape3D.new(), 0.2, 0.0, 0.79, true)
	_add_area(CapsuleShape3D.new(), 0.3, 1.5, -0.17, false)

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


func _add_area(shape: Shape3D, radius: float, height: float, y: float, head: bool) -> void:
	shape.radius = radius
	if shape is CapsuleShape3D:
		shape.height = height
	var area := Area3D.new()
	area.collision_layer = Weapons.HITBOX_MASK
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("peer", peer)
	area.set_meta("head", head)
	area.position.y = y
	var node := CollisionShape3D.new()
	node.shape = shape
	area.add_child(node)
	add_child(area)
	_areas.append(area)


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


func _process(delta: float) -> void:
	target_position += velocity * delta * 0.5
	position = position.lerp(target_position, minf(1.0, delta * 16.0))
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, minf(1.0, delta * 18.0))
	_model.position.y = -0.9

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
	# Waffe im Anschlag, den Blick nach oben oder unten mitnehmen.
	if slot == Weapons.PISTOL or slot == Weapons.SNIPER:
		_arms.ArmR.rotation = Vector3(1.15 + pitch * 0.8, 0, 0)
		_arms.ForearmR.rotation = Vector3(0.42 + pitch * 0.2, 0, 0)
		if slot == Weapons.SNIPER:
			_arms.ArmL.rotation = Vector3(1.05 + pitch * 0.8, 0, 0.45)
			_arms.ForearmL.rotation = Vector3(0.55, 0, 0.2)
	elif slot == Weapons.KNIFE:
		_arms.ForearmR.rotation = Vector3(1.0, 0, 0)

	_rope.visible = anchor != null and alive
	if _rope.visible:
		var start := global_position + Vector3(0, 0.3, 0)
		var span: Vector3 = anchor - start
		var length := maxf(span.length(), 0.01)
		var up := span / length
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		_rope.global_transform = Transform3D(Basis(side, up * length, side.cross(up)), start + span * 0.5)
