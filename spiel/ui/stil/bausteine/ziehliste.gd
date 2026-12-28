class_name Ziehliste
extends Control
## Reihenfolge, die man mit der Maus zieht. Am Rand eines Rollbereichs rollt sie mit.
## Eintrag: {id, text, dazu, rechts, bild, fest: true} Was fest ist, bleibt oben stehen.

signal neu(ids: Array)
## Kreuz am Ende der Zeile, nur bei Eintraegen mit weg = true
signal raus(id: String)

const HOCH := 42.0
const RAND := 46.0
const KREUZ := 36.0

var eintraege: Array = []
## Ohne eigene Reihenfolge stehen keine Zahlen davor.
var gezaehlt := true
var _griff := -1
var _platz := -1
var _ab := 0.0
var _ueber := -1
## Letzte Stelle der Maus im Bild. Bleibt gueltig, waehrend die Liste darunter wegrollt.
var _maus := Vector2.ZERO
var _druck := Vector2.ZERO
var _zieht := false


static func bau(liste: Array, gezaehlt_: bool, tat: Callable) -> Ziehliste:
	var z := Ziehliste.new()
	z.eintraege = liste
	z.gezaehlt = gezaehlt_
	z.custom_minimum_size.y = liste.size() * HOCH
	z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z.mouse_filter = Control.MOUSE_FILTER_PASS
	z.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z.neu.connect(tat)
	z.mouse_exited.connect(func() -> void:
		z._ueber = -1
		z.queue_redraw())
	return z


func _fest() -> int:
	var n := 0
	for e: Dictionary in eintraege:
		n += 1 if e.get("fest", false) else 0
	return n


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_maus = get_global_transform() * (e as InputEventMouse).position
		_zieht = _griff >= 0 and (_zieht or _maus.distance_to(_druck) > 6.0)
	if e is InputEventMouseMotion:
		var i := floori((e as InputEventMouseMotion).position.y / HOCH)
		if i != _ueber:
			_ueber = i
			var geht := i >= _fest() and i < eintraege.size()
			mouse_default_cursor_shape = Control.CURSOR_MOVE if geht or _griff >= 0 else Control.CURSOR_ARROW
			queue_redraw()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var y := (e as InputEventMouseButton).position.y
		if e.is_pressed():
			var i := floori(y / HOCH)
			if i >= 0 and i < eintraege.size() and eintraege[i].get("weg", false) and (e as InputEventMouseButton).position.x > size.x - KREUZ:
				raus.emit(eintraege[i].id)
			elif i >= _fest() and i < eintraege.size():
				_griff = i
				_platz = i
				_ab = y - i * HOCH
				_druck = _maus
				_zieht = false
		elif _griff >= 0:
			_lass_los()
		accept_event()


func _lass_los() -> void:
	var von := _griff
	var nach := _platz
	_griff = -1
	_zieht = false
	if von != nach:
		eintraege.insert(nach, eintraege.pop_at(von))
		neu.emit(eintraege.map(func(x: Dictionary) -> String: return x.id))
	queue_redraw()


func _process(dt: float) -> void:
	if not _zieht:
		return
	var y := _y()
	_platz = clampi(floori((y - _ab) / HOCH + 0.5), _fest(), eintraege.size() - 1)
	var r := _rolle()
	if r:
		var my := (r.get_global_transform().affine_inverse() * _maus).y
		if my < RAND:
			r.scroll_vertical -= ceili((RAND - my) * 14.0 * dt)
		elif my > r.size.y - RAND:
			r.scroll_vertical += ceili((my - r.size.y + RAND) * 14.0 * dt)
	queue_redraw()


func _y() -> float:
	return (get_global_transform().affine_inverse() * _maus).y


func _rolle() -> ScrollContainer:
	var p := get_parent()
	while p and not p is ScrollContainer:
		p = p.get_parent()
	return p


func _draw() -> void:
	for i in eintraege.size():
		if i == _griff and _zieht:
			continue
		var j := i
		if _zieht:
			j = i - 1 if i > _griff and i <= _platz else i + 1 if i < _griff and i >= _platz else i
		_zeile(i, j, j * HOCH, false)
	if _zieht:
		_zeile(_griff, _platz, clampf(_y() - _ab, 0.0, size.y - HOCH), true)


func _zeile(i: int, stelle: int, y: float, oben: bool) -> void:
	var e: Dictionary = eintraege[i]
	var m := y + HOCH * 0.5
	var r := Rect2(0, y + 2.0, size.x, HOCH - 4.0)
	var fest: bool = e.get("fest", false)
	if oben:
		draw_style_box(Stil.flaeche(Werte.INNEN, Werte.RUND_KNOPF, Vector2.ZERO, Werte.STROM, 2), r)
	elif i == _ueber and not fest and _griff < 0:
		draw_style_box(Stil.flaeche(Werte.INNEN, Werte.RUND_KNOPF), r)
	else:
		draw_line(Vector2(12, y + HOCH - 0.5), Vector2(size.x - 12.0, y + HOCH - 0.5), Color(Werte.KONTUR, 0.22), 1.0)
	if fest:
		Symbole.zeichne(self, "schloss", Vector2(20, m), 16, Werte.LEISE)
	else:
		for k in 3:
			var ton := Werte.TEXT if oben or i == _ueber else Werte.LEISE
			draw_line(Vector2(13, m - 5.0 + k * 5.0), Vector2(27, m - 5.0 + k * 5.0), ton, 2.0)
	var x := 42.0
	if gezaehlt and not fest:
		Stil.schreibe(self, "%d." % (stelle - _fest() + 1), Vector2(66, m + 6.0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE, 1.0)
		x = 76.0
	var b: Texture2D = e.get("bild")
	if b:
		var g := b.get_size()
		var f := minf(38.0 / g.x, 32.0 / g.y)
		draw_texture_rect(b, Rect2(Vector2(x + 19.0, m) - g * f * 0.5, g * f), false)
	x += 48.0
	## Der Name bekommt, was rechts und dahinter uebrig bleibt.
	var f_ := Stil.schrift()
	var dazu := f_.get_string_size(e.get("dazu", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
	var rechts := f_.get_string_size(e.get("rechts", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
	var platz := size.x - x - dazu - rechts - 40.0 - (KREUZ if e.get("weg", false) else 12.0)
	x += Stil.schreibe(self, Stil.kuerze(e.text, maxf(platz, 60.0), Werte.NORMAL, Werte.FETT), Vector2(x, m + 6.0), Werte.NORMAL, Werte.FETT) + 14.0
	Stil.schreibe(self, e.get("dazu", ""), Vector2(x, m + 6.0), Werte.NORMAL, Werte.MITTEL, e.get("ton", Werte.LEISE))
	var ende := 12.0
	if e.get("weg", false):
		ende = KREUZ + 6.0
		Symbole.zeichne(self, "kreuz", Vector2(size.x - KREUZ * 0.5, m), 15, Werte.TEXT if i == _ueber else Werte.LEISE, 2.6)
	Stil.schreibe(self, e.get("rechts", ""), Vector2(size.x - ende, m + 6.0), Werte.NORMAL, Werte.MITTEL, Werte.TEXT, 1.0)
