extends RefCounted
## Selbst erzeugte Geraeusche. Ein Schuss besteht aus Knall, Wumms, Nachhall und Echos.

const RATE := 44100
const KINDS := ["pistole", "sniper", "messer", "treffer", "kill", "leer", "zerplatzen", "powerup", "mag_raus", "mag_rein", "schlitten", "combo"]

static var _cache := {}


## Alle Geraeusche einmal erzeugen, damit der erste Schuss nicht ruckelt.
static func warm_up() -> void:
	for kind in KINDS:
		get_stream(kind)


static func get_stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var wave: PackedFloat32Array
	match kind:
		"pistole":
			wave = _buffer(0.75)
			_noise(wave, rng, 0.0, 0.012, 160.0, 1.0, 1.6)            # Knall
			_noise(wave, rng, 0.0, 0.16, 26.0, 0.55, 0.9)             # Mitten
			_tone(wave, 0.0, 0.2, 210.0, 45.0, 17.0, 1.1)             # Wumms
			_noise(wave, rng, 0.015, 0.6, 7.0, 0.09, 1.3)             # Nachhall
			_noise(wave, rng, 0.045, 0.03, 90.0, 0.35, 0.3)           # Mechanik
			_echo(wave, 0.13, 0.22)
		"sniper":
			wave = _buffer(1.8)
			_noise(wave, rng, 0.0, 0.02, 110.0, 1.0, 1.8)
			_noise(wave, rng, 0.0, 0.35, 13.0, 0.7, 0.7)
			_tone(wave, 0.0, 0.5, 150.0, 28.0, 7.5, 1.3)
			_noise(wave, rng, 0.02, 1.7, 2.8, 0.2, 0.22)              # langes Grollen
			_echo(wave, 0.19, 0.3)
			_echo(wave, 0.37, 0.18)
		"messer":
			wave = _buffer(0.2)
			for i in 6:
				_noise(wave, rng, i * 0.018, 0.05, 60.0, 0.1 + 0.05 * (3 - absi(i - 3)), 0.25 + i * 0.15)
		"treffer":
			wave = _buffer(0.1)
			_tone(wave, 0.0, 0.08, 1900.0, 1900.0, 55.0, 0.4)
			_noise(wave, rng, 0.0, 0.02, 200.0, 0.3, 1.0)
		"zerplatzen":
			wave = _buffer(0.6)
			_tone(wave, 0.0, 0.2, 190.0, 50.0, 18.0, 0.9)             # dumpfer Stoss
			_noise(wave, rng, 0.0, 0.1, 40.0, 0.6, 0.5)
			for i in 9:                                               # prasselnde Stueckchen
				_noise(wave, rng, 0.04 + i * 0.035 + rng.randf() * 0.02, 0.05, 90.0, 0.4 - i * 0.035, 1.2)
				_tone(wave, 0.03 + i * 0.03, 0.08, 900.0 + rng.randf() * 1400.0, 500.0, 45.0, 0.14)
		"powerup":
			wave = _buffer(0.55)
			for i in 5:
				_tone(wave, i * 0.05, 0.3, 440.0 * pow(1.19, i), 520.0 * pow(1.19, i), 11.0, 0.28)
		"kill":
			wave = _buffer(0.45)
			_tone(wave, 0.0, 0.18, 160.0, 60.0, 16.0, 0.6)            # Schlag unter dem Klang
			_tone(wave, 0.0, 0.2, 880.0, 880.0, 16.0, 0.35)
			_tone(wave, 0.08, 0.35, 1320.0, 1320.0, 11.0, 0.4)
		"combo":
			wave = _buffer(0.7)
			for i in 4:
				_tone(wave, i * 0.06, 0.4, 660.0 * pow(1.26, i), 660.0 * pow(1.26, i), 10.0, 0.3)
		"leer":
			wave = _buffer(0.06)
			_noise(wave, rng, 0.0, 0.03, 180.0, 0.45, 0.6)
		"mag_raus":
			wave = _buffer(0.22)
			_noise(wave, rng, 0.0, 0.04, 100.0, 0.45, 0.4)
			_noise(wave, rng, 0.05, 0.14, 30.0, 0.2, 0.15)
		"mag_rein":
			wave = _buffer(0.18)
			_noise(wave, rng, 0.0, 0.05, 80.0, 0.6, 0.35)
			_noise(wave, rng, 0.035, 0.06, 110.0, 0.5, 0.9)
			_tone(wave, 0.035, 0.06, 420.0, 300.0, 60.0, 0.3)
		"schlitten":
			wave = _buffer(0.24)
			_noise(wave, rng, 0.0, 0.06, 55.0, 0.4, 0.5)
			_noise(wave, rng, 0.11, 0.08, 70.0, 0.65, 0.8)
			_tone(wave, 0.11, 0.08, 900.0, 700.0, 55.0, 0.2)
	var data := PackedByteArray()
	data.resize(wave.size() * 2)
	for i in wave.size():
		data.encode_s16(i * 2, int(tanh(wave[i]) * 31000.0))     # weich begrenzen statt knacken
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	_cache[kind] = stream
	return stream


static func _buffer(length: float) -> PackedFloat32Array:
	var wave := PackedFloat32Array()
	wave.resize(int(length * RATE))
	return wave


## Rauschstoss; "bright" nahe 0 klingt dumpf, ueber 1 scharf.
static func _noise(wave: PackedFloat32Array, rng: RandomNumberGenerator, start: float, length: float,
		decay: float, volume: float, bright: float) -> void:
	var low := 0.0
	var mix := clampf(bright * 0.6, 0.03, 1.0)
	var first := int(start * RATE)
	for i in mini(int(length * RATE), wave.size() - first):
		var noise := rng.randf_range(-1, 1)
		low = lerpf(low, noise, mix)
		var sample := low / sqrt(mix) if bright <= 1.0 else low + (noise - low) * (bright - 1.0)
		wave[first + i] += sample * volume * exp(-float(i) / RATE * decay)


static func _tone(wave: PackedFloat32Array, start: float, length: float, from: float, to: float,
		decay: float, volume: float) -> void:
	var phase := 0.0
	var first := int(start * RATE)
	for i in mini(int(length * RATE), wave.size() - first):
		var t := float(i) / RATE
		phase += TAU * (to + (from - to) * exp(-t * 18.0)) / RATE
		wave[first + i] += sin(phase) * volume * exp(-t * decay) * minf(1.0, t * 900.0)


## Gedaempftes Echo von den Haeuserwaenden.
static func _echo(wave: PackedFloat32Array, delay: float, volume: float) -> void:
	var offset := int(delay * RATE)
	var dry := wave.duplicate()
	var low := 0.0
	for i in range(offset, wave.size()):
		low = lerpf(low, dry[i - offset], 0.18)
		wave[i] += low * volume


static func play(parent: Node, kind: String, position: Variant = null) -> void:
	var player: Node
	if position == null:
		player = AudioStreamPlayer.new()
		player.volume_db = -3.0
	else:
		player = AudioStreamPlayer3D.new()
		player.unit_size = 14.0
		player.max_distance = 260.0
	player.stream = get_stream(kind)
	player.pitch_scale = randf_range(0.96, 1.04)
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	if position != null:
		player.global_position = position
	player.play()
