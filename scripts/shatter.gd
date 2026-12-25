extends Node3D
## Ein ausgeschalteter Gegner zerplatzt in Kloetzchen: in den Farben seiner Figur, dazwischen
## leuchtende Splitter in Pink und Tuerkis wie im Menue. Reine Deko, ohne Kollision.

const Characters := preload("res://scripts/characters.gd")

const PINK := Color(1.0, 0.25, 0.55)
const CYAN := Color(0.3, 0.9, 0.95)
const GRAVITY := 24.0
const LIFE := 1.8
const FADE := 0.6             # so lange vor dem Ende schrumpfen die Stuecke
const PIECES := 46
const SPARKS := 18

var _parts: Array = []        # [Mesh, Tempo, Drehachse, Drehtempo]
var _floor := -INF
var _age := 0.0


## "at" ist die Koerpermitte, "push" die Richtung weg vom Schuetzen.
static func burst(parent: Node, at: Vector3, figur: int, push: Vector3) -> void:
	var effect: Node3D = (load("res://scripts/shatter.gd") as GDScript).new()
	effect.name = "Zerplatzen"
	parent.add_child(effect, true)
	effect._build(at, figur, push)


func _build(at: Vector3, figur: int, push: Vector3) -> void:
	global_position = at
	var query := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 12.0, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(query)
	if ground:
		_floor = ground.position.y - at.y

	var look: Array = Characters.LIST[clampi(figur, 0, Characters.LIST.size() - 1)]
	var box := BoxMesh.new()
	var materials: Array = []
	for i in range(2, 6):
		materials.append(_material(Color(look[i]), 0.25))
	var glow: Array = [_material(PINK, 2.5), _material(CYAN, 2.5)]

	for i in PIECES + SPARKS:
		var spark := i >= PIECES
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.material_override = glow[i % 2] if spark else materials[i % materials.size()]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var size := randf_range(0.05, 0.1) if spark else randf_range(0.12, 0.27)
		mesh.scale = Vector3.ONE * size
		# Ueber den ganzen Koerper verteilt starten.
		mesh.position = Vector3(randf_range(-0.3, 0.3), randf_range(-0.85, 0.85), randf_range(-0.2, 0.2))
		var out := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1)).normalized()
		var speed := randf_range(7.0, 13.0) if spark else randf_range(2.5, 7.0)
		var velocity := out * speed + push * randf_range(1.0, 5.0) + Vector3.UP * randf_range(1.0, 4.0)
		add_child(mesh)
		_parts.append([mesh, velocity, out.cross(Vector3.UP).normalized(), randf_range(-12.0, 12.0), size])


func _material(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow
	return material


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var shrink := clampf((LIFE - _age) / FADE, 0.0, 1.0)
	for part in _parts:
		var mesh: MeshInstance3D = part[0]
		var velocity: Vector3 = part[1]
		velocity.y -= GRAVITY * delta
		var at := mesh.position + velocity * delta
		var rest: float = _floor + part[4] * 0.5
		if at.y < rest and velocity.y < 0.0:
			at.y = rest
			velocity = Vector3(velocity.x * 0.6, -velocity.y * 0.35, velocity.z * 0.6)
			part[3] *= 0.6
		part[1] = velocity
		var turn := Basis(part[2], part[3] * delta) if part[2].is_normalized() else Basis.IDENTITY
		var rotated := turn * mesh.basis.orthonormalized()
		mesh.basis = rotated.scaled_local(Vector3.ONE * part[4] * shrink + Vector3.ONE * 0.001)
		mesh.position = at
