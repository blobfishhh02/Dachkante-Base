extends Node3D
## Autos, die als Dekoration durch die Stadt fahren. Rechtsverkehr.
## Sie haben keine Kollision. Kreuzungen belegt immer nur ein Auto, und vor dem Spieler wird gebremst.

const Player := preload("res://scripts/player.gd")

const NAMES := ["limousine_rot", "kombi_blau", "taxi", "transporter", "familie_gruen", "limousine_schwarz"]
const SPEED := 8.0
const LANE := 2.4          # Abstand der Fahrspur von der Strassenmitte
const TURN := 4.5          # Kurvenradius
const ZONE := 6.0          # halbe Breite einer Kreuzung
const STREETS := [-81.0, -27.0, 27.0, 81.0]
# Rundfahrten als Rechtecke (x0, z0, x1, z1) auf den Strassenmitten: [Rechteck, im Uhrzeigersinn, Autos]
const ROUTES := [
	[Rect2(-27, -27, 54, 54), true, 3],
	[Rect2(-27, -27, 54, 54), false, 3],
	[Rect2(-81, -81, 162, 162), true, 4],
	[Rect2(-81, -81, 162, 162), false, 4],
	[Rect2(-81, -27, 162, 54), true, 2],
	[Rect2(-27, -81, 54, 162), false, 2],
]

var player: Player
var cars: Array[Dictionary] = []
var forced := 0            # wie oft ein Stau zwangsweise aufgeloest wurde

var _owners := {}          # Kreuzung -> Auto-Nummer


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.75, 0.95, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.1
	var scenes := NAMES.map(func(n): return load("res://models/cars/%s.glb" % n))
	for route in ROUTES:
		var curve := make_route(route[0], route[1])
		var length := curve.get_baked_length()
		for k in route[2]:
			var node: Node3D = scenes[cars.size() % scenes.size()].instantiate()
			add_child(node)
			(node.find_child("Scheiben", true, false) as MeshInstance3D).material_override = glass
			var car := {"node": node, "curve": curve, "length": length, "s": length * k / route[2],
				"speed": SPEED, "waited": 0.0, "wheels": node.find_children("Rad_*", "Node3D", true, false)}
			# Nicht in einer Kreuzung oder in einem anderen Auto starten.
			for attempt in 200:
				if _zone(_at(car, -3.0)) == null and _zone(_at(car, 5.5)) == null and _zone(_at(car, 0.0)) == null \
						and cars.all(func(o): return _at(o, 0.0).distance_to(_at(car, 0.0)) > 11.0):
					break
				car.s += 3.0
			cars.append(car)
			_place(car)


## Fahrspur rechts von der Strassenmitte rund um ein Rechteck.
func make_route(rect: Rect2, clockwise: bool) -> Curve2D:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]
	if not clockwise:
		corners.reverse()
	var curve := Curve2D.new()
	curve.bake_interval = 0.5
	for i in 4:
		var into := (corners[i] - corners[(i + 3) % 4]).normalized()
		var out := (corners[(i + 1) % 4] - corners[i]).normalized()
		var corner := corners[i] + (Vector2(-into.y, into.x) + Vector2(-out.y, out.x)) * LANE
		curve.add_point(corner - into * TURN, Vector2.ZERO, into * TURN * 0.55)
		curve.add_point(corner + out * TURN, -out * TURN * 0.55, Vector2.ZERO)
	curve.add_point(curve.get_point_position(0))
	return curve


## Punkt auf der Route, "ahead" Meter vor der Wagenmitte.
func _at(car: Dictionary, ahead: float) -> Vector2:
	return car.curve.sample_baked(fposmod(car.s + ahead, car.length))


func heading(car: Dictionary) -> Vector2:
	return (_at(car, 1.3) - _at(car, -1.3)).normalized()


func _zone(point: Vector2) -> Variant:
	for x in STREETS:
		if absf(point.x - x) < ZONE:
			for z in STREETS:
				if absf(point.y - z) < ZONE:
					return Vector2(x, z)
	return null


func _place(car: Dictionary) -> void:
	var p := _at(car, 0.0)
	var d := heading(car)
	car.node.position = Vector3(p.x, 0.0, p.y)
	car.node.rotation.y = atan2(-d.x, -d.y)


func _blocked(index: int) -> bool:
	var car := cars[index]
	var pos := _at(car, 0.0)
	var dir := heading(car)

	if player and player.global_position.y < 2.6:
		var rel := Vector2(player.global_position.x, player.global_position.z) - pos
		if rel.dot(dir) > 0.0 and rel.dot(dir) < 8.0 and absf(rel.cross(dir)) < 1.6:
			return true

	# Kreuzungen, die das Auto gerade braucht, behalten - die anderen freigeben.
	var needed := [_zone(_at(car, -3.0)), _zone(pos), _zone(_at(car, 2.5)), _zone(_at(car, 5.5))]
	for zone in _owners.keys():
		if _owners[zone] == index and not zone in needed:
			_owners.erase(zone)

	# Haengt ein Stau zu lange, faehrt das Auto trotzdem.
	if car.waited > 12.0:
		return false
	var ahead: Variant = needed[3]
	if ahead != null:
		if _owners.get(ahead, index) != index:
			return true
	for i in cars.size():
		if i != index:
			var rel := _at(cars[i], 0.0) - pos
			if rel.dot(dir) > 0.0 and rel.dot(dir) < 8.5 and absf(rel.cross(dir)) < 1.8:
				return true
	if ahead != null:
		_owners[ahead] = index
	return false


func step(delta: float) -> void:
	for i in cars.size():
		var car := cars[i]
		var blocked := _blocked(i)
		car.speed = move_toward(car.speed, 0.0 if blocked else SPEED, (16.0 if blocked else 4.0) * delta)
		if car.waited <= 12.0 and car.waited + delta > 12.0 and car.speed < 0.1:
			forced += 1
		car.waited = car.waited + delta if car.speed < 0.5 else 0.0
		var move: float = car.speed * delta
		car.s = fposmod(car.s + move, car.length)
		_place(car)
		for wheel in car.wheels:
			wheel.rotate_x(-move / 0.38)


func _process(delta: float) -> void:
	step(minf(delta, 0.05))
