class_name Baukachel
extends BaseButton
## Ein Bauwerk oder eine Leitung in der Leiste: nur das Bild, gewaehlt mit gelbem Rahmen.

const GROSS := Vector2(92, 78)

var bild: Texture2D:
	set(v):
		bild = v
		queue_redraw()
## Strichdicke einer Leitung, 0 = Bauwerk mit Bild
var strich := 0.0
var gesperrt := false:
	set(v):
		gesperrt = v
		queue_redraw()
var gewaehlt := false:
	set(v):
		gewaehlt = v
		queue_redraw()
var _hell := 0.0


func _init() -> void:
	size = GROSS
	custom_minimum_size = GROSS
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, GROSS)
	if gewaehlt:
		draw_style_box(Stil.flaeche(Werte.INNEN, Werte.RUND_INNEN, Vector2.ZERO, Werte.STROM, 2), r)
	elif _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_INNEN), r)
	var a := Werte.GESPERRT if gesperrt else 1.0
	var m := GROSS * 0.5
	if strich > 0.0:
		var p := PackedVector2Array()
		Form.bogen(p, m + Vector2(-31, -12), m + Vector2(0, 22), m + Vector2(31, -12))
		## Deckend gemischt, sonst scheinen die runden Enden doppelt durch.
		var f := Werte.FLAECHE.lerp(Werte.TEXT, a)
		draw_polyline(p, f, strich, true)
		for e: Vector2 in [p[0], p[-1]]:
			draw_circle(e, strich * 0.5, f, true, -1.0, true)
	elif bild:
		var g := bild.get_size()
		var f := minf(76.0 / g.x, 64.0 / g.y) * (1.0 + 0.05 * _hell)
		draw_texture_rect(bild, Rect2(m - g * f * 0.5, g * f), false, Color(1, 1, 1, a))
