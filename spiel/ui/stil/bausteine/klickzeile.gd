class_name Klickzeile
extends BaseButton
## Eine Zeile, die irgendwohin fuehrt: links Name, rechts Wert, wahlweise ein Zeichen davor.

var _links := ""
var _rechts := ""
var _ton := Werte.TEXT
var _symbol := ""
var _symbolton := Werte.TEXT
var _hell := 0.0


static func neu(links: String, rechts: String, tat: Callable, ton: Color = Werte.TEXT, symbol: String = "", symbolton: Color = Werte.TEXT) -> Klickzeile:
	var k := Klickzeile.new()
	k._links = links
	k._rechts = rechts
	k._ton = ton
	k._symbol = symbol
	k._symbolton = symbolton
	k.custom_minimum_size.y = 32
	k.focus_mode = Control.FOCUS_NONE
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if tat.is_valid():
		k.pressed.connect(tat)
	return k


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()


func _draw() -> void:
	if _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell)), Rect2(-8, 0, size.x + 16, size.y))
	var y := size.y * 0.5 + 6.0
	var x := 0.0
	if _symbol:
		Symbole.zeichne(self, _symbol, Vector2(9, size.y * 0.5), 18, _symbolton)
		x = 28.0
	var r := Stil.schreibe(self, _rechts, Vector2(size.x, y), Werte.NORMAL, Werte.FETT, _ton, 1.0)
	Stil.schreibe(self, Stil.kuerze(_links, size.x - x - r - 12.0, Werte.NORMAL), Vector2(x, y), Werte.NORMAL)
