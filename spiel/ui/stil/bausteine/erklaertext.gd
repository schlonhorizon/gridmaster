class_name Erklaertext
extends Control
## Fliesstext mit erklaerungsbeduerftigen Woertern. [landesnetz:Landesnetz] wird zu einem gepunktet unterstrichenen Wort,
## das man ueberfahren kann. Alles andere ist gewoehnlicher Text.

var _teile: Array = []
var _groesse := Werte.KLEIN
var _ton := Werte.LEISE


static func neu(inhalt: String, breite: float, groesse: int = Werte.KLEIN, ton: Color = Werte.LEISE) -> Erklaertext:
	var e := Erklaertext.new()
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e._groesse = groesse
	e._ton = ton
	e._setze(inhalt, breite)
	return e


static func hat_marken(t: String) -> bool:
	return t.contains("[") and t.contains(":") and t.contains("]")


func _setze(inhalt: String, breite: float) -> void:
	## Stuecke: [Text, Begriff, Leerzeichen danach]
	var stuecke: Array = []
	var re := RegEx.create_from_string("\\[([a-z0-9_]+):([^\\]]+)\\]|([^\\s\\[]+)|(\\s+)")
	for m in re.search_all(inhalt):
		if m.get_string(4):
			if not stuecke.is_empty():
				stuecke[-1][2] = true
		elif m.get_string(1):
			stuecke.append([m.get_string(2), m.get_string(1), false])
		else:
			stuecke.append([m.get_string(3), "", false])
	var f := Stil.schrift()
	var luft := f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, _groesse).x
	var hoch := roundf(_groesse * 1.42)
	var x := 0.0
	var y := 0.0
	var weit := 0.0
	var i := 0
	while i < stuecke.size():
		## Was ohne Leerzeichen zusammenhaengt, bleibt in einer Zeile.
		var j := i
		var b := 0.0
		while true:
			b += f.get_string_size(stuecke[j][0], HORIZONTAL_ALIGNMENT_LEFT, -1, _groesse).x
			if stuecke[j][2] or j + 1 >= stuecke.size():
				break
			j += 1
		if x > 0.0 and x + b > breite:
			x = 0.0
			y += hoch
		for k in range(i, j + 1):
			var w := f.get_string_size(stuecke[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, _groesse).x
			_teile.append([stuecke[k][0], Vector2(x, y + _groesse), stuecke[k][1] != ""])
			if stuecke[k][1]:
				var c := Control.new()
				c.position = Vector2(x - 2.0, y - 2.0)
				c.size = Vector2(w + 4.0, hoch + 2.0)
				c.mouse_filter = Control.MOUSE_FILTER_PASS
				c.mouse_default_cursor_shape = Control.CURSOR_HELP
				Tipp.begriff(c, stuecke[k][1])
				add_child(c)
			x += w
		weit = maxf(weit, x)
		x += luft
		i = j + 1
	custom_minimum_size = Vector2(ceilf(weit), y + hoch)


func _draw() -> void:
	for t: Array in _teile:
		var b := Stil.schreibe(self, t[0], t[1], _groesse, Werte.MITTEL, Werte.TEXT if t[2] else _ton)
		if t[2]:
			punkte(self, t[1] + Vector2(0, 4), b)


## Gepunktete Linie unter einem Wort, das man ueberfahren kann
static func punkte(auf: CanvasItem, p: Vector2, breite: float) -> void:
	var f := Stil.faktor(auf)
	var x := roundf(p.x)
	while x < p.x + breite - 1.0:
		auf.draw_rect(Rect2(x, roundf(p.y * f) / f, 1.6, 1.6), Color(Werte.TEXT, 0.6))
		x += 4.0
