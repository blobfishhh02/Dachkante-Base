extends CanvasLayer
## Auto-Updater der fertigen Version. build.json legt der Server beim Bauen ins Paket; im Projekt
## selbst fehlt die Datei, dann passiert hier nichts. Beim Start wird version.json der Website
## gelesen. Ist dort ein anderer Stand, wird die neue .pck geladen, geprueft und eingetauscht.
## Ohne Netz oder bei Fehlern startet das Spiel einfach wie gewohnt.

var build := 0                # eigener Stand, 0 = nicht gebaut
var _url := ""
var _http: HTTPRequest
var _root: ColorRect
var _label: Label
var _loading := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	set_process(false)
	set_process_input(false)
	# Ohne Fenster (z. B. der Starttest beim Bauen) wird nie etwas ausgetauscht.
	# Die Browser-Version ist immer die neueste.
	if OS.has_feature("web") or DisplayServer.get_name() == "headless" \
			or not FileAccess.file_exists("res://build.json"):
		return
	var info = JSON.parse_string(FileAccess.get_file_as_string("res://build.json"))
	if not info is Dictionary:
		return
	build = int(info.get("build", 0))
	_url = str(info.get("url", ""))
	_check()


func _check() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	if _http.request(_url + "/version.json", ["Cache-Control: no-cache"]) != OK:
		return
	var answer: Array = await _http.request_completed
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200:
		return
	var latest = JSON.parse_string(answer[3].get_string_from_utf8())
	if not latest is Dictionary or int(latest.get("build", 0)) == build:
		return
	# Eine neue Engine passt nicht zur alten .exe: dann hilft nur neu herunterladen.
	if str(latest.get("engine", "")) != _engine():
		_show("A new version needs a fresh download:\n%s" % _url)
		await get_tree().create_timer(6.0).timeout
		_hide()
		return
	await _download(latest)


func _download(latest: Dictionary) -> void:
	var exe := OS.get_executable_path()
	var folder := exe.get_base_dir()
	var base := exe.get_file().get_basename()
	var fresh := folder.path_join(base + ".pck.new")
	_show("Downloading update …")
	_http.timeout = 0.0
	_http.download_file = fresh
	if _http.request(_url + "/" + str(latest.get("pck", ""))) != OK:
		_hide()
		return
	_loading = true
	set_process(true)
	var answer: Array = await _http.request_completed
	_loading = false
	set_process(false)
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200 \
			or FileAccess.get_sha256(fresh) != str(latest.get("sha256", "")):
		DirAccess.remove_absolute(fresh)
		_hide()
		return
	if OS.get_name() != "Windows":
		_swap_and_restart(folder, base, exe)
		return
	# Die laufende .pck laesst sich erst nach dem Beenden sicher ersetzen: das macht ein
	# kleines Skript, das auch gleich neu startet. Nur Dateinamen, damit Umlaute im Pfad nichts stoeren.
	var script := folder.path_join("update.bat")
	var file := FileAccess.open(script, FileAccess.WRITE)
	if file == null:
		_hide()
		return
	file.store_string("\r\n".join(PackedStringArray([
		"@echo off",
		"cd /d \"%~dp0\"",
		"for /l %%i in (1,1,30) do (",
		"  ping -n 2 127.0.0.1 >nul",
		"  move /y \"%s.pck.new\" \"%s.pck\" >nul 2>&1 && goto start" % [base, base],
		")",
		":start",
		"start \"\" \"%s\"" % exe.get_file(),
		"del \"%~f0\"",
		""])))
	file.close()
	_label.text = "Restarting …"
	OS.create_process("cmd.exe", ["/c", script.replace("/", "\\")])
	get_tree().quit()


## Linux: nach dem Beenden die .pck tauschen und neu starten. Die Pfade gehen als Argumente an
## die Shell, Leerzeichen und Umlaute stoeren so nicht.
func _swap_and_restart(folder: String, base: String, exe: String) -> void:
	_label.text = "Restarting …"
	var script := 'i=0; while kill -0 "$1" 2>/dev/null && [ $i -lt 150 ]; do sleep 0.2; i=$((i+1)); done; ' \
			+ 'mv -f "$2" "$3"; exec "$4"'
	OS.create_process("/bin/sh", ["-c", script, "sh", str(OS.get_process_id()),
			folder.path_join(base + ".pck.new"), folder.path_join(base + ".pck"), exe])
	get_tree().quit()


func _engine() -> String:
	var info := Engine.get_version_info()
	return "%d.%d.%d" % [info.major, info.minor, info.patch]


func _show(text: String) -> void:
	if _root == null:
		_root = ColorRect.new()
		_root.color = Color(0.05, 0.06, 0.1, 0.96)
		_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_root)
		_label = Label.new()
		_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.add_theme_font_size_override("font_size", 32)
		_root.add_child(_label)
	_label.text = text
	_root.show()
	set_process_input(true)


func _hide() -> void:
	if _root:
		_root.hide()
	set_process_input(false)


## Solange der Hinweis steht, soll das Menue dahinter nichts annehmen.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _loading and _http.get_body_size() > 0:
		_label.text = "Downloading update …  %d %%" % (100 * _http.get_downloaded_bytes() / _http.get_body_size())
