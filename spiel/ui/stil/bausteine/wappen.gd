class_name Wappen
extends Control
## Wappen einer Baufirma: Schild in ihrer Farbe mit Zeichen. Gibt es eins von den Modellen, gilt das.

var _firma := ""


static func neu(firma: String, gross: float = 40.0) -> Wappen:
	var w := Wappen.new()
	w._firma = firma
	w.custom_minimum_size = Vector2(gross * 0.86, gross)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return w


func _draw() -> void:
	zeichne(self, Rect2(Vector2.ZERO, custom_minimum_size), _firma)


static func zeichne(auf: CanvasItem, r: Rect2, firma: String) -> void:
	var farben: Array = Werte.FIRMA.get(firma, [Werte.INNEN, Werte.TEXT])
	var p := PackedVector2Array()
	var a := r.position
	var g := r.size
	for q: Vector2 in [Vector2(0.0, 0.06), Vector2(0.5, 0.0), Vector2(1.0, 0.06), Vector2(1.0, 0.52), Vector2(0.94, 0.7), Vector2(0.78, 0.86), Vector2(0.5, 1.0), Vector2(0.22, 0.86), Vector2(0.06, 0.7), Vector2(0.0, 0.52)]:
		p.append(a + q * g)
	auf.draw_colored_polygon(p, farben[0])
	p.append(p[0])
	auf.draw_polyline(p, farben[1], maxf(1.5, g.y * 0.045), true)
	Symbole.zeichne(auf, {firma_1 = "mast", firma_2 = "werk", firma_3 = "wind", firma_4 = "hammer"}.get(firma, "bautrupp"), a + g * Vector2(0.5, 0.47), g.y * 0.56, farben[1])
