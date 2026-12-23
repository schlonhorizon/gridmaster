class_name Zeile
extends Control
## Links ein leises Wort, rechts der Wert. Der Wert darf eine Funktion sein, dann laeuft er mit.
## Links darf ein Begriff stehen: [reserve:Reserve] wird gepunktet unterstrichen und erklaert sich beim Ueberfahren.

var links := ""
var rechts := "":
	set(v):
		if v != rechts:
			rechts = v
			queue_redraw()
var ton := Werte.TEXT
## Steht leise vor dem Wert: vorher → nachher
var vorher := ""
## Breite des unterstrichenen Worts
var _begriff := 0.0
var _quelle: Callable
var _takt := 0.0


## wert: Text oder Funktion, die Text oder [Text, Farbe] liefert
static func neu(links_: String, wert: Variant, ton_: Color = Werte.TEXT, tipp: Variant = "") -> Zeile:
	var z := Zeile.new()
	z.links = links_
	z.ton = ton_
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Erklaertext.hat_marken(links_):
		var teile := links_.trim_prefix("[").split(":", true, 1)
		var wort := teile[1].get_slice("]", 0)
		z.links = teile[1].replace("]", "")
		z._begriff = Stil.schrift().get_string_size(wort, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
		var c := Control.new()
		c.size = Vector2(z._begriff + 4.0, 24)
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.mouse_default_cursor_shape = Control.CURSOR_HELP
		Tipp.begriff(c, teile[0])
		z.add_child(c)
	z.custom_minimum_size = Vector2(Stil.schrift().get_string_size(z.links, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x + 90.0, 24)
	if wert is Callable:
		z._quelle = wert
		z._hole()
	else:
		z.rechts = str(wert)
	if not (tipp is String and (tipp as String).is_empty()):
		z.mouse_filter = Control.MOUSE_FILTER_PASS
		Tipp.an(z, tipp)
	return z


## Was sich durch eine Entscheidung aendert
static func wechsel(links_: String, vorher_: String, nachher: String, ton_: Color = Werte.TEXT) -> Zeile:
	var z := neu(links_, nachher, ton_)
	z.vorher = vorher_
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
	var r := Stil.schreibe(self, rechts, Vector2(size.x, y), Werte.NORMAL, Werte.FETT, ton, 1.0)
	if vorher:
		var m := Vector2(size.x - r - 15.0, size.y * 0.5 + 0.5)
		draw_polyline(PackedVector2Array([m + Vector2(2, -4), m + Vector2(6, 0), m + Vector2(2, 4)]), Werte.LEISE, 1.6, true)
		draw_line(m - Vector2(6, 0), m + Vector2(6, 0), Werte.LEISE, 1.6, true)
		r += 30.0
		r += Stil.schreibe(self, vorher, Vector2(size.x - r, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE, 1.0)
	Stil.schreibe(self, Stil.kuerze(links, size.x - r - (10.0 if rechts else 0.0), Werte.NORMAL), Vector2(0, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
	if _begriff > 0.0:
		Erklaertext.punkte(self, Vector2(0, y + 4.0), _begriff)
