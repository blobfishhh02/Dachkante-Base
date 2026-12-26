extends SceneTree
## Bilder aus dem echten Spiel in der Ich-Ansicht (braucht ein Fenster).
##   godot --path . -s tests/render_ego.gd --rendering-method gl_compatibility -- --ordner=<ziel> [--skins=1,12,25]
## Je Skin: Ruhe, kurz nach Schuss/Schlag und beim Nachladen; dazu das Skin-Menue.

const Skins := preload("res://scripts/skins.gd")

var main
var folder := "previews"


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(800, int(800.0 * image.get_height() / image.get_width()))
	image.save_png("%s/%s.png" % [folder, name])


func _run() -> void:
	var numbers := [3, 12, 21]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ordner="):
			folder = arg.trim_prefix("--ordner=")
		elif arg.begins_with("--skins="):
			numbers = Array(arg.trim_prefix("--skins=").split(",")).map(func(s): return int(s))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.binds = settings.DEFAULT_BINDS.duplicate()
	var player = main.player
	var weapons = main.weapons
	main.menu.start_game()
	player.global_position = Vector3(-27, 1.0, 12)
	await _frames(60)
	for n: int in numbers:
		for key in Skins.KEYS:
			settings.values[key] = Skins.LIST.size() + n - 1
		weapons.apply_skins()
		weapons.refill()
		for slot in [1, 2, 3]:
			weapons.select(slot)
			await _frames(90)
			await _shot("ego_%d_%02d_a" % [slot, n])
			if slot < 3:
				weapons.fire()
				await _frames(5)
				await _shot("ego_%d_%02d_b" % [slot, n])
				await _frames(150)
				weapons.start_reload()
				await _frames(int(weapons.DATA[slot].reload * 120 * 0.45))
				await _shot("ego_%d_%02d_c" % [slot, n])
				await _frames(260)
			else:
				weapons._stab(false)
				await _frames(32)
				await _shot("ego_%d_%02d_b" % [slot, n])
				await _frames(120)
	for key in Skins.KEYS:
		settings.values[key] = Skins.LIST.size() + numbers[0] - 1
	main.menu._open_skins()
	await _frames(90)
	await _shot("menue_skins")
	quit()
