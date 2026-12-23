class_name Meritbild
extends Control
## Kraftwerke nach Kosten sortiert. Breite ist Leistung, Hoehe sind die Kosten je MWh.

var stunde := 12
const LINKS := 46.0
const UNTEN := 24.0


func _init() -> void:
	custom_minimum_size = Vector2(0, 210)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _reihe() -> Array:
	var a: Array = (Spiel.d.off[stunde] as Array).filter(func(x: Dictionary) -> bool: return float(x.c) > 0.05)
	a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.w < y.w)
	return a


func _draw() -> void:
	var a := _reihe()
	var f := Thema.schrift(500)
	var bedarf: float = Spiel.d.load[stunde]
	var summe := 0.0
	var hoch := 130.0
	for x: Dictionary in a:
		summe += float(x.c)
		if float(x.w) < 500.0:
			hoch = maxf(hoch, x.w)
	summe = maxf(maxf(summe, bedarf), 1.0)
	hoch *= 1.12
	var b := size.x - LINKS
	var h := size.y - UNTEN - 20.0
	var boden := size.y - UNTEN
	for k: int in [50, 100, 150]:
		if k < hoch:
			var y := boden - k / hoch * h
			draw_line(Vector2(LINKS, y), Vector2(size.x, y), Color("#22303c1c"), 1.0)
			draw_string(f, Vector2(0, y + 4), Texte.t("brett.kosten", [k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Thema.LEISE)
	var p := 0.0
	for x: Dictionary in a:
		var l := LINKS + p / summe * b
		var w: float = float(x.c) / summe * b
		var y: float = maxf(6.0, minf(float(x.w), hoch) / hoch * h)
		var farbe: Color = Thema.QUELLE.get(x.src, Thema.LEISE)
		draw_rect(Rect2(l, boden - y, maxf(1.0, w - 1.5), y), Color(farbe, 1.0 if float(x.g) > 0.03 else 0.35))
		var t := Texte.t("quelle." + x.src)
		var tb := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if tb + 6.0 < w:
			draw_string(f, Vector2(l + (w - tb) * 0.5, boden - y - 5.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Thema.TINTE)
		p += float(x.c)
	draw_line(Vector2(LINKS, boden), Vector2(size.x, boden), Thema.TINTE, 1.5)
	var m := LINKS + bedarf / summe * b
	draw_line(Vector2(m, 4), Vector2(m, boden + 5), Thema.ROT, 2.5)
	var t := Texte.t("brett.bedarf", [Texte.mw(bedarf)])
	var tb := Thema.schrift(700).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(Thema.schrift(700), Vector2(m - tb - 7.0 if m > size.x * 0.65 else m + 7.0, 14), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Thema.ROT)
	var g := Texte.mw(summe)
	draw_string(f, Vector2(size.x - f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, size.y - 7), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Thema.LEISE)


func _get_tooltip(p: Vector2) -> String:
	var summe := 0.0
	for x: Dictionary in _reihe():
		summe += float(x.c)
	summe = maxf(maxf(summe, Spiel.d.load[stunde]), 1.0)
	var v := (p.x - LINKS) / (size.x - LINKS) * summe
	for x: Dictionary in _reihe():
		v -= float(x.c)
		if v < 0.0:
			return "%s, %s, %s" % [Spiel.ort(x.id).get("n", ""), Texte.t("brett.kosten", [roundi(x.w)]), Texte.t("leitung.last", [Texte.mw(x.g), Texte.mw(x.c)])]
	return ""
