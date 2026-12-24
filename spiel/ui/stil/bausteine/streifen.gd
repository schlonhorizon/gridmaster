class_name Streifen
extends RefCounted
## Farbige Flaeche, die vom Wetter abhaengt: dieselbe Farbe mit dunklen Schraegen darueber.
## Das Muster haengt an festen Stellen, damit nichts wandert, wenn sich die Flaeche aendert.

const KACHEL := 12.0

static var _bild: Texture2D


static func bild() -> Texture2D:
	if _bild == null:
		## Viermal so fein gemalt, damit die Kanten auch vergroessert weich sind
		_bild = Symbole._male("<svg xmlns='http://www.w3.org/2000/svg' width='12' height='12'><path d='M-3 3 L3 -3 M-3 15 L15 -3 M9 15 L15 9' stroke='#fff' stroke-width='4.2'/></svg>", 4.0)
	return _bild


## Die Zeichenflaeche muss das Bild wiederholen duerfen, siehe bereite_vor.
static func bereite_vor(k: CanvasItem) -> void:
	k.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	k.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


static func rechteck(auf: CanvasItem, r: Rect2, farbe: Color) -> void:
	auf.draw_rect(r, farbe)
	auf.draw_texture_rect_region(bild(), r, Rect2(r.position * 4.0, r.size * 4.0), Werte.STREIFEN)


static func form(auf: CanvasItem, p: PackedVector2Array, farbe: Color) -> void:
	auf.draw_colored_polygon(p, farbe)
	var uv := PackedVector2Array()
	for q in p:
		uv.append(q / KACHEL)
	auf.draw_colored_polygon(p, Werte.STREIFEN, uv, bild())


## Ein Stueck eines Balkens oder einer Legende, gestreift oder nicht
static func stueck(auf: CanvasItem, r: Rect2, art: String, farbe: Color) -> void:
	if art in Werte.GESTREIFT:
		rechteck(auf, r, farbe)
	else:
		auf.draw_rect(r, farbe)
