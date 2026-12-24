class_name Schaltzeile
extends BaseButton
## Zeile zum An- und Abwaehlen: Haken, Name mit einem Satz darunter, rechts ein Wert.

var _t: Array = []
var _an := false
var _hell := 0.0


static func neu(name_: String, wert: String, unter: String, ton: Color, an: bool, tat: Callable) -> Schaltzeile:
	var k := Schaltzeile.new()
	k._t = [name_, wert, unter, ton]
	k._an = an
	k.custom_minimum_size.y = 48
	k.focus_mode = Control.FOCUS_NONE
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	k.pressed.connect(tat)
	return k


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()


func _draw() -> void:
	draw_style_box(Stil.flaeche(Werte.INNEN if _an else Color(Werte.INNEN, 0.35 + 0.4 * _hell)), Rect2(Vector2.ZERO, size))
	var k := Rect2(12, size.y * 0.5 - 10, 20, 20)
	if _an:
		draw_style_box(Stil.flaeche(Werte.STROM, 5.0, Vector2.ZERO), k)
		Symbole.zeichne(self, "haken", k.get_center(), 14, Werte.AUF_STROM, 4.0)
	else:
		draw_style_box(Stil.flaeche(Color.TRANSPARENT, 5.0, Vector2.ZERO, Werte.KONTUR, 2), k)
	var r := Stil.schreibe(self, _t[1], Vector2(size.x - 12, size.y * 0.5 + 6.0), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
	Stil.schreibe(self, Stil.kuerze(_t[0], size.x - r - 68.0, Werte.NORMAL), Vector2(44, 20), Werte.NORMAL)
	Stil.schreibe(self, _t[2], Vector2(44, 39), Werte.KLEIN, Werte.MITTEL, _t[3])
