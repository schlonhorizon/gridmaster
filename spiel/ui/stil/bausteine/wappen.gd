class_name Wappen
extends Control
## Wappen einer Baufirma: Schild in ihrer Farbe mit Zeichen. Gibt es eins von den Modellen, gilt das.

## Einmal geladen und behalten, sonst ist das Bild beim Zeichnen schon wieder weg.
static var _zeichen: Dictionary = {}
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
	var g := minf(r.size.x / 0.86, r.size.y)
	var feld := Rect2(r.get_center() - Vector2(g, g) * 0.5, Vector2(g, g))
	auf.draw_set_transform(feld.position, 0.0, Vector2(g, g) / 48.0)
	auf.draw_colored_polygon(_form(firma), farben[0])
	auf.draw_set_transform(Vector2.ZERO)
	var pfad := "res://modelle/symbole/%s.svg" % firma
	if not _zeichen.has(firma):
		_zeichen[firma] = load(pfad) if ResourceLoader.exists(pfad) else null
	if _zeichen[firma]:
		auf.draw_texture_rect(_zeichen[firma], feld, false, farben[1])
	else:
		Symbole.zeichne(auf, "bautrupp", feld.get_center(), g * 0.56, farben[1])


## Umriss wie im Zeichen der Firma, in dessen 48er Raster
static func _form(firma: String) -> PackedVector2Array:
	var p := PackedVector2Array()
	match firma:
		"firma_2":
			p = PackedVector2Array([Vector2(24, 3), Vector2(43, 14), Vector2(43, 34), Vector2(24, 45), Vector2(5, 34), Vector2(5, 14)])
		"firma_3":
			for i in 40:
				p.append(Vector2(24, 24) + Vector2.from_angle(TAU * i / 40.0) * 20.0)
		"firma_4":
			for i in 21:
				p.append(Vector2(24, 19) + Vector2.from_angle(PI + PI * i / 20.0) * 18.0)
			p.append_array([Vector2(42, 32), Vector2(24, 44), Vector2(6, 32)])
		_:
			p = PackedVector2Array([Vector2(6, 6), Vector2(42, 6), Vector2(42, 24)])
			for i in range(1, 9):
				p.append(Vector2(42, 24).bezier_interpolate(Vector2(42, 32), Vector2(36, 39.2), Vector2(24, 44), i / 8.0))
			for i in range(1, 8):
				p.append(Vector2(24, 44).bezier_interpolate(Vector2(12, 39.2), Vector2(6, 32), Vector2(6, 24), i / 8.0))
	return p
