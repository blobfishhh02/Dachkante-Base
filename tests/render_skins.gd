extends SceneTree
## Uebersichtsbild der eigenen Skins einer Waffe (braucht ein Fenster, nicht --headless).
##   godot --path . -s tests/render_skins.gd --rendering-method gl_compatibility -- \
##       --waffe=1 [--skins=1,2,3] [--aktion] [--datei=previews/x.png]
## --aktion: Bild kurz nach dem Schuss bzw. waehrend des Schlags.

const Avatar := preload("res://scripts/avatar.gd")
const Skins := preload("res://scripts/skins.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const BASE := ["pistole", "sniper", "messer"]
const CELL := Vector2i(400, 300)


func _initialize() -> void:
	_run()


func _run() -> void:
	var weapon := 1
	var numbers: Array = []
	var action := false
	var file := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--waffe="):
			weapon = int(arg.trim_prefix("--waffe="))
		elif arg.begins_with("--skins="):
			numbers = Array(arg.trim_prefix("--skins=").split(",")).map(func(s): return int(s))
		elif arg == "--aktion":
			action = true
		elif arg.begins_with("--datei="):
			file = arg.trim_prefix("--datei=")
	if numbers.is_empty():
		numbers = range(1, Skins.count(weapon) - Skins.LIST.size() + 1)
	if not file:
		file = "previews/skins_%s%s.png" % [BASE[weapon - 1], "_aktion" if action else ""]

	var cells: Array = []
	for n: int in numbers:
		cells.append(_cell(weapon, n))
	for i in 40:
		await process_frame
	if action:
		for c in cells:
			var fx = c.fx
			fx.fire()
			var model: Node3D = c.model
			if weapon < 3:
				var muzzle := model.to_global(Vector3(0, 0.06, -(0.26 if weapon == 1 else 0.96)))
				var ahead := -model.global_basis.z.normalized()
				fx.set_script_ref.shot(c.world, fx.number, muzzle, muzzle + ahead * (0.7 if weapon == 1 else 0.9))
		for i in 8:
			if weapon == 3:
				for c in cells:
					var turn := Basis(Vector3.RIGHT, 0.8 - 1.4 * i / 7.0)
					var model: Node3D = c.model
					c.fx.set_script_ref.swing(c.fx, c.fx.number, c.world, c.world.to_local(model.to_global(turn * c.fx.tip)),
							c.world.to_local(model.to_global(turn * c.fx.hilt)), 1.0 / 60.0)
			await process_frame
	await RenderingServer.frame_post_draw

	var columns := mini(5, cells.size())
	var sheet := Image.create(columns * CELL.x, ((cells.size() + columns - 1) / columns) * CELL.y, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		var image: Image = cells[i].view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i((i % columns) * CELL.x, (i / columns) * CELL.y))
	sheet.save_png(file)
	print("Bild: ", file)
	quit()


func _cell(weapon: int, n: int) -> Dictionary:
	var view := SubViewport.new()
	view.size = CELL
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.24, 0.27, 0.36)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.88, 1.0)
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	var we := WorldEnvironment.new()
	we.environment = environment
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	view.add_child(sun)
	var world := Node3D.new()
	view.add_child(world)
	var model: Node3D = load("res://models/weapons/%s.glb" % BASE[weapon - 1]).instantiate()
	Avatar.hide_hands(model)
	world.add_child(model)
	Skins.apply(model, Skins.LIST.size() + n - 1, weapon)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var middle := Vector3(0, [0.025, 0.03, 0.0][weapon - 1], -[0.085, 0.26, 0.13][weapon - 1])
	camera.size = [0.42, 1.02, 0.40][weapon - 1]
	view.add_child(camera)
	camera.look_at_from_position(middle + Vector3(1.6, 0.55, 0.55), middle)
	camera.make_current()
	var label := Label.new()
	label.text = "%d  %s" % [n, Skins.skin_name(weapon, Skins.LIST.size() + n - 1)]
	label.position = Vector2(10, 6)
	label.add_theme_font_override("font", PixelFont.bold())
	label.add_theme_font_size_override("font_size", 20)
	view.add_child(label)
	return {"view": view, "model": model, "world": world, "fx": Skins.Fx.driver(model)}
