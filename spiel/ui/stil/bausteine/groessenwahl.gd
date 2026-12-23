class_name Groessenwahl
extends Control
## Groessen eines Kraftwerks als Bilder nebeneinander, darunter Leistung und Preis.
## Eintrag: {bild, mass, mw, preis, ton, geht, tipp}

signal gewaehlt(i: int)

const HOCH := 122.0

var eintraege: Array = []:
	set(v):
		eintraege = v
		queue_redraw()
var wahl := 0:
	set(v):
		if v != wahl:
			wahl = v
			queue_redraw()
var _ueber := -1


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func() -> void:
		_ueber = -1
		queue_redraw())
	Tipp.an(self, func() -> Variant: return eintraege[_ueber].tipp if _ueber >= 0 and _ueber < eintraege.size() else "")


func _feld(i: int) -> Rect2:
	var b := (size.x - 6.0 * (eintraege.size() - 1)) / eintraege.size()
	return Rect2(i * (b + 6.0), 0, b, HOCH)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var n := -1
		for i in eintraege.size():
			if _feld(i).has_point((e as InputEventMouse).position):
				n = i
		if n != _ueber:
			_ueber = n
			queue_redraw()
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _ueber >= 0 and eintraege[_ueber].geht:
			wahl = _ueber
			gewaehlt.emit(_ueber)


func _draw() -> void:
	for i in eintraege.size():
		var e: Dictionary = eintraege[i]
		var r := _feld(i)
		var a := 1.0 if e.geht else Werte.GESPERRT
		if i == wahl:
			draw_style_box(Stil.flaeche(Werte.INNEN, Werte.RUND_INNEN, Vector2.ZERO, Werte.STROM, 2), r)
		elif i == _ueber:
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, 0.7), Werte.RUND_INNEN), r)
		if e.bild:
			var g: Vector2 = (e.bild as Texture2D).get_size()
			var f := minf(92.0 / g.x, 74.0 / g.y) * float(e.mass)
			## Alle stehen auf derselben Linie.
			draw_texture_rect(e.bild, Rect2(Vector2(r.get_center().x - g.x * f * 0.5, 78.0 - g.y * f), g * f), false, Color(1, 1, 1, a))
		if not e.geht:
			Symbole.zeichne(self, "schloss", Vector2(r.get_center().x, 44.0), 22, Werte.TEXT)
		Stil.schreibe(self, e.mw, Vector2(r.get_center().x, 95), Werte.NORMAL, Werte.FETT, Color(Werte.TEXT, maxf(a, Werte.AUS)), 0.5)
		Stil.schreibe(self, e.preis, Vector2(r.get_center().x, 113), Werte.KLEIN, Werte.MITTEL, Color(e.ton, maxf(a, Werte.AUS)), 0.5)
