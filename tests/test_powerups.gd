extends SceneTree
## Plattformen auf beiden Maps: stehen auf festem Boden, lassen sich sammeln, die Wirkungen greifen.

const Avatar := preload("res://scripts/avatar.gd")

var failed := 0


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  ", label, "  ", info)
	if not ok:
		failed += 1


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.binds = settings.DEFAULT_BINDS.duplicate()
	settings.apply()
	var player = main.player
	var powerups = main.powerups
	for map in 2:
		main.menu.choose_map(map)
		main.menu.practicing = true
		main.menu.start_game()
		for pad in powerups._pads:
			player.global_position = pad.at + Vector3(0, 1.4, 0)
			player.velocity = Vector3.ZERO
			await _frames(60)
			_check("Map %d: Plattform traegt und wird gesammelt" % map,
					player.is_on_floor() or player.flying, "%s -> %s" % [pad.at, player.global_position])
			_check("Map %d: Plattform laedt nach" % map, pad.wait > 0.0)
			powerups.clear()

	# Fliegen: hoch und wieder Schwerkraft.
	main.menu.choose_map(0)
	main.menu.start_game()
	player.global_position = Vector3(-27, 1.0, 12)
	await _frames(30)
	powerups.grant(2)
	Input.action_press("sprung")
	await _frames(90)
	Input.action_release("sprung")
	await _frames(40)
	var high: float = player.global_position.y
	await _frames(60)
	_check("Fliegen steigt und schwebt", high > 8.0 and absf(player.global_position.y - high) < 0.5,
			"%.1f / %.1f" % [high, player.global_position.y])
	powerups.active["flight"] = 0.05
	await _frames(60)
	_check("nach Ablauf faellt man", not player.flying and player.global_position.y < high - 1.0)

	# Silent Aim und X-Ray gegen eine Figur.
	await _frames(240)
	player.global_position = Vector3(-27, 1.0, 12)
	player.velocity = Vector3.ZERO
	var enemy := Avatar.new()
	enemy.peer = 7
	enemy.target_position = Vector3(-27, 0.9, -8)
	enemy.display_name = "Ziel"
	main.add_child(enemy)
	main.game.avatars[7] = enemy
	var hits := []
	main.weapons.hit.connect(func(id, _head, _tags): hits.append(id))
	main.weapons.select(2)
	await _frames(60)
	player.yaw = 0.35         # deutlich daneben, aber im Bild
	player.pitch = 0.0
	await _frames(5)
	main.weapons.fire()
	_check("ohne Silent Aim daneben", hits.is_empty())
	await _frames(160)
	powerups.grant(1)
	main.weapons.fire()
	_check("Silent Aim trifft", hits == [7], str(hits))
	await _frames(160)
	hits.clear()
	player.yaw = PI           # Gegner im Ruecken
	await _frames(5)
	main.weapons.fire()
	_check("Silent Aim nur auf Sicht", hits.is_empty(), str(hits))
	powerups._on_kill(0)
	powerups._on_kill(0)
	_check("Silent Aim endet nach 2 Kills", not powerups.has("silent"))

	powerups.grant(0)
	await _frames(40)
	var meshes := enemy.find_children("*", "MeshInstance3D", true, false)
	_check("X-Ray faerbt Gegner", meshes.size() > 0 and meshes[0].material_overlay != null)
	powerups.active["xray"] = 0.05
	await _frames(30)
	_check("X-Ray endet", meshes[0].material_overlay == null and not powerups.has("xray"))
	main.game.avatars.clear()
	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)
