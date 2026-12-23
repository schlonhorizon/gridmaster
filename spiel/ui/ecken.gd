class_name Ecken
extends Control
## Oben links Geld, Strom mit Schwankungsbereich, die knappste Stunde und Bautrupps. Oben rechts Datum, Uhr, Wetter und Tempo.

signal geld_auf
signal strom_auf
signal bau_auf

const HOCH := 52.0
const HOCH_LINKS := 72.0

var _links := Stil.panel("EckeLinks")
var _rechts := Stil.panel("EckeRechts")
var _geld: Zweizeiler
var _grund: Zweizeiler
var _strom: Strombalken
var _hart: Zweizeiler
var _trupps: Zweizeiler
var _striche: Array[Control] = []
var _datum := Stil.text("", "Zahl")
var _uhr := Stil.text("", "Leise")
var _wetter: Eckwert
var _tempo: Array[Tempotaste] = []
var _geld_zeig := 0.0
var _takt := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_links)
	add_child(_rechts)
	var l := Stil.reihe(26)
	_links.add_child(l)
	_geld = Zweizeiler.neu(_tipp_geld, func() -> void: geld_auf.emit())
	_grund = Zweizeiler.neu(_tipp_geld, func() -> void: geld_auf.emit())
	_strom = Strombalken.new()
	_strom.pressed.connect(func() -> void: strom_auf.emit())
	_hart = Zweizeiler.neu(_tipp_hart, func() -> void: strom_auf.emit())
	_trupps = Zweizeiler.neu(_tipp_trupps, func() -> void: bau_auf.emit())
	for c: Control in [_geld, _grund, _strom, _hart, _trupps]:
		if c != _geld:
			var s := Trenner.new()
			_striche.append(s)
			l.add_child(s)
		l.add_child(c)
	var r := Stil.reihe(20)
	_rechts.add_child(r)
	_wetter = Eckwert.neu("sonne", _tipp_wetter, Callable())
	_uhr.custom_minimum_size.x = 42
	for c: Control in [_datum, _uhr]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(c)
	r.add_child(_wetter)
	var t := Stil.reihe(0)
	for i in 4:
		var k := Tempotaste.neu(i)
		_tempo.append(k)
		t.add_child(k)
	r.add_child(t)
	_geld_zeig = Spiel.s.cash
	Spiel.stand_neu.connect(func() -> void: _takt = 0.0)
	Spiel.rechnung_neu.connect(func() -> void: _takt = 0.0)


func flaechen() -> Array[Rect2]:
	return [_links.get_global_rect(), _rechts.get_global_rect()]


## Die knappste Stunde, fuer die Einfuehrung.
func reserve_stelle() -> Rect2:
	return _hart.get_global_rect() if _hart.visible else Rect2()


## Mitte der Pausetaste, fuer die Einfuehrung.
func tempo_stelle() -> Rect2:
	return _tempo[1].get_global_rect()


func _process(dt: float) -> void:
	var m := int(Spiel.s.m)
	@warning_ignore("integer_division")
	_datum.text = Texte.t("zeit.datum", [Texte.monat(m), m / 12 + 1])
	_uhr.text = "%02d:%02d" % [int(Spiel.zeit) % 24, int(fmod(Spiel.zeit, 1.0) * 6.0) * 10]
	_geld_zeig = _hin(_geld_zeig, Spiel.s.cash, dt, 1.0)
	_takt -= dt
	if _takt <= 0.0:
		_takt = 0.5
		_wetter.symbol = _wettersymbol()
		_zeig_trupps()
		_zeig_hart()
		_zeig_grund()
	var e := float(Spiel.geld.get("erwartet", Spiel.ergebnis))
	_geld.setze([[Texte.geld(_geld_zeig), Werte.ROT if float(Spiel.s.cash) < 0.0 else Werte.TEXT]], [[Texte.geld_vz(e).trim_suffix(" €").trim_suffix("\u00a0€"), Werte.GUT if e >= 0.0 else Werte.ROT, true], [Texte.t("lw.im_monat"), Werte.LEISE]])
	_strom.lauf(dt)
	_links.size = Vector2(_links.get_combined_minimum_size().x, HOCH_LINKS)
	_rechts.size = Vector2(_rechts.get_combined_minimum_size().x, HOCH)
	_links.position = Vector2.ZERO
	_rechts.position = Vector2(size.x - _rechts.size.x, 0)


## Wich der letzte Monat deutlich ab, steht daneben, warum.
func _zeig_grund() -> void:
	var g := Spiel.geld
	var e := float(g.get("erwartet", 0.0))
	var weit := absf(float(g.get("letzter", e)) - e)
	var gruende: Array = g.get("gruende", [])
	## Wer selbst gebaut hat, weiss, warum es jetzt anders ist.
	_grund.visible = not gruende.is_empty() and gruende[0].schluessel != "geld.grund.ausbau" and weit > maxf(20.0, absf(e) * 0.15)
	_striche[0].visible = _grund.visible
	_strom.balken = 300.0 if _grund.visible else 420.0
	if _grund.visible:
		var x: Dictionary = g.gruende[0]
		_grund.setze([[Texte.t("ecke.letzter_monat"), Werte.LEISE], [Texte.geld_vz(g.letzter), Werte.TEXT, true]], [[Texte.geld_vz(x.betrag).trim_suffix(" €").trim_suffix("\u00a0€"), Werte.GUT if float(x.betrag) >= 0.0 else Werte.WARN, true], [Texte.t(x.schluessel), Werte.LEISE]], true)


## Die knappste Stunde des Jahres. Gelb, solange niemand im Dunkeln sitzt.
func _zeig_hart() -> void:
	var h := Spiel.schlimmste
	_hart.visible = not h.is_empty() and float(h.bedarf) > 0.0
	_striche[2].visible = _hart.visible
	if _hart.visible:
		var u := float(h.uebrig)
		_hart.setze([[Texte.t("ecke.knapp" if u < -0.05 else "ecke.uebrig", [Texte.mw(absf(u))]), Werte.WARN if u < -0.05 else Werte.TEXT]], [[Texte.t("ecke.im_monat", [Texte.monat(h.monat)]), Werte.LEISE]])


## Unter Vertrag baut die Firma, ohne Vertrag die eigenen Trupps.
func _zeig_trupps() -> void:
	var alle: int = Spiel.R.bautrupps(Spiel.s)
	var frei := maxi(0, alle - (Spiel.s.proj as Array).filter(func(p: Dictionary) -> bool: return not int(p.get("truppfrei", 0))).size())
	var f := Spiel.baufirma()
	_trupps.wappen = f.get("wappen", "")
	var name_ := Texte.t("ecke.trupps_kopf")
	if not f.is_empty():
		name_ = f.firma
		if f.id == "firma_1":
			alle += 1
			frei += 0 if RegelnBaufirmen._aktive_baustellen_firma(Spiel.s, "firma_1") > 0 else 1
	_trupps.setze([[name_, Werte.TEXT]], [[Texte.t("ecke.plaetze_frei_viele") if f.get("id", "") == "rundum" else Texte.t("ecke.plaetze_frei", [frei, alle]), Werte.LEISE]])


static func _hin(a: float, b: float, dt: float, nah: float) -> float:
	return b if absf(a - b) < nah else lerpf(a, b, Stil.weich(dt, 0.14))


func _wettersymbol() -> String:
	var wx: Dictionary = Spiel.s.wx
	if Spiel.s.get("hit") != null:
		return "sturm"
	if Spiel.jahreszeit() == 3 and float(wx.get("cold", 1.0)) > 1.08:
		return "schnee"
	if Spiel.wind_jetzt() > 0.72:
		return "wind"
	return "sonne" if float(wx.sun) > 0.62 else "wolke"


# ---------- Erklaerung ----------
func _tipp_geld() -> Variant:
	var g := Spiel.geld
	var z: Array = [[Texte.t("ecke.geld"), "Fett"], [Texte.t("ecke.normal", [Texte.geld_vz(float(g.get("erwartet", Spiel.ergebnis)))]), "Klein"]]
	if not (Spiel.s.hist as Array).is_empty():
		z.append([Texte.t("ecke.letzter", [Texte.geld_vz(g.letzter)]), "Klein"])
		for x: Dictionary in g.gruende:
			z.append([Texte.t("ecke.grund", [Texte.geld_vz(x.betrag), Texte.t(x.schluessel)]), "Klein", Werte.GUT if float(x.betrag) >= 0.0 else Werte.WARN])
	return z


## Gerundet, damit sich das Bild nur aendert, wenn man es auch sieht.
static func _lage(hat: float, braucht: float, quellen: Dictionary) -> Array:
	var q := {}
	for k: String in quellen:
		q[k] = snappedf(quellen[k], 0.1)
	return [snappedf(hat, 0.1), snappedf(braucht, 0.1), q]


func _tipp_hart() -> Variant:
	var h := Spiel.schlimmste
	var z: Array = [[Texte.t("ecke.wann", [Texte.monat(h.monat), int(h.stunde)]), "Fett"], ["", "Lage", _lage(h.gesichert, h.bedarf, h.quellen)]]
	if Spiel.netz_bilanz.get("netz_bremst", false):
		z.append([Texte.t("ecke.netz_bremst", [Texte.mw(Spiel.netz_bilanz.kommt_an)]), "Klein", Werte.WARN])
	return z


func _tipp_trupps() -> Variant:
	var z: Array = [[Texte.t("ecke.trupps"), "Fett"]]
	var mehr: int = (Spiel.s.proj as Array).size() - Spiel.R.bautrupps(Spiel.s)
	if mehr > 0:
		z.append([Texte.t("ecke.warten", [mehr]), "Klein"])
	return z


func _tipp_wetter() -> Variant:
	var z: Array = [[Texte.jahreszeit(int(Spiel.s.m)), "Fett"], [Texte.t("ecke.wind", [roundi(Spiel.wind_jetzt() * 100.0)]), "Klein"]]
	z.append([Texte.t("ecke.sonne", [roundi(float(Spiel.s.wx.sun) * 100.0)]), "Klein"])
	if not Spiel.wetter.is_empty():
		z.append([Texte.t("wetter.vorschau"), "Fett"])
		for w: Dictionary in Spiel.wetter:
			z.append([Texte.t("wetter.monat", [Texte.monat(int(w.m)), wetterfolge(w)]), "Klein", Werte.WARN if float(w.fehlt) > 0.0 or w.hinweis in ["sturm", "hitze"] else Color.TRANSPARENT])
	return z


## „wenig Wind, 3 MW knapp“
static func wetterfolge(w: Dictionary) -> String:
	var t := Texte.t("wetter." + str(w.hinweis)) if w.hinweis else Texte.t("wetter.wind_" + str(w.wind))
	if float(w.last) <= 0.0:
		return t
	return Texte.t("wetter.zeile", [t, Texte.t("ecke.knapp", [Texte.mw(w.fehlt)]) if float(w.fehlt) > 0.0 else Texte.t("wetter.reicht")])


## Feine Linie zwischen zwei Angaben
class Trenner:
	extends Control
	func _init() -> void:
		custom_minimum_size = Vector2(1, HOCH_LINKS)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(0, 14, 1, HOCH_LINKS - 28.0), Color(Werte.KONTUR, 0.55))


## Zwei Zeilen: oben die Zahl, darunter was dazu gehoert. Wahlweise ein Wappen davor.
## Jede Zeile: [[Text, Farbe, fett], ...]
class Zweizeiler:
	extends BaseButton
	var wappen := "":
		set(v):
			if v != wappen:
				wappen = v
				_muster = ""
	var _z: Array = [[], []]
	var _klein := false
	var _muster := ""

	static func neu(tipp: Callable, tat: Callable) -> Zweizeiler:
		var z := Zweizeiler.new()
		z.focus_mode = Control.FOCUS_NONE
		z.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		z.pressed.connect(tat)
		Tipp.an(z, tipp)
		return z

	func setze(oben: Array, unten: Array, klein: bool = false) -> void:
		var m := str(oben, unten, klein)
		if m == _muster:
			return
		_muster = m
		_z = [oben, unten]
		_klein = klein
		var b := 0.0
		for i in 2:
			var x := 0.0
			for t: Array in _z[i]:
				x += _schrift(i, t)[0].get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift(i, t)[1]).x + 6.0
			b = maxf(b, x - 6.0)
		custom_minimum_size = Vector2(ceilf(b) + (46.0 if wappen else 0.0), HOCH_LINKS)
		queue_redraw()

	func _schrift(i: int, t: Array) -> Array:
		var fett: bool = i == 0 and not _klein or t.size() > 2 and t[2]
		return [Stil.schrift(Werte.FETT if fett else Werte.MITTEL), Werte.GROSS if i == 0 and not _klein else Werte.NORMAL if _klein and i == 0 else Werte.NORMAL, Werte.FETT if fett else Werte.MITTEL]

	func _draw() -> void:
		var links := 0.0
		if wappen:
			Wappen.zeichne(self, Rect2(0, 17, 33, 38), wappen)
			links = 46.0
		for i in 2:
			var x := links
			for t: Array in _z[i]:
				var s := _schrift(i, t)
				x += Stil.schreibe(self, t[0], Vector2(x, 32.0 if i == 0 else 54.0), s[1], s[2], t[1]) + 6.0


## Erzeugung und Verbrauch als zwei Balken auf derselben Skala
class Strombalken:
	extends BaseButton
	const LINKS := 82.0
	const ZEILEN := [24.0, 50.0]
	const DICK := 13.0
	var balken := 420.0
	var _b := 420.0
	## sicher, hoechst, mindest, hoechst, jetzt da, jetzt gebraucht, Skala
	var _w: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var _da := false
	var _muster := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(self, _tipp)

	func lauf(dt: float) -> void:
		var s := Spiel.spanne
		if s.is_empty():
			return
		var l := Spiel.lage_jetzt()
		var da := 0.0
		for q: String in l.quellen:
			da += float(l.quellen[q])
		var e: Dictionary = s.erzeugung
		var v: Dictionary = s.verbrauch
		var ziel: Array[float] = [e.sicher, e.hoechst, v.mindest, v.hoechst, da, l.bedarf, maxf(maxf(e.hoechst, v.hoechst), maxf(da, l.bedarf)) * 1.06]
		for i in ziel.size():
			_w[i] = ziel[i] if not _da else Ecken._hin(_w[i], ziel[i], dt, 0.01)
		_b = balken if not _da else Ecken._hin(_b, balken, dt, 0.4)
		_da = true
		var m := str(_w.map(func(x: float) -> float: return snappedf(x / maxf(_w[6], 0.01) * _b, 0.5)), l.fehlt > 0.0, roundf(_b))
		if m == _muster:
			return
		_muster = m
		custom_minimum_size = Vector2(LINKS + _b + 12.0 + 142.0, HOCH_LINKS)
		queue_redraw()

	func _draw() -> void:
		if not _da:
			return
		var s := Spiel.spanne
		var l := Spiel.lage_jetzt()
		for i in 2:
			var y: float = ZEILEN[i]
			Stil.schreibe(self, Texte.t("ecke.erzeugung" if i == 0 else "ecke.verbrauch"), Vector2(0, y + 5.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
			var r := Rect2(LINKS, y - DICK * 0.5, _b, DICK)
			if i == 0:
				Spannbalken.zeichne(self, r, _w[6], _w[0], _w[1], Werte.QUELLE.wind, _w[4])
			else:
				Spannbalken.zeichne(self, r, _w[6], _w[2], _w[3], Werte.LEISE, _w[5], _w[0])
			var x := LINKS + _b + 12.0
			## Die fette Zahl ist das Mittel des Tages, damit sie nicht jede Stunde springt.
			var mitte := _mittel(i == 0)
			x += Stil.schreibe(self, Texte.t("einheit.mw", [roundi(mitte)]), Vector2(x, y + 5.0), Werte.KLEIN, Werte.FETT) + 5.0
			if i == 1 and l.fehlt > 0.0:
				Stil.schreibe(self, Texte.t("ecke.fehlen", [Texte.zahl(l.fehlt)]), Vector2(x, y + 5.0), Werte.KLEIN, Werte.FETT, Werte.ROT)
			else:
				Stil.schreibe(self, Texte.t("ecke.sicher", [roundi(float(s.erzeugung.sicher))]) if i == 0 else Texte.t("ecke.hoechstens", [roundi(float(s.verbrauch.hoechst))]), Vector2(x, y + 5.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)

	## Was heute im Mittel erzeugt oder verbraucht wird
	static func _mittel(erzeugt: bool) -> float:
		if not erzeugt:
			return Seite.summe(Spiel.d.load) / 24.0
		var s := 0.0
		for q: String in Werte.QUELLE:
			for v: float in Spiel.d.get(q, []):
				s += maxf(0.0, v)
		return s / 24.0

	func _tipp() -> Variant:
		var s := Spiel.spanne
		var l := Spiel.lage_jetzt()
		if s.is_empty():
			return ""
		var e: Dictionary = s.erzeugung
		var v: Dictionary = s.verbrauch
		var z: Array = [[Texte.t("ecke.erzeugung"), "Fett"], [Texte.t("ecke.spanne_da", [Texte.mw(e.sicher), Texte.mw(e.schnitt), Texte.mw(e.hoechst)]), "Klein"],
			[Texte.t("ecke.verbrauch"), "Fett"], [Texte.t("ecke.spanne_weg", [Texte.mw(v.mindest), Texte.mw(v.schnitt), Texte.mw(v.hoechst)]), "Klein"]]
		if l.bedarf > 0.0:
			z.append([Texte.t("ecke.jetzt"), "Fett"])
			z.append(["", "Lage", Ecken._lage(l.geliefert, l.bedarf, l.quellen)])
		return z


## Symbol, grosse Zahl und daneben eine kleine.
class Eckwert:
	extends BaseButton
	var symbol := "":
		set(v):
			if v != symbol:
				symbol = v
				queue_redraw()
	var _t := ""
	var _ton := Werte.TEXT
	var _dazu := ""
	var _dazu_ton := Werte.TEXT

	static func neu(symbol_: String, tipp: Callable, tat: Callable) -> Eckwert:
		var e := Eckwert.new()
		e.symbol = symbol_
		e.focus_mode = Control.FOCUS_NONE
		e.custom_minimum_size = Vector2(24, 46)
		e.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if tat.is_valid():
			e.pressed.connect(tat)
			e.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(e, tipp)
		return e

	func setze(t: String, ton: Color = Werte.TEXT, dazu: String = "", dazu_ton: Color = Werte.TEXT) -> void:
		if t == _t and ton == _ton and dazu == _dazu and dazu_ton == _dazu_ton:
			return
		_t = t
		_ton = ton
		_dazu = dazu
		_dazu_ton = dazu_ton
		var f := Stil.schrift(Werte.FETT)
		var b := 33.0 + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.GROSS).x
		if dazu:
			b += 9.0 + f.get_string_size(dazu, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
		custom_minimum_size.x = ceilf(b)
		queue_redraw()

	func _draw() -> void:
		Symbole.zeichne(self, symbol, Vector2(12, 23), 24, Werte.TEXT)
		if _t:
			var x := 33.0 + Stil.schreibe(self, _t, Vector2(33, 29), Werte.GROSS, Werte.FETT, _ton)
			if _dazu:
				Stil.schreibe(self, _dazu, Vector2(x + 9.0, 29), Werte.NORMAL, Werte.MITTEL if _dazu_ton == Werte.LEISE else Werte.FETT, _dazu_ton)


class Tempotaste:
	extends BaseButton
	var _i := 0
	var _hell := 0.0
	var _an := false

	static func neu(i: int) -> Tempotaste:
		var t := Tempotaste.new()
		t._i = i
		t.custom_minimum_size = Vector2(40, 34)
		t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		t.focus_mode = Control.FOCUS_NONE
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t.pressed.connect(func() -> void: Spiel.tempo = i)
		Tipp.an(t, [[Texte.t("ecke.tempo_%d" % i), "Fett"], [Texte.t("ecke.leertaste") if i == 0 else Texte.t("ecke.taste", [i]), "Klein"]])
		return t

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		var an := Spiel.tempo == _i
		if h != _hell or an != _an:
			_hell = h
			_an = an
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(0, 6, 40, 34)
		if _an or _hell > 0.0:
			draw_style_box(Stil.flaeche(Werte.STROM if _an else Color(Werte.INNEN, _hell)), r)
		var f := Stil.faktor(self)
		draw_texture_rect(Symbole.tempo(_i, roundi(18.0 * f)), Rect2(r.get_center() - Vector2(9, 6.5), Vector2(18, 13)), false, Werte.AUF_STROM if _an else Werte.TEXT)
