class_name Eintrag
extends BaseButton
## Eine anklickbare Zeile: Symbol, Text, rechts eine Zahl. Gewaehlt mit gelbem Symbol auf der Vertiefung.

var symbol := ""
var text := "":
	set(v):
		text = v
		queue_redraw()
var rechts := "":
	set(v):
		rechts = v
		queue_redraw()
var rechts_ton := Werte.TEXT
var an := false:
	set(v):
		an = v
		queue_redraw()
var _hell := 0.0


static func neu(symbol_: String, text_: String, tat: Callable, rechts_: String = "", ton: Color = Werte.TEXT) -> Eintrag:
	var e := Eintrag.new()
	e.symbol = symbol_
	e.text = text_
	e.rechts = rechts_
	e.rechts_ton = ton
	e.custom_minimum_size.y = 38
	e.focus_mode = Control.FOCUS_NONE
	e.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if tat.is_valid():
		e.pressed.connect(tat)
	return e


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() and not disabled else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()


func _draw() -> void:
	if an or _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, 1.0 if an else _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
	var x := 10.0
	var a := Werte.AUS if disabled else 1.0
	if symbol:
		Symbole.zeichne(self, symbol, Vector2(22, size.y * 0.5), 24, Color(Werte.STROM if an else Werte.TEXT, a))
		x = 44.0
	Stil.schreibe(self, text, Vector2(x, size.y * 0.5 + 6.0), Werte.NORMAL, Werte.FETT if an else Werte.MITTEL, Color(Werte.TEXT, a))
	if rechts:
		Stil.schreibe(self, rechts, Vector2(size.x - 10.0, size.y * 0.5 + 6.0), Werte.NORMAL, Werte.FETT, Color(rechts_ton, a), 1.0)
