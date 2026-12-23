class_name Radkachel
extends BaseButton
## Eine Moeglichkeit im Auswahlrad: runde Scheibe mit dem Bild des Bauwerks. Name und Preis stehen in der Mitte.

var bild: Texture2D
## Statt des Bilds ein Symbol, fuer Taten an einem Ort
var symbol := ""
var blass := false
## Station auf halbem Weg statt am Ziel
var zwischen := false
var _hell := 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) < size.x * 0.5


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()


func _draw() -> void:
	var m := size * 0.5
	var r := m.x - 3.0
	for i in 4:
		draw_circle(m + Vector2(0, 2), r + 7.0 - i * 2.0, Color(Werte.SCHATTEN, 0.05), true, -1.0, true)
	draw_circle(m, r, Werte.FLAECHE.lerp(Werte.INNEN, _hell), true, -1.0, true)
	draw_arc(m, r - 0.75, 0, TAU, 48, Werte.STROM if _hell > 0.0 or zwischen else Werte.KONTUR, 1.5 + 1.5 * _hell, true)
	if symbol:
		Symbole.zeichne(self, symbol, m, 30.0 + 2.0 * _hell, Color(Werte.TEXT, 0.4 if blass else 1.0), 2.0)
	elif bild:
		var g := bild.get_size()
		var f := minf(56.0 / g.x, 48.0 / g.y) * (1.0 + 0.06 * _hell)
		draw_texture_rect(bild, Rect2(m - g * f * 0.5, g * f), false, Color(1, 1, 1, 0.4 if blass else 1.0))
