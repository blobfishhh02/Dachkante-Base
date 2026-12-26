extends RefCounted
## Haltung einer geriggten Figur (blender/characters.py): Die Animation bewegt Beine und Koerper, hier
## kommen die Arme dazu. Die Waffe liegt in Schusshaltung vor der Schulter und beide Haende werden
## per Zwei-Knochen-IK an ihre Griffe gefuehrt, samt Fingern.
## Alles rechnet in den Koordinaten des Skeletts: -Z ist vorne, die Fuesse stehen bei y = 0.

const Weapons := preload("res://scripts/weapons.gd")

const FINGERS := ["Index", "Middle", "Ring", "Pinky"]
# Masse der Hand wie in blender/hands.py.
const KNUCKLES := 0.085
const PALM_HALF := 0.015
const FINGER_HALF := 0.0095
# Kruemmung je Finger in Grad (erstes, zweites Glied), Zeigefinger zuerst.
const RELAXED := [[14, 26], [18, 30], [22, 34], [26, 38]]
const GRIP := [[90, 88], [90, 88], [90, 88], [90, 88]]
const TRIGGER := [[66, 40], [90, 88], [90, 88], [90, 88]]
const CRADLE := [[88, 12], [88, 12], [88, 12], [88, 12]]
const THUMB_RELAXED := [Vector3(-0.6, 0.78, -0.15), Vector3(-0.35, 0.92, -0.2)]
const THUMB_GRIP := [Vector3(-0.05, 0.1, -1), Vector3(-0.05, 1, 0)]
const THUMB_CRADLE := [Vector3(0.1, -0.25, -0.95), Vector3(0.05, 0.2, -0.95)]

# Griffe an den Waffen, in deren Koordinaten: Mitte, Richtung der Daumenseite, Richtung zu den
# Knoecheln, halbe Breite und Tiefe des Griffs (dieselben Werte wie in blender/weapons.py).
# hold: wo die Waffe relativ zur Mitte zwischen den Schultern liegt, twist: Drehung des Oberkoerpers.
const HOLDS := {
	Weapons.PISTOL: {"hold": Vector3(0.05, -0.07, -0.42), "scale": 1.0, "twist": 0.0, "lean": -0.06,
		"right": [Vector3(0, -0.043, 0.026), Vector3(0, 0.95, -0.32), Vector3(0, 0, -1), 0.021, 0.031, TRIGGER, THUMB_GRIP],
		# Die linke Hand legt sich um die Finger der rechten.
		"left": [Vector3(0, -0.062, 0.022), Vector3(0, 0.95, -0.32), Vector3(0, 0, -1), 0.04, 0.05, GRIP, THUMB_GRIP]},
	Weapons.SNIPER: {"hold": Vector3(0.115, -0.05, -0.27), "scale": 0.8, "twist": -0.7, "lean": -0.08,
		"right": [Vector3(0, -0.046, 0.022), Vector3(0, 0.96, -0.28), Vector3(0, 0, -1), 0.018, 0.027, TRIGGER, THUMB_GRIP],
		"left": [Vector3(0, 0.04, -0.29), Vector3(0, 0, -1), Vector3(1, 0, 0), 0.031, 0.03, CRADLE, THUMB_CRADLE]},
	Weapons.KNIFE: {"hold": Vector3(0.2, -0.2, -0.33), "scale": 1.0, "twist": -0.25, "lean": -0.12,
		"turn": Vector3(0.55, 0.45, 0.0),
		"right": [Vector3(0, 0, 0.014), Vector3(0, 0, -1), Vector3(0, -1, 0), 0.016, 0.026, GRIP, THUMB_GRIP]},
}

var skeleton: Skeleton3D
var weapon_place := Transform3D.IDENTITY     # Lage der Waffe im Skelett

var _bones := {}
var _rest := {}        # Knochen -> Ruhelage im Skelett


func _init(which: Skeleton3D) -> void:
	skeleton = which
	for i in skeleton.get_bone_count():
		var name := skeleton.get_bone_name(i)
		_bones[name] = i
		_rest[name] = skeleton.get_bone_global_rest(i)


## Lage eines Knochens im Skelett.
func bone(name: String) -> Transform3D:
	return skeleton.get_bone_global_pose(_bones[name])


## Punkt, der in Ruhehaltung bei "at" liegt und am Knochen haengt.
func point(name: String, at: Vector3) -> Vector3:
	return bone(name) * (_rest[name].affine_inverse() * at)


## Dreht einen Knochen so, dass er gegenueber der Ruhehaltung um "turn" gedreht ist.
func _turn(name: String, turn: Basis) -> void:
	var index: int = _bones[name]
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(index)).basis
	skeleton.set_bone_pose_rotation(index,
			(parent.inverse() * turn * _rest[name].basis).get_rotation_quaternion())


## Nach der Animation aufrufen.
func apply(slot: int, pitch: float) -> void:
	pitch = clampf(pitch, -1.25, 1.25)
	if not HOLDS.has(slot):
		for side in ["L", "R"]:
			var forearm: Basis = bone("Forearm" + side).basis * _rest["Forearm" + side].basis.inverse()
			_pose_hand(side, forearm * _rest_frame(side), RELAXED, THUMB_RELAXED)
		return
	var data: Dictionary = HOLDS[slot]
	_turn("Torso", Basis(Vector3.UP, data.twist) * Basis(Vector3.RIGHT, data.lean + pitch * 0.15))
	_turn("Head", Basis(Vector3.RIGHT, pitch * 0.6))
	var middle := (bone("ArmL").origin + bone("ArmR").origin) * 0.5
	var aim := Basis(Vector3.RIGHT, pitch)
	weapon_place = Transform3D(aim * Basis.from_euler(data.get("turn", Vector3.ZERO)), middle + aim * data.hold)
	_hold("R", data.right, data.scale)
	if data.has("left"):
		_hold("L", data.left, data.scale)
	else:
		var forearm: Basis = bone("ForearmL").basis * _rest["ForearmL"].basis.inverse()
		_pose_hand("L", forearm * _rest_frame("L"), RELAXED, THUMB_RELAXED)


## Achsenkreuz der haengenden Hand: x quer, y Fingerrichtung, z Handruecken (siehe hands.py).
func _rest_frame(side: String) -> Basis:
	var s := 1.0 if side == "R" else -1.0
	return Basis(Vector3(0, 0, s), Vector3.DOWN, Vector3(s, 0, 0))


func _hold(side: String, grip: Array, size: float) -> void:
	var up: Vector3 = grip[1].normalized()
	var ahead: Vector3 = (grip[2] - up * up.dot(grip[2])).normalized()
	var across := -up if side == "R" else up
	var frame := Basis(across, ahead, across.cross(ahead))
	# Der Griff schrumpft mit der Waffe, die Hand nicht.
	var wrist: Vector3 = grip[0] * size + frame.z * (grip[3] * size + PALM_HALF) \
			+ ahead * (grip[4] * size + FINGER_HALF - KNUCKLES)
	frame = weapon_place.basis * frame
	_reach(side, weapon_place * wrist)
	_pose_hand(side, frame, grip[5], grip[6])


## Ober- und Unterarm so beugen, dass das Handgelenk bei "target" liegt, Ellbogen nach unten aussen.
func _reach(side: String, target: Vector3) -> void:
	var shoulder := bone("Arm" + side).origin
	var upper: Vector3 = _rest["Forearm" + side].origin - _rest["Arm" + side].origin
	var lower: Vector3 = _rest["Hand" + side].origin - _rest["Forearm" + side].origin
	var a := upper.length()
	var b := lower.length()
	var to := target - shoulder
	var distance := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.999)
	var dir := to.normalized()
	var pole := Vector3(0.6 if side == "R" else -0.6, -1.0, 0.1)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var along := (a * a - b * b + distance * distance) / (2.0 * distance)
	var elbow := shoulder + dir * along + pole * sqrt(maxf(0.0, a * a - along * along))
	var turn := Basis(Quaternion(upper.normalized(), (elbow - shoulder).normalized()))
	_turn("Arm" + side, turn)
	var bent := (shoulder + dir * distance - elbow).normalized()
	_turn("Forearm" + side, Basis(Quaternion((turn * lower).normalized(), bent)) * turn)


func _pose_hand(side: String, frame: Basis, fingers: Array, thumb: Array) -> void:
	var rest := _rest_frame(side).inverse()
	_turn("Hand" + side, frame * rest)
	for i in 4:
		var angle := 0.0
		for joint in 2:
			angle += deg_to_rad(fingers[i][joint])
			_turn("%s%d%s" % [FINGERS[i], joint + 1, side], frame * Basis(Vector3.RIGHT, -angle) * rest)
	var mirror := Vector3(1 if side == "R" else -1, 1, 1)
	for joint in 2:
		var name := "Thumb%d%s" % [joint + 1, side]
		var next: Vector3 = _rest["Thumb2" + side].origin - _rest["Thumb1" + side].origin if joint == 0 \
				else _rest[name].basis.y
		var from := (rest * next).normalized()
		_turn(name, frame * Basis(Quaternion(from, (thumb[joint] * mirror).normalized())) * rest)
