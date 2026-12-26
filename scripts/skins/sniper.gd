extends RefCounted
## Eigene Sniper-Skins (Weltraum, Wetter, Natur, Wissenschaft), Aufbau siehe skin_fx.gd.

const Kit := preload("res://scripts/skin_kit.gd")
const Driver := preload("res://scripts/skin_driver.gd")

const LIST := [
	["Aurora Veil", "Polar light curtains ripple along the barrel."],
	["Ion Rail", "Capacitor rings race down two magnetic rails."],
	["Event Horizon", "A hungry accretion disk that swallows the light."],
	["Long Period", "A comet core that sheds ice as it flies."],
	["Thunderhead", "A storm cloud with a fork for a muzzle."],
	["Abyss Lure", "Something from the deep, with a light to follow."],
	["Blue Song", "A gentle giant that hunts by echo."],
	["Caldera", "Basalt armor over a living magma core."],
	["Crevasse", "Carved from blue glacier ice."],
	["Low Orbit", "Gold foil, solar wings and a steady downlink."],
	["Deep Time", "The sand runs out with your magazine."],
	["High Mass", "Organ pipes that swell with every shot."],
	["First Contact", "A listening array still waiting for an answer."],
	["Desert Bloom", "It flowers only when fired."],
	["Mycelium", "The network under the forest floor, awake."],
	["Living Reef", "Coral, polyps and two loyal fish."],
	["Longcase", "Clockwork and a swinging pendulum."],
	["Solar Sail", "Riding sunlight on a mirror thin as breath."],
	["Refraction", "White light in, every color out."],
	["Grove", "Green bamboo, rope lashings, rustling leaves."],
	["Harvest Mill", "The sails turn faster when the shooting starts."],
	["Deep Dive", "Riveted steel, sonar and one quiet propeller."],
	["Double Helix", "Two strands, endlessly unwinding."],
	["Grand Finale", "A bundle of rockets with a lit fuse."],
	["Monsoon", "Rain that never stops under a lacquer canopy."],
]

const SHADERS := [
	# 0 Aurora: haengende Vorhaenge, die seitlich wandern
	"""
	float fold = sin(p.z * 38.0 + TIME * 1.3 + sin(p.z * 17.0 - TIME * 0.7) * 2.0);
	float hang = smoothstep(-0.02, 0.11, p.y + fold * 0.015);
	vec3 c = mix(base.rgb, vec3(0.55, 0.25, 0.95), hang);
	ALBEDO = c * 0.35;
	EMISSION = c * (0.35 + 0.65 * fold * fold + pulse);
""",
	# 1 Ladebaender, die nach vorne schiessen; Anzahl folgt dem Magazin
	"""
	float pos = -p.z * 9.0 - TIME * (1.6 + pulse * 7.0);
	float band = smoothstep(0.62, 0.7, fract(pos)) * (1.0 - smoothstep(0.92, 1.0, fract(pos)));
	float tick = step(0.5, fract(-p.z * 60.0));
	ALBEDO = vec3(0.02, 0.07, 0.12);
	EMISSION = base.rgb * (0.12 * tick + band * (0.3 + ammo) + pulse * 0.6);
""",
	# 2 Strudel, der nach innen laeuft
	"""
	float r = length(p.xy - vec2(0.0, 0.045));
	float a = atan(p.y - 0.045, p.x);
	float arm = sin(a * 3.0 + r * 190.0 + TIME * (6.0 + pulse * 10.0));
	float hot = smoothstep(0.2, 1.0, arm);
	ALBEDO = base.rgb * 0.2;
	EMISSION = mix(vec3(0.35, 0.04, 0.35), base.rgb * 1.4, hot) * (0.35 + hot);
""",
	# 3 nach hinten fliehende Lichtstreifen
	"""
	float lane = floor(atan(p.y, p.x) * 7.0) + floor(p.x * 80.0) * 3.0;
	float run = fract(p.z * 3.2 - TIME * (1.0 + hash(vec3(lane))) + hash(vec3(lane, 1.0, 2.0)));
	float streak = pow(run, 5.0);
	ALBEDO = mix(base.rgb * 0.45, vec3(0.9, 0.97, 1.0), streak);
	ROUGHNESS = 0.15;
	EMISSION = base.rgb * 0.25 + vec3(0.8, 0.95, 1.0) * streak * (1.0 + pulse);
""",
	# 4 zufaellige Blitzschlaege
	"""
	float frame = floor(TIME * 11.0);
	float strike = step(0.66, hash(vec3(frame, 3.0, floor(p.z * 6.0))));
	float crack = abs(noise(vec3(p.z * 45.0, p.y * 45.0, frame)) - 0.5);
	float bolt = 1.0 - smoothstep(0.02, 0.09, crack);
	ALBEDO = base.rgb * 0.3;
	EMISSION = base.rgb * (0.3 + bolt * strike * 1.6) + vec3(0.8, 0.9, 1.0) * pulse;
""",
	# 5 einzeln blinkende Leuchtpunkte
	"""
	vec3 q = p * 55.0;
	vec3 cell = floor(q);
	float spot = 1.0 - smoothstep(0.18, 0.42, length(fract(q) - 0.5));
	float blink = pow(0.5 + 0.5 * sin(TIME * (1.0 + 3.0 * hash(cell)) + hash(cell + 7.0) * 6.28), 4.0);
	ALBEDO = vec3(0.02, 0.09, 0.1);
	EMISSION = base.rgb * (spot * (blink * 1.4 + 0.15) + 0.12 + pulse * 0.8);
""",
	# 6 Lichtnetz wie unter Wasser
	"""
	vec3 q = p * 26.0;
	float a = noise(q + vec3(0.0, TIME * 0.6, TIME * 0.4));
	float b = noise(q * 1.3 - vec3(TIME * 0.5, 0.0, TIME * 0.3));
	float net = pow(1.0 - abs(a - b), 9.0);
	ALBEDO = base.rgb;
	ROUGHNESS = 0.45;
	EMISSION = vec3(0.45, 0.85, 1.0) * net * (0.55 + pulse);
""",
	# 7 Lavaadern mit pochender Glut
	"""
	float n = noise(p * 34.0 + vec3(0.0, -TIME * 0.25, TIME * 0.18));
	float vein = 1.0 - smoothstep(0.015, 0.13, abs(n - 0.5));
	float throb = 0.75 + 0.25 * sin(TIME * 2.6 + p.z * 12.0);
	ALBEDO = mix(vec3(0.09, 0.02, 0.01), base.rgb, vein);
	EMISSION = (base.rgb * vein * 1.5 + vec3(1.0, 0.8, 0.2) * vein * vein * pulse * 2.0) * throb;
""",
	# 8 Facetten, die nacheinander aufblitzen
	"""
	vec3 cell = floor((p + vec3(p.z, p.x, p.y) * 0.35) * 48.0);
	float h = hash(cell);
	float glint = pow(max(0.0, sin(TIME * 1.7 + h * 40.0)), 24.0);
	ALBEDO = mix(base.rgb, vec3(0.3, 0.6, 0.85), h * 0.7);
	METALLIC = 0.45;
	ROUGHNESS = 0.06;
	EMISSION = base.rgb * 0.18 + vec3(1.0) * glint * (0.9 + pulse);
""",
	# 9 Solarzellen mit wandernder Spiegelung
	"""
	vec2 g = abs(fract(vec2(p.x, p.z) * 42.0) - 0.5);
	float wire = step(0.43, max(g.x, g.y));
	float sheen = pow(max(0.0, 1.0 - abs(fract(p.z * 2.4 + p.x * 1.7 - TIME * 0.45) - 0.5) * 5.0), 2.0);
	ALBEDO = mix(base.rgb, vec3(0.75, 0.78, 0.85), wire);
	METALLIC = 0.6;
	ROUGHNESS = 0.18;
	EMISSION = vec3(0.3, 0.55, 1.0) * sheen * 0.7 + vec3(0.2, 1.0, 0.5) * pulse * (1.0 - wire);
""",
	# 10 rieselnder Sand, Fuellstand = Magazin
	"""
	float level = mix(-0.06, 0.07, ammo);
	float grain = hash(floor(vec3(p.x, p.y + TIME * 0.09, p.z) * 210.0));
	float full = step(p.y, level + noise(p * 70.0) * 0.008);
	float stream = step(length(p.xy - vec2(0.0, 0.01)), 0.007) * step(0.35, fract(p.y * 90.0 + TIME * 7.0));
	ALBEDO = mix(vec3(0.55, 0.72, 0.78), base.rgb * (0.7 + grain * 0.5), max(full, stream));
	ROUGHNESS = mix(0.05, 0.8, full);
	METALLIC = 0.15;
	EMISSION = base.rgb * (0.12 * full + stream * 0.8 + pulse * full * 0.7);
""",
	# 11 Buntglas mit Equalizer-Licht
	"""
	vec2 q = vec2(p.z * 55.0, p.y * 55.0);
	vec2 id = floor(q);
	vec3 glass = 0.5 + 0.5 * cos(6.28 * (vec3(0.0, 0.33, 0.67) + hash(vec3(id, 1.0))));
	float lead = step(0.43, max(abs(fract(q.x) - 0.5), abs(fract(q.y) - 0.5)));
	float swell = step(fract(p.y * 9.0 + 0.5), 0.35 + 0.3 * sin(TIME * 2.0 + id.x * 0.9) + pulse);
	ALBEDO = mix(glass * 0.6, vec3(0.05), lead);
	ROUGHNESS = 0.1;
	EMISSION = glass * (1.0 - lead) * (0.25 + swell * 0.7);
""",
	# 12 Radarschirm: Wellenringe und Raster
	"""
	float r = length(vec2(p.z + 0.02, p.y - 0.046));
	float wave = pow(0.5 + 0.5 * sin(r * 420.0 - TIME * 7.0), 6.0);
	float grid = step(0.9, fract(p.z * 55.0)) + step(0.9, fract(p.y * 55.0));
	ALBEDO = vec3(0.01, 0.07, 0.03);
	EMISSION = base.rgb * (wave * 0.9 + grid * 0.18 + 0.06 + pulse * 0.7);
""",
	# 13 Bluetenadern, die atmen
	"""
	float vein = pow(abs(sin(atan(p.x, p.y - 0.048) * 9.0 + noise(p * 40.0) * 2.0)), 8.0);
	float breath = 0.5 + 0.5 * sin(TIME * 1.4);
	float tip = smoothstep(0.88, 0.975, -p.z);
	ALBEDO = mix(base.rgb, vec3(1.0, 0.86, 0.6), max(vein * 0.7, tip));
	ROUGHNESS = 0.7;
	EMISSION = base.rgb * (breath * 0.3 + pulse * 1.2) + vec3(1.0, 0.7, 0.3) * vein * breath * 0.35;
""",
	# 14 Netz, durch das Impulse laufen
	"""
	float n1 = abs(noise(p * 42.0) - 0.5);
	float n2 = abs(noise(p * 71.0 + 9.0) - 0.5);
	float web = 1.0 - smoothstep(0.01, 0.07, min(n1, n2));
	float travel = pow(0.5 + 0.5 * sin(-p.z * 30.0 - TIME * 3.5 + noise(p * 12.0) * 5.0), 5.0);
	ALBEDO = mix(vec3(0.14, 0.09, 0.12), base.rgb * 0.7, web);
	ROUGHNESS = 0.85;
	EMISSION = base.rgb * web * (travel * 1.8 + 0.2 + pulse);
""",
	# 15 Polypen, die sich oeffnen und schliessen
	"""
	vec3 q = p * 70.0;
	vec3 cell = floor(q);
	float open = 0.22 + 0.18 * sin(TIME * 2.0 + cell.z * 0.8 + cell.y * 0.5);
	float d = length(fract(q) - 0.5);
	float ring = smoothstep(open - 0.09, open, d) * (1.0 - smoothstep(open, open + 0.09, d));
	ALBEDO = mix(base.rgb, vec3(1.0, 0.55, 0.45), ring);
	ROUGHNESS = 0.6;
	EMISSION = vec3(1.0, 0.8, 0.4) * ring * (0.35 + pulse);
""",
	# 16 gebuerstetes Messing, der Glanz dreht sich wie ein Zeiger
	"""
	float a = atan(p.y - 0.015, p.z - 0.3) / 6.2832;
	float hand = pow(fract(a * 1.0 - floor(TIME * 2.0) / 24.0), 14.0);
	float brush = noise(vec3(p.x * 40.0, p.y * 400.0, p.z * 40.0));
	ALBEDO = base.rgb * (0.75 + brush * 0.4);
	METALLIC = 0.9;
	ROUGHNESS = 0.2 + brush * 0.15;
	EMISSION = vec3(1.0, 0.85, 0.5) * (hand * 0.55 + pulse * 0.5);
""",
	# 17 schillernde Folie: Farbe haengt vom Blickwinkel ab
	"""
	float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float wrinkle = noise(p * 30.0 + vec3(TIME * 0.15));
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + f * 1.6 + wrinkle * 0.9 + TIME * 0.05));
	ALBEDO = mix(base.rgb, film, 0.6);
	METALLIC = 0.85;
	ROUGHNESS = 0.08;
	EMISSION = film * (0.16 + pulse * 0.8);
""",
	# 18 wandernde Spektralfarben
	"""
	float h = fract(p.z * 2.6 + p.y * 3.0 + p.x * 2.0 - TIME * 0.22);
	vec3 rainbow = clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	float edge = smoothstep(0.55, 1.0, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALBEDO = mix(vec3(0.85), rainbow, 0.75);
	ROUGHNESS = 0.04;
	METALLIC = 0.3;
	EMISSION = rainbow * (0.35 + edge * 0.6 + pulse) + base.rgb * pulse * 0.4;
""",
	# 19 Blaetterschatten und Lichtflecken
	"""
	float leaf = noise(p * 30.0 + vec3(sin(TIME * 0.9) * 0.6, sin(TIME * 0.6) * 0.4, TIME * 0.12));
	float spot = smoothstep(0.52, 0.72, leaf);
	float grain = 0.9 + 0.1 * step(0.5, fract(p.x * 300.0 + p.y * 170.0));
	ALBEDO = base.rgb * grain * mix(0.6, 1.25, spot);
	ROUGHNESS = 0.45;
	EMISSION = vec3(0.9, 1.0, 0.35) * spot * (0.14 + pulse * 0.5);
""",
	# 20 Weizenfeld im Wind
	"""
	float gust = sin(-p.z * 24.0 + TIME * 2.4 + noise(vec3(p.z * 9.0, 0.0, TIME * 0.4)) * 4.0);
	float stalk = step(0.55, fract((p.z + p.y * gust * 0.35) * 130.0));
	ALBEDO = base.rgb * (stalk > 0.5 ? 1.1 : 0.7);
	ROUGHNESS = 0.85;
	EMISSION = base.rgb * (max(gust, 0.0) * 0.22 + pulse * 0.45);
""",
	# 21 Sonar: kreisender Strahl mit Echos
	"""
	vec2 q = vec2(p.x, p.y - 0.042);
	if (p.z > 0.02 || p.z < -0.17) q = vec2(p.x, p.y - 0.163);
	float sweep = fract(atan(q.y, q.x) / 6.2832 + TIME * 0.6);
	float tail = pow(sweep, 5.0);
	float echo = step(0.985, hash(floor(vec3(q * 260.0, 1.0)))) * tail;
	ALBEDO = base.rgb * 0.4;
	EMISSION = vec3(0.25, 1.0, 0.55) * (tail * 0.9 + echo * 2.0 + 0.08 + pulse * 0.6);
""",
	# 22 Basenpaare, die durchlaufen
	"""
	float i = floor((-p.z + TIME * 0.09) * 46.0);
	float letter = floor(hash(vec3(i, 2.0, 5.0)) * 4.0);
	vec3 c = letter < 1.0 ? base.rgb : (letter < 2.0 ? vec3(0.95, 0.75, 0.15) : (letter < 3.0 ? vec3(0.25, 0.5, 1.0) : vec3(0.35, 0.95, 0.35)));
	ALBEDO = c * 0.55;
	EMISSION = c * (0.55 + pulse);
""",
	# 23 platzende Ringe an zufaelligen Stellen
	"""
	vec3 glow = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		float tk = TIME * 0.9 + float(k) * 0.37;
		float id = floor(tk);
		float age = fract(tk);
		vec3 center = vec3(0.0, hash(vec3(id, float(k), 1.0)) * 0.12 - 0.05, -hash(vec3(id, float(k), 2.0)) * 0.7 + 0.2);
		float ring = 1.0 - smoothstep(0.0, 0.012, abs(length(p - center) - age * 0.11));
		glow += (0.5 + 0.5 * cos(6.28 * (hash(vec3(id, 4.0, float(k))) + vec3(0.0, 0.33, 0.67)))) * ring * (1.0 - age);
	}
	ALBEDO = base.rgb * 0.75;
	EMISSION = base.rgb * 0.25 + glow * 1.8 + base.rgb * pulse;
""",
	# 24 Regentropfen, die Ringe schlagen
	"""
	vec2 q = vec2(p.z, p.y + p.x) * 34.0;
	float glow = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 g = q + float(k) * vec2(0.5, 0.37);
		vec2 id = floor(g);
		float age = fract(TIME * 1.1 + hash(vec3(id, float(k))));
		float d = length(fract(g) - 0.5);
		glow += (1.0 - smoothstep(0.0, 0.07, abs(d - age * 0.5))) * (1.0 - age);
	}
	ALBEDO = base.rgb * 0.65;
	ROUGHNESS = 0.05;
	METALLIC = 0.5;
	EMISSION = vec3(0.6, 0.85, 1.0) * glow * (0.8 + pulse);
""",
]

const SHADERS2 := {
	22: """
	float wave = 0.5 + 0.5 * sin(-p.z * 46.0 - TIME * 4.0 + p.y * 60.0);
	ALBEDO = base.rgb * 0.6;
	EMISSION = base.rgb * (0.35 + wave * wave + pulse);
""",
}


static func setup(d: Driver, n: int) -> void:
	var w: Node3D = d.nodes.Waffe
	var muzzle := Vector3(0, 0.048, -0.975)
	match n:
		0:
			Kit.particles(w, Vector3(0, 0.09, -0.6), {"amount": 14, "lifetime": 1.8, "mesh": Kit.quad(Vector2(0.004, 0.035)),
				"color": Color(0.3, 1.0, 0.65, 0.5), "color_end": Color(0.6, 0.3, 1.0, 0.0), "speed": [0.01, 0.03],
				"box": Vector3(0.01, 0.005, 0.28), "add": true, "shrink": false})
			_star(d, muzzle, Color(0.35, 1.0, 0.7), 6, 0.09, 0.006)
		1:
			var f := Kit.flash(d, muzzle)
			for x in [-0.028, 0.028]:
				Kit.add(f, Kit.box(Vector3(0.008, 0.008, 0.14)), Kit.mat(Color(0.5, 0.9, 1.0), true), Vector3(x, 0, -0.07))
			var ring := Kit.add(f, Kit.torus(0.05, 0.062), Kit.mat(Color(0.3, 0.8, 1.0), true))
			ring.rotation.x = PI / 2
		2:
			var suck := Kit.particles(w, Vector3(0, 0.04, -0.02), {"amount": 16, "lifetime": 0.9, "mesh": Kit.ball(0.004, 4),
				"color": Color(1.0, 0.6, 0.2, 0.0), "color_end": Color(0.9, 0.4, 1.0, 1.0), "speed": [0.0, 0.01],
				"add": true, "shrink": true})
			suck.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			suck.emission_sphere_radius = 0.12
			suck.radial_accel_min = -0.3
			suck.radial_accel_max = -0.22
			var f := Kit.flash(d, muzzle)
			Kit.add(f, Kit.ball(0.04, 8), Kit.mat(Color(0.02, 0.0, 0.05)))
			var halo := Kit.add(f, Kit.torus(0.045, 0.058), Kit.mat(Color(1.0, 0.55, 0.2), true))
			halo.rotation.x = PI / 2
		3:
			Kit.particles(w, Vector3(0, 0.048, -0.9), {"amount": 26, "lifetime": 0.9, "mesh": Kit.ball(0.007, 4),
				"color": Color(0.85, 0.97, 1.0), "color_end": Color(0.2, 0.5, 1.0, 0.0), "dir": Vector3(0, 0, 1),
				"spread": 9.0, "speed": [0.3, 0.55], "size": [0.3, 1.0], "add": true})
			var f := Kit.flash(d, muzzle)
			Kit.add(f, Kit.ball(0.05, 6), Kit.mat(Color(0.6, 0.85, 1.0, 0.8), true))
		4:
			Kit.particles(w, Vector3(0, 0.0, -0.4), {"amount": 14, "lifetime": 0.45, "mesh": Kit.box(Vector3(0.0015, 0.018, 0.0015)),
				"color": Color(0.6, 0.75, 1.0, 0.8), "dir": Vector3.DOWN, "spread": 3.0, "speed": [0.18, 0.26],
				"box": Vector3(0.025, 0.0, 0.1), "shrink": false})
			var f := Kit.flash(d, muzzle)
			for i in 5:
				var a := i * TAU / 5.0
				var out := Vector3(cos(a), sin(a), 0)
				var one := Kit.add(f, Kit.box(Vector3(0.006, 0.06, 0.006)), Kit.mat(Color(1.0, 0.95, 0.5), true), out * 0.03)
				one.rotation.z = a - PI / 2
				var two := Kit.add(f, Kit.box(Vector3(0.005, 0.05, 0.005)), Kit.mat(Color(0.8, 0.9, 1.0), true), out * 0.075)
				two.rotation.z = a - PI / 2 + 0.7
		5:
			var bubbles := Kit.particles(d.nodes.T_lure, Vector3(0, 0.022, -0.215), {"amount": 6, "lifetime": 1.3,
				"mesh": Kit.ball(0.005, 6), "color": Color(0.4, 1.0, 0.9, 0.7), "speed": [0.02, 0.05], "spread": 35.0})
			bubbles.gravity = Vector3(0, 0.02, 0)
			var f := Kit.flash(d, muzzle)
			for i in 7:
				var a := i * TAU / 7.0
				Kit.add(f, Kit.ball(0.014, 6), Kit.mat(Color(0.3, 1.0, 0.85, 0.9), true), Vector3(cos(a), sin(a), -0.3) * 0.065)
		6:
			Kit.particles(w, Vector3(0, 0.12, -0.02), {"amount": 16, "lifetime": 1.0, "mesh": Kit.ball(0.005, 4),
				"color": Color(0.7, 0.9, 1.0, 0.85), "speed": [0.08, 0.14], "spread": 14.0, "gravity": Vector3(0, -0.13, 0)})
			var f := Kit.flash(d, muzzle)
			for i in 3:
				var ring := Kit.add(f, Kit.torus(0.028 + i * 0.022, 0.034 + i * 0.022), Kit.mat(Color(0.6, 0.85, 1.0, 0.9 - i * 0.25), true),
						Vector3(0, 0, -i * 0.04))
				ring.rotation.x = PI / 2
		7:
			Kit.particles(w, Vector3(0, 0.07, -0.93), {"amount": 14, "lifetime": 1.1, "color": Color(1.0, 0.6, 0.1),
				"color_end": Color(0.4, 0.05, 0.0, 0.0), "speed": [0.04, 0.09], "spread": 35.0,
				"gravity": Vector3(0, -0.06, 0), "add": true})
			var f := Kit.flash(d, muzzle)
			Kit.add(f, Kit.cone(0.015, 0.07, 0.13, 7), Kit.mat(Color(1.0, 0.4, 0.05, 0.85), true), Vector3(0, 0, -0.06)).rotation.x = -PI / 2
			Kit.add(f, Kit.cone(0.01, 0.03, 0.08, 5), Kit.mat(Color(1.0, 0.85, 0.3), true), Vector3(0, 0, -0.04)).rotation.x = -PI / 2
		8:
			Kit.particles(w, Vector3(0, 0.0, -0.66), {"amount": 14, "lifetime": 1.6, "mesh": Kit.cone(0.004, 0.0, 0.01, 3),
				"color": Color(0.9, 0.98, 1.0, 0.9), "dir": Vector3.DOWN, "speed": [0.01, 0.04], "spread": 30.0,
				"box": Vector3(0.02, 0.01, 0.24), "spin": true})
			var f := Kit.flash(d, muzzle)
			for i in 6:
				var a := i * TAU / 6.0
				var out := Vector3(cos(a), sin(a), 0)
				var shard := Kit.add(f, Kit.cone(0.014, 0.0, 0.09, 4), Kit.mat(Color(0.75, 0.93, 1.0, 0.9), true), out * 0.05)
				shard.rotation.z = a - PI / 2
		9:
			var led := Kit.add(w, Kit.ball(0.007, 6), Kit.mat(Color(1.0, 0.25, 0.2)), Vector3(0, 0.226, 0.02))
			led.name = "Led"
			led.set_meta("skin_fx", true)
			d.vars.led = led
			var f := Kit.flash(d, muzzle)
			Kit.add(f, Kit.box(Vector3(0.1, 0.012, 0.012)), Kit.mat(Color(0.3, 1.0, 0.6), true))
			Kit.add(f, Kit.box(Vector3(0.012, 0.1, 0.012)), Kit.mat(Color(0.3, 1.0, 0.6), true))
			Kit.add(f, Kit.box(Vector3(0.05, 0.05, 0.005)), Kit.mat(Color(0.6, 0.8, 1.0, 0.5), true), Vector3(0, 0, -0.03))
		10:
			Kit.particles(w, Vector3(0, -0.02, -0.66), {"amount": 24, "lifetime": 0.8, "mesh": Kit.box(Vector3.ONE * 0.004),
				"color": Color(0.95, 0.78, 0.45), "dir": Vector3.DOWN, "spread": 4.0, "speed": [0.02, 0.06],
				"gravity": Vector3(0, -0.25, 0), "shrink": false, "box": Vector3(0.003, 0.0, 0.14)})
			var f := Kit.flash(d, muzzle)
			for i in 9:
				var a := i * 2.4
				Kit.add(f, Kit.ball(0.012 + (i % 3) * 0.007, 5), Kit.mat(Color(0.93, 0.75, 0.45, 0.7)),
						Vector3(cos(a) * 0.04, sin(a) * 0.04, -0.01 * i))
		11:
			var f := Kit.flash(d, muzzle)
			for i in 5:
				var h: float = [0.07, 0.11, 0.15, 0.11, 0.07][i]
				Kit.add(f, Kit.box(Vector3(0.012, h, 0.012)), Kit.mat(Color(1.0, 0.82, 0.4), true), Vector3((i - 2) * 0.028, 0, -0.02))
		12:
			var f := Kit.flash(d, muzzle)
			for i in 3:
				var arc := Kit.add(f, Kit.torus(0.03, 0.036, 16), Kit.mat(Color(0.5, 1.0, 0.35), true), Vector3(0, 0, -0.02 - i * 0.05))
				arc.rotation.x = PI / 2
				arc.scale = Vector3.ONE * (1.0 + i * 0.5)
		13:
			Kit.particles(w, Vector3(0, 0.06, -0.9), {"amount": 8, "lifetime": 2.0, "mesh": Kit.quad(Vector2(0.012, 0.018)),
				"color": Color(1.0, 0.55, 0.65, 0.9), "color_end": Color(1.0, 0.75, 0.8, 0.0), "dir": Vector3(-0.4, -1, 0),
				"spread": 30.0, "speed": [0.02, 0.05], "spin": true, "orbit": [-0.06, 0.06], "shrink": false})
		14:
			var spores := Kit.particles(w, Vector3(0, 0.12, -0.4), {"amount": 22, "lifetime": 2.4, "mesh": Kit.ball(0.003, 4),
				"color": Color(0.75, 0.55, 1.0, 0.9), "speed": [0.005, 0.02], "spread": 90.0,
				"box": Vector3(0.03, 0.02, 0.18), "add": true, "shrink": false})
			spores.gravity = Vector3(0, 0.008, 0)
			var f := Kit.flash(d, muzzle)
			for i in 12:
				var a := i * 2.4
				Kit.add(f, Kit.ball(0.009, 4), Kit.mat(Color(0.7, 0.45, 1.0, 0.85), true),
						Vector3(cos(a), sin(a), -0.6) * (0.03 + 0.005 * i))
		15:
			for part: String in ["T_fishA", "T_fishB"]:
				Kit.particles(d.nodes[part], Vector3(0.062, 0.0, 0.035), {"amount": 4, "lifetime": 0.9, "mesh": Kit.ball(0.004, 5),
					"color": Color(0.75, 0.95, 1.0, 0.7), "speed": [0.02, 0.05], "spread": 25.0})
		16:
			var f := Kit.flash(d, muzzle)
			for i in 12:
				var a := i * TAU / 12.0
				var mark := Kit.add(f, Kit.box(Vector3(0.006, 0.022 if i % 3 == 0 else 0.012, 0.004)),
						Kit.mat(Color(1.0, 0.82, 0.4), true), Vector3(cos(a), sin(a), 0) * 0.065)
				mark.rotation.z = a - PI / 2
		17:
			Kit.particles(w, Vector3(0, 0.02, 0.3), {"amount": 10, "lifetime": 1.2, "mesh": Kit.quad(Vector2(0.008, 0.008)),
				"color": Color(1.0, 0.92, 0.6, 0.9), "color_end": Color(0.8, 0.7, 1.0, 0.0), "dir": Vector3(0, 0, -1),
				"spread": 8.0, "speed": [0.08, 0.16], "box": Vector3(0.03, 0.08, 0.02), "add": true})
			var f := Kit.flash(d, muzzle)
			var sail := Kit.add(f, Kit.quad(Vector2(0.09, 0.09)), Kit.mat(Color(1.0, 0.93, 0.65, 0.6), true))
			sail.rotation.z = PI / 4
		18:
			var f := Kit.flash(d, muzzle)
			for i in 6:
				var ray := Kit.add(f, Kit.box(Vector3(0.008, 0.008, 0.16)),
						Kit.mat(Color.from_hsv(i / 6.0, 0.85, 1.0), true), Vector3((i - 2.5) * 0.017, 0, -0.07))
				ray.rotation.y = -(i - 2.5) * 0.2
		19:
			Kit.particles(w, Vector3(0.05, 0.08, -0.76), {"amount": 6, "lifetime": 2.2, "mesh": Kit.quad(Vector2(0.007, 0.022)),
				"color": Color(0.45, 0.75, 0.25), "color_end": Color(0.7, 0.65, 0.2, 0.0), "dir": Vector3(0.4, -1, 0.3),
				"spread": 20.0, "speed": [0.02, 0.04], "spin": true, "shrink": false})
			var f := Kit.flash(d, muzzle)
			for i in 6:
				var a := i * TAU / 6.0
				var leaf := Kit.add(f, Kit.quad(Vector2(0.016, 0.07)), Kit.mat(Color(0.55, 0.9, 0.3, 0.9)), Vector3(cos(a), sin(a), 0) * 0.05)
				leaf.rotation.z = a - PI / 2
		20:
			Kit.particles(w, Vector3(0, 0.0, 0.25), {"amount": 10, "lifetime": 1.6, "mesh": Kit.box(Vector3(0.003, 0.003, 0.011)),
				"color": Color(0.95, 0.78, 0.3), "dir": Vector3(0.3, 0.2, -1), "spread": 25.0, "speed": [0.04, 0.09],
				"gravity": Vector3(0, -0.035, 0), "box": Vector3(0.03, 0.04, 0.08), "spin": true, "shrink": false})
		21:
			Kit.particles(d.nodes.T_prop, Vector3(0, 0, 0.02), {"amount": 10, "lifetime": 0.8, "mesh": Kit.ball(0.006, 5),
				"color": Color(0.8, 0.95, 1.0, 0.65), "dir": Vector3(0, 0.3, 1), "spread": 18.0, "speed": [0.05, 0.11]})
			var f := Kit.flash(d, muzzle)
			for i in 10:
				var a := i * 2.4
				Kit.add(f, Kit.ball(0.008 + (i % 3) * 0.006, 6), Kit.mat(Color(0.75, 0.95, 1.0, 0.55), true),
						Vector3(cos(a) * 0.035, sin(a) * 0.035, -0.012 * i))
		22:
			var f := Kit.flash(d, muzzle)
			for i in 8:
				var a := i * 0.8
				var at := Vector3(cos(a) * 0.035, sin(a) * 0.035, -i * 0.018)
				Kit.add(f, Kit.ball(0.009, 5), Kit.mat(Color(0.2, 1.0, 0.8), true), at)
				Kit.add(f, Kit.ball(0.009, 5), Kit.mat(Color(1.0, 0.3, 0.65), true), Vector3(-at.x, -at.y, at.z))
		23:
			Kit.particles(d.nodes.T_fuse, Vector3(0.012, 0.055, -0.113), {"amount": 16, "lifetime": 0.45,
				"mesh": Kit.box(Vector3(0.002, 0.012, 0.002)), "color": Color(1.0, 0.95, 0.5), "color_end": Color(1.0, 0.3, 0.1, 0.0),
				"speed": [0.06, 0.14], "spread": 75.0, "gravity": Vector3(0, -0.2, 0), "add": true, "spin": true})
			var f := Kit.flash(d, muzzle)
			for i in 10:
				var a := i * TAU / 10.0
				var out := Vector3(cos(a), sin(a), 0)
				var ray := Kit.add(f, Kit.cone(0.007, 0.0, 0.08, 3), Kit.mat(Color.from_hsv(i / 10.0, 0.7, 1.0), true), out * 0.06)
				ray.rotation.z = a - PI / 2
		24:
			Kit.particles(w, Vector3(0, 0.12, -0.78), {"amount": 24, "lifetime": 0.55, "mesh": Kit.box(Vector3(0.0015, 0.016, 0.0015)),
				"color": Color(0.65, 0.85, 1.0, 0.85), "dir": Vector3.DOWN, "spread": 2.0, "speed": [0.2, 0.3],
				"box": Vector3(0.09, 0.0, 0.07), "shrink": false, "gravity": Vector3(0, -0.2, 0)})


## Sternfoermiges Muendungsfeuer (nur Aurora).
static func _star(d: Driver, pos: Vector3, color: Color, rays: int, length: float, width: float) -> void:
	var f := Kit.flash(d, pos)
	for i in rays:
		var ray := Kit.add(f, Kit.quad(Vector2(width, length * (1.6 if i % 2 == 0 else 0.9))), Kit.mat(color, true))
		ray.rotation.z = i * PI / rays


static func _spin(d: Driver, part: String, axis: int, speed: float, delta: float) -> void:
	var node: Node3D = d.nodes[part]
	var turn := Vector3.ZERO
	turn[axis] = 1.0
	node.rotate_object_local(turn, speed * delta)


static func _move(d: Driver, part: String, offset: Vector3) -> void:
	d.nodes[part].position = d.rest[part].origin + offset


static func tick(d: Driver, n: int, delta: float) -> void:
	var t := d.t
	var p := d.pulse
	match n:
		1:
			# Ringe laufen auf den Schienen vor und zurueck, beim Schuss schiessen sie nach vorne.
			_move(d, "T_rings", Vector3(0, 0, -(0.5 - 0.5 * cos(t * 1.6)) * 0.14 - p * 0.07))
		2:
			_spin(d, "T_disk", 2, 2.2 + p * 14.0, delta)
		5:
			var lure: Node3D = d.nodes.T_lure
			lure.rotation = Vector3(sin(t * 1.9) * 0.09 - p * 0.25, sin(t * 1.3) * 0.16, 0)
		6:
			d.nodes.T_fluke.rotation.x = sin(t * 2.0) * 0.28 + p * 0.5
		9:
			var fold := sin(t * 0.7) * 0.25 + p * 0.5
			d.nodes.T_panelL.rotation.x = fold
			d.nodes.T_panelR.rotation.x = fold
			(d.vars.led as Node3D).visible = fmod(t, 1.2) < 0.15
		12:
			_spin(d, "T_dish", 1, 1.1 + p * 9.0, delta)
		13:
			# Bluetenblaetter klappen beim Schuss auf.
			var open := 0.12 + sin(t * 1.2) * 0.08 + p * 0.85
			d.nodes.T_petalU.rotation.x = open
			d.nodes.T_petalD.rotation.x = -open
			d.nodes.T_petalR.rotation.y = -open
			d.nodes.T_petalL.rotation.y = open
		15:
			# Die Fische kreisen um den Lauf.
			for i in 2:
				var part: String = ["T_fishA", "T_fishB"][i]
				var a := t * 1.5 + i * PI
				var center: Vector3 = d.rest[part].origin
				var axis := Vector3(0, 0.048, center.z)
				var node: Node3D = d.nodes[part]
				node.position = axis + Vector3(0, center.y - 0.048, 0).rotated(Vector3.BACK, a) + Vector3(0, 0, sin(a * 2.0) * 0.03)
				node.rotation.z = a
		16:
			d.nodes.T_pendulum.rotation.z = sin(t * 3.4) * (0.45 + p * 0.5)
		18:
			_spin(d, "T_prism", 2, 0.6 + p * 8.0, delta)
		19:
			d.nodes.T_leaves.rotation = Vector3(sin(t * 2.3) * 0.12, sin(t * 1.7) * 0.18 + p * sin(t * 30.0) * 0.25, sin(t * 3.1) * 0.1)
		20:
			_spin(d, "T_sails", 2, -(0.9 + d.vars.get("boost", 0.0)), delta)
			d.vars.boost = maxf(p * 11.0, float(d.vars.get("boost", 0.0)) - delta * 4.0)
		21:
			_spin(d, "T_prop", 2, 5.0 + p * 20.0, delta)
		22:
			_spin(d, "T_helix", 2, 1.0 + p * 7.0, delta)
		23:
			var fuse: Node3D = d.nodes.T_fuse
			fuse.rotation.z = sin(t * 9.0) * 0.035


# ------------------------------------------------------------ Schussspuren

static func _path(from: Vector3, to: Vector3, step: float, limit := 40) -> Array[Vector3]:
	return Kit.along(from, to, step, minf(1.0, from.distance_to(to) * 0.12), limit)


static func _put(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, dir := Vector3.UP, add := true) -> MeshInstance3D:
	var node := Kit.add(parent, mesh, Kit.mat(color, add))
	Kit.aim(node, pos, dir)
	return node


static func _out(node: MeshInstance3D, time: float, move := Vector3.ZERO, grow := 1.0, turn := Vector3.ZERO, delay := 0.0) -> void:
	Kit.fade(node, node.material_override, time, move, grow, turn, delay)


## Erst nach delay Sekunden sichtbar.
static func _later(node: Node3D, delay: float) -> void:
	if delay <= 0.0:
		return
	node.visible = false
	var tween := node.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(node.show)


static func _strip(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, time: float, delay := 0.0) -> MeshInstance3D:
	var node := Kit.beam(parent, a, b, radius, Kit.mat(color, true))
	_later(node, delay)
	_out(node, time, Vector3.ZERO, 1.0, Vector3.ZERO, delay)
	return node


static func shot(parent: Node3D, n: int, from: Vector3, to: Vector3) -> void:
	var dir := (to - from).normalized()
	var s: Array = Kit.sides(dir)
	var u: Vector3 = s[0]
	var v: Vector3 = s[1]
	match n:
		0:
			# Aurora: wehender Vorhang aus senkrechten Streifen, der aufsteigt.
			var i := 0
			for at in _path(from, to, 0.11):
				var h := 0.05 + 0.04 * sin(i * 0.7)
				var color := Color(0.3, 1.0, 0.65, 0.65).lerp(Color(0.65, 0.3, 1.0, 0.65), 0.5 + 0.5 * sin(i * 0.33))
				var one := _put(parent, Kit.quad(Vector2(0.03, h)), color, at + u * sin(i * 0.55) * 0.035)
				_out(one, 0.55, Vector3.UP * (0.05 + 0.02 * sin(i * 1.3)), 1.0, Vector3.ZERO, i * 0.004)
				i += 1
		1:
			# Zwei Schienenstriche, dann Ringe, die sich nacheinander weiten.
			var start := from.lerp(to, minf(0.3, 0.8 / from.distance_to(to)))
			for side in [-1.0, 1.0]:
				_strip(parent, start + u * side * 0.025, to + u * side * 0.025, 0.004, Color(0.6, 0.9, 1.0), 0.4)
			var i := 0
			for at in _path(from, to, 0.3, 24):
				var ring := _put(parent, Kit.torus(0.03, 0.038), Color(0.2, 0.75, 1.0, 0.9), at, dir)
				_later(ring, i * 0.012)
				_out(ring, 0.35, Vector3.ZERO, 2.2, Vector3.ZERO, i * 0.012)
				i += 1
		2:
			# Dunkler Kern, um den Punkte nach innen stuerzen.
			var core := Kit.beam(parent, from.lerp(to, 0.05), to, 0.012, Kit.mat(Color(0.03, 0.0, 0.06, 0.95)))
			_out(core, 0.45, Vector3.ZERO, 1.0)
			var i := 0
			for at in _path(from, to, 0.07):
				var out := (u * cos(i * 2.4) + v * sin(i * 2.4)) * (0.07 + 0.02 * (i % 3))
				var dot := _put(parent, Kit.ball(0.011, 4), Color(1.0, 0.55, 0.2) if i % 2 == 0 else Color(0.75, 0.35, 1.0), at + out)
				_out(dot, 0.45, -out, 0.2)
				i += 1
			var hole := _put(parent, Kit.torus(0.07, 0.085), Color(1.0, 0.6, 0.25), to, dir)
			_out(hole, 0.4, Vector3.ZERO, 0.1)
		3:
			# Kometenkopf, der die Bahn entlang rast und schrumpfende Stuecke hinter sich laesst.
			var time := clampf(from.distance_to(to) / 120.0, 0.08, 0.3)
			var head := _put(parent, Kit.ball(0.045, 6), Color(0.85, 0.97, 1.0), from.lerp(to, 0.05))
			var fly := head.create_tween()
			fly.tween_property(head, "global_position", to, time)
			fly.tween_callback(head.queue_free)
			var points := _path(from, to, 0.09)
			for i in points.size():
				var delay := time * i / points.size()
				var bit := _put(parent, Kit.ball(0.028, 4), Color(0.35, 0.65, 1.0, 0.85), points[i] + u * randf_range(-0.012, 0.012), dir)
				_later(bit, delay)
				_out(bit, 0.3, v * randf_range(-0.03, 0.03), 0.1, Vector3.ZERO, delay)
		4:
			# Gezackter Blitz mit Aesten, flackert zweimal.
			var points := _path(from, to, 0.28, 30)
			points.append(to)
			var last := from.lerp(to, 0.04)
			for i in points.size():
				var at := points[i]
				if i < points.size() - 1:
					at += u * randf_range(-0.09, 0.09) + v * randf_range(-0.09, 0.09)
				var main := Kit.beam(parent, last, at, 0.008, Kit.mat(Color(1.0, 0.97, 0.7), true))
				var flicker := main.create_tween()
				flicker.tween_interval(0.06)
				flicker.tween_callback(main.hide)
				flicker.tween_interval(0.05)
				flicker.tween_callback(main.show)
				_out(main, 0.2, Vector3.ZERO, 1.0, Vector3.ZERO, 0.1)
				if i % 3 == 1:
					var tip := at + (u * randf_range(-1, 1) + v * randf_range(-1, 1)).normalized() * 0.13 + dir * 0.08
					_strip(parent, at, tip, 0.004, Color(0.65, 0.8, 1.0), 0.18)
				last = at
		5:
			# Blasen, die unterschiedlich gross aufsteigen.
			var i := 0
			for at in _path(from, to, 0.09):
				var bubble := _put(parent, Kit.ball(0.008 + 0.018 * randf(), 7), Color(0.35, 1.0, 0.85, 0.55),
						at + u * randf_range(-0.05, 0.05) + v * randf_range(-0.04, 0.04))
				_later(bubble, i * 0.004)
				_out(bubble, 0.5, Vector3.UP * randf_range(0.04, 0.11), 1.4, Vector3.ZERO, i * 0.004)
				i += 1
		6:
			# Echolot: Boegen quer zur Bahn, nacheinander und immer groesser.
			var points := _path(from, to, 0.22, 26)
			for i in points.size():
				var size := 0.6 + 1.0 * float(i) / points.size()
				for side in [-1.0, 1.0]:
					var last := Vector3.ZERO
					for k in 4:
						var a: float = -0.75 + k * 0.5
						var at: Vector3 = points[i] + (u * side * cos(a) + v * sin(a)) * 0.055 * size
						if k > 0:
							_strip(parent, last, at, 0.004, Color(0.6, 0.88, 1.0, 0.9), 0.3, i * 0.014)
						last = at
		7:
			# Lavabrocken, die im Bogen aus der Bahn tropfen.
			var i := 0
			for at in _path(from, to, 0.13):
				var drop := _put(parent, Kit.box(Vector3.ONE * randf_range(0.015, 0.035)), Color(1.0, randf_range(0.25, 0.65), 0.05), at)
				var side := u * randf_range(-0.05, 0.05) + v * randf_range(-0.02, 0.02)
				var jump := drop.create_tween()
				jump.tween_property(drop, "position", drop.position + side * 0.5 + Vector3.UP * randf_range(0.01, 0.06), 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				jump.tween_property(drop, "position", drop.position + side + Vector3.DOWN * 0.11, 0.36).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				_out(drop, 0.52, Vector3.ZERO, 1.0, Vector3(randf(), randf(), randf()) * 3.0)
				i += 1
		8:
			# Eiskristalle, die nacheinander aus dem Nichts wachsen.
			var points := _path(from, to, 0.11)
			for i in points.size():
				for k in 2:
					var out := (u * cos(i * 2.1 + k * PI) + v * sin(i * 2.1 + k * PI)) + dir * 0.4
					var shard := _put(parent, Kit.cone(0.012, 0.0, 0.08, 4), Color(0.7, 0.92, 1.0, 0.85), points[i] + out.normalized() * 0.035, out)
					shard.scale = Vector3.ONE * 0.05
					var grow := shard.create_tween()
					grow.tween_interval(i * 0.006)
					grow.tween_property(shard, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					_out(shard, 0.25, Vector3.ZERO, 1.0, Vector3.ZERO, 0.2 + i * 0.006)
		9:
			# Datenpakete: Gruppen kurzer Balken, die nach vorne wandern.
			var i := 0
			for at in _path(from, to, 0.12):
				if i % 5 < 3:
					var long := 0.07 if i % 5 == 0 else 0.03
					var bar := _put(parent, Kit.box(Vector3(0.012, long, 0.012)), Color(0.3, 1.0, 0.6), at, dir)
					_out(bar, 0.4, dir * 0.45)
					var copy := _put(parent, Kit.box(Vector3(0.028, 0.006, 0.006)), Color(0.55, 0.75, 1.0, 0.8), at + v * 0.035, dir)
					_out(copy, 0.3, dir * 0.45)
				i += 1
		10:
			# Feine Sandlinie, die in sich zusammenrieselt.
			var i := 0
			for at in _path(from, to, 0.035, 90):
				var grain := _put(parent, Kit.box(Vector3.ONE * randf_range(0.007, 0.016)), Color(0.96, 0.78, 0.44), \
						at + u * randf_range(-0.02, 0.02) + v * randf_range(-0.02, 0.02), Vector3.UP, false)
				var fall := grain.create_tween()
				fall.tween_property(grain, "position:y", grain.position.y - randf_range(0.08, 0.2), 0.55).set_delay(i * 0.001).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				_out(grain, 0.55)
				i += 1
		11:
			# Orgelpfeifen verschiedener Hoehe, die als Akkordwelle aufspringen.
			var i := 0
			for at in _path(from, to, 0.13, 32):
				var h: float = [0.06, 0.1, 0.14, 0.09, 0.12, 0.05, 0.16][i % 7]
				var pipe := _put(parent, Kit.cone(0.008, 0.008, h, 6), Color(1.0, 0.8, 0.35, 0.85), at)
				pipe.scale = Vector3(1, 0.05, 1)
				var rise := pipe.create_tween()
				rise.tween_interval(i * 0.012)
				rise.tween_property(pipe, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				rise.tween_property(pipe, "scale", Vector3(1, 0.05, 1), 0.25)
				_out(pipe, 0.25, Vector3.ZERO, 1.0, Vector3.ZERO, 0.2 + i * 0.012)
				i += 1
		12:
			# Wellenlinie wie auf einem Oszilloskop: Traeger mit anschwellender Huelle.
			var points := _path(from, to, 0.04, 90)
			var last := from.lerp(to, 0.03)
			for i in points.size():
				var at := points[i] + v * sin(i * 0.9) * 0.06 * absf(sin(i * 0.11))
				_strip(parent, last, at, 0.004, Color(0.45, 1.0, 0.3), 0.4, i * 0.0015)
				last = at
		13:
			# Bluetenblaetter, die spiralig mitfliegen und niedersegeln.
			var i := 0
			for at in _path(from, to, 0.1):
				var out := (u * cos(i * 0.9) + v * sin(i * 0.9)) * 0.06
				var petal := _put(parent, Kit.quad(Vector2(0.025, 0.04)), Color(1.0, 0.45, 0.6, 0.9) if i % 3 else Color(1.0, 0.8, 0.6, 0.9),
						at + out, out, false)
				_out(petal, 0.55, Vector3.DOWN * 0.09 + out * 0.6, 1.0, Vector3(randf_range(-4, 4), randf_range(-4, 4), 0))
				i += 1
		14:
			# Kleine Pilze schiessen unter der Bahn hoch und stossen Sporen aus.
			var i := 0
			for at in _path(from, to, 0.3, 22):
				var size := randf_range(0.7, 1.3)
				var root := at + u * randf_range(-0.04, 0.04) + Vector3.DOWN * 0.04
				var stem := _put(parent, Kit.cone(0.008, 0.006, 0.05 * size, 5), Color(0.92, 0.88, 0.75, 0.95), root, Vector3.UP, false)
				var cap := _put(parent, Kit.cone(0.035 * size, 0.004, 0.025 * size, 8), Color(0.68, 0.4, 1.0, 0.95), root + Vector3.UP * 0.035 * size, Vector3.UP, false)
				for node in [stem, cap]:
					node.scale = Vector3.ONE * 0.05
					var pop: Tween = node.create_tween()
					pop.tween_interval(i * 0.012)
					pop.tween_property(node, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					_out(node, 0.2, Vector3.ZERO, 1.0, Vector3.ZERO, 0.3 + i * 0.012)
				for k in 2:
					var spore := _put(parent, Kit.ball(0.006, 4), Color(0.8, 0.65, 1.0), root + Vector3.UP * 0.05 * size)
					_later(spore, 0.12 + i * 0.012)
					_out(spore, 0.35, Vector3(randf_range(-0.05, 0.05), randf_range(0.02, 0.07), randf_range(-0.05, 0.05)), 1.0, Vector3.ZERO, 0.12 + i * 0.012)
				i += 1
		15:
			# Schwarm kleiner Fische, die versetzt vorwaerts schwimmen.
			var i := 0
			for at in _path(from, to, 0.16, 30):
				var offset := u * sin(i * 2.2) * 0.06 + v * cos(i * 1.7) * 0.04
				var color := Color(1.0, 0.82, 0.25) if i % 3 == 0 else (Color(1.0, 0.45, 0.35) if i % 3 == 1 else Color(0.25, 0.95, 0.9))
				var body := _put(parent, Kit.cone(0.018, 0.001, 0.06, 4), color, at + offset, dir, false)
				var tail := _put(parent, Kit.cone(0.014, 0.001, 0.03, 3), color, at + offset - dir * 0.04, dir, false)
				for node in [body, tail]:
					var swim: Tween = node.create_tween()
					swim.tween_property(node, "position", node.position + dir * 0.35 + u * sin(i * 1.3) * 0.05, 0.5)
					_out(node, 0.5)
				i += 1
		16:
			# Punkte schwingen wie ein Pendel von Seite zu Seite, mit Faeden zur Bahn.
			var i := 0
			for at in _path(from, to, 0.14, 34):
				var a := sin(i * 0.55) * 1.2
				var bob := at + (u * sin(a) - v * cos(a)) * 0.085 + v * 0.05
				_strip(parent, at + v * 0.05, bob, 0.002, Color(0.85, 0.75, 0.5, 0.6), 0.45, i * 0.008)
				var weight := _put(parent, Kit.cone(0.017, 0.017, 0.008, 9), Color(1.0, 0.8, 0.35), bob, dir)
				_later(weight, i * 0.008)
				_out(weight, 0.45, Vector3.ZERO, 1.0, Vector3.ZERO, i * 0.008)
				i += 1
		17:
			# Duenne Folienquadrate, die sich drehen und langsam abtreiben.
			var i := 0
			for at in _path(from, to, 0.18, 30):
				var sail := _put(parent, Kit.quad(Vector2(0.055, 0.055)), Color.from_hsv(fmod(0.1 + i * 0.045, 1.0), 0.35, 1.0, 0.55), at, dir)
				sail.rotate_object_local(Vector3.RIGHT, PI / 2)
				sail.rotate_object_local(Vector3.BACK, i * 0.4)
				_out(sail, 0.55, u * sin(i) * 0.04 + Vector3.UP * 0.02, 0.5, Vector3(2.5, 1.5, 0))
				i += 1
			_strip(parent, from.lerp(to, 0.06), to, 0.0025, Color(1.0, 0.95, 0.7), 0.3)
		18:
			# Ein weisser Strahl, der sich hinter dem Start in sechs Farben auffaechert.
			var split := from.lerp(to, 0.3)
			_strip(parent, from.lerp(to, 0.05), split, 0.01, Color.WHITE, 0.45)
			for i in 6:
				var end := to + u * (i - 2.5) * minf(0.05, from.distance_to(to) * 0.02)
				_strip(parent, split, end, 0.006, Color.from_hsv(i / 6.0, 0.9, 1.0), 0.5, i * 0.015)
		19:
			# Bambusglieder mit Knoten, die nacheinander aufleuchten.
			var i := 0
			var last := from.lerp(to, 0.05)
			for at in _path(from, to, 0.28, 30):
				_strip(parent, last, last.lerp(at, 0.86), 0.012, Color(0.55, 0.85, 0.25, 0.9), 0.3, i * 0.018)
				var knot := _put(parent, Kit.torus(0.008, 0.022, 8), Color(0.9, 1.0, 0.5), at, dir)
				_later(knot, i * 0.018)
				_out(knot, 0.3, Vector3.ZERO, 1.0, Vector3.ZERO, i * 0.018)
				if i % 2 == 0:
					var leaf := _put(parent, Kit.quad(Vector2(0.018, 0.07)), Color(0.4, 0.8, 0.3, 0.9), at + u * 0.035, u + dir, false)
					_later(leaf, i * 0.018)
					_out(leaf, 0.3, Vector3.DOWN * 0.06, 1.0, Vector3(0, 0, 2.0), i * 0.018)
				last = at
				i += 1
		20:
			# Kleine Windraedchen, die sich drehend an der Bahn stehen.
			var i := 0
			for at in _path(from, to, 0.35, 18):
				var wheel := Node3D.new()
				parent.add_child(wheel)
				Kit.aim(wheel, at, dir)
				for k in 4:
					var a := k * PI / 2.0
					var color := Color(0.95, 0.9, 0.75, 0.95) if k % 2 == 0 else Color(0.95, 0.65, 0.2, 0.95)
					var blade := Kit.add(wheel, Kit.quad(Vector2(0.02, 0.048)), Kit.mat(color), Vector3(cos(a), 0, sin(a)) * 0.028)
					blade.rotation = Vector3(PI / 2, -a + PI / 2, 0)
					_out(blade, 0.35, Vector3.ZERO, 1.0, Vector3.ZERO, 0.2 + i * 0.01)
				var turn := wheel.create_tween()
				turn.tween_method(func(angle: float):
					wheel.global_basis = Basis(dir, angle) * Basis(u, dir, u.cross(dir)), 0.0, 11.0, 0.55 + i * 0.01)
				turn.tween_callback(wheel.queue_free)
				i += 1
		21:
			# Torpedo mit V-foermiger Heckwelle.
			var time := clampf(from.distance_to(to) / 90.0, 0.1, 0.4)
			var torpedo := _put(parent, Kit.cone(0.022, 0.012, 0.1, 8), Color(0.75, 0.55, 0.25), from.lerp(to, 0.05), dir, false)
			var run := torpedo.create_tween()
			run.tween_property(torpedo, "global_position", to, time)
			run.tween_callback(torpedo.queue_free)
			var points := _path(from, to, 0.16, 30)
			for i in points.size():
				var delay := time * i / points.size()
				for side in [-1.0, 1.0]:
					var wake := _put(parent, Kit.box(Vector3(0.006, 0.07, 0.006)), Color(0.75, 0.95, 1.0, 0.8), points[i] + u * side * 0.02, -dir + u * side * 0.8)
					_later(wake, delay)
					_out(wake, 0.35, u * side * 0.07, 1.3, Vector3.ZERO, delay)
		22:
			# Doppelhelix mit Sprossen.
			var points := _path(from, to, 0.06, 60)
			var last_a := Vector3.ZERO
			var last_b := Vector3.ZERO
			for i in points.size():
				var out := (u * cos(i * 0.55) + v * sin(i * 0.55)) * 0.045
				var a := points[i] + out
				var b := points[i] - out
				if i > 0:
					_strip(parent, last_a, a, 0.005, Color(0.2, 1.0, 0.8), 0.45, i * 0.002)
					_strip(parent, last_b, b, 0.005, Color(1.0, 0.3, 0.65), 0.45, i * 0.002)
				if i % 3 == 0:
					_strip(parent, a, b, 0.0025, Color(0.9, 0.95, 1.0, 0.7), 0.45, i * 0.002)
				last_a = a
				last_b = b
		23:
			# Feuerwerk: Sterne platzen nacheinander entlang der Bahn.
			var points := _path(from, to, 0.45, 12)
			points.append(to)
			_strip(parent, from.lerp(to, 0.05), to, 0.003, Color(1.0, 0.85, 0.5, 0.7), 0.25)
			for i in points.size():
				var hue := fmod(i * 0.29, 1.0)
				for k in 8:
					var a := k * TAU / 8.0
					var out := u * cos(a) + v * sin(a)
					var spark := _put(parent, Kit.box(Vector3(0.006, 0.03, 0.006)), Color.from_hsv(hue, 0.75, 1.0), points[i], out)
					_later(spark, i * 0.025)
					var burst := spark.create_tween()
					burst.tween_interval(i * 0.025)
					burst.tween_property(spark, "position", spark.position + out * 0.075 + Vector3.DOWN * 0.02, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
					_out(spark, 0.32, Vector3.ZERO, 1.0, Vector3.ZERO, i * 0.025)
		24:
			# Regenschnuere fallen von der Bahn und schlagen unten kleine Ringe.
			var i := 0
			for at in _path(from, to, 0.11):
				var start := at + u * randf_range(-0.05, 0.05)
				var rain := _put(parent, Kit.box(Vector3(0.0035, 0.07, 0.0035)), Color(0.6, 0.85, 1.0, 0.9), start)
				_later(rain, i * 0.004)
				_out(rain, 0.22, Vector3.DOWN * 0.13, 1.0, Vector3.ZERO, i * 0.004)
				if i % 3 == 0:
					var splash := _put(parent, Kit.torus(0.014, 0.019, 10), Color(0.7, 0.9, 1.0, 0.9), start + Vector3.DOWN * 0.14)
					_later(splash, 0.2 + i * 0.004)
					_out(splash, 0.25, Vector3.ZERO, 2.4, Vector3.ZERO, 0.2 + i * 0.004)
				i += 1
