class_name Reiterknopf
extends BaseButton
## Reiter unter einem grossen Bereich: Symbol mit Namen daneben. Wird es eng, steht der Name darunter.

var symbol := ""
var name_ := ""
var gewaehlt := false:
	set(v):
		if v != gewaehlt:
			gewaehlt = v
			queue_redraw()
var _hell := 0.0


static func neu(symbol_: String, name__: String, tat: Callable, feld: Vector2) -> Reiterknopf:
	var k := Reiterknopf.new()
	k.symbol = symbol_
	k.name_ = name__
	k.size = feld
	k.focus_mode = Control.FOCUS_NONE
	k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	k.pressed.connect(tat)
	return k


func _process(dt: float) -> void:
	var z := 1.0 if is_hovered() else 0.0
	if _hell != z:
		_hell = move_toward(_hell, z, dt / Werte.KURZ)
		queue_redraw()


func _draw() -> void:
	var ton := Werte.TEXT if gewaehlt else Werte.LEISE
	var b := Stil.schrift(Werte.FETT).get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
	var m := size * 0.5
	if _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(3, 6, size.x - 6.0, size.y - 14.0))
	var halb := (b + 32.0) * 0.5
	if halb * 2.0 + 14.0 <= size.x:
		Symbole.zeichne(self, symbol, Vector2(m.x - halb + 12.0, m.y - 1.0), 24, ton)
		Stil.schreibe(self, name_, Vector2(m.x - halb + 32.0, m.y + 5.0), Werte.NORMAL, Werte.FETT, ton)
	else:
		halb = minf(size.x * 0.5 - 6.0, 24.0)
		Symbole.zeichne(self, symbol, Vector2(m.x, m.y - 9.0), 22, ton)
		Stil.schreibe(self, Stil.kuerze(name_, size.x - 4.0, Werte.KLEIN), Vector2(m.x, m.y + 17.0), Werte.KLEIN, Werte.MITTEL, ton, 0.5)
	if gewaehlt:
		draw_style_box(Stil.flaeche(Werte.STROM, 2.0), Rect2(m.x - halb, size.y - 6.0, halb * 2.0, 4))
