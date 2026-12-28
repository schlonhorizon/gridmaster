class_name Aufgaben
extends Control
## Feste Liste am linken Rand: naechster Schritt, Auftraege, Probleme. Hoechstens sechs Zeilen.
## Klick oeffnet die Einzelheiten direkt daneben. Eingeklappt bleiben nur die Symbole.

## was: "ort", "linie", "bauen", "seite" oder "anfrage"
signal mach(was: String, wert: Variant)

const BREIT := 363.0
const SCHMAL := 58.0
const HOECHSTENS := 6
const NEBEN := 14.0

var bed: Bedienung
var probleme: Problemliste
## Oberkante, haengt an der Leiste darueber
var oben := 76.0
## Wenn der grosse Bereich keinen Platz laesst
var eng := false
var _zu := false
var _breit := BREIT
var _panel := Stil.panel("ListeLinks")
var _v := Stil.stapel(0)
var _falter: Symbolknopf
var _karte := Stil.panel()
var _blatt := Auftragsblatt.new()
var _wahl := ""
var _muster := ""
var _blatt_fuer: Array = []
var _takt := 0.0
var _zeilen: Dictionary = {}
var _daten: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.clip_contents = true
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_child(_v)
	add_child(_panel)
	_falter = Symbolknopf.neu("zurueck", func() -> Variant: return Texte.t("liste.ausklappen" if _schmal() else "liste.einklappen"), func() -> void:
		_zu = not _zu
		schliesse(), Vector2(34, 30), 15.0)
	add_child(_falter)
	_karte.visible = false
	_karte.mouse_filter = Control.MOUSE_FILTER_STOP
	_karte.add_child(_blatt)
	add_child(_karte)
	_blatt.mach.connect(func(was: String, wert: Variant) -> void:
		schliesse()
		mach.emit(was, wert))
	Spiel.stand_neu.connect(_bald)
	Spiel.rechnung_neu.connect(_bald)
	probleme.neu.connect(_bald)
	Spiel.spiel_neu.connect(schliesse)
	bed.auswahl_neu.connect(func() -> void:
		if not bed.auswahl.is_empty():
			schliesse())


func _bald() -> void:
	_takt = 0.0


func _schmal() -> bool:
	return _zu or eng


# ---------- Inhalt ----------
## [{kopf, dazu, zeilen}]
func _sammle() -> Array:
	var auftraege: Array = []
	var alle: Array = Auftragsblatt.alle() if Begleiter.frei("auftraege") else []
	for a: Dictionary in alle:
		## Kunden ohne Zusage stehen auf der Seite Auftraege, hier nur, was eine Frist hat.
		if a.status == "laeuft" or a.status == "neu" and a.art != "anschluss":
			auftraege.append(a)
	auftraege.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (0 if a.status == "laeuft" else 1000) + int(a.bis) < (0 if b.status == "laeuft" else 1000) + int(b.bis))
	var platz := HOECHSTENS
	var n_p := mini(probleme.liste.size(), maxi(2, platz - auftraege.size()))
	var n_a := mini(auftraege.size(), platz - n_p)
	var l: Array = []
	if n_a > 0:
		l.append({kopf = Texte.t("liste.auftraege"), dazu = Texte.t("liste.weitere", [auftraege.size() - n_a]) if auftraege.size() > n_a else "", zeilen = auftraege.slice(0, n_a).map(_auftrag)})
	if n_p > 0:
		l.append({kopf = Texte.t("liste.probleme"), dazu = Texte.t("liste.weitere", [probleme.liste.size() - n_p]) if probleme.liste.size() > n_p else "", zeilen = probleme.liste.slice(0, n_p).map(_problem)})
	return l


func _auftrag(a: Dictionary) -> Dictionary:
	var neu_: bool = a.status == "neu"
	var e := {schluessel = "auftrag:" + str(a.id), symbol = Auftragsblatt.symbol(a), ton = Werte.TEXT, kopf = Auftragsblatt.titel(a), text = Auftragsblatt.unter(a),
		rechts = Texte.t("liste.neu") if neu_ else Auftragsblatt.rest(a), rechts_ton = Werte.STROM if neu_ else Werte.WARN if Auftragsblatt.eilig(a) else Werte.LEISE,
		blatt = func(b: Auftragsblatt) -> void: b.setze(a)}
	if not neu_ and float(a.ziel) > 1.0:
		e.anteil = Auftragsblatt.anteil(a)
	return e


func _problem(p: Dictionary) -> Dictionary:
	var e := {schluessel = "problem:" + str(p.schluessel), symbol = p.symbol, ton = p.ton, kopf = p.kopf, text = p.get("text", ""), rechts = "", blatt = _problemblatt.bind(p)}
	if p.has("kurz"):
		e.knopf = [p.kurz, p.loesung[1], p.loesung[2], p.loesung[0]]
	return e


func _problemblatt(b: Auftragsblatt, p: Dictionary) -> void:
	Stil.leere(b)
	b.add_child(Stil.text(p.kopf, "Titel", p.ton))
	if p.get("text", ""):
		b.add_child(Stil.text(p.text, "Leise", Color.TRANSPARENT, Auftragsblatt.BREIT))
	if p.has("satz"):
		b.add_child(Stil.text(p.satz, "", Color.TRANSPARENT, Auftragsblatt.BREIT))
	for z: Array in p.get("mehr", []):
		b.add_child(Zeile.neu(z[0], z[1], z[2] if z.size() > 2 else Werte.TEXT))
	var h := Stil.reihe(8)
	if p.has("loesung"):
		var k := Stil.knopf(p.loesung[0], func() -> void:
			schliesse()
			(p.loesung[1] as Callable).call(), "KnopfHaupt")
		k.disabled = not p.loesung[2]
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(k)
	if p.has("hin"):
		var k := Stil.knopf(Texte.t("knopf.zeigen"), func() -> void:
			schliesse()
			mach.emit("tat", p.hin))
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(k)
	var r := MarginContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("margin_top", 8)
	r.add_child(h)
	b.add_child(r)


func _baue() -> void:
	var teile := _sammle()
	var alle := Auftragsblatt.alle().filter(Auftragsblatt.offen)
	var frisch := alle.filter(func(a: Dictionary) -> bool: return a.status == "neu").size()
	var muster := str([alle.size(), frisch, Begleiter.frei("auftraege")])
	for t: Dictionary in teile:
		muster += str([t.kopf, t.dazu])
		for z: Dictionary in t.zeilen:
			muster += str([z.schluessel, z.symbol, z.ton, z.kopf, z.text, z.rechts, z.get("anteil", 0.0), (z.get("knopf", [""]) as Array)[0], (z.get("knopf", [0, 0, 0]) as Array)[2]])
	_daten.clear()
	for t: Dictionary in teile:
		for z: Dictionary in t.zeilen:
			_daten[z.schluessel] = z
	if muster != _muster:
		_muster = muster
		Stil.leere(_v)
		_zeilen.clear()
		for i in teile.size():
			_v.add_child(Kopf.neu(teile[i].kopf, teile[i].dazu, i == 0))
			for z: Dictionary in teile[i].zeilen:
				var p := Punkt.neu(z)
				p.pressed.connect(_klick.bind(z.schluessel))
				_v.add_child(p)
				_zeilen[z.schluessel] = p
		var f := Fuss.neu(Texte.t("liste.alle"), Texte.t("liste.n_neu", [frisch]) if frisch > 0 else str(alle.size()) if alle.size() > 0 else "", frisch > 0, teile.is_empty())
		f.pressed.connect(func() -> void:
			schliesse()
			mach.emit("seite", "auftraege"))
		f.visible = Begleiter.frei("auftraege")
		_v.add_child(f)
	if _wahl:
		if _daten.has(_wahl):
			## Nur neu bauen, wenn sich etwas getan hat, sonst verschwindet der Knopf zwischen Druecken und Loslassen.
			var fuer := [_wahl, _muster, Spiel.stand_nummer(), Spiel.rechnet()]
			if fuer != _blatt_fuer:
				_blatt_fuer = fuer
				(_daten[_wahl].blatt as Callable).call(_blatt)
				_karte.reset_size()
		else:
			schliesse()


func _klick(s: String) -> void:
	if s == _wahl:
		schliesse()
		return
	mach.emit("frei", null)
	bed.waehle("", "")
	_wahl = s
	_blatt_fuer = []
	(_daten[s].blatt as Callable).call(_blatt)
	_karte.reset_size()
	_karte.visible = true
	_karte.modulate.a = 0.0 if Stil.bewegt else 1.0
	_stelle(1.0)


func schliesse() -> void:
	_wahl = ""
	_karte.visible = false


func offen() -> bool:
	return not _wahl.is_empty()


func zurueck() -> bool:
	if _wahl.is_empty():
		return false
	schliesse()
	return true


# ---------- Platz ----------
func _process(dt: float) -> void:
	_takt -= dt
	if _takt <= 0.0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Spiel.s.is_empty() and not Spiel.d.is_empty():
		_takt = 0.5
		_baue()
	if _wahl and bed.bauen.werkzeug:
		## Wer etwas zum Bauen in die Hand nimmt, braucht den Platz fuer die Vorschau.
		schliesse()
	_stelle(Stil.weich(dt))


func _stelle(k: float) -> void:
	var ziel := SCHMAL if _schmal() else BREIT
	_breit = ziel if absf(ziel - _breit) < 0.4 else lerpf(_breit, ziel, k)
	var weit := clampf((_breit - SCHMAL) / (BREIT - SCHMAL), 0.0, 1.0)
	for c in _v.get_children():
		c.set("weit", weit)
	## Ohne Eintraege und Fusszeile gibt es nichts zu zeigen.
	var leer := _v.get_children().all(func(c: Node) -> bool: return not (c as Control).visible)
	_panel.visible = not leer
	_panel.position = Vector2(0, oben)
	_panel.size = Vector2(_breit, _v.get_combined_minimum_size().y + 20.0)
	_falter.symbol = "weiter" if _schmal() else "zurueck"
	_falter.position = Vector2(_breit - 40.0 if weit > 0.5 else (_breit - 34.0) * 0.5, oben + 9.0)
	## Steht nur die Fusszeile da, gibt es nichts einzuklappen.
	_falter.visible = not eng and not leer and _v.get_child_count() > 1
	if _karte.visible:
		_karte.modulate.a = lerpf(_karte.modulate.a, 1.0, k)
		var p: Punkt = _zeilen.get(_wahl)
		var y := p.global_position.y - 6.0 if p else oben
		_karte.position = Vector2(_breit + NEBEN, clampf(y, oben, maxf(oben, size.y - _karte.size.y - 170.0)))
	for s: String in _zeilen:
		(_zeilen[s] as Punkt).gewaehlt = s == _wahl


## Rechteck der ersten Zeile dieser Art, fuer die Einfuehrung.
func stelle(art: String) -> Rect2:
	for s: String in _zeilen:
		if s == art or s.begins_with(art + ":"):
			return (_zeilen[s] as Punkt).get_global_rect().intersection(_panel.get_global_rect())
	return Rect2()


func flaechen() -> Array[Rect2]:
	var l: Array[Rect2] = []
	if _panel.visible:
		l.append(_panel.get_global_rect())
	if _karte.visible:
		l.append(_karte.get_global_rect())
	return l


## Ueberschrift eines Abschnitts
class Kopf:
	extends Control
	var weit := 1.0:
		set(v):
			if v != weit:
				weit = v
				queue_redraw()
	var _t := ""
	var _dazu := ""
	var _erster := false

	static func neu(t: String, dazu: String, erster: bool) -> Kopf:
		var k := Kopf.new()
		k._t = t
		k._dazu = dazu
		k._erster = erster
		k.custom_minimum_size.y = 30.0 if erster else 38.0
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return k

	func _draw() -> void:
		if weit < 0.99:
			if not _erster:
				draw_rect(Rect2(14, size.y - 19.0, SCHMAL - 28.0, 1), Color(Werte.KONTUR, 0.55 * (1.0 - weit)))
		if weit > 0.3:
			var a := Color(Werte.LEISE, (weit - 0.3) / 0.7)
			var x := 20.0 + Stil.schreibe(self, _t, Vector2(20, size.y - 9.0), Werte.KLEIN, Werte.MITTEL, a)
			if _dazu:
				Stil.schreibe(self, _dazu, Vector2(BREIT - 18.0 if not _erster else x + 14.0, size.y - 9.0), Werte.KLEIN, Werte.MITTEL, a, 1.0 if not _erster else 0.0)


## Eine Zeile: Symbol, Name, darunter Stand oder Fortschritt, rechts Restzeit oder Preisknopf
class Punkt:
	extends BaseButton
	var gewaehlt := false:
		set(v):
			if v != gewaehlt:
				gewaehlt = v
				queue_redraw()
	var weit := 1.0:
		set(v):
			if v != weit:
				weit = v
				if _knopf:
					_knopf.modulate.a = clampf(weit * 2.0 - 1.0, 0.0, 1.0)
					_knopf.visible = weit > 0.5
				queue_redraw()
	var _e: Dictionary
	var _hell := 0.0
	var _knopf: Button

	static func neu(e: Dictionary) -> Punkt:
		var p := Punkt.new()
		p._e = e
		p.custom_minimum_size.y = 50
		p.focus_mode = Control.FOCUS_NONE
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(p, func() -> Variant: return "" if p.weit > 0.5 else [[e.kopf, "Fett"], [e.text, "Klein"]] if e.text else e.kopf)
		if e.has("knopf"):
			var b := Stil.knopf(e.knopf[0], e.knopf[1], "KnopfHaupt")
			b.disabled = not e.knopf[2]
			b.custom_minimum_size.y = 30
			Tipp.an(b, e.knopf[3])
			p._knopf = b
			p.add_child(b)
			b.resized.connect(func() -> void:
				b.position = Vector2(BREIT - 18.0 - b.size.x, 10)
				p.queue_redraw())
		return p

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		var h := 1.0 if gewaehlt else _hell * 0.6
		if h > 0.0:
			draw_rect(Rect2(0, 0, size.x, size.y), Color(Werte.INNEN, h))
		Symbole.zeichne(self, _e.symbol, Vector2(35.0 if weit > 0.5 else lerpf(29.0, 35.0, weit * 2.0), 25), 24, _e.ton)
		if weit <= 0.2:
			return
		var a := (weit - 0.2) / 0.8
		var rechts: String = _e.rechts
		var br := 0.0
		if _knopf:
			br = _knopf.size.x + 10.0
		elif rechts:
			br = Stil.schrift(Werte.MITTEL).get_string_size(rechts, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 12.0
			Stil.schreibe(self, rechts, Vector2(BREIT - 18.0, 30), Werte.KLEIN, Werte.MITTEL, Color(_e.get("rechts_ton", Werte.LEISE), a), 1.0)
		var b := BREIT - 18.0 - 64.0 - br
		var ton: Color = _e.ton if _e.ton in [Werte.ROT, Werte.WARN] else Werte.TEXT
		var unter: bool = _e.has("anteil") or not (_e.text as String).is_empty()
		Stil.schreibe(self, Stil.kuerze(_e.kopf, b, Werte.NORMAL, Werte.FETT), Vector2(64, 22 if unter else 31), Werte.NORMAL, Werte.FETT, Color(ton, a))
		if _e.has("anteil"):
			draw_style_box(Stil.flaeche(Color(Werte.KONTUR if gewaehlt else Werte.INNEN, a), 2.0), Rect2(64, 33, b, 5))
			if float(_e.anteil) > 0.01:
				draw_style_box(Stil.flaeche(Color(Werte.QUELLE.wind, a), 2.0), Rect2(64, 33, maxf(4.0, b * float(_e.anteil)), 5))
		elif _e.text:
			Stil.schreibe(self, Stil.kuerze(_e.text, b, Werte.KLEIN), Vector2(64, 40), Werte.KLEIN, Werte.MITTEL, Color(Werte.LEISE, a))


## Letzte Zeile: alle Auftraege
class Fuss:
	extends BaseButton
	var weit := 1.0:
		set(v):
			if v != weit:
				weit = v
				queue_redraw()
	var _t := ""
	var _zahl := ""
	var _neu := false
	var _hell := 0.0

	static func neu(t: String, zahl: String, neu_: bool, allein: bool) -> Fuss:
		var f := Fuss.new()
		f._t = t
		f._zahl = zahl
		f._neu = neu_
		f.custom_minimum_size.y = 34.0 if allein else 40.0
		f.focus_mode = Control.FOCUS_NONE
		f.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(f, func() -> Variant: return "" if f.weit > 0.5 else t)
		return f

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		if _hell > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(Werte.INNEN, _hell * 0.6))
		var y := size.y * 0.5 + 5.0
		if weit < 0.5:
			Symbole.zeichne(self, "flagge", Vector2(29, size.y * 0.5), 20, Color(Werte.STROM if _neu else Werte.LEISE, 1.0 - weit * 2.0))
			return
		var a := weit * 2.0 - 1.0
		Stil.schreibe(self, _t, Vector2(20, y), Werte.KLEIN, Werte.MITTEL, Color(Werte.TEXT, a))
		Stil.schreibe(self, _zahl, Vector2(BREIT - 18.0, y), Werte.KLEIN, Werte.FETT if _neu else Werte.MITTEL, Color(Werte.STROM if _neu else Werte.LEISE, a), 1.0)
