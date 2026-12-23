class_name Symbolknopf
extends BaseButton
## Nur ein Symbol, der Name kommt beim Ueberfahren. Kann gewaehlt sein (Strich darunter) und eine Marke tragen.

var symbol := ""
var gross := 30.0
var gewaehlt := false:
	set(v):
		if v != gewaehlt:
			gewaehlt = v
			queue_redraw()
## Kleiner gelber Punkt oder eine Zahl, "" fuer nichts, "." fuer den Punkt
var marke := "":
	set(v):
		if v != marke:
			marke = v
			queue_redraw()
## Noch nicht dran: blass, ohne Wirkung
var gesperrt := false:
	set(v):
		if v != gesperrt:
			gesperrt = v
			mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_POINTING_HAND
			queue_redraw()
var _hell := 0.0


static func neu(symbol_: String, tipp: Variant, tat: Callable, feld: Vector2 = Vector2(66, 54), gross_: float = 30.0) -> Symbolknopf:
	var k := Symbolknopf.new()
	k.symbol = symbol_
	k.gross = gross_
	k.custom_minimum_size = feld
	k.size = feld
	k.focus_mode = Control.FOCUS_NONE
	k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if tat.is_valid():
		k.pressed.connect(tat)
	Tipp.an(k, tipp)
	return k


func _process(dt: float) -> void:
	var z := 1.0 if is_hovered() else 0.0
	if not is_equal_approx(_hell, z):
		_hell = move_toward(_hell, z, dt / Werte.KURZ)
		queue_redraw()


func _draw() -> void:
	var m := size * 0.5
	if _hell > 0.0 and not gesperrt:
		var r := Rect2(m - Vector2(24, 21), Vector2(48, 42))
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), r)
	Symbole.zeichne(self, symbol, m + Vector2(0, 1.0 if is_pressed() else 0.0), gross, Color(Werte.KONTUR, 0.8) if gesperrt else Werte.TEXT)
	if gewaehlt:
		draw_style_box(Stil.flaeche(Werte.STROM, 2.0), Rect2(m.x - 19.0, size.y - 9.0, 38, 4))
	if marke == ".":
		var p := Vector2(size.x - 19.0, 14.0)
		draw_circle(p, 6.0, Werte.FLAECHE, true, -1.0, true)
		draw_circle(p, 4.6, Werte.STROM, true, -1.0, true)
	elif marke:
		var b := maxf(18.0, Stil.schrift(Werte.STARK).get_string_size(marke, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 9.0)
		var r := Rect2(size.x - 22.0 - b * 0.5 + 2.0, 5.0, b, 18.0)
		draw_style_box(Stil.flaeche(Werte.FLAECHE, 11.0), r.grow(2.0))
		draw_style_box(Stil.flaeche(Werte.STROM, 9.0), r)
		Stil.schreibe(self, marke, Vector2(r.get_center().x, r.position.y + 14.0), Werte.KLEIN, Werte.STARK, Werte.AUF_STROM, 0.5)
