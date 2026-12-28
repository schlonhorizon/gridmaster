class_name Tipp
extends Control
## Erklaerung zu dem, worauf die Maus zeigt. Ein Baustein fuer das ganze Spiel.
## Kommt nach 0,3 s. Erklaerungen zeigen oben rechts einen Ring: ist er voll, bleibt das Fenster stehen, und Begriffe darin
## lassen sich weiter ueberfahren. Ein blosser Name bleibt ohne Ring und geht mit der Maus.
## Inhalt ist ein Text, eine Liste von Zeilen oder eine Funktion, die eins davon liefert. Zeilen:
##   [Text, Variante, Farbe]             Text, mit [begriff:Wort] darin ueberfahrbar
##   [links, "Reihe", rechts, Farbfeld, Farbe rechts, Art]   Name und Zahl
##   [links, "Spalten", [a, b, c], Farbfeld, Farbe rechts, Art]   Name und drei Zahlen, fuer den Kopf ohne Farbfeld
##   ["", "Strich"]                      feine Linie
##   ["", "Lage", [hat, braucht, quellen]]   zwei Balken

const BREIT := 300.0
const RING := 1.0
## So lange darf die Maus daneben sein, bis ein stehendes Fenster zugeht
const NACHLASS := 0.25

static var _eins: Tipp

var _karten: Array[Blatt] = []
var _wartet: Control
var _zeit := 0.0
var _maus := Vector2(-999, -999)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _enter_tree() -> void:
	_eins = self


## unter: Hoehe im Bild, unter der das Schild erst beginnen darf, etwa unter der Leiste
static func an(k: Control, inhalt: Variant, unter: float = 0.0) -> void:
	k.set_meta("tipp", inhalt)
	k.set_meta("tipp_unter", unter)
	if k.has_meta("tipp_an"):
		return
	k.set_meta("tipp_an", true)
	k.mouse_entered.connect(func() -> void:
		if is_instance_valid(_eins):
			_eins._rein(k))
	k.mouse_exited.connect(func() -> void:
		if is_instance_valid(_eins) and _eins._wartet == k:
			_eins._wartet = null)


## Erklaerung zu einem Begriff aus begriffe.gd
static func begriff(k: Control, schluessel: String) -> void:
	an(k, func() -> Variant: return Begriffe.hole(schluessel))


## Steht gerade eine Erklaerung fest?
static func steht() -> bool:
	return is_instance_valid(_eins) and _eins._karten.any(func(b: Blatt) -> bool: return b.fest)


static func zu() -> void:
	if is_instance_valid(_eins):
		_eins._schliesse_ab(0)


func _stufe(k: Control) -> int:
	for i in range(_karten.size() - 1, -1, -1):
		if _karten[i].is_ancestor_of(k):
			return i + 1
	return 0


func _rein(k: Control) -> void:
	var n := _stufe(k)
	if n < _karten.size() and _karten[n].quelle == k:
		return
	_wartet = k
	## Wer schon ein Schild sieht, bekommt das naechste sofort.
	_zeit = Werte.TIPP_NACH if n < _karten.size() and not _karten[n].fest else 0.0


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_maus = (make_input_local(e) as InputEventMouse).position
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if not _karten.any(func(b: Blatt) -> bool: return b.fest and b.get_rect().has_point(_maus)):
			_wartet = null
			_schliesse_ab(0)


func _schliesse_ab(n: int) -> void:
	while _karten.size() > n:
		(_karten.pop_back() as Blatt).queue_free()


static func hole(k: Control) -> Array:
	var i: Variant = k.get_meta("tipp")
	if i is Callable:
		i = (i as Callable).call()
	if i is String:
		return [[i, "Fett"]] if i else []
	return i if i is Array else []


func _process(dt: float) -> void:
	if _wartet and (not is_instance_valid(_wartet) or not _wartet.is_visible_in_tree()):
		_wartet = null
	if _wartet:
		_zeit += dt
		if _zeit >= Werte.TIPP_NACH:
			var n := _stufe(_wartet)
			var i := hole(_wartet)
			if not i.is_empty():
				_schliesse_ab(n)
				var b := Blatt.new()
				b.quelle = _wartet
				b.setze(i)
				add_child(b)
				_karten.append(b)
				b.stelle(size)
				_wartet = null
	## Von oben nach unten: liegt die Maus auf einem spaeteren Blatt, bleiben alle darunter stehen.
	var drauf := false
	for n in range(_karten.size() - 1, -1, -1):
		var b := _karten[n]
		var da := is_instance_valid(b.quelle) and b.quelle.is_visible_in_tree()
		var auf_quelle: bool = da and b.quelle.get_global_rect().has_point(_maus)
		drauf = drauf or auf_quelle or b.fest and b.get_rect().grow(8.0).has_point(_maus)
		b.weg = 0.0 if drauf else b.weg + dt
		if b.weg > (NACHLASS if b.fest else 0.0) or not da and not b.fest:
			_schliesse_ab(n)
			drauf = false
			continue
		b.lauf(dt, n == _karten.size() - 1)
		b.stelle(size)


## Ein Fenster mit einer Erklaerung
class Blatt:
	extends PanelContainer
	var quelle: Control
	var fest := false
	var weg := 0.0
	## Wo die Quelle zuletzt war
	var letzte := Rect2()
	var _v := Stil.stapel(3)
	var _alt: Array = []
	var _alter := 0.0
	var _takt := 0.0
	var _reich := false
	var _ring := Ring.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		theme_type_variation = "Tipp"
		modulate.a = 0.0
		add_child(_v)

	func setze(i: Array) -> void:
		_alt = i.duplicate(true)
		_reich = i.size() > 1
		theme_type_variation = "TippFest" if fest else "Erklaerung" if _reich else "Tipp"
		Stil.leere(_v)
		for z: Array in i:
			_v.add_child(_zeile(z))
		if _reich and _ring.get_parent() == null:
			_ring.top_level = false
			add_child(_ring)
		_ring.visible = _reich

	func _zeile(z: Array) -> Control:
		var art: String = z[1] if z.size() > 1 else "Leise"
		match art:
			"Lage":
				return Lagebild.neu(z[2][0], z[2][1], z[2][2])
			"Reihe":
				return Reihe.neu(z)
			"Spalten":
				return Spalten.neu(z)
			"Strich":
				var s := Stil.strich()
				var m := MarginContainer.new()
				m.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m.add_theme_constant_override("margin_top", 4)
				m.add_theme_constant_override("margin_bottom", 4)
				m.add_child(s)
				return m
		var ton: Color = z[2] if z.size() > 2 else Color.TRANSPARENT
		var klein := art == "Klein"
		if Erklaertext.hat_marken(z[0]):
			return Erklaertext.neu(z[0], Tipp.BREIT, Werte.KLEIN if klein else Werte.NORMAL, ton if ton.a > 0.0 else Werte.LEISE)
		var g: int = Werte.KLEIN if klein else Werte.NORMAL
		var b := Stil.schrift(Werte.FETT if art == "Fett" else Werte.MITTEL).get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		## Neben dem Titel ist Platz fuer den Ring.
		if art == "Fett" and _reich and _v.get_child_count() == 0:
			var h := Stil.reihe(0)
			h.add_child(Stil.text(z[0], art, ton, Tipp.BREIT - 28.0 if b > Tipp.BREIT - 28.0 else 0.0))
			var luft := Stil.luft()
			luft.custom_minimum_size.x = 28.0
			h.add_child(luft)
			return h
		return Stil.text(z[0], art, ton, Tipp.BREIT if b > Tipp.BREIT else 0.0)

	func lauf(dt: float, oben: bool) -> void:
		modulate.a = move_toward(modulate.a, 1.0, dt / Werte.KURZ)
		_takt += dt
		## Zahlen laufen mit. Solange aus diesem Blatt ein weiteres offen ist, bleibt es, wie es ist.
		if oben and _takt > 0.2 and is_instance_valid(quelle) and quelle.is_visible_in_tree():
			_takt = 0.0
			var i := Tipp.hole(quelle)
			if not i.is_empty() and i != _alt:
				setze(i)
		if _reich and not fest:
			_alter += dt
			_ring.voll = clampf(_alter / Tipp.RING, 0.0, 1.0)
			_ring.queue_redraw()
			if _alter >= Tipp.RING:
				fest = true
				mouse_filter = Control.MOUSE_FILTER_STOP
				theme_type_variation = "TippFest"

	func stelle(ganz: Vector2) -> void:
		if is_instance_valid(quelle):
			letzte = quelle.get_global_rect()
			letzte.end.y = maxf(letzte.end.y, float(quelle.get_meta("tipp_unter", 0.0)))
		size = get_combined_minimum_size()
		var p := Vector2(letzte.get_center().x - size.x * 0.5, letzte.position.y - size.y - 6.0)
		if p.y < 6.0:
			p.y = letzte.end.y + 6.0
		position = p.clamp(Vector2(6, 6), (ganz - size - Vector2(6, 6)).max(Vector2(6, 6))).round()


class Ring:
	extends Control
	var voll := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var m := Vector2(size.x - 7.0, 9.0)
		draw_arc(m, 6.5, 0, TAU, 32, Color(Werte.KONTUR, 0.6), 2.5, true)
		if voll > 0.0:
			draw_arc(m, 6.5, -PI * 0.5, -PI * 0.5 + TAU * voll, 32, Werte.TEXT, 2.5, true)


## Name links, rechts drei Zahlen untereinander ausgerichtet
class Spalten:
	extends Control
	const BREIT := 420.0
	const RECHTS: Array[float] = [232.0, 346.0, 420.0]
	var _z: Array

	static func neu(z: Array) -> Spalten:
		var s := Spalten.new()
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s._z = z
		s.custom_minimum_size = Vector2(BREIT, Reihe.HOCH)
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		return s

	func _draw() -> void:
		var kopf: bool = str(_z[0]).is_empty()
		var x := 0.0
		if _z.size() > 3 and (_z[3] as Color).a > 0.0:
			Streifen.stueck(self, Rect2(0, 5, 11, 11), _z[5] if _z.size() > 5 else "", _z[3])
			x = 18.0
		Stil.schreibe(self, Stil.kuerze(_z[0], RECHTS[0] - 48.0 - x, Werte.KLEIN), Vector2(x, 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		for i in 3:
			Stil.schreibe(self, str(_z[2][i]), Vector2(RECHTS[i], 15), Werte.KLEIN, Werte.MITTEL if kopf else Werte.FETT, Werte.LEISE if kopf else _z[4] if i == 0 and _z.size() > 4 else Werte.TEXT, 1.0)


## Name links, Zahl rechts, wahlweise ein Farbfeld davor. Der Name darf ein Begriff sein: [reserve:Reserve]
class Reihe:
	extends Control
	const HOCH := 21.0
	var _z: Array
	var _name := ""
	var _begriff := false

	static func neu(z: Array) -> Reihe:
		var r := Reihe.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r._z = z
		r._name = z[0]
		var f := Stil.schrift()
		var vorn := 18.0 if r._feld() else 0.0
		if Erklaertext.hat_marken(r._name):
			r._begriff = true
			var teile: PackedStringArray = r._name.trim_prefix("[").trim_suffix("]").split(":", true, 1)
			r._name = teile[1]
			var c := Control.new()
			c.position = Vector2(vorn - 2.0, 0)
			c.size = Vector2(f.get_string_size(r._name, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 4.0, HOCH)
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			c.mouse_default_cursor_shape = Control.CURSOR_HELP
			Tipp.begriff(c, teile[0])
			r.add_child(c)
		r.custom_minimum_size = Vector2(clampf(vorn + 24.0 + f.get_string_size(r._name, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + Stil.schrift(Werte.FETT).get_string_size(str(z[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x, 230.0, Tipp.BREIT), HOCH)
		r.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		return r

	func _feld() -> bool:
		return _z.size() > 3 and (_z[3] as Color).a > 0.0

	func _draw() -> void:
		var x := 0.0
		if _feld():
			Streifen.stueck(self, Rect2(0, 5, 11, 11), _z[5] if _z.size() > 5 else "", _z[3])
			x = 18.0
		var r := Stil.schreibe(self, str(_z[2]), Vector2(size.x, 15), Werte.KLEIN, Werte.FETT, _z[4] if _z.size() > 4 else Werte.TEXT, 1.0)
		var t := Stil.kuerze(_name, size.x - x - r - 8.0, Werte.KLEIN)
		var b := Stil.schreibe(self, t, Vector2(x, 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		if _begriff:
			Erklaertext.punkte(self, Vector2(x, 19), b)
