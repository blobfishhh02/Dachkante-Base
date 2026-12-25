extends Node
## Trick-Kombo. Im Einzelspieler wird sie bei Ruhe am Boden oder nach Ablauf gutgeschrieben.
## Im Mehrspieler zaehlt sie nur, wenn man mit ihr einen Kill macht, sonst verfaellt sie.
## Jeder Trick zaehlt je Kombo nur zweimal. Nur was zaehlt, fuellt die Zeit wieder auf, auch in
## der Luft laeuft sie ab. Spammen geht also, haelt die Kombo aber nicht am Leben.

signal changed
signal lost(value: int)

const Player := preload("res://scripts/player.gd")
const MAX_FACTOR := 8
const MAX_USES := 2           # so oft zaehlt derselbe Trick in einer Kombo
const WINDOW := 7.0           # Zeit nach dem ersten Trick ...
const WINDOW_STEP := 0.4      # ... mit jeder Stufe etwas weniger ...
const WINDOW_MIN := 3.5       # ... aber nie weniger als das
const BANK_TIME := 1.2        # Einzelspieler: so lange ruhig am Boden, dann gutgeschrieben
const HOLD_TIME := 3.5        # Mehrspieler: so viel Zeit bleibt am Boden fuer den Kill
## Zuschlaege fuer besondere Kills.
const KILL_BONUS := {"Kopfschuss": 60, "aus der Luft": 60, "360": 150, "No-Scope": 100,
	"Quickscope": 100, "von hinten": 60, "Stich": 30}

var player: Player
var game: Node

var points := 0
var count := 0
var recent: Array[String] = []
var total := 0
var best := 0
var idle := 0.0               # ruhig am Boden
var remaining := 0.0          # Zeit, bis die Kombo ausläuft
var _uses := {}               # Trickname -> wie oft in dieser Kombo


func _ready() -> void:
	player.trick.connect(add)
	player.respawned.connect(reset)


func add(trick_name: String, amount: int) -> void:
	var used: int = _uses.get(trick_name, 0)
	if used >= MAX_USES:
		return
	_uses[trick_name] = used + 1
	points += amount >> used          # beim zweiten Mal nur die Haelfte
	count += 1
	recent.append(trick_name)
	if recent.size() > 5:
		recent.pop_front()
	idle = 0.0
	remaining = window()
	changed.emit()


## So lange haelt die Kombo nach dem letzten Trick, der gezaehlt hat.
func window() -> float:
	return maxf(WINDOW_MIN, WINDOW - WINDOW_STEP * (count - 1))


func factor() -> int:
	return mini(count, MAX_FACTOR)


func value() -> int:
	return points * factor()


## Kombo samt Zuschlaegen fuer diesen Treffer.
func value_with(tags: Array) -> int:
	var bonus := 0
	for tag in tags:
		bonus += KILL_BONUS.get(tag, 0)
	return (points + bonus) * maxi(1, factor())


func time_limit() -> float:
	return HOLD_TIME if game and game.online else BANK_TIME


## Restzeit als Anteil, 1 = voll. Es zaehlt, was zuerst ablaeuft.
func time_left() -> float:
	return clampf(minf(remaining / window(), 1.0 - idle / time_limit()), 0.0, 1.0)


func reset() -> void:
	points = 0
	count = 0
	recent.clear()
	_uses.clear()
	idle = 0.0
	remaining = 0.0


func _process(delta: float) -> void:
	if not player.alive:
		reset()
		return
	if player.is_on_floor() and player.state == Player.State.NORMAL:
		idle += delta
	else:
		idle = 0.0
	if count == 0:
		return
	remaining -= delta
	if remaining > 0.0 and idle <= time_limit():
		return
	if game and game.online:
		lost.emit(value())
	else:
		total += value()
		best = maxi(best, value())
	reset()
