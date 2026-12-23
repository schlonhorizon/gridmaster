class_name Wahlschiene
extends Control
## Mehrere Moeglichkeiten in einer Schiene, eine davon gelb. Eintrag: [fett, dahinter, geht, tipp]

signal gewaehlt(i: int)

var eintraege: Array = []:
	set(v):
		if v != eintraege:
			eintraege = v
			_messe()
			queue_redraw()
var wahl := 0:
	set(v):
		if v != wahl:
			wahl = v
			queue_redraw()
## Alle Teile gleich breit, sonst nach Text
var gleich := true
var _ueber := -1
var _wo := 0.0
var _grenzen := PackedFloat32Array()


static func neu(liste: Array, tat: Callable, gleich_: bool = true, hoch: float = 36.0) -> Wahlschiene:
	var w := Wahlschiene.new()
	w.gleich = gleich_
	w.custom_minimum_size.y = hoch
	w.eintraege = liste
	if tat.is_valid():
		w.gewaehlt.connect(tat)
	return w


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func() -> void:
		_ueber = -1
		queue_redraw())
	resized.connect(_messe)
	Tipp.an(self, func() -> Variant: return eintraege[_ueber][3] if _ueber >= 0 and _ueber < eintraege.size() and eintraege[_ueber].size() > 3 else "")


func _messe() -> void:
	var breiten: Array[float] = []
	var ganz := 0.0
	for e: Array in eintraege:
		var b := _breite(e) + 28.0
		breiten.append(b)
		ganz += b
	if not gleich:
		custom_minimum_size.x = ganz
	_grenzen = PackedFloat32Array([0.0])
	for b in breiten:
		_grenzen.append(_grenzen[-1] + (maxf(size.x, 1.0) / breiten.size() if gleich else b * maxf(1.0, size.x / maxf(ganz, 1.0))))


static func _breite(e: Array) -> float:
	var b := Stil.schrift(Werte.FETT).get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
	if e[1]:
		b += 5.0 + Stil.schrift().get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
	return b


func _bei(x: float) -> int:
	for i in eintraege.size():
		if x < _grenzen[i + 1]:
			return i
	return eintraege.size() - 1


func _gui_input(e: InputEvent) -> void:
	if eintraege.is_empty():
		return
	if e is InputEventMouseMotion:
		var i := _bei((e as InputEventMouseMotion).position.x)
		if i != _ueber:
			_ueber = i
			queue_redraw()
	elif e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var i := _bei((e as InputEventMouseButton).position.x)
		if eintraege[i][2]:
			wahl = i
			gewaehlt.emit(i)


func _process(dt: float) -> void:
	if wahl < 0 or wahl >= eintraege.size():
		return
	var z := float(wahl)
	if not is_equal_approx(_wo, z):
		_wo = lerpf(_wo, z, Stil.weich(dt)) if absf(_wo - z) > 0.01 else z
		queue_redraw()


func _draw() -> void:
	draw_style_box(Stil.flaeche(Werte.INNEN, 10.0), Rect2(Vector2.ZERO, size))
	if eintraege.is_empty():
		return
	if wahl >= 0 and wahl < eintraege.size():
		var i := clampi(int(_wo), 0, eintraege.size() - 1)
		var j := mini(i + 1, eintraege.size() - 1)
		var t := _wo - i
		var x := lerpf(_grenzen[i], _grenzen[j], t)
		var b := lerpf(_grenzen[i + 1] - _grenzen[i], _grenzen[j + 1] - _grenzen[j], t)
		draw_style_box(Stil.flaeche(Werte.STROM, 10.0), Rect2(x, 0, b, size.y))
	for i in eintraege.size():
		var e: Array = eintraege[i]
		var f := Werte.AUF_STROM if i == wahl and absf(_wo - i) < 0.5 else Werte.TEXT
		f.a = 1.0 if e[2] else Werte.AUS
		if i == _ueber and i != wahl and e[2]:
			draw_style_box(Stil.flaeche(Color(Werte.KONTUR, 0.35), 10.0), Rect2(_grenzen[i], 0, _grenzen[i + 1] - _grenzen[i], size.y))
		var x := (_grenzen[i] + _grenzen[i + 1] - _breite(e)) * 0.5
		var y := size.y * 0.5 + 6.0
		x += Stil.schreibe(self, e[0], Vector2(x, y), Werte.NORMAL, Werte.FETT, f) + 5.0
		if e[1]:
			Stil.schreibe(self, e[1], Vector2(x, y), Werte.NORMAL, Werte.MITTEL, f)
