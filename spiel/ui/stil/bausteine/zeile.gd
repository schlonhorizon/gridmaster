class_name Zeile
extends Control
## Links ein leises Wort, rechts der Wert. Der Wert darf eine Funktion sein, dann laeuft er mit.

var links := ""
var rechts := "":
	set(v):
		if v != rechts:
			rechts = v
			queue_redraw()
var ton := Werte.TEXT
var _quelle: Callable
var _takt := 0.0


## wert: Text oder Funktion, die Text oder [Text, Farbe] liefert
static func neu(links_: String, wert: Variant, ton_: Color = Werte.TEXT, tipp: Variant = "") -> Zeile:
	var z := Zeile.new()
	z.links = links_
	z.ton = ton_
	z.custom_minimum_size = Vector2(Stil.schrift().get_string_size(links_, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x + 90.0, 24)
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wert is Callable:
		z._quelle = wert
		z._hole()
	else:
		z.rechts = str(wert)
	if not (tipp is String and (tipp as String).is_empty()):
		z.mouse_filter = Control.MOUSE_FILTER_PASS
		Tipp.an(z, tipp)
	return z


func _hole() -> void:
	var w: Variant = _quelle.call()
	if w is Array:
		ton = w[1]
		rechts = w[0]
	else:
		rechts = str(w)


func _process(dt: float) -> void:
	if not _quelle.is_valid():
		set_process(false)
		return
	_takt += dt
	if _takt > 0.15:
		_takt = 0.0
		_hole()


func _draw() -> void:
	var y := size.y * 0.5 + 6.0
	var r := Stil.schrift(Werte.FETT).get_string_size(rechts, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
	Stil.schreibe(self, Stil.kuerze(links, size.x - r - (10.0 if rechts else 0.0), Werte.NORMAL), Vector2(0, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
	Stil.schreibe(self, rechts, Vector2(size.x, y), Werte.NORMAL, Werte.FETT, ton, 1.0)
