extends RefCounted
## Die spielbaren Maps. Alles, was sich von Map zu Map unterscheidet, steht hier.

const CITY := 0
const ISLANDS := 1

const LIST := [
	{
		"name": "City",
		# Neue Stadtabschnitte hier eintragen.
		"sections": ["res://models/section_01.glb"],
		"start": Vector3(-4, 1.3, 20),
		"fall_below": -10.0,
		# Power-up-Plattformen auf flachen Daechern.
		"powerups": [Vector3(6, 29.98, -42), Vector3(-60, 26.78, 42), Vector3(48, 29.98, 48),
			Vector3(-60, 20.38, -45), Vector3(66, 29.98, -12), Vector3(-6, 29.98, 42)],
		"barrier": true,          # unsichtbare Wand ueber den Daechern am Rand
		"city_life": true,        # Autos und Leute
		"sky_top": Color(0.25, 0.48, 0.86),
		"sky_horizon": Color(0.78, 0.84, 0.92),
		"saturation": 1.0,
		"ground_horizon": Color(0.70, 0.72, 0.76),
		"ground_bottom": Color(0.25, 0.26, 0.30),
		"fog": 0.0018,
		"exposure": 1.0,
		"orbit": {"radius": 120.0, "height": 72.0, "look": Vector3(0, 16, 0)},
		"spawns": [
			Vector3(-4, 1.3, 20), Vector3(27, 1.0, 0), Vector3(-27, 1.0, 0), Vector3(0, 1.0, -27),
			Vector3(0, 1.0, 27), Vector3(54, 1.3, 36), Vector3(-54, 1.3, -36), Vector3(36, 1.3, -54),
			Vector3(-36, 1.3, 54), Vector3(81, 1.0, 81), Vector3(-81, 1.0, -81), Vector3(81, 1.0, -81),
			Vector3(-81, 1.0, 81), Vector3(27, 1.0, 54), Vector3(-27, 1.0, -54),
		],
		"training": {
			"board": Vector3(0, 9.4, -6.0),       # Vorderseite des Uhrenturms, ueber dem Brunnen
			"board_scale": 1.3,
			"course_start": Vector3(-4, 3, 20),   # von hier muss Ring 1 zu sehen sein
			"ring_area": 33.0,
			"ring_low": 6.0, "ring_high": 22.0,
			"target_view": Vector3(0, 3, 9),
			"target_low": 1.8, "target_high": 14.0,
			# Notfall, falls der Zufall keinen ganzen Kurs findet.
			"course": [Vector3(-14, 6, 14), Vector3(-27, 10, 4), Vector3(-27, 14, -16), Vector3(-17, 18, -27),
				Vector3(3, 22, -27), Vector3(20, 17, -27), Vector3(27, 13, -10), Vector3(27, 9, 10),
				Vector3(15, 13, 27), Vector3(-5, 7, 27)],
		},
	},
	{
		"name": "Sky Islands",
		"sections": ["res://models/section_02.glb"],
		"start": Vector3(-22, 1.2, 46),
		"fall_below": -28.0,       # unten in den Wolken
		# Power-up-Plattformen auf den kleinen Trittinseln.
		"powerups": [Vector3(-36, 3, 26), Vector3(-24, 5, -20), Vector3(17, 6, -30), Vector3(49, 5, 14),
			Vector3(-58, 5, 28), Vector3(20, 3, 26)],
		"barrier": false,
		"city_life": false,
		"sky_top": Color(0.10, 0.45, 0.92),
		"sky_horizon": Color(0.66, 0.83, 1.0),
		"ground_horizon": Color(0.66, 0.82, 1.0),
		"ground_bottom": Color(0.50, 0.66, 0.96),
		"saturation": 1.12,
		"fog": 0.0012,
		"exposure": 0.76,     # der helle Himmel wuerde sonst alles ausbleichen
		"orbit": {"radius": 112.0, "height": 46.0, "look": Vector3(0, 0, 0)},
		# Mitten auf den Inseln, etwas ueber der Wiese.
		"spawns": [
			Vector3(-22, 1.2, 46), Vector3(0, 5.2, -6), Vector3(0, 2.7, 24), Vector3(34, 4.2, 7),
			Vector3(-48, 9.2, 5), Vector3(-38, 7.2, -31), Vector3(-14, 13.2, -59), Vector3(30, 9.2, -47),
			Vector3(58, 8.2, -17), Vector3(36, 2.2, 43), Vector3(64, 3.2, 25),
		],
		"training": {
			"board": Vector3(-7.5, 9.5, -9.0),    # links vor dem Torbogen
			"board_scale": 0.9,
			"course_start": Vector3(-22, 3, 46),
			"ring_area": 44.0,
			"ring_low": 6.0, "ring_high": 26.0,
			"target_view": Vector3(0, 7, 2),
			"target_low": 3.0, "target_high": 20.0,
			"course": [Vector3(-14, 8, 30), Vector3(0, 11, 14), Vector3(20, 12, 8), Vector3(34, 14, -12),
				Vector3(24, 17, -32), Vector3(4, 20, -44), Vector3(-20, 19, -40), Vector3(-34, 17, -18),
				Vector3(-40, 15, 6), Vector3(-30, 10, 28)],
		},
	},
]
