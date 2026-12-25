extends RefCounted
## Die Pixelschrift des Spiels (erzeugt mit fonts/make_font.py).


static func regular() -> FontFile:
	return _crisp(preload("res://fonts/dachkante.ttf"))


static func bold() -> FontFile:
	return _crisp(preload("res://fonts/dachkante_bold.ttf"))


## Scharf nur in Zehnerschritten, ein Schriftpixel ist dann ein ganzes Vielfaches.
static func size(wanted: int) -> int:
	return maxi(20, roundi(wanted / 10.0) * 10)


static func _crisp(font: FontFile) -> FontFile:
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return font
