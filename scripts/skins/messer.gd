extends RefCounted
## Eigene Messer-Skins, Aufbau siehe skin_fx.gd. Die Modelle baut blender/skins_messer.py.

const Kit := preload("res://scripts/skin_kit.gd")
const Driver := preload("res://scripts/skin_driver.gd")

const LIST := [
	["Phoenix Quill", "A burning feather that sheds embers which rise instead of fall."],
	["Kraken Hook", "A curling tentacle that leaves ink clouds in the water that isn't there."],
	["Frost Fang", "An icicle with a crystal collar. Every slash snows."],
	["Marrow Fang", "Carved from something old. Chips of it keep tumbling off."],
	["Hive Stinger", "Honeycomb blade with restless wings and a very bad temper."],
	["Mantis Reaper", "One strike, two cuts."],
	["Monarch Waltz", "The wings never stop. Neither do their little friends."],
	["Scorpion Sting", "The tail strikes on its own and the venom drips."],
	["Slice of Life", "Extra pepperoni. Spins while you wait."],
	["Sugar Crook", "A sharpened candy cane that bursts into sprinkles."],
	["Crusty Rapier", "Day-old bread. Harder than steel, crumbier too."],
	["Melon Cleave", "Juicy, wobbly and full of seeds."],
	["Meltdown Pop", "Strawberry ice on a stick, fizzing and melting."],
	["Pitmaster", "A cleaver still hot from the grill."],
	["Carpenter's Rip", "Measure twice, slash once. Mind the shavings."],
	["Anvil Oath", "Fresh from the forge and still throwing sparks."],
	["Painter's Flick", "Every slash is a brush stroke."],
	["Skeleton Key", "Opens every door. Leaves the locks behind."],
	["Resonance Fork", "Strike it and see the note."],
	["Tailor's Half", "Lost its other half. Still cuts paper to pieces."],
	["Selene's Crescent", "A sickle moon that orbits its own little star."],
	["Coiled Oath", "A wavy kris whose cut slithers after it."],
	["Tempest Trident", "Three prongs and a storm in the middle."],
	["Sunstone Edge", "Obsidian teeth around a disc that still remembers noon."],
	["Geode Choir", "Cracked-open rock with shards that sing around it."],
]

# Spitze und Ansatz der Klinge in Blender-Koordinaten [y, z, y, z].
const BLADES := [
	[0.40, 0.033, 0.06, 0.0], [0.31, 0.11, 0.05, 0.0], [0.40, 0.012, 0.06, 0.0], [0.37, 0.055, 0.06, 0.0],
	[0.40, 0.0, 0.07, 0.0], [0.39, -0.04, 0.10, 0.05], [0.41, 0.0, 0.06, 0.0], [0.39, -0.01, 0.07, 0.0],
	[0.31, 0.01, 0.17, 0.01], [0.29, 0.0, 0.06, 0.0], [0.39, -0.006, 0.07, 0.0], [0.39, 0.02, 0.07, 0.0],
	[0.34, 0.01, 0.07, 0.0], [0.32, -0.07, 0.08, -0.03], [0.40, -0.02, 0.09, -0.02], [0.40, 0.0, 0.09, 0.0],
	[0.33, 0.0, 0.19, 0.0], [0.39, -0.04, 0.07, 0.0], [0.40, 0.036, 0.09, 0.0], [0.40, 0.028, 0.06, 0.0],
	[0.37, 0.08, 0.09, 0.03], [0.40, 0.0, 0.09, 0.0], [0.41, 0.0, 0.17, 0.0], [0.395, 0.0, 0.07, 0.0],
	[0.39, 0.02, 0.06, 0.0],
]

const SHADERS := [
# 0 Flammenbaender, die die Fahne hinaufziehen
"""float f = noise(vec3(p.x * 30.0, p.y * 38.0 - TIME * 1.6, p.z * 26.0 + TIME * 2.4));
float h = clamp(f * 1.5 - 0.25 + p.y * 3.0 + pulse * 0.4, 0.0, 1.0);
vec3 c = mix(vec3(0.55, 0.02, 0.02), base.rgb, smoothstep(0.1, 0.5, h));
c = mix(c, vec3(1.0, 0.92, 0.35), smoothstep(0.6, 0.95, h));
ALBEDO = c; EMISSION = c * (0.35 + h * 0.8); ROUGHNESS = 0.5;""",
# 1 Leuchtpunkte, die wie bei einem Tiefseetier nacheinander aufblinken
"""vec2 g = vec2(p.z * 62.0, atan(p.y, p.x) * 2.2);
vec2 id = floor(g); vec2 q = fract(g) - 0.5;
float r = hash(vec3(id, 1.0));
float blink = pow(max(0.0, sin(TIME * 2.2 + id.x * 0.7 + r * 2.0)), 6.0);
float dot_ = step(length(q), 0.16 + 0.12 * r) * step(0.45, r);
ALBEDO = mix(base.rgb * (0.75 + 0.35 * noise(p * 70.0)), vec3(0.45, 1.0, 0.95), dot_);
EMISSION = vec3(0.2, 1.0, 0.9) * dot_ * (blink * 1.6 + pulse); ROUGHNESS = 0.25;""",
# 2 Eisfacetten mit funkelnden Lichtpunkten
"""vec3 cell = floor(p * 70.0);
float facet = hash(cell);
float spark = step(0.93, hash(floor(p * 170.0))) * pow(max(0.0, sin(TIME * 5.0 + hash(floor(p * 170.0) + 2.0) * 40.0)), 10.0);
float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
ALBEDO = mix(base.rgb, vec3(0.95, 0.99, 1.0), facet * 0.45 + rim * 0.5);
EMISSION = base.rgb * (rim * 0.6 + pulse * 0.5) + vec3(spark * 2.0);
METALLIC = 0.45; ROUGHNESS = 0.07;""",
# 3 Atmende Risse, aus denen das Mark leuchtet
"""float n = noise(p * 42.0) * 0.7 + noise(p * 95.0) * 0.3;
float crack = 1.0 - smoothstep(0.012, 0.04, abs(n - 0.5));
float breath = 0.5 + 0.5 * sin(TIME * 1.8 - p.z * 14.0);
ALBEDO = mix(base.rgb * (0.82 + 0.25 * noise(p * 160.0)), vec3(0.15, 0.3, 0.12), crack);
EMISSION = vec3(0.35, 1.0, 0.45) * crack * (breath * 0.9 + pulse * 1.5); ROUGHNESS = 0.75;""",
# 4 Sechseckwaben, die sich einzeln mit Honig fuellen
"""vec2 g = vec2(p.z, p.y) * 85.0;
vec2 s = vec2(1.0, 1.732);
vec2 a = mod(g, s) - s * 0.5; vec2 b = mod(g - s * 0.5, s) - s * 0.5;
vec2 q = dot(a, a) < dot(b, b) ? a : b;
vec2 id = g - q;
float edge = max(abs(q.x), dot(abs(q), vec2(0.5, 0.866)));
float fill = 0.5 + 0.5 * sin(TIME * 1.3 + hash(vec3(floor(id * 2.0), 0.0)) * 6.28);
float honey = step(q.y, fill - 0.5) * step(edge, 0.4);
vec3 c = mix(base.rgb * 0.55, vec3(1.0, 0.83, 0.2), honey);
c = mix(c, vec3(0.25, 0.14, 0.02), step(0.41, edge));
ALBEDO = c; EMISSION = vec3(1.0, 0.6, 0.05) * honey * (0.45 + pulse); ROUGHNESS = 0.15; METALLIC = 0.2;""",
# 5 Schillernder Chitinpanzer, Farbe haengt vom Blickwinkel ab
"""float v = abs(dot(NORMAL, VIEW));
float shift = v * 1.6 + p.z * 4.0 + noise(p * 24.0) * 0.5 + TIME * 0.15;
vec3 iris = 0.5 + 0.5 * cos(6.283 * (shift + vec3(0.0, 0.33, 0.67)));
vec3 c = mix(base.rgb, iris, 0.35 + 0.4 * (1.0 - v));
ALBEDO = c; EMISSION = c * (0.1 + pulse * 0.6); METALLIC = 0.6; ROUGHNESS = 0.18;""",
# 6 Augenflecken und Adern auf den Fluegeln, die Ringe wandern nach aussen
"""vec2 q = vec2(-p.z, abs(p.y));
float d = min(length(q - vec2(0.150, 0.062)), length(q - vec2(0.118, 0.032)) * 1.5);
float ring = step(0.5, fract(d * 75.0 - TIME * 0.9)) * step(d, 0.034);
float vein = step(abs(fract(atan(q.y - 0.008, q.x - 0.07) * 4.2) - 0.5), 0.07);
vec3 c = mix(base.rgb, vec3(1.0, 0.78, 0.15), smoothstep(0.03, 0.09, q.y));
c = mix(c, vec3(0.06, 0.02, 0.05), max(ring, vein));
c = mix(c, vec3(1.0), step(d, 0.007));
ALBEDO = c; EMISSION = c * (0.22 + pulse * 0.7); ROUGHNESS = 0.5;""",
# 7 Gifttropfen, die in Bahnen nach unten rinnen
"""float lane = floor(p.z * 110.0);
float speed = 0.35 + hash(vec3(lane, 3.0, 1.0)) * 0.6;
float fall = fract(p.y * 16.0 + TIME * speed * 1.6 + hash(vec3(lane, 0.0, 0.0)));
float drop = pow(fall, 5.0) * step(abs(fract(p.z * 110.0) - 0.5), 0.34);
ALBEDO = mix(base.rgb * 0.35, vec3(0.85, 1.0, 0.3), clamp(drop * 1.4, 0.0, 1.0));
EMISSION = base.rgb * (drop * 1.5 + 0.18 + pulse * 1.2); ROUGHNESS = 0.15;""",
# 8 Kaese mit Blasen, die wachsen und platzen
"""vec2 g = vec2(p.z, p.y) * 62.0;
vec2 id = floor(g); vec2 q = fract(g) - 0.5;
float r = hash(vec3(id, 4.0));
float life = fract(TIME * (0.25 + r * 0.4) + r * 7.0);
float size = 0.42 * life;
float d = length(q - (vec2(hash(vec3(id, 1.0)), hash(vec3(id, 2.0))) - 0.5) * 0.25);
float bubble = smoothstep(size, size - 0.08, d) * step(life, 0.88);
float rim = bubble * smoothstep(size - 0.18, size - 0.05, d);
vec3 c = base.rgb * (0.92 + 0.15 * noise(p * 90.0));
c = mix(c, vec3(1.0, 0.93, 0.6), bubble);
c = mix(c, vec3(0.75, 0.33, 0.05), rim);
ALBEDO = c; EMISSION = c * (0.16 + pulse * 0.4); ROUGHNESS = 0.45;""",
# 9 Drehende Wendelstreifen der Zuckerstange
"""float a = atan(p.y - (p.z < -0.29 ? -0.048 : 0.0), p.x) / 6.283;
float s = fract(a * 2.0 - p.z * 17.0 + p.y * 9.0 - TIME * 0.6);
vec3 c = s < 0.45 ? vec3(0.9, 0.05, 0.14) : base.rgb;
if (s > 0.62 && s < 0.72) c = vec3(0.9, 0.05, 0.14);
ALBEDO = c; EMISSION = c * (0.18 + pulse * 0.7); ROUGHNESS = 0.08; METALLIC = 0.05;""",
# 10 Dampfschwaden ziehen ueber die helle Krume
"""float crumbs = step(0.62, noise(p * 190.0));
float steam = smoothstep(0.55, 0.8, noise(vec3(p.x * 30.0, p.y * 45.0 - TIME * 1.4, p.z * 30.0 + sin(TIME + p.y * 80.0) * 0.4)));
ALBEDO = mix(base.rgb, base.rgb * 0.72, crumbs) + vec3(steam * 0.3);
EMISSION = vec3(1.0, 0.55, 0.15) * (0.12 + 0.08 * sin(TIME * 2.0) + pulse * 0.6) + vec3(steam * 0.35);
ROUGHNESS = 0.9;""",
# 11 Saftiges Fruchtfleisch, das beim Schlag wackelt
"""//full
void vertex() {
	p = VERTEX;
	VERTEX.x += sin(VERTEX.z * 48.0 + TIME * 9.0) * pulse * 0.012;
	VERTEX.y += sin(VERTEX.z * 30.0 - TIME * 3.0) * (0.0018 + pulse * 0.008);
}
void fragment() {
	float juice = noise(vec3(p.x * 60.0, p.y * 60.0, p.z * 40.0 + TIME * 0.8));
	float gloss = smoothstep(0.68, 0.8, juice);
	vec3 c = mix(base.rgb * 0.82, base.rgb * 1.15, noise(p * 110.0));
	ALBEDO = c + vec3(gloss * 0.45);
	EMISSION = c * 0.2 + vec3(gloss * 0.4);
	ROUGHNESS = 0.12;
}""",
# 12 Schmelznasen, die von oben herunterwachsen und abreissen
"""float col = floor(p.z * 58.0);
float r = hash(vec3(col, 5.0, 2.0));
float len = fract(TIME * (0.12 + r * 0.22) + r) * 0.085;
float x = abs(fract(p.z * 58.0) - 0.5);
float drip = step(0.05 - len, p.y) * step(x, 0.36 - 0.1 * step(p.y, 0.05 - len + 0.008));
drip = max(drip, step(0.04, p.y));
vec3 c = mix(base.rgb, vec3(1.0, 0.82, 0.9), drip);
ALBEDO = c; EMISSION = c * (0.14 + pulse * 0.5); ROUGHNESS = 0.08;""",
# 13 Glut an der Schneide, die nach dem Schlag aufflammt und abkuehlt
"""float edge = smoothstep(-0.05, -0.084, p.y);
float fleck = step(0.8, noise(vec3(p.x * 90.0, p.y * 90.0 + TIME * 0.6, p.z * 90.0 - TIME * 1.2)));
float heat = clamp(edge * (0.65 + 0.35 * sin(TIME * 2.6 + p.z * 40.0)) + pulse * edge, 0.0, 1.5);
vec3 hot = mix(vec3(0.8, 0.06, 0.0), vec3(1.0, 0.7, 0.2), clamp(heat - 0.3, 0.0, 1.0));
ALBEDO = mix(base.rgb, hot, clamp(heat, 0.0, 1.0));
EMISSION = hot * heat * 1.3 + vec3(1.0, 0.3, 0.02) * fleck * (0.5 + pulse);
METALLIC = 0.7; ROUGHNESS = 0.35;""",
# 14 Holzmaserung mit Jahresringen, die langsam wandern
"""vec2 q = vec2(p.y + 0.11, p.z * 0.32 + 0.02);
float d = length(q) * 140.0 + noise(p * vec3(60.0, 60.0, 18.0)) * 2.6 - TIME * 0.35;
float ring = smoothstep(0.62, 0.9, fract(d));
float pore = step(0.83, noise(p * vec3(220.0, 220.0, 60.0)));
vec3 c = mix(base.rgb, base.rgb * 0.45, ring);
c = mix(c, base.rgb * 0.3, pore);
ALBEDO = c; EMISSION = c * (0.06 + pulse * 0.25); ROUGHNESS = 0.55;""",
# 15 Anlassfarben, die mit der Hitze ueber den Stahl laufen
"""float heat = clamp(-p.z * 2.2 - 0.15 + 0.12 * sin(TIME * 1.1) + pulse * 0.55 + noise(p * 45.0) * 0.18, 0.0, 1.0);
vec3 c = mix(vec3(0.12, 0.16, 0.45), vec3(0.45, 0.1, 0.35), smoothstep(0.1, 0.35, heat));
c = mix(c, base.rgb, smoothstep(0.35, 0.65, heat));
c = mix(c, vec3(1.0, 0.95, 0.6), smoothstep(0.7, 1.0, heat));
ALBEDO = c; EMISSION = c * smoothstep(0.25, 0.9, heat) * 1.3; METALLIC = 0.6; ROUGHNESS = 0.3;""",
# 16 Farben, die ineinander verlaufen
"""vec3 q = p * 26.0;
q += vec3(noise(q + vec3(TIME * 0.35)), noise(q + vec3(5.2, TIME * 0.3, 1.3)), noise(q + vec3(TIME * 0.25, 2.8, 4.1))) * 2.4;
float a = noise(q); float b = noise(q + 11.0);
vec3 c = base.rgb;
c = mix(c, vec3(1.0, 0.2, 0.55), step(0.52, a));
c = mix(c, vec3(1.0, 0.83, 0.1), step(0.6, b));
c = mix(c, vec3(0.45, 0.9, 0.2), step(0.68, noise(q * 1.3 + 23.0)));
ALBEDO = c; EMISSION = c * (0.22 + pulse * 0.6); ROUGHNESS = 0.2;""",
# 17 Runen, die den Schaft entlang wandern
"""float z = p.z * 62.0 + TIME * 1.4;
float a = (abs(p.x) > abs(p.y) ? p.y : p.x) * 190.0 + 2.5;
vec2 cell = vec2(floor(z), floor(a));
vec2 bit = floor(vec2(fract(z) * 4.0, a));
float glyph = step(0.0, a) * step(a, 5.0) * step(bit.x, 2.5) * step(0.45, hash(vec3(cell.x, bit.x, bit.y)));
ALBEDO = mix(base.rgb * 0.12, base.rgb, glyph);
EMISSION = base.rgb * glyph * (0.9 + pulse * 1.5) + base.rgb * 0.04;
METALLIC = 0.4; ROUGHNESS = 0.3;""",
# 18 Stehende Welle auf den Zinken, nach dem Schlag mit grossem Ausschlag
"""float amp = sin(TIME * 7.0) * (0.0045 + pulse * 0.006);
float y = abs(p.y) - 0.036;
float l1 = 1.0 - smoothstep(0.0008, 0.0022, abs(y - sin(p.z * 95.0) * amp));
float l2 = 1.0 - smoothstep(0.0008, 0.0022, abs(y + sin(p.z * 95.0) * amp));
float node = step(abs(sin(p.z * 95.0)), 0.12);
float w = clamp(l1 + l2, 0.0, 1.0);
vec3 c = mix(vec3(0.55, 0.58, 0.7), base.rgb, w);
ALBEDO = mix(c, vec3(1.0), node); EMISSION = base.rgb * w * 1.4 + vec3(node * 0.5);
METALLIC = 0.8; ROUGHNESS = 0.15;""",
# 19 Ein schmaler Glanzstreifen wischt alle zwei Sekunden ueber die Klinge
"""float t = fract(TIME * 0.45);
float band = p.z + p.y * 1.6 + 0.48 - t * 0.72;
float shine = smoothstep(0.028, 0.0, abs(band)) + smoothstep(0.006, 0.0, abs(band - 0.042));
float brushed = noise(vec3(p.x * 200.0, p.y * 420.0, p.z * 14.0));
ALBEDO = base.rgb * (0.75 + brushed * 0.3) + vec3(shine);
EMISSION = vec3(shine) * (1.1 + pulse) + base.rgb * pulse * 0.3;
METALLIC = 0.85; ROUGHNESS = 0.14;""",
# 20 Die Tag-Nacht-Grenze des Mondes wandert ueber Sichel und Krater
"""float phase = sin(TIME * 0.7) * 0.14;
float lit = smoothstep(-0.02, 0.02, (-p.z - 0.235) - phase + p.y * 0.25 + 0.05);
float crater = smoothstep(0.62, 0.7, noise(p * 75.0));
vec3 day = base.rgb * (1.0 - crater * 0.35);
ALBEDO = mix(vec3(0.07, 0.08, 0.2), day, lit);
EMISSION = day * lit * (0.6 + pulse * 0.7) + vec3(0.1, 0.12, 0.35) * (1.0 - lit) * 0.4;
METALLIC = 0.3; ROUGHNESS = 0.35;""",
# 21 Ueberlappende Schuppen, ueber die eine Welle laeuft
"""vec2 g = vec2(p.z * 90.0, (abs(p.x) + p.y) * 105.0);
g.y += mod(floor(g.x), 2.0) * 0.5;
vec2 q = fract(g) - vec2(0.0, 0.5);
float d = length(q * vec2(0.9, 1.2));
float scale = smoothstep(0.55, 0.75, d);
float wave = pow(max(0.0, sin(p.z * 34.0 + TIME * 4.5)), 4.0);
vec3 c = mix(base.rgb * (0.7 + 0.5 * d), vec3(0.04, 0.16, 0.1), scale);
ALBEDO = mix(c, vec3(1.0, 0.85, 0.3), wave * (1.0 - scale) * 0.7);
EMISSION = vec3(0.7, 1.0, 0.25) * wave * (1.0 - scale) * (0.4 + pulse); METALLIC = 0.4; ROUGHNESS = 0.3;""",
# 22 Zuckende Lichtboegen
"""float t = floor(TIME * 14.0);
float n = noise(vec3(p.z * 40.0, t * 3.7, p.x * 20.0)) - 0.5;
float m = noise(vec3(p.z * 70.0 + 9.0, t * 5.1, 2.0)) - 0.5;
float arc_ = 1.0 - smoothstep(0.001, 0.005, abs(fract(p.y * 17.0 + 0.5) - 0.5 + n * 0.5) * 0.06);
float thin = 1.0 - smoothstep(0.001, 0.003, abs(fract(p.y * 17.0 + 0.5) - 0.5 - m * 0.7) * 0.06);
float z = clamp(arc_ + thin * 0.7, 0.0, 1.0);
ALBEDO = mix(base.rgb * 0.45, vec3(0.9, 0.97, 1.0), z);
EMISSION = vec3(0.45, 0.75, 1.0) * z * (1.4 + pulse) + base.rgb * (0.2 + pulse * 0.6);
METALLIC = 0.4; ROUGHNESS = 0.25;""",
# 23 Drehendes Sonnenzeichen mit Strahlen
"""vec2 q = vec2(-p.z - 0.095, p.y);
float r = length(q);
float a = atan(q.y, q.x) + TIME * 0.8;
float rays = step(0.5, fract(a * 8.0 / 6.283)) * step(0.015, r) * step(r, 0.027);
float rings = step(abs(r - 0.011), 0.0022) + step(r, 0.0045);
float other = step(0.035, r) * pow(max(0.0, sin(r * 120.0 - TIME * 4.0)), 8.0);
float g = clamp(rays + rings, 0.0, 1.0);
ALBEDO = mix(base.rgb * 0.6, vec3(1.0, 0.96, 0.6), g + other);
EMISSION = base.rgb * (g * 1.3 + other + 0.15 + pulse * 0.8); METALLIC = 0.55; ROUGHNESS = 0.3;""",
# 24 Jede Kristallflaeche bricht das Licht in einer eigenen, wechselnden Farbe
"""vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
float facet = hash(floor(n * 3.0 + 0.5) + floor(p * 16.0));
float v = dot(NORMAL, VIEW);
vec3 tint = 0.5 + 0.5 * cos(6.283 * (facet + v * 0.8 + TIME * 0.12 + vec3(0.0, 0.35, 0.65)));
vec3 c = mix(base.rgb, tint, 0.42);
float glint = pow(max(0.0, sin(facet * 40.0 + TIME * 2.5)), 24.0);
ALBEDO = c; EMISSION = c * (0.3 + pulse) + vec3(glint * 0.9); METALLIC = 0.5; ROUGHNESS = 0.05;""",
]
const SHADERS2 := {}


static func _at(y: float, z: float) -> Vector3:
	return Vector3(0.0, z, -y)


static func setup(d: Driver, n: int) -> void:
	var blade: Array = BLADES[n]
	d.tip = _at(blade[0], blade[1])
	d.hilt = _at(blade[2], blade[3])
	var w: Node3D = d.nodes.Waffe
	match n:
		0: Kit.particles(w, _at(0.23, 0.02), {"amount": 14, "lifetime": 0.8, "color": Color(1, 0.75, 0.2),
				"color_end": Color(1, 0.15, 0.0, 0.0), "dir": Vector3.UP, "speed": [0.03, 0.09], "spread": 25.0,
				"box": Vector3(0.004, 0.02, 0.15), "add": true, "mesh": Kit.box(Vector3.ONE * 0.007)})
		1: Kit.particles(w, _at(0.18, 0.02), {"amount": 6, "lifetime": 1.4, "color": Color(0.6, 1, 0.95, 0.7),
				"dir": Vector3.UP, "speed": [0.02, 0.045], "box": Vector3(0.01, 0.01, 0.1), "shrink": false,
				"mesh": Kit.ball(0.005)})
		2: Kit.particles(w, _at(0.2, -0.015), {"amount": 16, "lifetime": 1.1, "color": Color(0.85, 0.95, 1, 0.55),
				"dir": Vector3.DOWN, "speed": [0.01, 0.035], "spread": 35.0, "box": Vector3(0.01, 0.01, 0.16),
				"mesh": Kit.box(Vector3.ONE * 0.005)})
		7: Kit.particles(d.nodes.T_sting, _at(0.127, -0.05), {"amount": 3, "lifetime": 0.6,
				"color": Color(0.65, 1, 0.15), "dir": Vector3.DOWN, "speed": [0.0, 0.01], "spread": 2.0,
				"gravity": Vector3(0, -0.35, 0), "mesh": Kit.ball(0.0065)})
		12: Kit.particles(w, _at(0.2, -0.045), {"amount": 4, "lifetime": 0.7, "color": Color(1, 0.4, 0.68),
				"dir": Vector3.DOWN, "speed": [0.0, 0.008], "spread": 3.0, "gravity": Vector3(0, -0.3, 0),
				"box": Vector3(0.004, 0.001, 0.09), "mesh": Kit.ball(0.0065)})
		13: Kit.particles(w, _at(0.2, 0.06), {"amount": 7, "lifetime": 1.3, "color": Color(0.8, 0.78, 0.76, 0.28),
				"dir": Vector3.UP, "speed": [0.035, 0.06], "spread": 12.0, "box": Vector3(0.004, 0.004, 0.09),
				"mesh": Kit.ball(0.011), "size": [0.6, 1.4], "shrink": false})
		15: Kit.particles(w, _at(0.25, 0.035), {"amount": 5, "lifetime": 0.45, "color": Color(1, 0.9, 0.45),
				"color_end": Color(1, 0.3, 0.0, 0.0), "dir": Vector3.UP, "speed": [0.08, 0.18], "spread": 55.0,
				"gravity": Vector3(0, -0.5, 0), "add": true, "mesh": Kit.box(Vector3.ONE * 0.0045),
				"explosiveness": 0.5})
		20: Kit.particles(w, _at(0.23, 0.055), {"amount": 8, "lifetime": 1.6, "color": Color(1, 0.97, 0.7),
				"speed": [0.004, 0.012], "spread": 180.0, "box": Vector3(0.01, 0.08, 0.1), "add": true,
				"mesh": Kit.box(Vector3.ONE * 0.0045)})
		23: Kit.particles(w, _at(0.095, 0.0), {"amount": 8, "lifetime": 0.9, "color": Color(1, 0.8, 0.25, 0.8),
				"speed": [0.03, 0.05], "spread": 180.0, "add": true, "mesh": Kit.box(Vector3.ONE * 0.005)})


static func tick(d: Driver, n: int, delta: float) -> void:
	var t := d.t
	match n:
		1:
			_turn(d, "T_curl", Vector3.RIGHT, sin(t * 2.1) * 0.28 + sin(t * 5.0) * d.pulse * 0.5)
		4:
			var flap := sin(t * 55.0) * 0.55
			_turn(d, "T_wing_l", Vector3.FORWARD, -flap - 0.15)
			_turn(d, "T_wing_r", Vector3.FORWARD, flap + 0.15)
		6:
			# Zwei gemaechliche Schlaege, dann kurz still.
			var flap := (0.5 + 0.5 * sin(t * 7.0)) * (0.55 + 0.45 * smoothstep(-0.2, 0.6, sin(t * 0.9)))
			_turn(d, "T_wing_up", Vector3.FORWARD, flap * 1.0 - 0.15)
			_turn(d, "T_wing_down", Vector3.FORWARD, -flap * 1.0 + 0.15)
		7:
			var twitch := pow(maxf(0.0, sin(t * 1.3)), 24.0)
			_turn(d, "T_sting", Vector3.RIGHT, sin(t * 2.4) * 0.07 - (twitch + d.pulse) * 0.4)
		8:
			d.vars.spin = d.vars.get("spin", 0.0) + delta * (2.2 + d.pulse * 30.0)
			_turn(d, "T_disc", Vector3.RIGHT, -d.vars.spin)
		18:
			var shake := sin(t * 60.0) * (0.008 + d.pulse * 0.09)
			_turn(d, "T_prong_up", Vector3.RIGHT, shake)
			_turn(d, "T_prong_down", Vector3.RIGHT, -shake)
			var orb: Node3D = d.nodes.T_orb
			orb.position = (d.rest.T_orb as Transform3D).origin + Vector3(0, 0, sin(t * 3.0) * 0.045)
			orb.scale = Vector3.ONE * (1.0 + 0.25 * sin(t * 14.0) + d.pulse * 0.6)
		20:
			_turn(d, "T_star", Vector3.RIGHT, t * 1.6)
			var star: Node3D = d.nodes.T_star
			star.position = (d.rest.T_star as Transform3D).origin + Vector3(0, sin(t * 2.0) * 0.008, sin(t * 0.9) * 0.02)
		23:
			_turn(d, "T_tassel", Vector3.RIGHT, sin(t * 2.8) * 0.3 + sin(t * 17.0) * d.pulse * 0.4)
		24:
			for i in 3:
				var name := "T_shard%d" % i
				_turn(d, name, Vector3.FORWARD, t * 1.4 + d.pulse * 2.0)
				var shard: Node3D = d.nodes[name]
				shard.position = (d.rest[name] as Transform3D).origin + Vector3(0, 0, sin(t * 2.2 + i * 2.1) * 0.05)


static func _turn(d: Driver, name: String, axis: Vector3, angle: float) -> void:
	var node: Node3D = d.nodes[name]
	node.basis = (d.rest[name] as Transform3D).basis * Basis(axis, angle)


# ------------------------------------------------------------ Schlagspuren

## Neues Stueck Spur: Mesh an pos (Raum von parent), Material zum Ausblenden.
static func _bit(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, add := false) -> Array:
	var material := Kit.mat(color, add)
	var node := Kit.add(parent, mesh, material, pos)
	return [node, material]


## Bewegt ein Stueck ueber time Sekunden: step(k) mit k = 0..1, am Ende ausgeblendet und entfernt.
static func _run(bit: Array, time: float, step: Callable) -> void:
	var node: Node3D = bit[0]
	var material: StandardMaterial3D = bit[1]
	var alpha := material.albedo_color.a
	step.call(0.0)
	var tween := node.create_tween()
	tween.tween_method(func(k: float):
		step.call(k)
		material.albedo_color.a = alpha * (1.0 - k * k * k), 0.0, 1.0, time)
	tween.tween_callback(node.queue_free)


## Basis, deren Y-Achse entlang dir zeigt.
static func _along(dir: Vector3) -> Basis:
	var up := dir.normalized() if dir.length_squared() > 0.0000001 else Vector3.UP
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(side, up, side.cross(up))


static func _random() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))


static func _mesh_from(points: PackedVector3Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func swing(d: Driver, n: int, parent: Node3D, tip: Vector3, hilt: Vector3, _delta: float) -> void:
	var last: Dictionary = d.vars.get("last", {})
	if last.get("shot", -1) != d.shots:
		last = {"shot": d.shots, "tip": tip, "hilt": hilt, "i": 0}
	var i: int = last.i
	var prev: Vector3 = last.tip
	var prev_hilt: Vector3 = last.hilt
	d.vars.last = {"shot": d.shots, "tip": tip, "hilt": hilt, "i": i + 1}
	# Alle Groessen in Modellmassen: in der Ich-Ansicht ist u 0.4, in der Vorschau 1.
	var u := tip.distance_to(hilt) / maxf(d.tip.distance_to(d.hilt), 0.01)
	var move := tip - prev
	var dir := (tip - hilt).normalized()
	var ahead := move.normalized() if move.length() > 0.001 * u else dir
	var somewhere := hilt.lerp(tip, randf_range(0.35, 1.0))

	match n:
		0:  # Glut, die flackernd aufsteigt
			for k in 2:
				var from := hilt.lerp(tip, randf_range(0.3, 1.05))
				var bit := _bit(parent, Kit.cone(0.009 * u, 0.0, 0.03 * u, 4),
						Color(1.0, randf_range(0.35, 0.9), 0.1), from, true)
				var sway := randf() * TAU
				_run(bit, randf_range(0.25, 0.38), func(k_: float):
					bit[0].position = from + Vector3(sin(sway + k_ * 9.0) * 0.015, k_ * 0.11, 0) * u
					bit[0].scale = Vector3.ONE * (1.0 - k_ * 0.6))
		1:  # Tintenwolken, die aufquellen
			if i % 2 == 0:
				var from := prev.lerp(tip, randf())
				var bit := _bit(parent, Kit.ball(0.02 * u, 7), Color(0.14, 0.03, 0.22, 0.8), from)
				var squash := _random() * 0.4
				_run(bit, 0.36, func(k_: float):
					bit[0].scale = (Vector3.ONE + squash * k_) * (0.3 + sqrt(k_) * 1.2)
					bit[0].position = from - Vector3(0, k_ * k_ * 0.02, 0) * u)
		2:  # Schneeflocken mit sechs Armen, die sich langsam drehen und sinken
			var from := somewhere + _random() * 0.02 * u
			var flake := Kit.mat(Color(0.85, 0.96, 1.0), true)
			var node := Node3D.new()
			node.position = from
			parent.add_child(node)
			for arm in 3:
				Kit.add(node, Kit.box(Vector3(0.032, 0.0035, 0.0035) * u), flake).rotation.z = arm * PI / 3.0
			var spin := randf_range(-5.0, 5.0)
			_run([node, flake], 0.38, func(k_: float):
				node.rotation.z = spin * k_
				node.position = from + Vector3(0, -0.05, 0) * k_ * u
				node.scale = Vector3.ONE * sin(minf(1.0, k_ * 2.0) * PI * 0.5))
		3:  # Knochensplitter, die wegfliegen und fallen
			var from := somewhere
			var bit := _bit(parent, Kit.cone(0.0045 * u, 0.0045 * u, 0.022 * u, 4), Color(0.93, 0.88, 0.72), from)
			for end in [-1.0, 1.0]:
				Kit.add(bit[0], Kit.ball(0.0062 * u, 5), bit[1], Vector3(0, end * 0.012 * u, 0))
			var velocity := (ahead * 0.12 + _random() * 0.08) * u
			var spin := _random() * 14.0
			_run(bit, 0.38, func(k_: float):
				bit[0].position = from + velocity * k_ + Vector3(0, -0.14, 0) * k_ * k_ * u
				bit[0].rotation = spin * k_)
		4:  # Waben, die stehen bleiben und zusammenschrumpfen
			if i % 2 == 0:
				var bit := _bit(parent, Kit.torus(0.017 * u, 0.024 * u, 6), Color(1.0, 0.72, 0.1), tip - dir * randf() * 0.05 * u)
				bit[0].rotation = Vector3(PI / 2, randf() * TAU, 0)
				var at: Vector3 = bit[0].position
				_run(bit, 0.34, func(k_: float):
					bit[0].position = at
					bit[0].scale = Vector3.ONE * (1.4 - k_ * 1.35))
		5:  # Zwei duenne Schnittlinien, die auseinandergleiten
			if move.length() > 0.002 * u:
				var across := ahead.cross(Vector3.BACK).normalized()
				for side in [-1.0, 1.0]:
					var from: Vector3 = (prev + tip) * 0.5 + across * side * 0.014 * u
					var bit := _bit(parent, Kit.cone(0.0038 * u, 0.0038 * u, move.length() * 1.08, 4),
							Color(0.75, 1.0, 0.3), from, true)
					bit[0].basis = _along(move)
					_run(bit, 0.24, func(k_: float):
						bit[0].position = from + across * side * k_ * 0.04 * u)
		6:  # Kleine Schmetterlinge, die davonflattern
			if i % 2 == 0:
				var from := somewhere
				var color: Color = [Color(1.0, 0.55, 0.1), Color(1.0, 0.8, 0.2), Color(1.0, 0.4, 0.6)][randi() % 3]
				var material := Kit.mat(color)
				var node := Node3D.new()
				node.position = from
				parent.add_child(node)
				var wings: Array[Node3D] = []
				for side in [-1.0, 1.0]:
					var hinge := Node3D.new()
					node.add_child(hinge)
					var mesh := _mesh_from(PackedVector3Array([Vector3.ZERO, Vector3(side * 0.022, 0.016, 0) * u,
							Vector3(side * 0.018, -0.002, 0) * u, Vector3.ZERO, Vector3(side * 0.016, -0.004, 0) * u,
							Vector3(side * 0.01, -0.015, 0) * u]))
					Kit.add(hinge, mesh, material)
					wings.append(hinge)
				var sway := randf() * TAU
				_run([node, material], 0.39, func(k_: float):
					node.position = from + Vector3(sin(sway + k_ * 11.0) * 0.025, k_ * 0.08, 0) * u
					wings[0].rotation.y = sin(k_ * 40.0) * 1.1
					wings[1].rotation.y = -sin(k_ * 40.0) * 1.1)
		7:  # Gifttropfen, die sich beim Fallen lang ziehen und unten zerplatschen
			var from := prev.lerp(tip, randf())
			var bit := _bit(parent, Kit.ball(0.009 * u, 6), Color(0.6, 1.0, 0.1), from)
			_run(bit, 0.36, func(k_: float):
				var fall := minf(k_ / 0.75, 1.0)
				bit[0].position = from + Vector3(0, -0.13 * fall * fall, 0) * u
				bit[0].scale = Vector3(1.0 - fall * 0.4, 1.0 + fall * 1.6, 1.0 - fall * 0.4) if k_ < 0.75 \
						else Vector3(2.4, 0.25, 2.4))
		8:  # Salamischeiben, die sich im Flug ueberschlagen
			if i % 2 == 0:
				var from := tip
				var bit := _bit(parent, Kit.cone(0.02 * u, 0.02 * u, 0.005 * u, 9), Color(0.75, 0.12, 0.08), from)
				Kit.add(bit[0], Kit.cone(0.015 * u, 0.015 * u, 0.0065 * u, 9), bit[1])
				for spot in 3:
					Kit.add(bit[0], Kit.ball(0.0038 * u, 4), Kit.mat(Color(0.95, 0.75, 0.55)),
							Vector3(cos(spot * 2.1), 0.3, sin(spot * 2.1)) * 0.009 * u)
				var velocity := (ahead * 0.07 + Vector3(randf_range(-0.04, 0.04), 0.14, 0)) * u
				_run(bit, 0.39, func(k_: float):
					bit[0].position = from + velocity * k_ + Vector3(0, -0.18, 0) * k_ * k_ * u
					bit[0].rotation = Vector3(1.2 + k_ * 13.0, 0, 0.3))
		9:  # Bunte Zuckerstreusel, die rundum platzen
			var from := prev.lerp(tip, randf())
			for k in 3:
				var color: Color = [Color(1, 0.2, 0.4), Color(0.2, 0.9, 0.5), Color(0.3, 0.6, 1.0), Color(1, 0.85, 0.2),
						Color.WHITE][randi() % 5]
				var out := _random().normalized()
				var bit := _bit(parent, Kit.cone(0.0038 * u, 0.0038 * u, 0.018 * u, 5), color, from)
				bit[0].basis = _along(_random())
				_run(bit, 0.3, func(k_: float):
					bit[0].position = from + out * (1.0 - pow(1.0 - k_, 3.0)) * 0.07 * u)
		10:  # Kruemel, die fallen und zweimal hochhuepfen
			for k in 2:
				var from := somewhere
				var bit := _bit(parent, Kit.box(Vector3.ONE * randf_range(0.006, 0.014) * u),
						Color(0.82, 0.55, 0.2).lerp(Color(1.0, 0.88, 0.6), randf()), from)
				var drift := Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.03, 0.03)) * u
				var spin := _random() * 9.0
				_run(bit, 0.39, func(k_: float):
					var hop := absf(cos(k_ * PI * 2.5)) * (1.0 - k_)
					bit[0].position = from + drift * k_ + Vector3(0, (hop - 1.0) * 0.09, 0) * u
					bit[0].rotation = spin * k_)
		11:  # Faecher aus Kernen mit Saftstrichen
			if i % 3 == 0:
				var from := tip
				var across := ahead.cross(Vector3.BACK).normalized()
				for k in 5:
					var out := ahead.rotated(Vector3.BACK, (k - 2) * 0.45)
					var juice := _bit(parent, Kit.cone(0.0035 * u, 0.0, 0.03 * u, 4), Color(1.0, 0.18, 0.25, 0.8), from)
					juice[0].basis = _along(-out)
					_run(juice, 0.22, func(k_: float):
						juice[0].position = from + out * k_ * 0.05 * u
						juice[0].scale = Vector3(1, 1.0 + k_ * 1.4, 1))
					var seed_ := _bit(parent, Kit.ball(0.0055 * u, 5), Color(0.08, 0.05, 0.03), from)
					seed_[0].basis = _along(out + across * 0.01)
					_run(seed_, 0.3, func(k_: float):
						seed_[0].position = from + out * (0.02 + k_ * 0.08) * u
						seed_[0].scale = Vector3(0.7, 1.5, 0.7))
		12:  # Sprudelblasen, die aufsteigen und platzen
			var from := somewhere + _random() * 0.015 * u
			var size := randf_range(0.006, 0.014) * u
			var bit := _bit(parent, Kit.torus(size * 0.75, size, 9), Color(1.0, 0.75, 0.88), from)
			bit[0].rotation.x = PI / 2
			var shine := Kit.add(bit[0], Kit.ball(size * 0.22, 4), bit[1], Vector3(-size * 0.4, 0, -size * 0.35))
			_run(bit, randf_range(0.24, 0.38), func(k_: float):
				bit[0].position = from + Vector3(sin(k_ * 14.0) * 0.006, k_ * 0.07, 0) * u
				bit[0].scale = Vector3.ONE * (2.0 if k_ > 0.9 else 1.0)
				shine.visible = k_ <= 0.9)
		13:  # Rauchballen vom Grill, die wachsen und aufsteigen
			if i % 2 == 0:
				var from := prev.lerp(tip, 0.6)
				var grey := randf_range(0.45, 0.75)
				var bit := _bit(parent, Kit.ball(0.017 * u, 6), Color(grey, grey * 0.97, grey * 0.94, 0.4), from)
				_run(bit, 0.39, func(k_: float):
					bit[0].position = from + Vector3(0, k_ * 0.07, 0) * u
					bit[0].scale = Vector3.ONE * (0.5 + k_ * 1.5))
				var ember := _bit(parent, Kit.ball(0.007 * u, 4), Color(1.0, 0.4, 0.05), from, true)
				_run(ember, 0.16, func(k_: float): ember[0].scale = Vector3.ONE * (1.0 + k_))
		14:  # Hobelspaene: eingerollte Locken, die taumelnd sinken
			if i % 2 == 0:
				var from := somewhere
				var material := Kit.mat(Color(0.93, 0.72, 0.4).lerp(Color(0.75, 0.48, 0.22), randf()))
				var node := Node3D.new()
				node.position = from
				parent.add_child(node)
				for k in 8:       # Spirale aus kurzen Spanstuecken
					var a := k * 0.85
					var r := (0.019 - k * 0.0017) * u
					var piece := Kit.add(node, Kit.box(Vector3(0.011, 0.0028, 0.012) * u), material,
							Vector3(cos(a) * r, sin(a) * r, k * 0.0012 * u))
					piece.rotation.z = a + PI / 2
				var spin := randf_range(5.0, 11.0)
				_run([node, material], 0.39, func(k_: float):
					node.position = from + Vector3(sin(k_ * 7.0) * 0.03, -0.1 * k_, 0) * u
					node.rotation = Vector3(sin(k_ * 8.0) * 0.6, k_ * 2.0, k_ * spin))
		15:  # Funkenstriche entlang ihrer Flugbahn
			for k in 3:
				var from := somewhere
				var velocity := (-ahead * 0.06 + _random() * 0.14 + Vector3(0, 0.08, 0)) * u
				var bit := _bit(parent, Kit.cone(0.0022 * u, 0.0, 0.04 * u, 4),
						Color(1.0, randf_range(0.55, 0.95), 0.25), from, true)
				_run(bit, randf_range(0.18, 0.34), func(k_: float):
					var speed := velocity + Vector3(0, -0.36, 0) * k_ * u
					bit[0].position = from + velocity * k_ + Vector3(0, -0.18, 0) * k_ * k_ * u
					bit[0].basis = _along(-speed))
		16:  # Breiter Pinselstrich, dessen Farbe durch den Regenbogen laeuft
			if move.length() > 0.002 * u:
				var color := Color.from_hsv(fposmod(d.shots * 0.29 + i * 0.07, 1.0), 0.8, 1.0, 0.75)
				var a0 := prev.lerp(prev_hilt, 0.3)
				var a1 := tip.lerp(hilt, 0.3)
				var mesh := _mesh_from(PackedVector3Array([a0, prev, tip, a0, tip, a1]))
				var bit := _bit(parent, mesh, color, Vector3.ZERO)
				_run(bit, 0.3, func(k_: float): bit[0].position = Vector3(0, -0.012 * k_ * k_, 0) * u)
				if i % 3 == 0:
					var drip := _bit(parent, Kit.ball(0.007 * u, 5), Color(color, 1.0), tip)
					_run(drip, 0.36, func(k_: float):
						drip[0].position = tip + Vector3(0, -0.09 * k_ * k_, 0) * u)
		17:  # Schluessellochzeichen, die sich drehen und zuschnappen
			if i % 3 == 0:
				var at := tip - dir * 0.02 * u
				var material := Kit.mat(Color(0.2, 1.0, 0.8), true)
				var node := Node3D.new()
				node.position = at
				parent.add_child(node)
				Kit.add(node, Kit.torus(0.032 * u, 0.037 * u, 4), material).rotation.x = PI / 2
				Kit.add(node, Kit.torus(0.007 * u, 0.012 * u, 9), material, Vector3(0, 0.005 * u, 0)).rotation.x = PI / 2
				Kit.add(node, Kit.box(Vector3(0.007, 0.018, 0.004) * u), material, Vector3(0, -0.012 * u, 0))
				_run([node, material], 0.38, func(k_: float):
					# Ruckweise wie beim Aufschliessen.
					node.rotation.z = floorf(k_ * 4.0) * PI / 4.0
					node.scale = Vector3.ONE * (1.1 if k_ < 0.75 else (1.0 - k_) * 4.4))
		18:  # Schallringe, die von der Klinge weglaufen
			if i % 3 == 0:
				var from := tip
				for k in 2:
					var bit := _bit(parent, Kit.torus(0.028 * u, 0.0315 * u, 18), Color(0.75, 0.6, 1.0, 0.9), from, true)
					bit[0].basis = _along(dir)
					var size := 1.0 - k * 0.45
					_run(bit, 0.3 + k * 0.08, func(k_: float):
						bit[0].position = from + dir * k_ * 0.09 * u
						bit[0].scale = Vector3.ONE * size * (0.3 + k_ * 1.9))
		19:  # Papierschnipsel, die pendelnd sinken
			for k in 2:
				var from := somewhere
				var color: Color = [Color(1.0, 0.95, 0.85), Color(1.0, 0.6, 0.75), Color(0.6, 0.85, 1.0),
						Color(1.0, 0.9, 0.45)][randi() % 4]
				var bit := _bit(parent, _mesh_from(PackedVector3Array([Vector3(-0.012, -0.008, 0) * u,
						Vector3(0.014, -0.004, 0) * u, Vector3(-0.002, 0.012, 0) * u])), color, from)
				var phase := randf() * TAU
				var spin := randf_range(8.0, 18.0)
				_run(bit, randf_range(0.3, 0.39), func(k_: float):
					bit[0].position = from + Vector3(sin(phase + k_ * 8.0) * 0.035, -0.07 * k_, 0) * u
					bit[0].rotation = Vector3(k_ * spin, phase, sin(phase + k_ * 8.0)))
		20:  # Kleine Mondsicheln, die kippend davontreiben
			if i % 2 == 0:
				var points := PackedVector3Array()
				for k in 8:
					var a0 := -1.8 + k * 0.45
					var a1 := a0 + 0.45
					var outer0 := Vector3(cos(a0), sin(a0), 0) * 0.026 * u
					var outer1 := Vector3(cos(a1), sin(a1), 0) * 0.026 * u
					var w0 := 1.0 - absf(k - 4.0) / 4.0
					var w1 := 1.0 - absf(k - 3.0) / 4.0
					var inner0 := outer0 * (1.0 - 0.45 * w0)
					var inner1 := outer1 * (1.0 - 0.45 * w1)
					points.append_array([outer0, outer1, inner1, outer0, inner1, inner0])
				var from := prev.lerp(tip, randf())
				var bit := _bit(parent, _mesh_from(points), Color(0.8, 0.85, 1.0), from, true)
				var drift := Vector3(randf_range(-0.05, 0.05), randf_range(0.01, 0.05), 0) * u
				var turn := randf() * TAU
				_run(bit, 0.39, func(k_: float):
					bit[0].position = from + drift * k_
					bit[0].rotation.z = turn - k_ * 2.0
					bit[0].scale = Vector3.ONE * (0.6 + sin(k_ * PI) * 0.7))
		21:  # Eine Schlange aus Gliedern, die sich hinter der Klinge windet
			var across := ahead.cross(Vector3.BACK).normalized()
			for k in 3:
				var at := prev.lerp(tip, k / 3.0)
				var step_: float = (i * 3 + k) * 0.75
				var bit := _bit(parent, Kit.ball(0.0095 * u, 6),
						Color(0.15, 0.85, 0.4) if (i + k) % 3 else Color(1.0, 0.8, 0.2), at)
				_run(bit, 0.34, func(k_: float):
					bit[0].position = at + across * sin(step_ - k_ * 16.0) * 0.028 * u
					bit[0].scale = Vector3.ONE * (1.0 - k_ * 0.7))
		22:  # Gezackte Blitze zwischen Spitze und letzter Spitze
			var ends := [prev, tip.lerp(hilt, 0.15) if i % 2 else tip + _random() * 0.05 * u]
			var material := Kit.mat(Color(0.6, 0.85, 1.0), true)
			var node := Node3D.new()
			parent.add_child(node)
			var a: Vector3 = ends[0]
			for k in range(1, 6):
				var b: Vector3 = (ends[0] as Vector3).lerp(ends[1], k / 5.0)
				b = tip if k == 5 else b + _random() * 0.024 * u
				var piece := Kit.add(node, Kit.cone(0.0032 * u, 0.0032 * u, maxf(a.distance_to(b), 0.001), 4),
						material, (a + b) * 0.5)
				piece.basis = _along(b - a)
				a = b
			_run([node, material], 0.17, func(k_: float): node.visible = k_ < 0.35 or k_ > 0.55)
		23:  # Sonnenstrahlen, die sternfoermig aus der Spitze schiessen
			if i % 4 == 0:
				var at := tip
				var material := Kit.mat(Color(1.0, 0.75, 0.15), true)
				var node := Node3D.new()
				node.position = at
				parent.add_child(node)
				Kit.add(node, Kit.torus(0.009 * u, 0.016 * u, 10), material).rotation.x = PI / 2
				for k in 8:
					var angle := k * TAU / 8.0
					var ray := Kit.add(node, Kit.cone(0.006 * u, 0.0, (0.034 if k % 2 == 0 else 0.02) * u, 4), material,
							Vector3(-sin(angle), cos(angle), 0) * 0.038 * u)
					ray.rotation.z = angle
				_run([node, material], 0.34, func(k_: float):
					node.scale = Vector3.ONE * (0.4 + k_ * 1.1)
					node.rotation.z = k_ * 1.4)
		24:  # Splitter, die kurz in der Luft haengen und dann zum Griff zurueckschnellen
			var from := somewhere + _random() * 0.045 * u
			var bit := _bit(parent, Kit.ball(0.009 * u, 4),
					Color(0.65, 0.35, 1.0).lerp(Color(0.4, 0.9, 1.0), randf()), from, true)
			var spin := _random() * 3.0
			_run(bit, 0.38, func(k_: float):
				var back := smoothstep(0.55, 1.0, k_)
				bit[0].position = from.lerp(hilt, back * back)
				bit[0].rotation = spin * k_
				bit[0].scale = Vector3(0.6, 1.7, 0.6) * (1.0 - back * 0.7))
