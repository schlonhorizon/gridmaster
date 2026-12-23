class_name Geldfluss
extends Control
## Links, woher das Geld kommt, rechts, wohin es geht. Die Breite der Baender ist der Betrag.

signal geklickt(seite: String)

const RAND_TEXT := 216.0
const DICK := 14.0
const PLATZ := 40.0
const LUFT := 6.0

## [[Name, Betrag, Seite, Farbe]]
var rein: Array = []
var raus: Array = []
var _orte: Array = [[], []]
var _ueber := Vector2i(-1, -1)


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 320
	mouse_exited.connect(func() -> void:
		_ueber = Vector2i(-1, -1)
		queue_redraw())


static func _summe(a: Array) -> float:
	var s := 0.0
	for e: Array in a:
		s += float(e[1])
	return s


## So hoch wie moeglich, aber jeder Posten hat Platz fuer seinen Text.
func _hoehe(ganz: float) -> float:
	var h := size.y - 8.0
	for i in 60:
		var passt := true
		for l: Array in [rein, raus]:
			var s := -LUFT
			for e: Array in l:
				s += maxf(float(e[1]) / ganz * h, PLATZ) + LUFT
			passt = passt and s <= size.y - 8.0
		if passt:
			break
		h *= 0.95
	return h


func _draw() -> void:
	var ganz := maxf(_summe(rein), _summe(raus))
	if ganz <= 0.0 or size.x < 100.0:
		return
	var h := _hoehe(ganz)
	var mitte := roundf(size.x * 0.5)
	var oben := (size.y - h) * 0.5
	_orte = [[], []]
	for s in 2:
		var l: Array = [rein, raus][s]
		var braucht := -LUFT
		for e: Array in l:
			braucht += maxf(float(e[1]) / ganz * h, PLATZ) + LUFT
		var y := (size.y - braucht) * 0.5
		var m := oben
		for i in l.size():
			var e: Array = l[i]
			var dick := float(e[1]) / ganz * h
			var platz := maxf(dick, PLATZ)
			var yb := y + (platz - dick) * 0.5
			var an: bool = _ueber == Vector2i(s, i)
			var x := RAND_TEXT if s == 0 else size.x - RAND_TEXT
			_band(Vector2(x + (DICK if s == 0 else -DICK), yb), Vector2(mitte + (-DICK * 0.5 if s == 0 else DICK * 0.5), m), dick, Color(e[3], 0.5 if an else 0.3))
			draw_rect(Rect2(x if s == 0 else x - DICK, yb, DICK, maxf(2.0, dick)), e[3])
			var tx := x - 14.0 if s == 0 else x + 14.0
			var seite := 1.0 if s == 0 else 0.0
			var ym := y + platz * 0.5
			Stil.schreibe(self, Stil.kuerze(e[0], RAND_TEXT - 18.0, Werte.NORMAL), Vector2(tx, ym - 3.0), Werte.NORMAL, Werte.MITTEL, Werte.TEXT if an else Werte.LEISE, seite)
			Stil.schreibe(self, Texte.geld(e[1]), Vector2(tx, ym + 16.0), Werte.NORMAL, Werte.FETT, Werte.TEXT, seite)
			_orte[s].append(Vector2(y, y + platz))
			y += platz + LUFT
			m += dick
	draw_rect(Rect2(mitte - DICK * 0.5, oben, DICK, h), Werte.LEISE)


## Geschwungenes Band von a nach b, senkrecht gemessen ueberall gleich dick.
func _band(a: Vector2, b: Vector2, dick: float, ton: Color) -> void:
	var o := PackedVector2Array()
	for i in 33:
		var t := i / 32.0
		o.append(Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, smoothstep(0.0, 1.0, t))))
	var u := Vector2(0, maxf(1.0, dick))
	var f := PackedColorArray([ton, ton, ton])
	for i in 32:
		draw_primitive(PackedVector2Array([o[i], o[i + 1], o[i + 1] + u]), f, PackedVector2Array())
		draw_primitive(PackedVector2Array([o[i], o[i + 1] + u, o[i] + u]), f, PackedVector2Array())


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var p := (e as InputEventMouseMotion).position
		var s := 0 if p.x < size.x * 0.5 else 1
		var neu := Vector2i(-1, -1)
		for i in _orte[s].size():
			if p.y >= _orte[s][i].x and p.y <= _orte[s][i].y:
				neu = Vector2i(s, i)
		if neu != _ueber:
			_ueber = neu
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _seite() else Control.CURSOR_ARROW
			queue_redraw()
	elif e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and _seite():
		accept_event()
		geklickt.emit(_seite())


func _seite() -> String:
	var l: Array = [rein, raus][maxi(0, _ueber.x)]
	return l[_ueber.y][2] if _ueber.x >= 0 and _ueber.y < l.size() else ""
