extends Node
## Haelt die Effekte eines eigenen Skins am Leben: Shader-Werte, bewegte Teile, Muendungsfeuer.
## Haengt als "SkinDriver" am Waffenmodell (Ich-Ansicht, Mitspieler und Vorschau).

var weapon := 1            # 1 Pistole, 2 Sniper, 3 Messer
var number := 0            # 0..24
var set_script_ref: GDScript
var model: Node3D
var nodes := {}            # Name -> Node3D: "Waffe", "Schlitten", ..., "T_..."
var rest := {}             # Name -> Ausgangslage
var mats := {}             # ShaderMaterials
var flash: Node3D          # eigenes Muendungsfeuer oder null
var vars := {}             # freier Speicher fuer tick() und swing()
var tip := Vector3(0, 0.03, -0.37)      # Messer: Spitze und Ansatz der Klinge (Godot-Koordinaten)
var hilt := Vector3(0, 0.0, -0.06)

var t := randf() * 10.0
var pulse := 0.0           # 1 beim Schuss/Schlag, klingt ab
var shots := 0             # Zaehler, steigt bei jedem Schuss/Schlag
var ammo := 1.0            # Fuellstand 0..1
var demo := false          # Vorschau im Menue: Effekte von selbst vorfuehren
var _demo := 1.2
var _swing := -1.0


func fire() -> void:
	pulse = 1.0
	shots += 1


func _process(delta: float) -> void:
	t += delta
	pulse = move_toward(pulse, 0.0, delta * 2.8)
	for material: ShaderMaterial in mats.values():
		material.set_shader_parameter("pulse", pulse)
		material.set_shader_parameter("ammo", ammo)
	if flash:
		flash.visible = pulse > 0.68
	set_script_ref.tick(self, number, delta)
	if demo:
		_run_demo(delta)


func _run_demo(delta: float) -> void:
	_demo -= delta
	var world: Node3D = model.get_parent()
	if _demo <= 0.0:
		_demo = 2.4
		fire()
		if weapon < 3:
			var muzzle := model.to_global(Vector3(0, 0.06, -(0.26 if weapon == 1 else 0.96)))
			var ahead := -model.global_basis.z.normalized()
			set_script_ref.shot(world, number, muzzle, muzzle + ahead * (0.9 if weapon == 1 else 1.4))
		else:
			_swing = 0.0
	if _swing >= 0.0:
		_swing += delta / 0.35
		# Die Spitze zieht einen Bogen, als ob geschlagen wuerde.
		var turn := Basis(Vector3.RIGHT, 0.9 - 1.8 * clampf(_swing, 0.0, 1.0))
		set_script_ref.swing(self, number, world, world.to_local(model.to_global(turn * tip)),
				world.to_local(model.to_global(turn * hilt)), delta)
		if _swing >= 1.0:
			_swing = -1.0
