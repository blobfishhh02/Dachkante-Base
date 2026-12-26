extends RefCounted
## Die 25 eigenen Skins der Desert Eagle, Aufbau siehe skin_fx.gd. Modelle: blender/skins_pistole.py.

const Kit := preload("res://scripts/skin_kit.gd")
const Driver := preload("res://scripts/skin_driver.gd")

const LIST := [
	["Jukebox", "Arched chrome, bubble tubes and a spinning record. Every shot drops a tune."],
	["Pop-Up Toaster", "Glowing coils inside, two slices that jump when you fire."],
	["Boiler Room", "A tiny steam engine with a working piston and pressure gauge."],
	["Ribbon Writer", "The carriage steps along with every shot and returns on reload."],
	["Koi Garden", "A koi with a swishing tail that leaves ripples in the air."],
	["Snack Machine", "Cans turn behind the glass while your change flies downrange."],
	["Escapement", "An open slide full of meshing gears that never stop ticking."],
	["Coil Tower", "Copper windings, a crackling sphere and real forked lightning."],
	["Saguaro", "Prickly arms, a blooming flower and a volley of needles."],
	["Bath Time", "A rubber duck that nods as it blows soap bubbles."],
	["Matinee", "Two film reels, a brass lens and flickering frames."],
	["Lab Sample", "Eyepiece, turret lenses and a trail of double helix."],
	["Double Shot", "Steaming cup on top, hot drops on the way out."],
	["Multiball", "A playfield with flippers and a ball that ricochets."],
	["Lava Glass", "Slow molten blobs in a glass flask."],
	["Queen's Guard", "A hive with patrolling bees that swarm your target."],
	["Harbor Light", "A rotating lamp that signals down the range."],
	["Warm Valves", "Three glowing vacuum tubes broadcasting a clean sine wave."],
	["Paper Crane", "Folded wings that flap, paper planes that loop."],
	["Hose Company", "Turn the valve wheel; the gauge shows the water left."],
	["Mixtape", "Spools, level meters and a ribbon of loose tape."],
	["Lockstitch", "A humming needle that sews crosses through the air."],
	["Glitterball", "A mirror ball and a dance floor you can hold."],
	["Snow Globe", "Winter under glass, with flakes that drift after each shot."],
	["High Roller", "Tumbling dice on top, bouncing dice downrange."],
]

const SHADERS := [
	# 1 Equalizer-Balken
	"""float col = floor(-p.z * 70.0);
	float level = 0.045 + 0.06 * noise(vec3(col * 0.9, TIME * 4.0, 0.0)) + pulse * 0.04;
	float on = step(p.y, level) * step(0.25, fract(-p.z * 70.0)) * step(0.3, fract(p.y * 160.0));
	vec3 c = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + col * 0.45 + TIME);
	ALBEDO = mix(base.rgb, c, on);
	EMISSION = c * on * 1.1;
	ROUGHNESS = 0.2;""",
	# 2 Heizwendel mit Flackern
	"""float wave = abs(fract(p.y * 90.0 + sin(p.z * 260.0) * 0.22) - 0.5);
	float coil = smoothstep(0.22, 0.05, wave);
	float flicker = 0.75 + 0.25 * noise(vec3(TIME * 11.0, p.z * 20.0, 0.0));
	ALBEDO = mix(vec3(0.08, 0.04, 0.03), base.rgb, coil);
	EMISSION = base.rgb * coil * flicker * (0.9 + pulse * 2.0) + vec3(0.25, 0.04, 0.0) * pulse;""",
	# 3 Hitze wandert beim Schuss nach vorn, Anlauffarben im Kupfer
	"""float patina = smoothstep(0.62, 0.8, noise(p * 80.0));
	float front = (0.07 - p.z) * 3.2;
	float heat = smoothstep(0.25, 0.0, abs(front - (1.0 - pulse))) * step(0.01, pulse);
	ALBEDO = mix(base.rgb * (0.85 + 0.15 * sin(p.z * 300.0)), vec3(0.25, 0.55, 0.45), patina);
	METALLIC = 0.8 - patina * 0.6;
	ROUGHNESS = 0.3 + patina * 0.5;
	EMISSION = vec3(1.0, 0.3, 0.05) * heat * 1.6;""",
	# 4 Farbband: Buchstabenklötze ruecken ruckweise weiter
	"""float step_z = -p.z * 120.0 + floor(TIME * 5.0);
	vec3 cell = vec3(floor(step_z), floor(p.x * 260.0), 3.0);
	float ink = step(0.55, hash(cell)) * step(0.2, fract(step_z));
	float red = step(0.0, p.x);
	ALBEDO = mix(mix(base.rgb, vec3(0.55, 0.08, 0.08), red), vec3(0.95, 0.9, 0.75), ink);
	ROUGHNESS = 0.8;
	EMISSION = vec3(0.9, 0.8, 0.5) * ink * 0.25;""",
	# 5 Wasserlicht (Kaustik)
	"""vec2 u = vec2(p.x + p.y, p.z) * 90.0;
	u += vec2(sin(u.y * 0.7 + TIME * 1.3), cos(u.x * 0.8 - TIME));
	float c = pow(1.0 - abs(sin(u.x) + sin(u.y)) * 0.5, 4.0);
	ALBEDO = base.rgb + vec3(0.4, 0.6, 0.6) * c;
	EMISSION = vec3(0.3, 0.9, 1.0) * c * (0.35 + pulse);
	ROUGHNESS = 0.05;""",
	# 6 Laufschrift aus LED-Punkten
	"""vec2 g = vec2(-p.z * 260.0 + TIME * 9.0, p.y * 260.0);
	vec2 id = floor(g);
	float dotmask = smoothstep(0.5, 0.25, length(fract(g) - 0.5));
	float glyph = step(0.48, hash(vec3(id.x, mod(id.y, 7.0), 1.0))) * step(1.0, mod(id.x, 4.0));
	ALBEDO = base.rgb;
	EMISSION = vec3(1.0, 0.65, 0.1) * dotmask * mix(0.06, 1.4, glyph);""",
	# 7 Guilloche mit tickendem Zeiger
	"""vec2 q = vec2(p.z + 0.06, p.y - 0.072);
	float r = length(q);
	float a = atan(q.y, q.x) / 6.2831 + 0.5;
	float tick = floor(TIME * 6.0) / 24.0;
	float hand = pow(1.0 - fract(a - tick), 7.0);
	float engrave = 0.82 + 0.18 * step(0.5, fract(r * 260.0 + sin(a * 75.4) * 0.3));
	ALBEDO = base.rgb * engrave;
	METALLIC = 0.9;
	ROUGHNESS = 0.28;
	EMISSION = vec3(1.0, 0.85, 0.45) * hand * (0.45 + pulse);""",
	# 8 Lichtboegen
	"""float n1 = noise(p * 55.0 + vec3(0.0, TIME * 7.0, 0.0));
	float n2 = noise(p * 90.0 - vec3(TIME * 5.0, 0.0, TIME * 9.0));
	float arc = smoothstep(0.09, 0.0, abs(n1 - n2));
	ALBEDO = base.rgb * 0.25;
	EMISSION = mix(base.rgb * 0.5, vec3(0.9, 0.95, 1.0), arc) * (0.3 + arc * (1.4 + pulse * 2.0));""",
	# 9 Rippen mit Stachelpolstern, Welle laeuft nach vorn
	"""float a = atan(p.y - 0.07, p.x);
	float rib = abs(sin(a * 5.0));
	vec2 g = vec2(fract(-p.z * 34.0) - 0.5, (1.0 - rib) * 0.9);
	float areole = smoothstep(0.24, 0.1, length(g));
	float wave = pow(0.5 + 0.5 * sin(p.z * 30.0 + TIME * 3.0), 6.0);
	ALBEDO = mix(base.rgb * (0.55 + 0.55 * rib), vec3(0.95, 0.92, 0.7), areole);
	ROUGHNESS = 0.85;
	EMISSION = vec3(1.0, 0.85, 0.3) * areole * (wave * 0.9 + pulse);""",
	# 10 Seifenblasen steigen
	"""vec2 g = vec2(-p.z + p.x, p.y - TIME * 0.025) * 55.0;
	vec2 id = floor(g);
	float r = 0.16 + 0.3 * hash(vec3(id, 2.0));
	float d = length(fract(g) - 0.5);
	float rim = smoothstep(0.07, 0.0, abs(d - r));
	vec3 rainbow = 0.5 + 0.5 * cos(vec3(0.0, 2.0, 4.0) + atan(g.y, g.x) * 2.0 + d * 14.0 + TIME);
	ALBEDO = mix(base.rgb, rainbow, rim);
	ROUGHNESS = 0.05;
	EMISSION = rainbow * rim * (0.5 + pulse);""",
	# 11 Filmstreifen laeuft
	"""float u = -p.z * 42.0 + TIME * (1.5 + pulse * 8.0);
	float v = (p.y - 0.064) / 0.011;
	float hole = step(0.68, abs(v)) * step(abs(v), 0.9) * step(0.45, fract(u * 4.0));
	float frame = step(abs(v), 0.55) * step(0.1, fract(u));
	float shade = noise(vec3(fract(u) * 5.0, v * 3.0, floor(u)));
	float flick = 0.7 + 0.3 * hash(vec3(floor(TIME * 18.0)));
	ALBEDO = mix(base.rgb, vec3(0.9, 0.9, 0.85), hole);
	EMISSION = vec3(0.9, 0.75, 0.5) * frame * shade * flick;""",
	# 12 Zellen teilen sich (Voronoi)
	"""vec2 g = vec2(p.x - p.z, p.y + p.x) * 85.0;
	float d1 = 9.0; float d2 = 9.0;
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
		vec2 c = floor(g) + vec2(float(i), float(j));
		vec2 o = c + 0.5 + 0.4 * vec2(sin(TIME * 1.4 + hash(vec3(c, 0.0)) * 6.28), cos(TIME + hash(vec3(c, 1.0)) * 6.28));
		float d = distance(g, o);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	float wall = smoothstep(0.14, 0.02, d2 - d1);
	float nucleus = smoothstep(0.22, 0.12, d1);
	ALBEDO = base.rgb * 0.45 + vec3(0.1, 0.3, 0.2) * nucleus;
	EMISSION = base.rgb * (wall * 0.9 + nucleus * (0.6 + pulse));""",
	# 13 Crema-Wirbel
	"""vec2 q = vec2(p.x, p.z + 0.055);
	if (p.y < 0.155) q = vec2(p.z, p.y - 0.072);
	float r = length(q);
	float s = 0.5 + 0.5 * sin(atan(q.y, q.x) * 2.0 + r * 420.0 - TIME * 2.5 - pulse * 6.0);
	ALBEDO = mix(base.rgb, vec3(0.93, 0.76, 0.52), smoothstep(0.55, 0.9, s));
	ROUGHNESS = 0.2;
	EMISSION = ALBEDO * 0.15;""",
	# 14 Pfeile leuchten nacheinander
	"""float u = -p.z * 34.0 + abs(p.x) * 70.0;
	float arrow = step(fract(u), 0.55);
	float lamp = step(0.72, fract(floor(u) * 0.2 - TIME * 1.6));
	vec3 c = mod(floor(u), 2.0) < 1.0 ? base.rgb : vec3(1.0, 0.85, 0.15);
	ALBEDO = c * (0.25 + 0.6 * arrow);
	EMISSION = c * arrow * max(lamp, pulse) * 1.5;""",
	# 15 Lava-Blasen (Metaballs)
	"""vec2 q = vec2(p.x, -p.z - 0.055);
	float f = 0.0;
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		vec2 c = vec2(sin(TIME * 0.5 + k * 2.4) * 0.018, sin(TIME * (0.28 + k * 0.07) + k * 1.9) * 0.065);
		vec3 d = vec3(q.x - c.x, q.y - c.y, p.y - 0.074 - 0.025 * cos(TIME * 0.6 + k));
		f += (0.00016 + 0.00008 * pulse) / dot(d, d);
	}
	float blob = smoothstep(0.85, 1.15, f);
	ALBEDO = mix(base.rgb * 0.6, vec3(1.0, 0.35, 0.05), blob);
	ROUGHNESS = 0.05;
	EMISSION = mix(base.rgb * 0.35, vec3(1.0, 0.42, 0.05) * 1.3, blob);""",
	# 16 Waben, Honigstand = Munition
	"""vec2 g = vec2(-p.z, atan(p.y - 0.066, p.x) * 0.027) * 110.0;
	vec2 r = vec2(1.0, 1.732);
	vec2 a = mod(g, r) - r * 0.5;
	vec2 b = mod(g - r * 0.5, r) - r * 0.5;
	vec2 h = dot(a, a) < dot(b, b) ? a : b;
	vec2 id = g - h;
	float edge = max(abs(h.x), dot(abs(h), vec2(0.5, 0.866)));
	float wall = smoothstep(0.38, 0.47, edge);
	float filled = step(hash(vec3(floor(id * 2.0 + 0.5), 0.0)), ammo);
	ALBEDO = mix(base.rgb * (0.25 + 0.75 * filled), vec3(0.35, 0.2, 0.05), wall);
	ROUGHNESS = 0.15;
	EMISSION = base.rgb * (1.0 - wall) * filled * (0.3 + 0.25 * sin(TIME * 2.0 + id.x));""",
	# 17 Ringelturm mit umlaufendem Lichtkegel
	"""float band = step(0.5, fract(-p.z * 17.0));
	vec3 paint = mix(base.rgb, vec3(0.8, 0.1, 0.1), band);
	float a = atan(p.y - 0.068, p.x);
	float sweep = pow(max(0.0, cos(a - TIME * 3.0 + p.z * 14.0)), 24.0);
	ALBEDO = paint;
	ROUGHNESS = 0.6;
	EMISSION = vec3(1.0, 0.9, 0.55) * sweep * (0.8 + pulse);""",
	# 18 Gluehfaden in den Roehren
	"""float y = p.y - 0.085;
	float helix = smoothstep(0.0028, 0.0005, abs(p.x - sin(y * 700.0) * 0.006)) * step(0.008, y) * step(y, 0.055);
	float hum = 0.85 + 0.15 * sin(TIME * 50.0) + 0.3 * noise(vec3(TIME * 3.0, p.z * 30.0, 0.0));
	float warm = smoothstep(0.07, 0.01, y) * 0.55;
	ALBEDO = vec3(0.25, 0.14, 0.1);
	ROUGHNESS = 0.03;
	METALLIC = 0.4;
	EMISSION = base.rgb * warm * hum + vec3(1.0, 0.9, 0.6) * helix * (1.6 + pulse) * hum;""",
	# 19 Papierfalten: Dreiecksfacetten mit wandernder Schattierung
	"""vec2 g = vec2(-p.z, p.y) * 46.0;
	g.x += g.y * 0.5;
	vec2 id = floor(g);
	float tri = step(fract(g.x) + fract(g.y), 1.0);
	float h = hash(vec3(id, tri));
	float light = 0.86 + 0.14 * sin(h * 6.28 + TIME * 0.8);
	float crease = smoothstep(0.06, 0.0, abs(fract(g.x) + fract(g.y) - 1.0));
	vec3 tint = h > 0.93 ? vec3(0.9, 0.35, 0.3) : base.rgb;
	ALBEDO = tint * light - crease * 0.08;
	ROUGHNESS = 0.95;
	EMISSION = tint * 0.06;""",
	# 20 Wasserstand mit Welle = Munition
	"""float along = (0.012 - p.z) / 0.09;
	float wave = sin(p.x * 500.0 + TIME * 5.0) * 0.03 + pulse * 0.06 * sin(TIME * 30.0);
	float wet = step(along, ammo + wave);
	float mark = step(0.85, fract(along * 7.0));
	ALBEDO = mix(base.rgb * 0.5, vec3(0.2, 0.65, 1.0), wet) + vec3(0.6) * mark;
	ROUGHNESS = 0.08;
	EMISSION = vec3(0.1, 0.55, 1.0) * wet * 0.9 + vec3(1.0, 0.2, 0.1) * (1.0 - wet) * step(ammo, 0.3) * step(0.5, fract(TIME * 3.0));""",
	# 21 Aussteuerungsanzeige
	"""float u = (0.02 - p.z) / 0.15;
	float level = clamp(0.35 + 0.35 * noise(vec3(TIME * 9.0, p.x * 90.0, 0.0)) + pulse * 0.45, 0.0, 1.0);
	float seg = step(0.3, fract(u * 16.0));
	float on = step(u, level) * seg;
	vec3 c = u > 0.75 ? vec3(1.0, 0.15, 0.1) : (u > 0.55 ? vec3(1.0, 0.8, 0.1) : vec3(0.15, 1.0, 0.35));
	ALBEDO = base.rgb + c * seg * 0.12;
	EMISSION = c * on * 1.3;""",
	# 22 Gewebe mit laufender Naht
	"""vec2 g = vec2(-p.z, p.x + p.y) * 330.0;
	float over = mod(floor(g.x) + floor(g.y), 2.0);
	float thread = over > 0.5 ? sin(fract(g.x) * 3.14) : sin(fract(g.y) * 3.14);
	float seam = step(abs(abs(p.x) - 0.012), 0.0022) * step(0.45, fract(-p.z * 60.0 - TIME * (1.0 + pulse * 6.0)));
	ALBEDO = mix(base.rgb * (0.55 + 0.45 * thread), vec3(1.0, 0.95, 0.8), seam);
	ROUGHNESS = 0.9;
	EMISSION = vec3(1.0, 0.9, 0.6) * seam * 0.7;""",
	# 23 Tanzflaeche: Kacheln wechseln im Takt
	"""vec2 g = vec2(-p.z, p.y) * 70.0;
	vec2 id = floor(g);
	float beat = floor(TIME * 2.2 + pulse * 3.0);
	float h = hash(vec3(id, beat));
	vec3 c = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + h * 6.28);
	float tile = step(0.1, fract(g.x)) * step(0.1, fract(g.y));
	ALBEDO = mix(base.rgb, c, tile * step(0.4, h));
	EMISSION = c * tile * step(0.4, h) * (0.8 + pulse);""",
	# 24 Eisblumen mit Glitzern
	"""vec2 g = vec2(-p.z, p.y + p.x) * 60.0;
	vec2 f = fract(g) - 0.5;
	float a = atan(f.y, f.x);
	float r = length(f);
	float arm = abs(sin(a * 3.0 + hash(vec3(floor(g), 0.0)) * 3.0));
	float grow = 0.25 + 0.22 * sin(TIME * 0.7 + hash(vec3(floor(g), 1.0)) * 6.28);
	float flake = smoothstep(0.25, 0.0, arm * r * 9.0) * step(r, grow);
	float spark = pow(hash(vec3(floor(g * 6.0), floor(TIME * 4.0))), 30.0);
	ALBEDO = mix(base.rgb * 0.75, vec3(1.0), flake);
	ROUGHNESS = 0.1;
	METALLIC = 0.3;
	EMISSION = vec3(0.7, 0.9, 1.0) * (flake * 0.45 + spark * 1.5 + pulse * 0.3);""",
	# 25 Spieltisch: Karos und Herzen ziehen, je Patrone ein helles Feld
	"""vec2 g = vec2(-p.z * 36.0 - TIME * 0.6, (p.y - 0.07) * 36.0);
	vec2 f = fract(g) - 0.5;
	float diamond = step(abs(f.x) * 1.3 + abs(f.y), 0.3);
	float redsuit = mod(floor(g.x) + floor(g.y), 2.0);
	float lamp = step((0.07 - p.z) / 0.31, ammo) * step(abs(p.y - 0.094), 0.004) * step(0.35, fract(-p.z * 23.0));
	ALBEDO = mix(base.rgb, redsuit > 0.5 ? vec3(0.8, 0.1, 0.15) : vec3(0.95, 0.9, 0.8), diamond);
	ROUGHNESS = 0.9;
	EMISSION = vec3(1.0, 0.8, 0.2) * lamp * 1.4 + ALBEDO * diamond * pulse * 0.6;""",
]
const SHADERS2 := {}

const MUZZLE := Vector3(0, 0.072, -0.262)


# ------------------------------------------------------------ Aufbau

static func setup(d: Driver, n: int) -> void:
	var gun: Node3D = d.nodes.Waffe
	match n:
		0:
			var f := Kit.flash(d, MUZZLE)
			for i in 3:
				var ring := Kit.add(f, Kit.torus(0.022 + i * 0.012, 0.027 + i * 0.012), Kit.mat(Color.from_hsv(0.9 - i * 0.18, 0.7, 1.0), true), Vector3(0, 0, -i * 0.012))
				ring.rotation.x = PI / 2
		1:
			Kit.particles(gun, Vector3(0, 0.135, -0.045), {"amount": 6, "lifetime": 1.6, "mesh": Kit.ball(0.007),
					"color": Color(0.75, 0.72, 0.68, 0.35), "speed": [0.015, 0.03], "size": [0.6, 1.3], "shrink": false})
			var f := Kit.flash(d, MUZZLE)
			Kit.add(f, Kit.box(Vector3(0.045, 0.045, 0.006)), Kit.mat(Color(1.0, 0.7, 0.2, 0.9), true))
		2:
			Kit.particles(gun, Vector3(0, 0.162, 0.05), {"amount": 10, "lifetime": 1.3, "mesh": Kit.ball(0.009),
					"color": Color(0.95, 0.95, 1.0, 0.45), "speed": [0.035, 0.07], "spread": 16.0, "size": [0.4, 1.4], "shrink": false})
			var f := Kit.flash(d, MUZZLE)
			for i in 5:
				Kit.add(f, Kit.ball(0.014), Kit.mat(Color(1, 1, 1, 0.6)), Vector3(sin(i * 2.5) * 0.02, cos(i * 2.5) * 0.02, -i * 0.006))
		4:
			Kit.particles(gun, Vector3(0, 0.02, -0.14), {"amount": 6, "lifetime": 1.2, "mesh": Kit.ball(0.0045),
					"color": Color(0.6, 0.9, 1.0, 0.8), "box": Vector3(0.04, 0.002, 0.03), "speed": [0.012, 0.025]})
		7:
			Kit.particles(gun, Vector3(0, 0.165, 0.03), {"amount": 14, "lifetime": 0.25, "mesh": Kit.box(Vector3(0.0022, 0.012, 0.0022)),
					"color": Color(0.75, 0.85, 1.0), "add": true, "spread": 180.0, "speed": [0.08, 0.2], "spin": true})
			var f := Kit.flash(d, MUZZLE)
			for i in 6:
				var bolt := Kit.add(f, Kit.box(Vector3(0.004, 0.055, 0.004)), Kit.mat(Color(0.7, 0.8, 1.0), true))
				bolt.rotation.z = i * TAU / 6.0
				bolt.position = Basis(Vector3.BACK, i * TAU / 6.0) * Vector3(0, 0.032, 0)
		8:
			var f := Kit.flash(d, MUZZLE)
			for i in 8:
				var spine := Kit.add(f, Kit.cone(0.004, 0.0, 0.05), Kit.mat(Color(1.0, 0.95, 0.75)))
				spine.rotation.z = i * TAU / 8.0
				spine.position = Basis(Vector3.BACK, i * TAU / 8.0) * Vector3(0, 0.033, 0)
		9:
			Kit.particles(gun, Vector3(0, 0.08, -0.22), {"amount": 4, "lifetime": 1.8, "mesh": Kit.ball(0.008, 8),
					"color": Color(0.75, 0.92, 1.0, 0.55), "speed": [0.02, 0.035], "spread": 40.0, "shrink": false})
		10:
			Kit.particles(gun, Vector3(0, 0.072, -0.29), {"amount": 14, "lifetime": 0.9, "mesh": Kit.ball(0.0022),
					"color": Color(1.0, 0.95, 0.7, 0.6), "dir": Vector3(0, 0, -1), "spread": 22.0, "speed": [0.02, 0.05]})
			var f := Kit.flash(d, MUZZLE + Vector3(0, 0, -0.02))
			Kit.add(f, Kit.cone(0.055, 0.02, 0.06, 10), Kit.mat(Color(1.0, 0.95, 0.75, 0.4), true)).rotation.x = PI / 2
		11:
			var f := Kit.flash(d, MUZZLE)
			Kit.add(f, Kit.torus(0.02, 0.026), Kit.mat(Color(0.3, 1.0, 0.6), true)).rotation.x = PI / 2
			Kit.add(f, Kit.ball(0.012), Kit.mat(Color(0.8, 1.0, 0.9), true))
		12:
			Kit.particles(gun, Vector3(0, 0.17, -0.055), {"amount": 7, "lifetime": 1.5, "mesh": Kit.box(Vector3(0.006, 0.016, 0.006)),
					"color": Color(1.0, 0.97, 0.92, 0.35), "box": Vector3(0.012, 0.002, 0.012), "speed": [0.025, 0.04], "spread": 10.0, "spin": true})
		14:
			var f := Kit.flash(d, MUZZLE)
			Kit.add(f, Kit.ball(0.03, 10), Kit.mat(Color(1.0, 0.4, 0.05, 0.8), true))
			Kit.add(f, Kit.ball(0.045, 10), Kit.mat(Color(0.6, 0.1, 0.9, 0.35), true))
		15:
			Kit.particles(gun, Vector3(0, 0.018, -0.15), {"amount": 3, "lifetime": 1.1, "mesh": Kit.ball(0.0045),
					"color": Color(1.0, 0.7, 0.1), "color_end": Color(1.0, 0.6, 0.05, 0.8), "speed": [0.0, 0.005],
					"gravity": Vector3(0, -0.14, 0), "box": Vector3(0.008, 0.001, 0.07), "shrink": false})
		16:
			var f := Kit.flash(d, MUZZLE)
			Kit.add(f, Kit.box(Vector3(0.12, 0.004, 0.004)), Kit.mat(Color(1.0, 0.95, 0.6), true))
			Kit.add(f, Kit.box(Vector3(0.004, 0.08, 0.004)), Kit.mat(Color(1.0, 0.95, 0.6), true))
			Kit.add(f, Kit.ball(0.016), Kit.mat(Color(1.0, 1.0, 0.85), true))
		17:
			var f := Kit.flash(d, MUZZLE)
			for i in 3:
				var arc := Kit.add(f, Kit.torus(0.016 + i * 0.016, 0.019 + i * 0.016, 20), Kit.mat(Color(1.0, 0.6, 0.2, 1.0 - i * 0.25), true))
				arc.rotation.z = PI / 2
		19:
			Kit.particles(gun, Vector3(0, 0.052, -0.254), {"amount": 4, "lifetime": 0.8, "mesh": Kit.ball(0.004),
					"color": Color(0.4, 0.75, 1.0, 0.9), "speed": [0.0, 0.004], "gravity": Vector3(0, -0.25, 0)})
			var f := Kit.flash(d, MUZZLE)
			Kit.add(f, Kit.cone(0.012, 0.042, 0.06, 8), Kit.mat(Color(0.5, 0.8, 1.0, 0.75), true), Vector3(0, 0, -0.03)).rotation.x = -PI / 2
		22:
			Kit.particles(gun, Vector3(0, 0.162, 0.025), {"amount": 12, "lifetime": 0.9, "mesh": Kit.box(Vector3(0.006, 0.006, 0.001)),
					"color": Color(1.0, 1.0, 1.0), "add": true, "box": Vector3(0.06, 0.05, 0.06), "speed": [0.0, 0.01], "spin": true})
		23:
			Kit.particles(gun, Vector3(0, 0.155, 0.005), {"amount": 16, "lifetime": 1.4, "mesh": Kit.ball(0.0028, 4),
					"color": Color(1, 1, 1), "color_end": Color(1, 1, 1, 0.6), "box": Vector3(0.028, 0.008, 0.028),
					"dir": Vector3.DOWN, "speed": [0.01, 0.025], "shrink": false})
			var f := Kit.flash(d, MUZZLE)
			for i in 3:
				var arm := Kit.add(f, Kit.box(Vector3(0.004, 0.075, 0.004)), Kit.mat(Color(0.8, 0.95, 1.0), true))
				arm.rotation.z = i * PI / 3.0
		24:
			var f := Kit.flash(d, MUZZLE)
			for i in 6:
				var chip := Kit.add(f, Kit.cone(0.011, 0.011, 0.003, 10), Kit.mat(Color(1.0, 0.8, 0.2), true))
				chip.position = Vector3(cos(i * 1.047) * 0.035, sin(i * 1.047) * 0.035, -0.004 * i)
				chip.rotation.x = PI / 2


# ------------------------------------------------------------ Bewegung

static func _turn(d: Driver, part: String, axis: Vector3, angle: float) -> void:
	var node: Node3D = d.nodes.get(part)
	if node:
		node.basis = (d.rest[part] as Transform3D).basis * Basis(axis, angle)


static func _move(d: Driver, part: String, offset: Vector3) -> void:
	var node: Node3D = d.nodes.get(part)
	if node:
		node.position = (d.rest[part] as Transform3D).origin + offset


## Winkel, der sich mit Ruecksicht auf den Rueckstoss weiterdreht.
static func _spin(d: Driver, key: String, speed: float, boost: float, delta: float) -> float:
	d.vars[key] = d.vars.get(key, 0.0) + delta * (speed + d.pulse * d.pulse * boost)
	return d.vars[key]


static func tick(d: Driver, n: int, delta: float) -> void:
	var t := d.t
	var kick := sin(clampf(1.0 - d.pulse, 0.0, 1.0) * PI) if d.pulse > 0.0 else 0.0
	match n:
		0:
			_turn(d, "T_disc", Vector3.RIGHT, _spin(d, "a", 3.5, 18.0, delta))
		1:
			_move(d, "T_toast_a", Vector3(0, kick * 0.04, 0))
			_move(d, "T_toast_b", Vector3(0, sin(clampf(1.25 - d.pulse, 0.0, 1.0) * PI) * 0.032 * float(d.pulse > 0.0), 0))
		2:
			var a := _spin(d, "a", 5.0, 30.0, delta)
			_move(d, "T_piston", Vector3(0, 0, sin(a) * 0.014 - 0.006))
			_turn(d, "T_needle", Vector3.RIGHT, -1.1 + d.ammo * 1.6 + sin(t * 23.0) * 0.06 + d.pulse)
		3:
			# Der Wagen rueckt mit jeder fehlenden Patrone weiter und faehrt beim Nachladen zurueck.
			d.vars.x = lerpf(d.vars.get("x", 0.0), (d.ammo - 0.5) * 0.045, minf(1.0, delta * 14.0))
			_move(d, "T_carriage", Vector3(d.vars.x, 0, 0))
		4:
			_turn(d, "T_tail", Vector3.UP, sin(_spin(d, "a", 3.0, 22.0, delta)) * 0.45)
		5:
			var a := _spin(d, "a", 0.7, 14.0, delta)
			for i in 4:
				_turn(d, "T_can_%d" % i, Vector3.UP, a + i * 1.3)
		6:
			var a := floorf(_spin(d, "a", 1.0, 10.0, delta) * 8.0) / 8.0
			_turn(d, "T_gear_a", Vector3.RIGHT, a)
			_turn(d, "T_gear_b", Vector3.RIGHT, -a * 1.6)
			_turn(d, "T_gear_c", Vector3.RIGHT, -a * 1.35)
		8:
			_turn(d, "T_flower", Vector3.UP, t * 0.8)
			var flower: Node3D = d.nodes.get("T_flower")
			if flower:
				flower.scale = Vector3.ONE * (1.0 + sin(t * 2.0) * 0.1 - kick * 0.45)
		9:
			_turn(d, "T_head", Vector3.RIGHT, sin(t * 1.6) * 0.07 - kick * 0.45)
		10:
			var a := _spin(d, "a", 2.2, 16.0, delta)
			_turn(d, "T_reel_a", Vector3.RIGHT, a)
			_turn(d, "T_reel_b", Vector3.RIGHT, a * 1.35)
		11:
			d.vars.a = lerpf(d.vars.get("a", 0.0), d.shots * TAU / 3.0, minf(1.0, delta * 10.0))
			_turn(d, "T_turret", Vector3.BACK, d.vars.a)
		12:
			_turn(d, "T_needle", Vector3.RIGHT, -0.8 + d.pulse * 1.8 + sin(t * 9.0) * 0.08)
		13:
			_turn(d, "T_flip_l", Vector3.UP, kick * 0.9)
			_turn(d, "T_flip_r", Vector3.UP, -kick * 0.9)
			_move(d, "T_ball", Vector3(sin(t * 3.1) * 0.015, absf(sin(t * 5.0)) * 0.002, sin(t * 1.9) * 0.022 - kick * 0.02))
			_turn(d, "T_ball", Vector3.RIGHT, t * 4.0)
		15:
			var a := _spin(d, "a", 2.6, 10.0, delta)
			_turn(d, "T_bee_a", Vector3.BACK, a)
			_turn(d, "T_bee_b", Vector3.BACK, -a * 0.8 + 2.0)
			_move(d, "T_bee_a", Vector3(0, 0, sin(t * 2.3) * 0.03))
		16:
			_turn(d, "T_lamp", Vector3.UP, _spin(d, "a", 2.4, 25.0, delta))
		18:
			var flap := sin(_spin(d, "a", 2.2, 24.0, delta)) * 0.3
			_turn(d, "T_wing_l", Vector3.BACK, -flap)
			_turn(d, "T_wing_r", Vector3.BACK, flap)
		19:
			_turn(d, "T_valve", Vector3.UP, _spin(d, "a", 0.3, 16.0, delta))
		20:
			var a := _spin(d, "a", 1.8, 14.0, delta)
			for part in ["T_spool_a", "T_spool_a2", "T_spool_b", "T_spool_b2"]:
				_turn(d, part, Vector3.RIGHT, a)
		21:
			var a := _spin(d, "a", 7.0, 40.0, delta)
			_move(d, "T_needle", Vector3(0, -absf(sin(a)) * 0.013, 0))
			_turn(d, "T_spool", Vector3.UP, a * 0.35)
		22:
			_turn(d, "T_ball", Vector3.UP, _spin(d, "a", 1.3, 9.0, delta))
		24:
			var a := _spin(d, "a", 0.5, 26.0, delta)
			for part in ["T_die_a", "T_die_b"]:
				_turn(d, part, Vector3(1, 1, 0).normalized() if part == "T_die_a" else Vector3(0, 1, 1).normalized(), a)
				_move(d, part, Vector3(0, sin(t * 2.0 + (1.5 if part == "T_die_a" else 0.0)) * 0.004 + kick * 0.02, 0))


# ------------------------------------------------------------ Schussspuren

## Stueck Spur an pos, die Y-Achse entlang dir. Gibt [Knoten, Material] zurueck.
static func _bit(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, dir := Vector3.UP, add := true) -> Array:
	var material := Kit.mat(color, add)
	var node := Kit.add(parent, mesh, material)
	Kit.aim(node, pos, dir)
	return [node, material]


static func _line(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, time: float,
		add := true, delay := 0.0) -> void:
	var material := Kit.mat(color, add)
	var node := Kit.beam(parent, a, b, radius, material)
	Kit.fade(node, material, time, Vector3.ZERO, 1.0, Vector3.ZERO, delay)


static func _points(from: Vector3, to: Vector3, spacing: float, limit := 30) -> Array[Vector3]:
	var length := from.distance_to(to)
	return Kit.along(from, to, minf(spacing, length / 10.0), minf(1.2, length * 0.12), limit)


## Flacher Knoten an pos, der zum Schuetzen zeigt (Breite x, Hoehe y).
static func _card(parent: Node3D, pos: Vector3, x: Vector3, y: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.global_transform = Transform3D(Basis(x, y, x.cross(y)), pos)
	return node


## Bewegt node waehrend time entlang path.call(0..1) (Weltpunkt) und raeumt ihn dann weg.
static func _fly(node: Node3D, time: float, path: Callable, delay := 0.0) -> void:
	var tween := node.create_tween()
	if delay > 0.0:
		node.visible = false
		tween.tween_interval(delay)
		tween.tween_callback(node.show)
	tween.tween_method(func(k: float) -> void: node.global_position = path.call(k), 0.0, 1.0, time)
	tween.tween_callback(node.queue_free)


static func shot(parent: Node3D, n: int, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var dir := (to - from).normalized()
	# x zeigt waagrecht nach rechts, y nach oben (vom Schuetzen aus gesehen).
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.98 else Vector3.BACK).normalized()
	var y := x.cross(dir).normalized()
	var start := from + dir * minf(1.2, length * 0.12)
	match n:
		0:  # Noten huepfen auf einer Welle
			var i := 0
			for pos in _points(from, to, 1.1, 24):
				var color := Color.from_hsv(fmod(i * 0.17, 1.0), 0.65, 1.0)
				var head := _bit(parent, Kit.ball(0.018), color, pos + y * sin(i * 1.3) * 0.05, y)
				var stem := Kit.add(head[0], Kit.box(Vector3(0.005, 0.055, 0.005)), head[1], Vector3(0.016, 0.027, 0))
				Kit.add(stem, Kit.box(Vector3(0.02, 0.008, 0.005)), head[1], Vector3(0.009, 0.026, 0))
				Kit.fade(head[0], head[1], 0.45, y * 0.07, 1.0, Vector3.ZERO, i * 0.008)
				i += 1
		1:  # Broesel fallen
			for pos in _points(from, to, 0.7):
				for k in 2:
					var crumb := _bit(parent, Kit.box(Vector3.ONE * randf_range(0.008, 0.018)), Color(0.95, randf_range(0.6, 0.78), 0.32), pos, x + y * randf(), false)
					var drift := x * randf_range(-0.05, 0.05) + y * randf_range(-0.01, 0.03)
					_fly(crumb[0], 0.45, func(s: float) -> Vector3: return pos + drift * s + Vector3.DOWN * s * s * 0.35)
		2:  # Dampfwolken quellen auf und steigen
			var i := 0
			for pos in _points(from, to, 0.9, 22):
				var puff := _bit(parent, Kit.ball(0.026, 8), Color(0.95, 0.95, 1.0, 0.4), pos, Vector3.UP, false)
				puff[0].scale = Vector3.ONE * 0.35
				Kit.fade(puff[0], puff[1], 0.5, Vector3.UP * 0.08 + x * sin(i * 2.0) * 0.03, 4.5 if i % 3 == 0 else 3.0)
				i += 1
		3:  # Buchstaben werden nacheinander getippt
			var i := 0
			for pos in _points(from, to, 0.55, 28):
				var holder := _card(parent, pos, x, y)
				var ink := Kit.mat(Color(0.98, 0.93, 0.8) if i % 7 else Color(0.95, 0.25, 0.2))
				for row in 5:
					for col in 3:
						if (row == 0 or randf() < 0.45) and i % 6 != 5:
							Kit.add(holder, Kit.box(Vector3.ONE * 0.0085), ink, Vector3((col - 1) * 0.0095, (row - 2) * 0.0095, 0))
				holder.visible = false
				var tween := holder.create_tween()
				tween.tween_interval(i * 0.012)
				tween.tween_callback(holder.show)
				tween.tween_interval(0.14)
				tween.tween_property(ink, "albedo_color:a", 0.0, 0.2)
				tween.tween_callback(holder.queue_free)
				i += 1
		4:  # Wasserringe breiten sich aus
			var i := 0
			for pos in _points(from, to, 1.6, 18):
				for k in 2:
					var ring := _bit(parent, Kit.torus(0.02, 0.023, 18), Color(0.45, 0.9, 1.0, 0.9 - k * 0.4), pos, dir)
					ring[0].scale = Vector3.ONE * (0.3 + k * 0.25)
					Kit.fade(ring[0], ring[1], 0.4 + k * 0.1, Vector3.ZERO, 3.2 - k, Vector3.ZERO, i * 0.012)
				i += 1
		5:  # Muenzen fliegen und drehen sich
			var i := 0
			for pos in _points(from, to, 1.0, 24):
				var coin := _bit(parent, Kit.cone(0.022, 0.022, 0.006, 10), Color(1.0, 0.82, 0.25), pos, x, false)
				var mark := Kit.add(coin[0], Kit.box(Vector3(0.006, 0.007, 0.022)), Kit.mat(Color(0.7, 0.45, 0.05)))
				mark.name = "mark"
				coin[0].create_tween().tween_property(coin[0], "rotation:x", coin[0].rotation.x + TAU * 2.5, 0.5)
				var lift := 0.05 + 0.03 * sin(i * 1.7)
				_fly(coin[0], 0.5, func(s: float) -> Vector3: return pos + y * (lift * s * 4.0 * (1.0 - s)) + Vector3.DOWN * s * s * 0.12, i * 0.008)
				i += 1
		6:  # Zahnraeder drehen sich in der Luft
			var i := 0
			for pos in _points(from, to, 1.8, 16):
				var r := 0.042 if i % 2 == 0 else 0.026
				var gear := _bit(parent, Kit.torus(r * 0.68, r, 12), Color(0.95, 0.74, 0.3), pos + x * (0.03 if i % 2 else -0.02), dir, false)
				for k in 8:
					var tooth := Kit.add(gear[0], Kit.box(Vector3(0.011, 0.007, 0.011)), gear[1])
					tooth.position = Basis(Vector3.UP, k * TAU / 8.0) * Vector3(0, 0, r + 0.004)
					tooth.rotation.y = k * TAU / 8.0
				Kit.add(gear[0], Kit.box(Vector3(r * 1.5, 0.005, 0.007)), gear[1])
				var sense := 1.0 if i % 2 == 0 else -1.0
				gear[0].create_tween().tween_method(func(a: float) -> void:
						Kit.aim(gear[0], gear[0].global_position, dir)
						gear[0].rotate_object_local(Vector3.UP, a), 0.0, sense * 2.5, 0.55)
				Kit.fade(gear[0], gear[1], 0.25, Vector3.ZERO, 1.0, Vector3.ZERO, 0.3)
				i += 1
		7:  # Verzweigter Blitz, zweimal neu gezuendet
			var pts := _points(from, to, 1.4, 22)
			pts.append(to)
			for flash in 2:
				var last := start
				for pos in pts:
					var next: Vector3 = pos if pos == to else pos + x * randf_range(-0.09, 0.09) + y * randf_range(-0.09, 0.09)
					_line(parent, last, next, 0.006, Color(0.75, 0.82, 1.0), 0.09, true, flash * 0.11)
					_line(parent, last, next, 0.018, Color(0.3, 0.35, 1.0, 0.35), 0.12, true, flash * 0.11)
					if randf() < 0.3:
						var fork: Vector3 = next + dir * 0.15 + x * randf_range(-0.14, 0.14) + y * randf_range(-0.14, 0.14)
						_line(parent, next, fork, 0.003, Color(0.6, 0.65, 1.0, 0.8), 0.08, true, flash * 0.11)
					last = next
		8:  # Nadelsalve
			for i in 14:
				var spread := x * randf_range(-1.0, 1.0) + y * randf_range(-1.0, 1.0)
				var goal := to + spread * 0.035
				var needle := _bit(parent, Kit.cone(0.006, 0.0, 0.11, 4), Color(0.97, 0.92, 0.72) if i % 4 else Color(1.0, 0.35, 0.6),
						start, goal - start, false)
				var head := start + spread * 0.05
				_fly(needle[0], minf(0.3, 0.08 + length * 0.006), func(s: float) -> Vector3: return head.lerp(goal, s), i * 0.012)
		9:  # Seifenblasen wackeln nach oben
			var i := 0
			for pos in _points(from, to, 0.9, 24):
				var size := 0.014 + 0.018 * absf(sin(i * 2.7))
				var bubble := _bit(parent, Kit.ball(size, 10), Color.from_hsv(fmod(0.5 + i * 0.07, 1.0), 0.35, 1.0, 0.45), pos)
				Kit.add(bubble[0], Kit.ball(size * 0.22), bubble[1], Vector3(-size * 0.45, size * 0.5, 0))
				var phase := i * 1.9
				_fly(bubble[0], 0.6, func(s: float) -> Vector3: return pos + Vector3.UP * s * 0.12 + x * sin(s * 9.0 + phase) * 0.02, i * 0.006)
				i += 1
		10:  # Filmbilder flimmern nacheinander auf
			var i := 0
			for pos in _points(from, to, 1.3, 20):
				var holder := _card(parent, pos, x, y)
				var light := Kit.mat(Color(1.0, 0.94, 0.75, 0.9), true)
				for sign_ in [-1.0, 1.0]:
					Kit.add(holder, Kit.box(Vector3(0.1, 0.006, 0.004)), light, Vector3(0, sign_ * 0.036, 0))
					Kit.add(holder, Kit.box(Vector3(0.006, 0.072, 0.004)), light, Vector3(sign_ * 0.047, 0, 0))
					for k in 4:
						Kit.add(holder, Kit.box(Vector3(0.01, 0.008, 0.004)), light, Vector3(-0.033 + k * 0.022, sign_ * 0.05, 0))
				holder.visible = false
				var tween := holder.create_tween()
				tween.tween_interval(i * 0.016)
				tween.tween_callback(holder.show)
				for f in 3:
					tween.tween_property(light, "albedo_color:a", 0.15, 0.035)
					tween.tween_property(light, "albedo_color:a", 0.8 - f * 0.25, 0.035)
				tween.tween_callback(holder.queue_free)
				i += 1
		11:  # Doppelhelix mit Sprossen
			var last_a := Vector3.ZERO
			var last_b := Vector3.ZERO
			var i := 0
			for pos in _points(from, to, 0.35, 48):
				var off := x * cos(i * 0.75) * 0.045 + y * sin(i * 0.75) * 0.045
				if i > 0:
					_line(parent, last_a, pos + off, 0.0045, Color(0.3, 1.0, 0.65), 0.45)
					_line(parent, last_b, pos - off, 0.0045, Color(0.35, 0.7, 1.0), 0.45)
				if i % 2 == 0:
					_line(parent, pos - off, pos, 0.003, Color(1.0, 0.45, 0.55), 0.4)
					_line(parent, pos, pos + off, 0.003, Color(1.0, 0.9, 0.35), 0.4)
				last_a = pos + off
				last_b = pos - off
				i += 1
		12:  # Kaffeetropfen in Boegen
			var i := 0
			for pos in _points(from, to, 0.8, 26):
				var drop := _bit(parent, Kit.ball(0.014), Color(0.55, 0.3, 0.12) if i % 4 else Color(0.95, 0.82, 0.6), pos, Vector3.UP, false)
				drop[0].scale = Vector3(0.8, 1.5, 0.8)
				var swing := x * randf_range(-0.04, 0.04)
				_fly(drop[0], 0.4, func(s: float) -> Vector3: return pos + swing * s + Vector3.UP * (s * 0.09 - s * s * 0.3), i * 0.007)
				i += 1
		13:  # Flipperkugel prallt von Bumpern ab
			var corners: Array[Vector3] = [start]
			var pieces := clampi(int(length / 3.0), 3, 7)
			for i in range(1, pieces):
				var off := x * (0.14 if i % 2 else -0.14) + y * randf_range(-0.05, 0.05)
				corners.append(start.lerp(to, float(i) / pieces) + off * minf(1.0, length / 6.0))
			corners.append(to)
			var ball := _bit(parent, Kit.ball(0.03, 10), Color(0.92, 0.95, 1.0), start, Vector3.UP, false)
			var time := 0.32
			_fly(ball[0], time, func(s: float) -> Vector3:
					var at := minf(s * pieces, pieces - 0.001)
					return corners[int(at)].lerp(corners[int(at) + 1], at - int(at)))
			for i in range(1, corners.size()):
				var at := time * (i - 1) / pieces
				_line(parent, corners[i - 1], corners[i], 0.004, Color(1.0, 0.3, 0.55, 0.7), 0.2, true, at + time / pieces * 0.5)
				var bumper := _bit(parent, Kit.torus(0.025, 0.04, 12), Color(1.0, 0.85, 0.2), corners[i], dir)
				bumper[0].visible = false
				var tween := (bumper[0] as Node3D).create_tween()
				tween.tween_interval(time * i / pieces)
				tween.tween_callback((bumper[0] as Node3D).show)
				tween.tween_property(bumper[0], "scale", Vector3.ONE * 1.7, 0.1)
				tween.tween_property(bumper[1], "albedo_color:a", 0.0, 0.12)
				tween.tween_callback((bumper[0] as Node3D).queue_free)
		14:  # Lavatropfen ziehen sich in die Laenge und teilen sich
			var i := 0
			for pos in _points(from, to, 1.2, 22):
				var color := Color(1.0, 0.42, 0.05, 0.85) if i % 2 == 0 else Color(0.85, 0.15, 0.75, 0.85)
				for half in [-1.0, 1.0]:
					var blob := _bit(parent, Kit.ball(0.024, 10), color, pos, y)
					var tween := (blob[0] as Node3D).create_tween()
					tween.tween_property(blob[0], "scale", Vector3(0.6, 2.2, 0.6), 0.2).set_trans(Tween.TRANS_SINE)
					tween.tween_property(blob[0], "scale", Vector3.ONE * 0.55, 0.18)
					Kit.fade(blob[0], blob[1], 0.2, y * half * 0.07, 1.0, Vector3.ZERO, 0.25)
				i += 1
		15:  # Bienenschwarm in Spiralen
			for i in 16:
				var bee := _bit(parent, Kit.ball(0.014), Color(1.0, 0.8, 0.1), start, dir, false)
				bee[0].scale = Vector3(0.8, 1.35, 0.8)
				Kit.add(bee[0], Kit.box(Vector3(0.03, 0.008, 0.002)), Kit.mat(Color(0.08, 0.05, 0.0)))
				Kit.add(bee[0], Kit.box(Vector3(0.046, 0.006, 0.014)), Kit.mat(Color(0.9, 0.95, 1.0, 0.6)), Vector3(0, 0.004, 0.012))
				var phase := i * TAU / 16.0
				var radius := randf_range(0.03, 0.1)
				_fly(bee[0], randf_range(0.28, 0.5), func(s: float) -> Vector3:
						var ease_ := s * s * (3.0 - 2.0 * s)
						var r := radius * sin(s * PI)
						return start.lerp(to, ease_) + x * cos(phase + s * 14.0) * r + y * sin(phase + s * 14.0) * r, i * 0.01)
		16:  # Morsezeichen wandern die Bahn entlang
			var code := [3, 1, 1, 0, 1, 3, 0, 3, 3, 1, 0]      # 1 Punkt, 3 Strich, 0 Pause
			var at := minf(1.2, length * 0.12)
			var unit := clampf(length / 45.0, 0.025, 0.4)
			var i := 0
			while at < length and i < 34:
				var size: int = code[i % code.size()]
				i += 1
				if size > 0:
					var a := from + dir * at
					var mark := _bit(parent, Kit.cone(0.009, 0.009, unit * size * 0.8, 6), Color(1.0, 0.92, 0.5), a, dir)
					var travel := minf(length - at, unit * 8.0)
					_fly(mark[0], 0.28, func(s: float) -> Vector3: return a + dir * travel * s)
					(mark[0] as Node3D).create_tween().tween_property(mark[1], "albedo_color:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
				at += unit * (size + 1)
		17:  # Sinuswelle wie auf dem Oszilloskop, klingt aus
			var count := 56
			var last := start
			for i in range(1, count + 1):
				var k := float(i) / count
				var next := start.lerp(to, k) + y * sin(i * 0.9) * 0.085 * (1.0 - k * 0.85)
				_line(parent, last, next, 0.005, Color(0.35, 1.0, 0.45), 0.22, true, k * 0.12)
				last = next
			_line(parent, start, to, 0.0015, Color(1.0, 0.55, 0.15, 0.6), 0.3)
		18:  # Papierflieger drehen Loopings
			for i in 3:
				var plane := Node3D.new()
				parent.add_child(plane)
				var paper := Kit.mat([Color(0.97, 0.95, 0.9), Color(0.92, 0.35, 0.3), Color(0.35, 0.5, 0.85)][i])
				for wing in [-1.0, 1.0]:
					var w := PrismMesh.new()
					w.size = Vector3(0.04, 0.09, 0.002)
					w.left_to_right = 0.0 if wing > 0 else 1.0
					var half := Kit.add(plane, w, paper, Vector3(wing * 0.018, 0, 0))
					half.rotation = Vector3(-PI / 2, 0, 0)
					half.rotate_z(wing * 0.25)
				var phase := i * TAU / 3.0
				var tween := plane.create_tween()
				tween.tween_method(func(s: float) -> void:
						var loop := minf(s * 1.4, 1.0) * TAU
						var pos := start.lerp(to, s) + y * (1.0 - cos(loop)) * 0.09 + x * sin(phase + s * 5.0) * 0.08
						var ahead := start.lerp(to, minf(1.0, s + 0.03)) + y * (1.0 - cos(loop + 0.25)) * 0.09 + x * sin(phase + s * 5.0 + 0.15) * 0.08
						plane.global_position = pos
						if not ahead.is_equal_approx(pos):
							plane.look_at(ahead, Vector3.UP if absf((ahead - pos).normalized().y) < 0.95 else x), 0.0, 1.0, 0.55 + i * 0.07)
				tween.tween_callback(plane.queue_free)
		19:  # Wasserstrahl im Bogen mit Spritzer am Ziel
			var count := 40
			for i in count:
				var k := (i + 1.0) / count
				var pos := start.lerp(to, k) + Vector3.UP * sin(k * PI) * minf(0.35, length * 0.025)
				var slope := dir + Vector3.UP * cos(k * PI) * 0.1
				var drop := _bit(parent, Kit.ball(0.02), Color(0.4, 0.75, 1.0, 0.75), pos + x * randf_range(-0.012, 0.012), slope, false)
				drop[0].scale = Vector3(0.6, 2.4, 0.6)
				drop[0].visible = false
				var tween := (drop[0] as Node3D).create_tween()
				tween.tween_interval(k * 0.14)
				tween.tween_callback((drop[0] as Node3D).show)
				tween.tween_property(drop[1], "albedo_color:a", 0.0, 0.16)
				tween.tween_callback((drop[0] as Node3D).queue_free)
			for i in 9:
				var out := (x * cos(i * 0.7) + y * sin(i * 0.7)) * 0.09 - dir * 0.04
				var splash := _bit(parent, Kit.ball(0.009), Color(0.75, 0.9, 1.0), to, y, false)
				_fly(splash[0], 0.3, func(s: float) -> Vector3: return to + out * s + Vector3.DOWN * s * s * 0.08, 0.14)
		20:  # Tonband wickelt sich ab
			var count := 46
			var last := start
			for i in range(1, count + 1):
				var k := float(i) / count
				var next := start.lerp(to, k) + y * sin(k * 17.0) * 0.05 + x * sin(k * 29.0 + 1.0) * 0.03
				var across := (x * cos(i * 0.55) + y * sin(i * 0.55)).normalized()
				var along := (next - last).normalized()
				across = (across - along * across.dot(along)).normalized()
				var material := Kit.mat(Color(0.42, 0.22, 0.12) if i % 9 else Color(0.95, 0.6, 0.2))
				var strip := Kit.add(parent, Kit.box(Vector3(0.028, last.distance_to(next) * 1.05, 0.0015)), material)
				strip.global_transform = Transform3D(Basis(across, along, across.cross(along)), (last + next) * 0.5)
				Kit.fade(strip, material, 0.3, Vector3.DOWN * 0.08, 1.0, Vector3.ZERO, 0.1 + (1.0 - k) * 0.1)
				last = next
		21:  # Kreuzstiche
			var pts := _points(from, to, 0.6, 30)
			var thread := Color(1.0, 0.35, 0.45)
			for i in pts.size() - 1:
				# Das Kreuz steht quer zur Bahn, damit man es auch von hinten sieht.
				var c := pts[i]
				var u := (x + y) * 0.028
				var v := (x - y) * 0.028
				_line(parent, c - u, c + u, 0.0045, thread, 0.3, false, 0.08 + i * 0.012)
				_line(parent, c - v, c + v, 0.0045, thread, 0.3, false, 0.11 + i * 0.012)
				_line(parent, c, pts[i + 1], 0.002, Color(1.0, 0.95, 0.85), 0.3, false, 0.1 + i * 0.012)
		22:  # Lichtflecken der Spiegelkugel kreisen um die Bahn
			var i := 0
			for pos in _points(from, to, 0.6, 36):
				var color := Color.from_hsv(fmod(i * 0.31, 1.0), 0.75, 1.0)
				var spot := _bit(parent, Kit.box(Vector3(0.028, 0.028, 0.002)), color, pos, y)
				var phase := i * 2.4
				var r := 0.04 + 0.06 * absf(sin(i * 1.3))
				_fly(spot[0], 0.45, func(s: float) -> Vector3: return pos + x * cos(phase + s * 4.0) * r + y * sin(phase + s * 4.0) * r)
				(spot[0] as Node3D).create_tween().tween_property(spot[1], "albedo_color:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
				i += 1
		23:  # Schneeflocken rieseln langsam
			var i := 0
			for pos in _points(from, to, 1.0, 24):
				var flake := Node3D.new()
				parent.add_child(flake)
				flake.global_position = pos + x * randf_range(-0.07, 0.07) + y * randf_range(-0.03, 0.08)
				var ice := Kit.mat(Color(0.88, 0.96, 1.0), true)
				var r := 0.022 if i % 3 else 0.035
				for k in 3:
					var arm := Kit.add(flake, Kit.box(Vector3(r * 2.0, 0.0045, 0.0045)), ice)
					arm.rotation.z = k * PI / 3.0
				flake.look_at(flake.global_position + dir, Vector3.UP if absf(dir.y) < 0.95 else x)
				var tween := flake.create_tween().set_parallel()
				tween.tween_property(flake, "position", flake.position + Vector3.DOWN * 0.12, 0.8)
				tween.tween_property(flake, "rotation:z", 2.0 if i % 2 else -2.0, 0.8)
				tween.tween_property(ice, "albedo_color:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
				tween.chain().tween_callback(flake.queue_free)
				i += 1
		24:  # Wuerfel huepfen die Bahn entlang
			for i in 3:
				var die := _bit(parent, Kit.box(Vector3.ONE * 0.045), [Color(0.96, 0.94, 0.86), Color(0.85, 0.12, 0.15), Color(0.2, 0.45, 0.9)][i], start, x + y, false)
				var dots := Kit.mat(Color(0.05, 0.05, 0.08) if i == 0 else Color.WHITE)
				for spot in [Vector3(0, 0.023, 0), Vector3(0.023, 0.01, 0.01), Vector3(0.023, -0.01, -0.01), Vector3(-0.01, 0.01, 0.023), Vector3(0.01, -0.01, 0.023), Vector3(0, 0, 0.023)]:
					Kit.add(die[0], Kit.box(Vector3.ONE * 0.008), dots, spot)
				(die[0] as Node3D).create_tween().tween_property(die[0], "rotation", (die[0] as Node3D).rotation + Vector3(11, 7, 5) * (1.0 + i * 0.3), 0.55)
				var lag := i * 0.35
				_fly(die[0], 0.5 + i * 0.06, func(s: float) -> Vector3:
						return start.lerp(to, s) + y * absf(sin(s * PI * 3.0 + lag)) * 0.14 * (1.0 - s * 0.7) + x * (i - 1) * 0.06 * sin(s * PI))
