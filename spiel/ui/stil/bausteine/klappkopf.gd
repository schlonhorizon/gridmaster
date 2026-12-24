class_name Klappkopf
extends BaseButton
## Ueberschrift, unter der sich etwas auf- und zuklappen laesst.

var _titel := ""
var _dazu := ""
var _rechts := ""
var _auf := true
var _hell := 0.0


static func neu(titel: String, dazu: String, auf: bool, tat: Callable, rechts: String = "") -> Klappkopf:
	var k := Klappkopf.new()
	k._titel = titel
	k._dazu = dazu
	k._rechts = rechts
	k._auf = auf
	k.custom_minimum_size.y = 32
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	if _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
	var y := size.y * 0.5
	Symbole.zeichne(self, "runter" if _auf else "weiter", Vector2(12, y), 14, Werte.LEISE, 3.0)
	var b := Stil.schreibe(self, _titel, Vector2(28, y + 6.0), Werte.NORMAL, Werte.FETT)
	Stil.schreibe(self, _dazu, Vector2(38.0 + b, y + 6.0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
	Stil.schreibe(self, _rechts, Vector2(size.x - 8.0, y + 6.0), Werte.NORMAL, Werte.FETT, Werte.LEISE, 1.0)
