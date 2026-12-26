extends SceneTree
## Inventar, Schiessen ohne Streuung, Trefferzonen, Zoom, Messer, kein Haken mit Waffe und Skins.

const Avatar := preload("res://scripts/avatar.gd")
const Outline := preload("res://scripts/outline.gd")

var main
var player
var weapons
var hits: Array = []
var failed := 0


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  ", label, "  ", info)
	if not ok:
		failed += 1


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)


func _aim(target: Vector3) -> void:
	var from: Vector3 = player.camera.global_position
	var d := target - from
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await _frames(4)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.binds = settings.DEFAULT_BINDS.duplicate()
	settings.apply()
	player = main.player
	weapons = main.weapons
	main.menu.start_game()
	weapons.hit.connect(func(id, head, tags): hits.append([id, head, tags]))
	player.global_position = Vector3(-27, 1.0, 12)
	await _frames(60)

	for i in 4:
		await _tap("slot%d" % (i + 1))
		_check("Taste waehlt Slot %d" % (i + 1), weapons.slot == i, weapons.NAMES[weapons.slot])

	var enemy := Avatar.new()
	enemy.peer = 7
	enemy.target_position = Vector3(-27, 0.9, -28)
	enemy.display_name = "Ziel"
	main.add_child(enemy)
	await _frames(4)

	await _tap("slot2")
	await _frames(30)
	await _aim(enemy.global_position + Vector3(0, 0.79, 0))
	await _tap("feuer")
	_check("Kopftreffer auf 40 m", hits.size() == 1 and hits[0][0] == 7 and hits[0][1], str(hits))
	_check("Patrone verbraucht", weapons.ammo[1] == 6, str(weapons.ammo))
	hits.clear()
	await _frames(30)
	await _aim(enemy.global_position + Vector3(0, -0.2, 0))
	await _tap("feuer")
	_check("Koerpertreffer", hits.size() == 1 and not hits[0][1], str(hits))
	hits.clear()

	# Trefferzonen: auch Arme, Beine und der Rand der Schultern zaehlen.
	for spot: Array in [["Arm", Vector3(0.3, 0.35, 0)], ["Unterarm", Vector3(-0.3, 0.1, 0)], ["Fuss", Vector3(0.1, -0.78, 0)]]:
		weapons.refill()
		await _frames(30)
		await _aim(enemy.global_position + spot[1])
		await _tap("feuer")
		_check("Treffer: " + spot[0], hits.size() == 1 and not hits[0][1], str(hits))
		hits.clear()
	weapons.refill()
	weapons.ammo[1] = 5

	# Umriss, Namensschild und Haende an der Waffe.
	await _aim(enemy.global_position)
	await _frames(20)
	_check("Umriss an Figur und Waffen", enemy._outlines.size() >= 4 and enemy._outlines.all(func(m): return m.visible))
	settings.values.outline = 0
	await _frames(3)
	_check("Umriss abschaltbar", enemy._outlines.all(func(m): return not m.visible))
	settings.values.outline = 4
	Outline.refresh()
	_check("Umrissfarbe einstellbar", Outline._line.get_shader_parameter("color") == Outline.COLORS[4][1])
	_check("Name bei freier Sicht", enemy._label.visible)
	var street := enemy.global_position
	enemy.teleport(Vector3(-54, 0.9, 12))
	await _aim(enemy.global_position)
	await _frames(20)
	_check("kein Name hinter der Wand", not enemy._label.visible)
	enemy.teleport(street)
	for slot in [1, 2, 3]:
		for pitch in [-0.9, 0.0, 0.9]:
			enemy.slot = slot
			enemy.pitch = pitch
			await _frames(4)
			var pose = enemy._pose
			var worst := 0.0
			for side in (["R"] if slot == 3 else ["R", "L"]):
				var hold: Dictionary = pose.HOLDS[slot]
				var grip: Vector3 = pose.weapon_place * (hold["right" if side == "R" else "left"][0] * hold.scale)
				worst = maxf(worst, pose.bone("Middle1" + side).origin.distance_to(grip))
			_check("Haende am Griff, Slot %d, Neigung %.1f" % [slot + 1, pitch], worst < 0.09, "%.3f m" % worst)
	enemy.slot = 0
	enemy.pitch = 0.0
	await _aim(enemy.global_position + Vector3(0, -0.2, 0))

	# Ohne Streuung: knapp daneben ist immer daneben, die Mitte trifft immer.
	for i in 5:
		await _frames(30)
		await _aim(enemy.global_position + Vector3(0.42, -0.2, 0))
		await _tap("feuer")
	_check("keine Streuung (knapp daneben)", hits.is_empty(), str(hits.size()))
	_check("laedt nach leerem Magazin", weapons.is_reloading(), str(weapons.ammo))
	await _frames(240)
	_check("Magazin wieder voll", weapons.ammo[1] == 7, str(weapons.ammo))

	await _tap("slot3")
	await _frames(40)
	await _aim(enemy.global_position)
	await _tap("feuer")
	_check("No-Scope trifft", hits.size() == 1 and "No-Scope" in hits[0][2], str(hits))
	hits.clear()
	await _frames(160)
	Input.action_press("zielen")
	await _frames(4)
	_check("Zielfernrohr zoomt", weapons.scoped and player.camera.fov < 30.0, str(player.camera.fov))
	await _tap("feuer")
	_check("Quickscope erkannt", hits.size() == 1 and "Quickscope" in hits[0][2], str(hits))
	Input.action_release("zielen")
	hits.clear()

	# Trickshot: hochspringen und in der Luft schiessen.
	await _frames(160)
	await _tap("sprung")
	await _frames(20)
	await _aim(enemy.global_position)
	Input.action_press("zielen")
	await _frames(2)
	await _tap("feuer")
	Input.action_release("zielen")
	_check("Schuss aus der Luft trifft", hits.size() == 1 and "Airborne" in hits[0][2], str(hits))
	hits.clear()

	# Bei 100 Leben: Deagle braucht zwei Treffer, auch am Kopf; Sniper nur einen.
	for head in [false, true]:
		var deagle: int = weapons.damage(1, head, [])
		_check("Deagle: zwei Treffer" + (" (Kopf)" if head else ""), deagle < 100 and 2 * deagle >= 100, str(deagle))
		_check("Sniper: ein Treffer" + (" (Kopf)" if head else ""), weapons.damage(2, head, []) >= 100)

	# Messer: von vorne und in den Ruecken.
	await _frames(60)
	await _tap("slot4")
	enemy.teleport(player.global_position + Vector3(0, 0, -1.6))
	enemy.yaw = PI
	await _frames(40)
	await _aim(enemy.global_position + Vector3(0, 0.2, 0))
	await _tap("feuer")
	_check("Messer trifft", hits.size() == 1 and weapons.damage(3, false, hits[0][2]) == 45, str(hits))
	hits.clear()
	enemy.yaw = 0.0
	await _frames(60)
	await _tap("feuer")
	_check("von hinten toedlich", hits.size() == 1 and weapons.damage(3, false, hits[0][2]) == 100, str(hits))
	await _frames(60)
	await _tap("inspizieren")
	_check("Messer ansehen", weapons.inspecting())
	await _frames(450)
	_check("Ansehen endet", not weapons.inspecting())
	enemy.queue_free()

	# Mit Waffe in der Hand gibt es keinen Haken, mit dem Haken schon.
	await _tap("slot3")
	player.global_position = Vector3(0, 1.2, 12)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = 0.7
	await _frames(60)
	for action in ["haken", "zip"]:
		Input.action_press(action)
		await _frames(10)
		_check("kein %s mit Sniper" % action, player.state != player.State.SWING and player.state != player.State.ZIP, str(player.state))
		Input.action_release(action)
		await _frames(10)
	await _tap("slot1")
	await _frames(30)
	Input.action_press("haken")
	await _frames(20)
	_check("Haken schwingt in Slot 1", player.state == player.State.SWING, str(player.state))
	await _tap("slot3")
	_check("Waffe ziehen loest den Haken", player.state != player.State.SWING, str(player.state))
	Input.action_release("haken")
	await _frames(10)

	var skins = load("res://scripts/skins.gd")
	for i in skins.LIST.size():
		for key in skins.KEYS:
			settings.values[key] = i
		weapons.apply_skins()
		await _frames(2)
	var painted := 0
	for mesh in weapons.get_child(1).find_children("*", "MeshInstance3D", true, false):
		for s in mesh.mesh.get_surface_count():
			painted += 1 if mesh.get_surface_override_material(s) is ShaderMaterial else 0
	_check("Skins faerben die Waffe", painted >= 2, str(painted))
	for screen in [1, 4, 5, 3]:
		main.menu.show_screen(screen)
		await _frames(3)
	_check("Menues oeffnen", true)

	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)
