extends SceneTree
## Ein Rechner im Netzwerktest. Start ueber tests/netztest.sh (Host und Clients als eigene Prozesse).
## Ablauf: vier Spieler treten bei, "a" erschiesst den Host, alle pruefen den Punktestand,
## dann laeuft die Zeit ab: "a" gewinnt und eine neue Runde beginnt.

const PORT := 24599

var main
var game
var role := "host"
var failed := 0


func _initialize() -> void:
	_run()


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  [", role, "] ", label, "  ", info)
	if not ok:
		failed += 1


func _wait(condition: Callable, seconds := 30.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false


func _pause(seconds: float) -> void:
	await _wait(func(): return false, seconds)


func _finish() -> void:
	print("[", role, "] Fehlgeschlagen: ", failed)
	game.leave()
	quit(1 if failed else 0)


func _by_name(name: String) -> int:
	for id in game.roster:
		if game.roster[id].name == name:
			return id
	return 0


func _run() -> void:
	Engine.max_fps = 120
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rolle="):
			role = arg.trim_prefix("--rolle=")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _pause(0.3)
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.values.player_name = role
	settings.values.skin_sniper = 4
	settings.values.figur = 3
	settings.values.match_minutes = 3
	game = main.game
	var player = main.player

	# Mit "--relay=ws://..." und "--code=XXXXX" laeuft derselbe Test ueber das Relay.
	var code := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--code="):
			code = arg.trim_prefix("--code=")

	if role == "host":
		_check("hostet", (game.host_online(code) if code else game.host(PORT)) == "")
		_check("Raum steht", await _wait(func(): return game.roster.size() >= 1, 15.0))
		player.global_position = Vector3(-27, 1.0, 0)
	else:
		_check("verbindet", (game.join_online(code) if code else game.join("127.0.0.1", PORT)) == "")

	if role == "zuviel":      # fuenfter Spieler
		var reasons := []
		game.ended.connect(func(r): reasons.append(r))
		_check("fuenfter Spieler wird abgewiesen", await _wait(func(): return not reasons.is_empty()), str(reasons))
		_finish()
		return

	_check("vier Spieler da", await _wait(func(): return game.roster.size() == 4), str(game.roster.size()))
	_check("sieht drei Mitspieler", game.avatars.size() == 3)
	_check("Welt laeuft, nicht pausiert", not paused)
	await _pause(1.0)
	if role == "host":
		# Nach dem Einstieg an eine freie Stelle der Strasse.
		player.global_position = Vector3(-27, 1.0, 0)
		player.velocity = Vector3.ZERO
	elif role == "a":
		player.global_position = Vector3(-27, 1.0, 12)
		player.velocity = Vector3.ZERO
	if role == "b":
		await _pause(1.5)
		settings.values.figur = 5
		game.update_look()

	if role == "a":
		var host_avatar = game.avatars[1]
		_check("Position des Hosts kommt an", await _wait(func():
			return host_avatar.position.distance_to(Vector3(-27, 0.9, 0)) < 0.5), str(host_avatar.position))
		_check("Skin der anderen kommt an", game.roster[_by_name("b")].skins[1] == 4)
		_check("Figur der anderen kommt an", game.roster[_by_name("b")].figur == 3 and game.avatars[_by_name("b")].figur == 3)
		var figur_b: int = _by_name("b")
		_check("Figurwechsel im Spiel kommt an", await _wait(func():
			return game.roster[figur_b].figur == 5 and game.avatars[figur_b].figur == 5))
		main.weapons.select(2)
		await _pause(1.0)
		var d: Vector3 = host_avatar.global_position - player.camera.global_position
		player.yaw = atan2(-d.x, -d.z)
		player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await _pause(0.2)
		var combo = main.get_node("Combo")
		combo.add("Wallrun", 60)
		combo.add("Zip", 35)
		player.trick.emit("Dash", 25)
		Input.action_press("feuer")
		await _pause(0.1)
		Input.action_release("feuer")
		await _pause(0.5)
		_check("Gegner zerplatzt", game.find_children("Zerplatzen*", "Node3D", false, false).size() == 1)
		_check("Kombo ist nach dem Kill eingeloest", main.get_node("Combo").count == 0)

	_check("Kill kommt bei allen an", await _wait(func():
		return _by_name("a") and game.roster[_by_name("a")].kills == 1), str(game.roster.values().map(func(p): return [p.name, p.kills, p.deaths, p.hp])))
	_check("Host hat einen Tod", game.roster[1].deaths == 1)
	var winner_score: int = game.roster[_by_name("a")].score
	_check("Kill bringt Grundwert plus Kombo", winner_score > 100, str(winner_score))
	_check("Uhr laeuft", not game.over and game.time_left > 0.0 and game.time_left < 180.0, str(game.time_left))
	if role == "host":
		_check("Host ist ausgeschaltet", not player.alive)
	_check("Host steigt wieder ein", await _wait(func(): return game.roster[1].hp == 100, 10.0))
	if role == "host":
		await _pause(1.0)
		game.time_left = 0.5
	_check("Zeit um: die meisten Punkte gewinnen", await _wait(func(): return game.over, 10.0) and game.winner == "a", game.winner)
	_check("neue Runde beginnt bei null", await _wait(func():
		return not game.over and game.roster.values().all(func(p): return p.score == 0), 15.0) and game.time_left > 170.0, str(game.time_left))
	if role == "host":
		_check("Host kann wieder spielen", await _wait(func(): return player.alive, 2.0))
		await _pause(4.0)
		_check("Gegangene verschwinden", await _wait(func(): return game.roster.size() < 4, 20.0), str(game.roster.size()))
		await _pause(3.0)
	elif role == "a":
		await _pause(1.0)
	elif role == "b":
		# Abstuerzen zaehlt als Tod.
		await _pause(1.0)
		player.global_position = Vector3(0, -20, 0)
		_check("Absturz zaehlt", await _wait(func(): return game.roster[game.my_id()].deaths == 1, 5.0))
		await _pause(1.0)
	else:
		await _pause(1.0)
		var powerups = main.powerups
		player.global_position = powerups._pads[0].at + Vector3(0, 1.4, 0)
		player.velocity = Vector3.ZERO
		_check("Gast bekommt Power-up vom Host", await _wait(func(): return powerups.has("xray"), 5.0))
		_check("Plattform laedt beim Gast nach", powerups._pads[0].wait > 0.0)
		await _pause(2.0)
	_finish()
