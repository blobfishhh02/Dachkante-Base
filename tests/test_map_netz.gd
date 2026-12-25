extends SceneTree
## Der Gast bekommt die Map des Hosts. Start ueber tests/netztest.sh.

const PORT := 24598

var main
var role := "host"
var failed := 0


func _initialize() -> void:
	_run()


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  [map ", role, "] ", label, "  ", info)
	if not ok:
		failed += 1


func _wait(condition: Callable, seconds := 30.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false


func _run() -> void:
	Engine.max_fps = 120
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rolle="):
			role = arg.trim_prefix("--rolle=")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _wait(func(): return false, 0.3)
	var game = main.game
	if role == "host":
		main.menu.choose_map(1)
		_check("hostet auf den Inseln", game.host(PORT) == "" and main.map_index == 1)
		_check("Gast ist da", await _wait(func(): return game.roster.size() == 2))
		await _wait(func(): return game.roster.size() == 1, 20.0)
	else:
		_check("verbindet aus der Stadt", game.join("127.0.0.1", PORT) == "" and main.map_index == 0)
		_check("laedt die Map des Hosts", await _wait(func(): return main.map_index == 1))
		await _wait(func(): return false, 2.0)
		_check("steht auf einer Insel", main.player.is_on_floor(), str(main.player.global_position))
		game.leave()
		_check("danach wieder die eigene Map", main.map_index == 0)
	print("[map ", role, "] Fehlgeschlagen: ", failed)
	game.leave()
	quit(1 if failed else 0)
