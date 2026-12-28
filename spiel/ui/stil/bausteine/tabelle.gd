class_name Tabelle
extends ScrollContainer
## Tabelle mit festen Spalten. Klick auf einen Spaltenkopf sortiert, Klick auf eine Zeile tut etwas.
##
## spalten: [[Name, Anteil der Breite, rechtsbuendig]]
## zeilen:  [{zellen: [...], tat: Callable, hell: bool, sortier: [...]}]
## Zwischenzeile: {kopf: Text, dazu: Text, rechts: Text, ton: Farbe}, sortiert wird nur innerhalb ihres Abschnitts.
##   Mit gruppe: Name laesst sie sich zuklappen, zu: true heisst anfangs zu.
##   summe: [null, Zelle, ...] steht unter den Spalten statt rechts, stift: Callable ist ein Knopf hinter dem Namen.
## haken: 0 aus, 1 an, 2 teils. Bei einer Zwischenzeile gehoert haken_tat dazu, bei einer Zeile reicht tat.
## Zelle:   Text | [Text, Farbe] | {balken: 0..1, text, ton, platz (fuer den Text)} | {bild, text} | {symbol, text}

const HOCH := 40.0
const KOPF := 30.0

var _spalten: Array = []
var _zeilen: Array = []
var _nach := -1
var _ab := true
var _v := Stil.stapel(0)
## Merkt sich Sortierung und Rollstand ueber einen Neubau hinweg
var _merk: Dictionary = {}


static func neu(spalten: Array, zeilen: Array, nach: int = -1, merk: Dictionary = {}) -> Tabelle:
	var t := Tabelle.new()
	t._spalten = spalten
	t._zeilen = zeilen
	t._nach = merk.get("nach", nach)
	t._ab = merk.get("ab", true)
	t._merk = merk
	return t


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_v)
	_baue()
	_rolle_hin.call_deferred(int(_merk.get("rolle", 0)))


func _rolle_hin(y: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	scroll_vertical = y
	get_v_scroll_bar().value_changed.connect(func(v: float) -> void: _merk.rolle = v)


func _baue() -> void:
	Stil.leere(_v)
	if _spalten.any(func(s: Array) -> bool: return s[0] != ""):
		_v.add_child(Reihe.neu(self, {}))
	var teil: Array = []
	var oben := {}
	for z: Dictionary in _zeilen + [{kopf = ""}]:
		if not z.has("kopf"):
			teil.append(z)
			continue
		_abschnitt(oben, teil)
		teil = []
		oben = z


func _abschnitt(oben: Dictionary, teil: Array) -> void:
	var such := str(_merk.get("such", "")).strip_edges().to_lower()
	if such:
		teil = teil.filter(func(z: Dictionary) -> bool: return _name(z).contains(such))
		if teil.is_empty():
			return
	if _nach >= 0:
		teil.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _wert(a) > _wert(b) if _ab else _wert(a) < _wert(b))
	if oben:
		_v.add_child(Reihe.neu(self, oben))
		if zu(oben) and such.is_empty():
			return
	for x: Dictionary in teil:
		_v.add_child(Reihe.neu(self, x))


func suche(t: String) -> void:
	_merk.such = t
	_baue()


## Klick auf den Kopf einer Gruppe
func klappe(oben: Dictionary) -> void:
	var m: Dictionary = _merk.get_or_add("zu", {})
	m[oben.gruppe] = not zu(oben)
	_baue.call_deferred()


func zu(oben: Dictionary) -> bool:
	return oben.has("gruppe") and (_merk.get("zu", {}) as Dictionary).get(oben.gruppe, oben.get("zu", false))


static func _name(z: Dictionary) -> String:
	var t := ""
	for c: Variant in z.zellen:
		t += (c if c is String else c[0] if c is Array else str((c as Dictionary).get("text", ""))) + " "
	return t.to_lower()


func _wert(z: Dictionary) -> Variant:
	if z.has("sortier") and z.sortier[_nach] != null:
		return z.sortier[_nach]
	var c: Variant = z.zellen[_nach]
	return c if c is String else c[0] if c is Array else (c as Dictionary).get("text", "")


## Fuer jede Spalte linker und rechter Rand
func grenzen(breit: float) -> PackedFloat32Array:
	var summe := 0.0
	for s: Array in _spalten:
		summe += float(s[1])
	var g := PackedFloat32Array([0.0])
	for s: Array in _spalten:
		g.append(g[-1] + breit * float(s[1]) / summe)
	return g


class Reihe:
	extends BaseButton
	var t: Tabelle
	var z: Dictionary
	var _hell := 0.0
	## Rechter Rand des Namens, dort sitzt der Stift
	## Wo der Klick in der Zeile sitzt
	var _maus := 0.0
	var _stift := 0.0

	static func neu(t_: Tabelle, z_: Dictionary) -> Reihe:
		var r := Reihe.new()
		r.t = t_
		r.z = z_
		r.custom_minimum_size.y = KOPF if z_.is_empty() else HOCH
		r.focus_mode = Control.FOCUS_NONE
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.clip_contents = true
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if z_.is_empty() or z_.has("tat") or z_.has("gruppe"):
			r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		r.pressed.connect(r._klick)
		if z_.has("tipp"):
			Tipp.an(r, z_.tipp)
		return r

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouse:
			_maus = (e as InputEventMouse).position.x

	func _klick() -> void:
		if z.has("tat"):
			(z.tat as Callable).call()
		elif z.has("gruppe"):
			var x := _maus
			if z.has("haken") and x > 34.0 and x < 64.0:
				(z.haken_tat as Callable).call()
			elif z.has("stift") and absf(x - _stift) < 14.0:
				(z.stift as Callable).call()
			else:
				t.klappe(z)
		elif z.is_empty():
			var g := t.grenzen(size.x)
			var x := _maus
			for i in t._spalten.size():
				if x >= g[i] and x < g[i + 1] and t._spalten[i][0]:
					t._ab = not t._ab if t._nach == i else true
					t._nach = i
					t._merk.nach = i
					t._merk.ab = t._ab
					t._baue.call_deferred()
					return

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() and (z.has("tat") or z.has("gruppe")) else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		var g := t.grenzen(size.x)
		var y := size.y * 0.5 + 6.0
		if z.is_empty():
			for i in t._spalten.size():
				var s: Array = t._spalten[i]
				var ton := Werte.TEXT if i == t._nach else Werte.LEISE
				var rechts: bool = s.size() > 2 and s[2]
				var x := g[i + 1] - 12.0 if rechts else g[i] + 12.0
				var b := Stil.schreibe(self, s[0], Vector2(x, y - 1.0), Werte.KLEIN, Werte.FETT, ton, 1.0 if rechts else 0.0)
				if i == t._nach:
					Symbole.zeichne(self, "runter" if t._ab else "hoch", Vector2(x - b - 10.0 if rechts else x + b + 10.0, size.y * 0.5), 13, ton, 3.0)
			draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), Color(Werte.KONTUR, 0.6), 1.0)
			return
		if z.has("kopf"):
			var x := 12.0
			if z.has("gruppe"):
				if _hell > 0.0:
					draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
				Symbole.zeichne(self, "weiter" if t.zu(z) else "runter", Vector2(20, size.y * 0.5), 15, Werte.LEISE, 3.0)
				x = 38.0
			if z.has("haken"):
				_haken(x + 10.0, int(z.haken))
				x += 32.0
			var summe: Array = z.get("summe", [])
			var bis := g[1] - 8.0 if not summe.is_empty() else size.x
			x += Stil.schreibe(self, Stil.kuerze(z.kopf, bis - x - (26.0 if z.has("stift") else 0.0), Werte.NORMAL, Werte.FETT), Vector2(x, y), Werte.NORMAL, Werte.FETT) + 12.0
			if z.has("stift"):
				_stift = x + 6.0
				Symbole.zeichne(self, "planen", Vector2(_stift, size.y * 0.5), 16, Werte.TEXT if _hell > 0.0 else Werte.LEISE)
				x += 26.0
			var dazu := Stil.kuerze(z.get("dazu", ""), bis - x, Werte.NORMAL)
			if bis - x > 34.0:
				Stil.schreibe(self, dazu, Vector2(x, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
			for i in range(1, mini(summe.size(), t._spalten.size())):
				if summe[i] != null:
					_zelle(summe[i], g[i] + 12.0, g[i + 1] - 12.0, y, t._spalten[i].size() > 2 and t._spalten[i][2], true)
			Stil.schreibe(self, z.get("rechts", ""), Vector2(size.x - 12.0, y), Werte.NORMAL, Werte.FETT, z.get("ton", Werte.LEISE), 1.0)
			draw_line(Vector2(12, size.y - 0.5), Vector2(size.x - 12.0, size.y - 0.5), Color(Werte.KONTUR, 0.6), 1.0)
			return
		if _hell > 0.0 or z.get("hell", false):
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, 1.0 if z.get("hell", false) else _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
		else:
			draw_line(Vector2(12, size.y - 0.5), Vector2(size.x - 12.0, size.y - 0.5), Color(Werte.KONTUR, 0.22), 1.0)
		var platz := 0.0
		if z.has("haken"):
			platz = 32.0
			_haken(22.0, int(z.haken))
		for i in mini(z.zellen.size(), t._spalten.size()):
			_zelle(z.zellen[i], g[i] + 12.0 + (platz if i == 0 else 0.0), g[i + 1] - 12.0, y, t._spalten[i].size() > 2 and t._spalten[i][2], i == 0)

	func _haken(x: float, an: int) -> void:
		var r := Rect2(x - 9.0, size.y * 0.5 - 9.0, 18, 18)
		if an == 0:
			draw_style_box(Stil.flaeche(Color.TRANSPARENT, 5.0, Vector2.ZERO, Werte.LEISE if _hell > 0.0 else Werte.KONTUR, 2), r)
			return
		draw_style_box(Stil.flaeche(Werte.STROM, 5.0, Vector2.ZERO), r)
		Symbole.zeichne(self, "haken" if an == 1 else "minus", r.get_center(), 13, Werte.AUF_STROM, 4.0)

	func _zelle(c: Variant, von: float, bis: float, y: float, rechts: bool, erst: bool) -> void:
		var ton := Werte.TEXT
		var text := ""
		if c is String:
			text = c
		elif c is Array:
			text = c[0]
			ton = c[1]
		else:
			var e: Dictionary = c
			text = e.get("text", "")
			ton = e.get("ton_text", ton)
			if e.has("bild") and e.bild:
				var g: Vector2 = (e.bild as Texture2D).get_size()
				var f := minf(38.0 / g.x, 32.0 / g.y)
				draw_texture_rect(e.bild, Rect2(Vector2(von + 19.0, size.y * 0.5) - g * f * 0.5, g * f), false)
				von += 48.0
			elif e.has("symbol"):
				Symbole.zeichne(self, e.symbol, Vector2(von + 12.0, size.y * 0.5), 22, e.get("ton", Werte.TEXT))
				von += 34.0
			elif e.has("balken"):
				var b := bis - von - float(e.get("platz", 58.0))
				var w := clampf(float(e.balken), 0.0, 1.0)
				draw_style_box(Stil.flaeche(Werte.INNEN if _hell < 0.5 else Werte.KONTUR, 3.0), Rect2(von, size.y * 0.5 - 3.0, b, 6))
				if w > 0.01:
					draw_style_box(Stil.flaeche(e.get("ton", Werte.TEXT), 3.0), Rect2(von, size.y * 0.5 - 3.0, maxf(6.0, b * w), 6))
				rechts = true
		var schrift := Stil.schrift(Werte.FETT if erst else Werte.MITTEL)
		if rechts:
			Stil.schreibe(self, text, Vector2(bis, y), Werte.NORMAL, Werte.FETT if erst else Werte.MITTEL, ton, 1.0)
			return
		var passt := text
		while passt.length() > 2 and schrift.get_string_size(passt, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x > bis - von:
			passt = passt.substr(0, passt.length() - 2).strip_edges() + "…"
		draw_string(schrift, Vector2(von, y), passt, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL, ton)
