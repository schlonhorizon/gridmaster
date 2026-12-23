class_name Spannbalken
extends RefCounted
## Ein Balken mit Schwankungsbereich: voll bis zum sicheren Wert, gestreift bis zum hoechsten, weisser Strich fuer jetzt.
## Was ueber `gedeckt` hinausgeht, ist gelb.


static func zeichne(auf: CanvasItem, r: Rect2, ganz: float, tief: float, hoch: float, farbe: Color, jetzt: float = -1.0, gedeckt: float = INF, bahn: Color = Werte.INNEN) -> void:
	auf.draw_style_box(Stil.flaeche(bahn, 2.0), r)
	if ganz <= 0.0:
		return
	var f := r.size.x / ganz
	var a := minf(tief * f, r.size.x)
	var b := minf(hoch * f, r.size.x)
	var g := minf(gedeckt * f, r.size.x) if gedeckt < 1e9 else b
	if a > 0.5:
		auf.draw_style_box(Stil.flaeche(farbe, 2.0), Rect2(r.position, Vector2(minf(a, maxf(g, 0.0)) if gedeckt < 1e9 else a, r.size.y)))
	if minf(b, g) - a > 0.5:
		streifen(auf, Rect2(r.position.x + a, r.position.y, minf(b, g) - a, r.size.y), farbe)
	if b - g > 0.5:
		auf.draw_style_box(Stil.flaeche(Werte.STROM, 2.0), Rect2(r.position.x + g, r.position.y, b - g, r.size.y))
	if jetzt >= 0.0:
		var x := r.position.x + clampf(jetzt * f, 0.0, r.size.x)
		auf.draw_rect(Rect2(x - 3.0, r.position.y - 4.0, 6.0, r.size.y + 8.0), Werte.FLAECHE)
		auf.draw_rect(Rect2(x - 1.5, r.position.y - 4.0, 3.0, r.size.y + 8.0), Werte.TEXT)


## Schraege Streifen: hoechstens so viel, aber nicht sicher
static func streifen(auf: CanvasItem, r: Rect2, farbe: Color) -> void:
	auf.draw_rect(r, Color(farbe, 0.28))
	var h := r.size.y
	var schritt := 9.0
	## Alle Streifen haengen am selben Raster, damit nichts wandert, wenn sich der Balken aendert.
	var x := floorf((r.position.x - h) / schritt) * schritt
	var kante := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	while x < r.end.x:
		var p := PackedVector2Array([Vector2(x, r.end.y), Vector2(x + 4.5, r.end.y), Vector2(x + 4.5 + h, r.position.y), Vector2(x + h, r.position.y)])
		if x >= r.position.x and x + 4.5 + h <= r.end.x:
			auf.draw_colored_polygon(p, Color(farbe, 0.72))
		else:
			for q: PackedVector2Array in Geometry2D.intersect_polygons(p, kante):
				if q.size() > 2 and absf(_flaeche(q)) > 0.5:
					auf.draw_colored_polygon(q, Color(farbe, 0.72))
		x += schritt


static func _flaeche(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5
