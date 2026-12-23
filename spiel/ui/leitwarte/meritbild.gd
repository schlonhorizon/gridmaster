class_name Meritbild
extends Control
## Kraftwerke nach Kosten geordnet. Breite ist Leistung, Hoehe sind die Kosten je MWh. Blass heisst: laeuft nicht.

const LINKS := 58.0
const UNTEN := 26.0
const OBEN := 30.0

var d: Dictionary = {}
var stunde := 12
var _ueber := -1


func _init() -> void:
	custom_minimum_size.y = 200
	clip_contents = true
	mouse_exited.connect(func() -> void:
		_ueber = -1
		queue_redraw())


func _reihe() -> Array:
	if d.is_empty() or d.off[stunde] == null:
		return []
	var a: Array = (d.off[stunde] as Array).filter(func(x: Dictionary) -> bool: return float(x.c) > 0.05)
	a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.w < y.w)
	return a


func _mass(a: Array) -> Array:
	var s := 0.0
	var hoch := 80.0
	for x: Dictionary in a:
		s += float(x.c)
		if float(x.w) < 500.0:
			hoch = maxf(hoch, x.w)
	return [maxf(maxf(s, d.load[stunde]) * 1.02, 1.0), hoch * 1.1]


func _draw() -> void:
	var a := _reihe()
	if a.is_empty():
		return
	var m := _mass(a)
	var b := size.x - LINKS
	var boden := size.y - UNTEN
	var h := boden - OBEN
	var s := Graph.schritt(float(m[1]) / 3.0)
	var k := s
	while k < float(m[1]):
		var y := roundf(boden - k / float(m[1]) * h)
		draw_line(Vector2(LINKS, y), Vector2(size.x, y), Color(Werte.KONTUR, 0.35), 1.0)
		Stil.schreibe(self, Texte.t("ort.euro", [int(k)]), Vector2(LINKS - 10.0, y + 5.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
		k += s
	var p := 0.0
	var letzt := -99.0
	for i in a.size():
		var x: Dictionary = a[i]
		var l := LINKS + p / float(m[0]) * b
		var w := float(x.c) / float(m[0]) * b
		var y := maxf(5.0, minf(float(x.w), m[1]) / float(m[1]) * h)
		var an := float(x.g) > 0.03
		var r := Rect2(l, boden - y, maxf(1.5, w - 2.0), y)
		draw_rect(r, Color(Werte.QUELLE.get(x.src, Werte.LEISE), (1.0 if an else 0.28)))
		if i == _ueber:
			draw_rect(r.grow(1.0), Werte.TEXT, false, 2.0)
		var t := Texte.t("quelle." + x.src)
		var tb := Stil.schrift().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
		if tb + 4.0 < w and l > letzt:
			Stil.schreibe(self, t, Vector2(l + (w - tb) * 0.5, boden - y - 6.0), Werte.KLEIN, Werte.MITTEL, Werte.TEXT if an else Werte.LEISE)
			letzt = l + (w - tb) * 0.5 + tb
		p += float(x.c)
	draw_line(Vector2(LINKS, boden), Vector2(size.x, boden), Color(Werte.KONTUR, 0.9), 1.0)
	var last: float = d.load[stunde]
	var x := LINKS + last / float(m[0]) * b
	draw_line(Vector2(x, 20), Vector2(x, boden + 5.0), Werte.TEXT, 2.0)
	var rechts := x > LINKS + b * 0.6
	Stil.schreibe(self, Texte.t("brett.bedarf", [Texte.mw(last)]), Vector2(x - 8.0 if rechts else x + 8.0, 16), Werte.KLEIN, Werte.FETT, Werte.TEXT, 1.0 if rechts else 0.0)
	Stil.schreibe(self, Texte.mw_rund(m[0]), Vector2(size.x, size.y - 7.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
	if _ueber >= 0 and _ueber < a.size():
		_werte(a[_ueber])


func _werte(x: Dictionary) -> void:
	var z := [str(Spiel.ort(x.id).get("n", "")), "%s, %s" % [Texte.t("lw.je_mwh", [roundi(x.w)]), Texte.t("ort.von", [Texte.zahl(x.g), Texte.mw(x.c)])]]
	var b := 24.0
	for i in 2:
		b = maxf(b, 24.0 + Stil.schrift(Werte.FETT).get_string_size(z[i], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x)
	var q := get_local_mouse_position() + Vector2(14, -60)
	q = q.clamp(Vector2.ZERO, (size - Vector2(b, 52)).max(Vector2.ZERO))
	draw_style_box(Stil.flaeche(Color(Werte.INNEN, 0.96), Werte.RUND_KNOPF, Vector2.ZERO, Werte.KONTUR, 1), Rect2(q, Vector2(b, 52)))
	Stil.schreibe(self, z[0], q + Vector2(12, 21), Werte.KLEIN, Werte.FETT)
	Stil.schreibe(self, z[1], q + Vector2(12, 41), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseMotion:
		return
	var a := _reihe()
	_ueber = -1
	if not a.is_empty():
		var v: float = ((e as InputEventMouseMotion).position.x - LINKS) / (size.x - LINKS) * float(_mass(a)[0])
		for i in a.size():
			if v >= 0.0 and v < float(a[i].c):
				_ueber = i
				break
			v -= float(a[i].c)
	queue_redraw()
