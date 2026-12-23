class_name Fristsymbol
extends BaseButton
## Eine Entscheidung oder Warnung mit Frist: Bild im Kreis, Ring zeigt die Restzeit, darunter die Zeit.

const GROSS := Vector2(78, 94)

var bild: Texture2D
var symbol := ""
var rest := ""
## Ringfuellung 0 bis 1
var anteil := 1.0
var dringend := false
## Kleine Zahl oben rechts, zum Beispiel wie viele Kunden warten
var zahl := ""
var _hell := 0.0
var _zeit := randf() * 6.0
var _auf := 0.0


static func neu(tipp: Variant, tat: Callable) -> Fristsymbol:
	var f := Fristsymbol.new()
	f.custom_minimum_size = GROSS
	f.focus_mode = Control.FOCUS_NONE
	f.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if tat.is_valid():
		f.pressed.connect(tat)
	Tipp.an(f, tipp)
	return f


func _process(dt: float) -> void:
	_zeit += dt
	_hell = move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	_auf = lerpf(_auf, 1.0, Stil.weich(dt, 0.09)) if _auf < 0.995 else 1.0
	queue_redraw()


func _draw() -> void:
	var m := Vector2(39, 36)
	var puls := (0.5 + 0.5 * sin(_zeit * (3.4 if dringend else 1.7))) if Stil.bewegt else 0.0
	var g := (0.7 + 0.3 * _auf) * (1.0 + 0.04 * _hell + 0.015 * puls)
	draw_set_transform(m, 0.0, Vector2.ONE * g)
	modulate.a = _auf
	var ton := Werte.DRINGEND if dringend else Werte.STROM
	for i in 5:
		draw_circle(Vector2(0, 2), 36.0 + 9.0 - i * 2.0, Color(Werte.SCHATTEN, 0.035), true, -1.0, true)
	draw_circle(Vector2.ZERO, 36.0 + 3.0 * puls, Color(ton, 0.16 * puls), true, -1.0, true)
	draw_circle(Vector2.ZERO, 36.0, Werte.FLAECHE, true, -1.0, true)
	draw_arc(Vector2.ZERO, 30.0, 0, TAU, 48, Werte.INNEN, 4.0, true)
	if anteil > 0.0:
		draw_arc(Vector2.ZERO, 30.0, -PI * 0.5, -PI * 0.5 + TAU * minf(anteil, 1.0), 48, ton, 4.0, true)
	if bild:
		var b := bild.get_size()
		var f := minf(50.0 / b.x, 42.0 / b.y)
		draw_texture_rect(bild, Rect2(-b * f * 0.5, b * f), false)
	elif symbol:
		Symbole.zeichne(self, symbol, Vector2.ZERO, 34, Werte.TEXT)
	draw_set_transform(Vector2.ZERO)
	if rest:
		var b := Stil.schrift(Werte.FETT).get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 20.0
		draw_style_box(Stil.flaeche(Werte.FLAECHE, 10.0), Rect2(m.x - b * 0.5, 64, b, 24))
		Stil.schreibe(self, rest, Vector2(m.x, 81), Werte.KLEIN, Werte.FETT, Werte.ROT if dringend else Werte.TEXT, 0.5)
	if zahl:
		draw_circle(Vector2(64, 12), 12.0, Werte.FLAECHE, true, -1.0, true)
		draw_circle(Vector2(64, 12), 10.0, Werte.STROM, true, -1.0, true)
		Stil.schreibe(self, zahl, Vector2(64, 17), Werte.KLEIN, Werte.STARK, Werte.AUF_STROM, 0.5)
