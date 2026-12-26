extends Node3D
## Baut die Welt auf: Stadt, Licht, Spieler und Anzeige.

const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Menu := preload("res://scripts/menu.gd")
const Settings := preload("res://scripts/settings.gd")
const Crowd := preload("res://scripts/crowd.gd")
const Traffic := preload("res://scripts/traffic.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Match := preload("res://scripts/match.gd")
const Combo := preload("res://scripts/combo.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Training := preload("res://scripts/training.gd")
const Maps := preload("res://scripts/maps.gd")
const Powerups := preload("res://scripts/powerups.gd")
const MoveSounds := preload("res://scripts/move_sounds.gd")
const Touch := preload("res://scripts/touch.gd")
const BARRIER_AT := 100.0       # hinter den Hausfronten am Rand (90), auf deren Daechern
const BARRIER_HEIGHT := 400.0

var player: Player
var menu: Menu
var crowd: Crowd
var traffic: Traffic
var weapons: Weapons
var game: Match
var training: Training
var map_index := -1

var _world: Node3D              # alles von der Map: Gelaende, Wand, Autos, Leute
var _sky: ProceduralSkyMaterial
var _env: Environment


var powerups: Powerups


func _ready() -> void:
	Settings.touch = Touch.wanted()
	Settings.load_settings()
	_setup_sky()
	player = Player.new()
	player.position = Maps.LIST[Maps.CITY].start
	add_child(player)
	weapons = Weapons.new()
	weapons.name = "Weapons"
	weapons.player = player
	add_child(weapons)
	game = Match.new()
	game.name = "Match"
	game.player = player
	game.weapons = weapons
	var combo := Combo.new()
	combo.name = "Combo"
	combo.player = player
	combo.game = game
	game.combo = combo
	add_child(combo)
	add_child(game)
	Sounds.warm_up()
	var steps := MoveSounds.new()
	steps.player = player
	add_child(steps)
	var hud := Hud.new()
	hud.player = player
	hud.weapons = weapons
	hud.game = game
	hud.combo = combo
	add_child(hud)
	menu = Menu.new()
	menu.player = player
	menu.weapons = weapons
	menu.game = game
	menu.playing_changed.connect(func(playing): hud.visible = playing)
	menu.restart_requested.connect(player.respawn)
	# Im Mehrspieler bremsen Autos und Leute nicht fuer einen allein, sonst liefen sie auseinander.
	game.started.connect(func():
		player.online = true
		_watch_player(null)
		menu.start_game())
	game.ended.connect(func(reason):
		player.online = false
		_watch_player(player)
		set_map(menu.chosen_map)     # als Gast war vielleicht die Map des Hosts geladen
		menu.show_main(reason))
	menu.map_chosen.connect(set_map)
	game.map_changed.connect(set_map)
	add_child(menu)
	powerups = Powerups.new()
	powerups.name = "Powerups"       # gleicher Pfad bei allen, wegen der RPCs
	powerups.player = player
	powerups.game = game
	powerups.weapons = weapons
	add_child(powerups)
	hud.powerups = powerups
	training = Training.new()
	training.name = "Training"
	training.player = player
	training.weapons = weapons
	training.game = game
	training.menu = menu
	add_child(training)
	if Settings.touch:
		var touch := Touch.new()
		touch.player = player
		touch.weapons = weapons
		touch.menu = menu
		add_child(touch)
		# Handys sind langsamer: etwas groeber rechnen, die Schrift bleibt scharf.
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		_scale_3d()
		get_viewport().size_changed.connect(_scale_3d)
	hud.visible = false
	set_map(Maps.CITY)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--foto="):
			_take_photo(arg.trim_prefix("--foto="))
		elif arg == "--spiel":
			menu.start_game()
		elif arg.begins_with("--map="):
			menu.choose_map(int(arg.trim_prefix("--map=")))
		elif arg == "--host":
			game.host()
		elif arg.begins_with("--join="):
			game.join(arg.trim_prefix("--join="))


## Handys haben sehr feine Bildschirme: die Welt hoechstens in 720 Zeilen rechnen.
func _scale_3d() -> void:
	var height := get_window().size.y
	get_viewport().scaling_3d_scale = minf(0.75, 720.0 / maxf(height, 1.0))


func _take_photo(path: String) -> void:
	for i in 600:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("Foto gespeichert, FPS: ", Engine.get_frames_per_second())
	get_tree().quit()


## Tauscht die Welt aus. Spieler, Waffen, Menue und eine laufende Verbindung bleiben.
func set_map(index: int) -> void:
	index = clampi(index, 0, Maps.LIST.size() - 1)
	if index == map_index:
		return
	map_index = index
	var map: Dictionary = Maps.LIST[index]
	if _world:
		remove_child(_world)       # sofort, damit die alte Kollision weg ist
		_world.queue_free()
	_world = Node3D.new()
	_world.name = "Welt"
	add_child(_world)
	for path: String in map.sections:
		var section: Node3D = (load(path) as PackedScene).instantiate()
		_world.add_child(section)
		# Wolken werfen keine Schatten.
		for cloud: MeshInstance3D in section.find_children("Wolken*", "MeshInstance3D", true, false):
			cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if map.barrier:
		_setup_barrier()
	crowd = null
	traffic = null
	if map.city_life:
		var watched: Player = null if game.online else player
		crowd = Crowd.new()
		crowd.player = watched
		_world.add_child(crowd)
		traffic = Traffic.new()
		traffic.player = watched
		_world.add_child(traffic)
	_sky.sky_horizon_color = map.sky_horizon
	_sky.ground_horizon_color = map.ground_horizon
	_sky.ground_bottom_color = map.ground_bottom
	_env.fog_density = map.fog
	_env.tonemap_exposure = map.exposure
	_env.adjustment_saturation = map.saturation
	_sky.sky_top_color = map.sky_top
	game.spawns = map.spawns
	game.map = index
	menu.use_map(index)
	training.use_map(map.training)
	powerups.use_map(map.powerups)
	player.kill_below = map.fall_below
	player.spawn_point = map.start
	player.respawn()


func _watch_player(who: Player) -> void:
	if traffic:
		traffic.player = who
		crowd.player = who


## Unsichtbare Wand ueber den Daechern am Rand, damit niemand von der Map springt.
func _setup_barrier() -> void:
	var body := StaticBody3D.new()
	body.name = "Barriere"
	body.collision_layer = Player.BARRIER_LAYER
	body.collision_mask = 0
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var box := BoxShape3D.new()
		box.size = Vector3(1.0 if side.x != 0.0 else 2.0 * BARRIER_AT + 1.0, BARRIER_HEIGHT,
				1.0 if side.z != 0.0 else 2.0 * BARRIER_AT + 1.0)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = side * BARRIER_AT + Vector3.UP * BARRIER_HEIGHT / 2.0
		body.add_child(shape)
	_world.add_child(body)


func _setup_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.25
	sun.shadow_enabled = not Settings.touch     # Schatten kosten am Handy das meiste
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)

	_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky
	_env = Environment.new()
	var env := _env
	env.adjustment_enabled = true
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.80, 0.92)
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
