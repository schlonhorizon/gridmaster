class_name Kennzahl
extends BaseButton
## Eine wichtige Zahl mit Symbol. Laeuft weich zum neuen Wert. Darunter, was sie bedeutet.

var symbol := ""
var name_ := ""
var ton := Werte.TEXT
var _wert := 0.0
var _zeigt := 0.0
var _text: Callable
var _neu := true
var _hell := 0.0


## text_: Funktion Zahl -> Text
static func neu(symbol_: String, name__: String, text_: Callable, tat: Callable = Callable(), tipp: Variant = "") -> Kennzahl:
	var k := Kennzahl.new()
	k.symbol = symbol_
	k.name_ = name__
	k._text = text_
	k.custom_minimum_size = Vector2(150, 56)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.focus_mode = Control.FOCUS_NONE
	if tat.is_valid():
		k.pressed.connect(tat)
		k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Tipp.an(k, tipp)
	return k


func setze(v: float, ton_: Color = Werte.TEXT) -> void:
	_wert = v
	ton = ton_
	if _neu:
		_zeigt = v
		_neu = false
	queue_redraw()


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() and not pressed.get_connections().is_empty() else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()
	if _zeigt != _wert:
		_zeigt = lerpf(_zeigt, _wert, Stil.weich(dt, 0.15))
		if absf(_zeigt - _wert) < absf(_wert) * 0.001 + 0.001:
			_zeigt = _wert
		queue_redraw()


func _draw() -> void:
	if _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
	Symbole.zeichne(self, symbol, Vector2(24, size.y * 0.5), 26, Werte.TEXT)
	Stil.schreibe(self, _text.call(_zeigt) if _text.is_valid() else "", Vector2(48, 25), Werte.GROSS, Werte.FETT, ton)
	Stil.schreibe(self, name_, Vector2(48, 44), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
