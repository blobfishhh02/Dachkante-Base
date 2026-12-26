extends RefCounted
## Selbst erzeugte Geraeusche. Jedes besteht aus Schichten: gefiltertes Rauschen (Knall, Luft,
## Reibung), gleitende Toene (Wumms, Klaenge), metallische Klicks und Nachhall.
## Was oft kommt, hat mehrere Fassungen, damit es nicht wie ein Stempel klingt.

const RATE := 44100

# Art -> [Lautstaerke 0..1, Fassungen]
const KINDS := {
	"pistole": [0.48, 3], "sniper": [0.6, 2], "messer": [0.5, 3], "leer": [0.4, 1],
	"mag_raus": [0.55, 1], "mag_rein": [0.65, 1], "schlitten": [0.65, 1],
	"treffer": [0.55, 2], "kill": [0.75, 1], "combo": [0.6, 1], "zerplatzen": [0.8, 3], "powerup": [0.65, 1],
	"schritt": [0.22, 5], "sprung": [0.3, 3], "doppelsprung": [0.4, 2], "landen": [0.55, 3],
	"haken": [0.5, 2], "dash": [0.55, 2], "wandsprung": [0.45, 2], "stampfer": [0.85, 1],
}
const LOOPS := {"wind": 0.6, "rutschen": 0.45}

static var _cache := {}


## Alle Geraeusche einmal erzeugen, damit der erste Schuss nicht ruckelt.
static func warm_up() -> void:
	for kind in KINDS:
		for i in KINDS[kind][1]:
			get_stream(kind, i)
	for kind in LOOPS:
		get_loop(kind)


static func get_stream(kind: String, variant := 0) -> AudioStreamWAV:
	var key := "%s%d" % [kind, variant]
	if not _cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		_cache[key] = _stream(_make(kind, rng), KINDS[kind][0])
	return _cache[key]


## Endlos laufende Geraeusche (Fahrtwind, Rutschen).
static func get_loop(kind: String) -> AudioStreamWAV:
	if not _cache.has(kind):
		var rng := RandomNumberGenerator.new()
		rng.seed = kind.hash()
		var wave := _buffer(2.2)
		if kind == "wind":
			_noise(wave, rng, 0.0, 2.2, 0.0, 1.0, 120.0, 700.0)
			_noise(wave, rng, 0.0, 2.2, 0.0, 0.35, 900.0, 2600.0)
		else:
			_noise(wave, rng, 0.0, 2.2, 0.0, 0.8, 250.0, 1800.0)
			_noise(wave, rng, 0.0, 2.2, 0.0, 0.25, 2500.0, 7000.0)
		# Anfang und Ende ueberblenden, damit die Schleife nicht knackt.
		var fade := int(0.2 * RATE)
		var length := wave.size() - fade
		for i in fade:
			var t := float(i) / fade
			wave[i] = wave[i] * sqrt(t) + wave[length + i] * sqrt(1.0 - t)
		wave.resize(length)
		var stream := _stream(wave, LOOPS[kind])
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = length
		_cache[kind] = stream
	return _cache[kind]


static func _make(kind: String, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var wave: PackedFloat32Array
	var vary := rng.randf_range(0.93, 1.07)
	match kind:
		"pistole":
			wave = _buffer(0.6)
			_noise(wave, rng, 0.0, 0.01, 260.0, 0.7, 900.0, 6000.0)             # Anschlag
			_noise(wave, rng, 0.0, 0.11, 42.0, 0.7, 150.0, 2200.0 * vary)       # Knall
			_tone(wave, 0.0, 0.2, 200.0 * vary, 60.0, 19.0, 0.8, 30.0)          # Wumms
			_click(wave, rng, 0.055, 2100.0 * vary, 0.12)                        # Schlitten
			_room(wave, 0.14, 0.68)
		"sniper":
			wave = _buffer(1.2)
			_noise(wave, rng, 0.0, 0.012, 200.0, 0.8, 700.0, 6500.0)
			_noise(wave, rng, 0.0, 0.24, 19.0, 0.8, 90.0, 1800.0 * vary)
			_tone(wave, 0.0, 0.5, 160.0 * vary, 40.0, 8.0, 1.0, 16.0)
			_noise(wave, rng, 0.03, 0.8, 5.0, 0.2, 40.0, 420.0)                 # Ausklang
			_room(wave, 0.2, 0.76)
			_echo(wave, 0.21, 0.14)
		"messer":
			wave = _buffer(0.24)
			_swoosh(wave, rng, 0.0, 0.2, 500.0 * vary, 5200.0 * vary, 1.0)
			_tone(wave, 0.07, 0.14, 5200.0 * vary, 4700.0, 30.0, 0.05, 10.0)     # Klinge singt
		"leer":
			wave = _buffer(0.08)
			_click(wave, rng, 0.0, 1500.0, 0.7)
		"mag_raus":
			wave = _buffer(0.3)
			_click(wave, rng, 0.0, 1700.0, 0.6)
			_noise(wave, rng, 0.04, 0.16, 22.0, 0.35, 400.0, 2500.0)
			_click(wave, rng, 0.14, 900.0, 0.3)
		"mag_rein":
			wave = _buffer(0.26)
			_noise(wave, rng, 0.0, 0.05, 60.0, 0.3, 500.0, 3000.0)
			_click(wave, rng, 0.045, 1100.0, 0.8)
			_tone(wave, 0.045, 0.1, 240.0, 130.0, 35.0, 0.5, 30.0)
			_click(wave, rng, 0.1, 2600.0, 0.35)
		"schlitten":
			wave = _buffer(0.3)
			_noise(wave, rng, 0.0, 0.08, 30.0, 0.4, 900.0, 5000.0)
			_click(wave, rng, 0.01, 1900.0, 0.5)
			_click(wave, rng, 0.13, 1400.0, 0.9)
			_tone(wave, 0.13, 0.1, 330.0, 180.0, 35.0, 0.35, 30.0)
		"treffer":
			wave = _buffer(0.12)
			_tone(wave, 0.0, 0.09, 2100.0 * vary, 2100.0 * vary, 48.0, 0.6, 18.0)
			_tone(wave, 0.0, 0.07, 3150.0 * vary, 3150.0 * vary, 70.0, 0.25, 18.0)
			_noise(wave, rng, 0.0, 0.015, 260.0, 0.8, 2000.0, 9000.0)
		"kill":
			wave = _buffer(0.8)
			_tone(wave, 0.0, 0.25, 220.0, 55.0, 13.0, 0.9, 30.0)
			_noise(wave, rng, 0.0, 0.02, 180.0, 0.6, 1500.0, 9000.0)
			_bell(wave, 0.02, 880.0, 0.35)
			_bell(wave, 0.11, 1318.5, 0.45)
			_room(wave, 0.22, 0.72)
		"combo":
			wave = _buffer(1.0)
			for i in 4:
				_bell(wave, i * 0.065, 659.25 * [1.0, 1.26, 1.5, 2.0][i], 0.32)
			_room(wave, 0.25, 0.76)
		"powerup":
			wave = _buffer(1.0)
			_swoosh(wave, rng, 0.0, 0.45, 300.0, 6000.0, 0.45)
			for i in 5:
				_bell(wave, 0.05 + i * 0.055, 523.25 * [1.0, 1.26, 1.5, 2.0, 2.52][i], 0.28)
			_room(wave, 0.3, 0.78)
		"zerplatzen":
			wave = _buffer(0.9)
			_tone(wave, 0.0, 0.3, 230.0 * vary, 45.0, 12.0, 1.1, 30.0)
			_noise(wave, rng, 0.0, 0.12, 30.0, 1.0, 150.0, 2200.0)
			for i in 14:                                                        # prasselnde Wuerfel
				var at := 0.03 + i * 0.028 + rng.randf() * 0.025
				var pitch := rng.randf_range(600.0, 2600.0)
				_tone(wave, at, 0.07, pitch * 1.5, pitch, 55.0, 0.28 * (1.0 - i / 18.0), 60.0)
				_noise(wave, rng, at, 0.015, 220.0, 0.5 * (1.0 - i / 18.0), 1500.0, 8000.0)
			_room(wave, 0.2, 0.7)
		"schritt":
			wave = _buffer(0.14)
			_noise(wave, rng, 0.0, 0.07, 70.0, 0.8, 120.0, 900.0 * vary)
			_noise(wave, rng, 0.012, 0.05, 110.0, 0.25, 1500.0, 5000.0)
			_tone(wave, 0.0, 0.07, 140.0 * vary, 70.0, 60.0, 0.5, 40.0)
		"sprung":
			wave = _buffer(0.22)
			_noise(wave, rng, 0.0, 0.08, 45.0, 0.6, 150.0, 1400.0)
			_swoosh(wave, rng, 0.01, 0.2, 300.0 * vary, 1500.0 * vary, 0.5)
		"doppelsprung":
			wave = _buffer(0.34)
			_swoosh(wave, rng, 0.0, 0.3, 400.0, 3400.0 * vary, 0.9)
			_tone(wave, 0.0, 0.2, 300.0 * vary, 760.0 * vary, 16.0, 0.25, -12.0)
		"landen":
			wave = _buffer(0.35)
			_tone(wave, 0.0, 0.2, 150.0 * vary, 48.0, 20.0, 1.2, 30.0)
			_noise(wave, rng, 0.0, 0.12, 36.0, 0.8, 100.0, 1100.0 * vary)
			_noise(wave, rng, 0.02, 0.2, 22.0, 0.2, 1500.0, 4500.0)             # Staub
		"haken":
			wave = _buffer(0.5)
			_click(wave, rng, 0.0, 1300.0, 0.7)
			_swoosh(wave, rng, 0.01, 0.16, 800.0, 6000.0 * vary, 0.7)           # Seil fliegt
			_tone(wave, 0.02, 0.18, 500.0, 1500.0 * vary, 10.0, 0.16, -14.0)
			_click(wave, rng, 0.15, 2400.0 * vary, 0.6)                          # Haken beisst
			_room(wave, 0.14, 0.62)
		"dash":
			wave = _buffer(0.4)
			_swoosh(wave, rng, 0.0, 0.36, 4200.0 * vary, 350.0, 1.2)
			_tone(wave, 0.0, 0.2, 170.0, 60.0, 16.0, 0.5, 20.0)
		"wandsprung":
			wave = _buffer(0.28)
			_tone(wave, 0.0, 0.1, 190.0 * vary, 80.0, 40.0, 0.8, 40.0)
			_noise(wave, rng, 0.0, 0.05, 80.0, 0.7, 300.0, 2500.0)
			_swoosh(wave, rng, 0.02, 0.24, 400.0, 2200.0 * vary, 0.6)
		"stampfer":
			wave = _buffer(1.0)
			_tone(wave, 0.0, 0.6, 170.0, 30.0, 7.0, 1.8, 18.0)
			_noise(wave, rng, 0.0, 0.2, 18.0, 1.3, 60.0, 1600.0)
			_noise(wave, rng, 0.05, 0.7, 6.0, 0.3, 500.0, 3500.0)               # Geroell
			_room(wave, 0.28, 0.75)
	return wave


## Weich saettigen (mehr Druck ohne Knacken), auf die Zielhoehe bringen und das Ende ausblenden.
static func _stream(wave: PackedFloat32Array, level: float) -> AudioStreamWAV:
	var peak := 0.001
	for i in wave.size():
		wave[i] = tanh(wave[i] * 1.25)
		peak = maxf(peak, absf(wave[i]))
	var tail := mini(wave.size(), 600)
	var data := PackedByteArray()
	data.resize(wave.size() * 2)
	for i in wave.size():
		var fade := minf(1.0, float(wave.size() - i) / tail)
		data.encode_s16(i * 2, int(wave[i] / peak * level * fade * 31000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


static func _buffer(length: float) -> PackedFloat32Array:
	var wave := PackedFloat32Array()
	wave.resize(int(length * RATE))
	return wave


## Rauschen zwischen zwei Frequenzen, klingt mit "decay" ab.
static func _noise(wave: PackedFloat32Array, rng: RandomNumberGenerator, start: float, length: float,
		decay: float, volume: float, low_cut: float, high_cut: float) -> void:
	var a := 1.0 - exp(-TAU * high_cut / RATE)
	var b := 1.0 - exp(-TAU * low_cut / RATE)
	var gain := volume * 0.9 / sqrt(maxf(a / (2.0 - a), 0.02))     # schmale Baender nicht leiser
	var soft := 0.0
	var softer := 0.0
	var floor_level := 0.0
	var first := int(start * RATE)
	for i in mini(int(length * RATE), wave.size() - first):
		soft += a * (rng.randf_range(-1, 1) - soft)
		softer += a * (soft - softer)
		floor_level += b * (softer - floor_level)
		wave[first + i] += (softer - floor_level) * gain * exp(-float(i) / RATE * decay)


## Luftzug: ein Rauschband, dessen Tonhoehe von "from" nach "to" wandert.
static func _swoosh(wave: PackedFloat32Array, rng: RandomNumberGenerator, start: float, length: float,
		from: float, to: float, volume: float) -> void:
	var low := 0.0
	var band := 0.0
	var first := int(start * RATE)
	var count := mini(int(length * RATE), wave.size() - first)
	for i in count:
		var t := float(i) / count
		var f := 2.0 * sin(PI * minf(from * pow(to / from, t), 7000.0) / RATE)
		low += f * band
		band += f * (rng.randf_range(-1, 1) - low - 0.5 * band)
		wave[first + i] += band * volume * 0.7 * pow(sin(PI * t), 1.5)


## Ton, der von "from" nach "to" gleitet. "sweep" = wie schnell; negativ gleitet gleichmaessig.
static func _tone(wave: PackedFloat32Array, start: float, length: float, from: float, to: float,
		decay: float, volume: float, sweep: float) -> void:
	var phase := 0.0
	var first := int(start * RATE)
	var count := mini(int(length * RATE), wave.size() - first)
	for i in count:
		var t := float(i) / RATE
		var freq := lerpf(from, to, t / length) if sweep < 0.0 else to + (from - to) * exp(-t * sweep)
		phase += TAU * freq / RATE
		wave[first + i] += sin(phase) * volume * exp(-t * decay) * minf(1.0, t * 1200.0)


## Metall auf Metall: ein paar unharmonische Toene und ein winziger Rauschstoss.
static func _click(wave: PackedFloat32Array, rng: RandomNumberGenerator, start: float, freq: float,
		volume: float) -> void:
	for partial: Array in [[1.0, 1.0], [1.73, 0.6], [2.91, 0.35]]:
		_tone(wave, start, 0.05, freq * partial[0], freq * partial[0], 130.0, volume * partial[1] * 0.45, 1.0)
	_noise(wave, rng, start, 0.012, 320.0, volume, 1200.0, 8000.0)


## Glockenklang mit Obertoenen.
static func _bell(wave: PackedFloat32Array, start: float, freq: float, volume: float) -> void:
	_tone(wave, start, 0.6, freq, freq, 8.0, volume, 1.0)
	_tone(wave, start, 0.45, freq * 2.0, freq * 2.0, 13.0, volume * 0.4, 1.0)
	_tone(wave, start, 0.3, freq * 2.76, freq * 2.76, 22.0, volume * 0.22, 1.0)


## Nachhall zwischen Haeusern: vier gedaempfte Rueckkopplungen.
static func _room(wave: PackedFloat32Array, volume: float, feedback: float) -> void:
	var dry := wave.duplicate()
	for delay: float in [0.0297, 0.0371, 0.0411, 0.0437]:
		var size := int(delay * RATE)
		var line := PackedFloat32Array()
		line.resize(size)
		var damp := 0.0
		var at := 0
		for i in wave.size():
			var out := line[at]
			damp += 0.35 * (out - damp)
			line[at] = dry[i] + damp * feedback
			wave[i] += out * volume * 0.35
			at = (at + 1) % size


## Einzelnes dumpfes Echo von der Hauswand gegenueber.
static func _echo(wave: PackedFloat32Array, delay: float, volume: float) -> void:
	var offset := int(delay * RATE)
	var dry := wave.duplicate()
	var low := 0.0
	for i in range(offset, wave.size()):
		low = lerpf(low, dry[i - offset], 0.18)
		wave[i] += low * volume


static func play(parent: Node, kind: String, position: Variant = null, volume_db := 0.0) -> void:
	var player: Node
	if position == null:
		player = AudioStreamPlayer.new()
		player.volume_db = -3.0 + volume_db
	else:
		player = AudioStreamPlayer3D.new()
		player.volume_db = volume_db
		player.unit_size = 14.0
		player.max_distance = 260.0
	player.stream = get_stream(kind, randi() % int(KINDS[kind][1]))
	player.pitch_scale = randf_range(0.96, 1.04)
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	if position != null:
		player.global_position = position
	player.play()
