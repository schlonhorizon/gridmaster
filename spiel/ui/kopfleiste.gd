class_name Kopfleiste
extends PanelContainer
## Oben ueber die ganze Breite: was gerade passiert. Geld, Quellen und Abnehmer, Import oder Export, Reserve, Speicher,
## Datum mit Wetter und Tempo. Jedes Feld hat eine feste Breite, nur die Balken fuellen den Rest. Klick fuehrt zur Seite dazu.

signal geld_auf
signal strom_auf
signal tag_auf
signal reserve_auf

const HOCH := 86.0
const INNEN := 22.0

var _tempo: Array[Tempotaste] = []
var _reserve: Feld
var _balken: Balken
var _geld_zeig := 0.0


func _ready() -> void:
	theme_type_variation = "Kopf"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = HOCH
	offset_bottom = HOCH
	var h := Stil.reihe(0)
	add_child(h)
	_geld_zeig = Spiel.s.cash
	h.add_child(Feld.neu(232.0, _geld, _tipp_geld, func() -> void: geld_auf.emit(), false))
	_balken = Balken.new()
	_balken.tat = func() -> void: tag_auf.emit()
	h.add_child(_balken)
	h.add_child(Feld.neu(286.0, _handel, Begriffe.hole.bind("handel"), func() -> void: strom_auf.emit()))
	_reserve = Feld.neu(286.0, _reservezeilen, Begriffe.hole.bind("reserve"), func() -> void: reserve_auf.emit())
	h.add_child(_reserve)
	h.add_child(Vorrat.erzeuge(228.0, func() -> void: strom_auf.emit()))
	var z := Feld.neu(262.0, _datum, _tipp_wetter, Callable())
	h.add_child(z)
	var t := Stil.reihe(0)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 4:
		var k := Tempotaste.neu(i)
		_tempo.append(k)
		t.add_child(k)
	h.add_child(t)
	var rand := Control.new()
	rand.custom_minimum_size.x = 14.0
	h.add_child(rand)


func flaechen() -> Array[Rect2]:
	return [get_global_rect()]


## Fuer die Einfuehrung
func reserve_stelle() -> Rect2:
	return _reserve.get_global_rect()


func balken_stelle() -> Rect2:
	return _balken.get_global_rect()


func tempo_stelle() -> Rect2:
	return _tempo[1].get_global_rect()


func _process(dt: float) -> void:
	_geld_zeig = hin(_geld_zeig, Spiel.s.cash, dt, 1.0)


static func hin(a: float, b: float, dt: float, nah: float) -> float:
	return b if absf(a - b) < nah else lerpf(a, b, Stil.weich(dt, 0.14))


# ---------- Inhalt der Felder: [[oben, Farbe], [unten, Farbe]] ----------
func _geld() -> Array:
	var e := float(Spiel.geld.get("erwartet", Spiel.ergebnis))
	return [[Texte.geld(_geld_zeig), Werte.ROT if float(Spiel.s.cash) < 0.0 else Werte.TEXT], [Texte.t("ecke.geld_monat", [Texte.geld_vz(e)]), Werte.GUT if e >= 0.0 else Werte.ROT]]


static func _handel() -> Array:
	var j := Spiel.strom_jetzt()
	var oben: Array = [Texte.t("kopf.ausgeglichen"), Werte.TEXT]
	var unten: Array = [Texte.t("kopf.kein_handel") if float(Spiel.strom.netz.import_max) > 0.0 else Texte.t("kopf.kein_anschluss"), Werte.LEISE]
	if j.import > 0.05:
		oben = [Texte.t("kopf.import", [Texte.mw(j.import)]), Werte.IMPORT]
		unten = [Texte.t("kopf.kostet", [roundi(j.preis_import)]), Werte.LEISE]
	elif j.export > 0.05:
		oben = [Texte.t("kopf.export", [Texte.mw(j.export)]), Werte.GUT]
		unten = [Texte.t("kopf.bringt", [roundi(j.preis_export)]), Werte.LEISE]
	if j.fehlt + j.nicht_an > 0.0:
		var ton := Werte.WARN if Spiel.mit_notstrom() else Werte.ROT
		oben = [Texte.t("kopf.zu_wenig" if j.fehlt > 0.0 else "kopf.nicht_an"), Werte.ROT if j.fehlt > 0.0 else Werte.WARN]
		unten = [_folge(j), ton]
	elif j.abgeregelt > 0.05:
		unten = [Texte.t("kopf.abgeregelt", [Texte.mw(j.abgeregelt)]), Werte.WARN]
	return [oben, unten]


## „2,6 MW Notstrom, Kühlhaus Reifberg“. Fehlt ein abgeschnittenes Kraftwerk, steht dessen Name da, die Menge zeigt der Balken.
static func _folge(j: Dictionary) -> String:
	var ab: Array = Spiel.strom.schaden.werke
	if j.fehlt > 0.0 and not ab.is_empty():
		return Texte.t("kopf.ohne_werk", [Spiel.ort(ab[0]).n]) if ab.size() == 1 else Texte.t("kopf.ohne_werke", [ab.size()])
	var t := Texte.t("kopf.notstrom" if Spiel.mit_notstrom() else "kopf.ohne_strom", [Texte.mw(j.fehlt + j.nicht_an)])
	var orte := Spiel.ohne_strom() if j.fehlt <= 0.0 else []
	return t if orte.is_empty() else "%s, %s" % [t, Spiel.ort(orte[0]).n if orte.size() == 1 else Texte.t("problem.orte_n", [orte.size()])]


static func reserveton(r: float) -> Color:
	return Werte.ROT if r < 0.0 else Werte.WARN if r < 1.0 else Werte.GUT


static func _reservezeilen() -> Array:
	var r: Dictionary = Spiel.strom.reserve
	var x := float(r.reserve)
	if float(r.verbrauch_max) <= 0.0:
		return [[Texte.t("kopf.reserve", [Texte.mw(r.eigen)]), Werte.TEXT], [Texte.t("kopf.reserve_wann"), Werte.LEISE]]
	return [[Texte.t("kopf.reserve", [("−" if x < -0.05 else "") + Texte.mw(absf(x))]), reserveton(x)],
		[Texte.t("kopf.reserve_wann"), Werte.LEISE]]


static func _datum() -> Array:
	var m := int(Spiel.s.m)
	@warning_ignore("integer_division")
	return [[Texte.t("zeit.datum", [Texte.monat(m), m / 12 + 1]), Werte.TEXT], ["%02d:%02d" % [int(Spiel.zeit) % 24, int(fmod(Spiel.zeit, 1.0) * 6.0) * 10] + "   " + Texte.t("wetter.jetzt_" + Spiel.wetterart()) + (Texte.t("wetter.jetzt_windstill") if Spiel.s.wx.get("calm", 0) else ""), Werte.LEISE], Spiel.wetterart()]


# ---------- Erklaerung ----------
static func _tipp_geld() -> Array:
	var g := Spiel.geld
	var e := float(g.get("erwartet", Spiel.ergebnis))
	var z: Array = [[Texte.t("ecke.geld"), "Fett"], [Texte.t("kopf.normaler_monat"), "Reihe", Texte.geld_vz(e), Color.TRANSPARENT, Werte.GUT if e >= 0.0 else Werte.ROT]]
	if not (Spiel.s.hist as Array).is_empty():
		z.append([Texte.t("ecke.letzter_monat"), "Reihe", Texte.geld_vz(g.letzter), Color.TRANSPARENT, Werte.GUT if float(g.letzter) >= 0.0 else Werte.ROT])
		if not (g.gruende as Array).is_empty():
			z.append(["", "Strich"])
		for x: Dictionary in g.gruende:
			z.append([Texte.t(x.schluessel), "Reihe", Texte.geld_vz(x.betrag), Color.TRANSPARENT, Werte.GUT if float(x.betrag) >= 0.0 else Werte.WARN])
	return z


static func _tipp_wetter() -> Array:
	var z: Array = [[Texte.jahreszeit(int(Spiel.s.m)), "Fett"], [Texte.t("quelle.wind"), "Reihe", Texte.t("auftrag.prozent", [roundi(Spiel.wind_jetzt() * 100.0)])],
		[Texte.t("quelle.solar"), "Reihe", Texte.t("auftrag.prozent", [roundi(float(Spiel.s.wx.sun) * 100.0)])]]
	if not Spiel.wetter.is_empty():
		z.append(["", "Strich"])
		for w: Dictionary in Spiel.wetter:
			z.append([Texte.monat(int(w.m)), "Reihe", wetterfolge(w), Color.TRANSPARENT, Werte.WARN if float(w.fehlt) > 0.0 or w.hinweis in ["sturm", "hitze"] else Werte.TEXT])
	return z


## „wenig Wind, 3 MW knapp“
static func wetterfolge(w: Dictionary) -> String:
	var t := Texte.t("wetter." + str(w.hinweis)) if w.hinweis else Texte.t("wetter.wind_" + str(w.wind))
	if float(w.last) <= 0.0:
		return t
	return Texte.t("wetter.zeile", [t, Texte.t("ecke.knapp", [Texte.mw(w.fehlt)]) if float(w.fehlt) > 0.0 else Texte.t("wetter.reicht")])


# ---------- Bausteine ----------
## Zwei Zeilen in fester Breite, links eine feine Linie
class Feld:
	extends BaseButton
	var _was: Callable
	var _z: Array = []
	var _linie := true
	var _hell := 0.0

	static func neu(breit: float, was: Callable, tipp: Callable, tat: Callable, linie: bool = true) -> Feld:
		var f := Feld.new()
		f._richte(breit, tipp, tat, linie)
		f._was = was
		return f

	func _richte(breit: float, tipp: Variant, tat: Callable, linie: bool = true) -> void:
		custom_minimum_size = Vector2(breit, HOCH)
		clip_contents = true
		_linie = linie
		focus_mode = Control.FOCUS_NONE
		if tat.is_valid():
			pressed.connect(tat)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(self, tipp, HOCH)

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() and mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND else 0.0, dt / Werte.KURZ)
		var z: Array = _was.call() if _was.is_valid() else []
		if h != _hell or z != _z:
			_hell = h
			_z = z
			queue_redraw()

	func _grund() -> void:
		if _hell > 0.0:
			draw_rect(Rect2(1, 0, size.x - 1.0, HOCH - 2.0), Color(Werte.INNEN, _hell * 0.55))
		if _linie:
			draw_rect(Rect2(0, 14, maxf(1.0, 1.0 / Stil.faktor(self)), HOCH - 28.0), Color(Werte.KONTUR, 0.45))

	func _draw() -> void:
		_grund()
		if _z.is_empty():
			return
		var x := INNEN
		if _z.size() > 2:
			Symbole.zeichne(self, _z[2], Vector2(INNEN + 12.0, HOCH * 0.5), 26, Werte.TEXT)
			x += 38.0
		Stil.schreibe(self, Stil.kuerze(_z[0][0], size.x - x - 8.0, Werte.GROSS, Werte.FETT), Vector2(x, 38), Werte.GROSS, Werte.FETT, _z[0][1])
		Stil.schreibe(self, Stil.kuerze(_z[1][0], size.x - x - 8.0, Werte.NORMAL), Vector2(x, 62), Werte.NORMAL, Werte.MITTEL, _z[1][1])


## Zwei gleich lange Balken auf derselben Skala: woher der Strom kommt und wohin er geht
class Balken:
	extends Feld
	var _zeilen: Array[Balkenzeile] = []
	var _skala := 0.0
	var _summe: Array = []
	var tat: Callable

	func _ready() -> void:
		custom_minimum_size = Vector2(460, HOCH)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 2:
			var z := Balkenzeile.new()
			z.quellen = i == 0
			z.pressed.connect(func() -> void: tat.call())
			Tipp.an(z, Begriffe.hole.bind("quellen" if i == 0 else "abnehmer"), HOCH)
			add_child(z)
			_zeilen.append(z)

	func _process(dt: float) -> void:
		for i in 2:
			_zeilen[i].position = Vector2(1, 11.0 + i * 32.0)
			_zeilen[i].size = Vector2(size.x - 1.0, 32)
		var j := Spiel.strom_jetzt()
		var hoch := 0.0
		for h in 24:
			hoch = maxf(hoch, float(Spiel.d.load[h]) + float(Spiel.d.exp[h]) + float(Spiel.d.chg[h]))
		var schritt := 5.0 if hoch < 60.0 else 25.0 if hoch < 300.0 else 100.0
		var soll := ceilf(hoch / schritt + 0.1) * schritt
		_skala = soll if _skala <= 0.0 else lerpf(_skala, soll, Stil.weich(dt, 0.4))
		var a: Array = []
		for q: Dictionary in j.quellen:
			a.append([q.art, float(q.mw), Werte.QUELLE[q.art], Texte.t("quelle." + str(q.art))])
		if Spiel.mit_notstrom() and j.fehlt + j.nicht_an > 0.0:
			a.append(["fehlt", float(j.fehlt) + float(j.nicht_an), Werte.WARN, Texte.t("notfall.notstrom")])
		else:
			if float(j.nicht_an) > 0.0:
				a.append(["nicht_an", float(j.nicht_an), Werte.WARN, Texte.t("begriff.nicht_an")])
			if float(j.fehlt) > 0.0:
				a.append(["fehlt", float(j.fehlt), Werte.OHNE, Texte.t("begriff.fehlt")])
		var b: Array = []
		for e: Dictionary in j.abnehmer:
			if float(e.mw) > 0.02:
				b.append([e.gruppe, float(e.mw), {staedte = Werte.STAEDTE, industrie = Werte.INDUSTRIE, speicher = Werte.QUELLE.bat, export = Werte.EXPORT}[e.gruppe], Texte.t("abnehmer." + str(e.gruppe))])
		_zeilen[0].setze(a, _skala)
		_zeilen[1].setze(b, _skala)

		## Beide Balken sind gleich lang, darum steht die Zahl nur einmal da.
		var t := [Texte.mw(a.reduce(func(n: float, e: Array) -> float: return n + float(e[1]), 0.0)), Texte.t("kopf.moeglich", [Texte.mw_rund(j.moeglich)])]
		if t != _summe:
			_summe = t
			queue_redraw()

	func _draw() -> void:
		_grund()
		if not _summe.is_empty():
			var x := size.x - INNEN - Balkenzeile.RECHTS + 18.0
			Stil.schreibe(self, _summe[0], Vector2(x, 38), Werte.GROSS, Werte.FETT)
			Stil.schreibe(self, _summe[1], Vector2(x, 62), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)


class Balkenzeile:
	extends BaseButton
	const LINKS := 78.0
	const RECHTS := 176.0
	const DICK := 20.0
	var quellen := true
	var _t: Array = []
	var _skala := 1.0
	var _muster := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Streifen.bereite_vor(self)

	func setze(t: Array, skala: float) -> void:
		var f := (size.x - INNEN * 2.0 - LINKS - RECHTS) / maxf(skala, 0.1)
		var m := str(t.map(func(x: Array) -> Array: return [x[0], roundf(x[1] * f * 2.0), Texte.zahl(x[1])]), roundf(size.x), is_hovered())
		if m == _muster:
			return
		_muster = m
		_t = t
		_skala = skala
		queue_redraw()

	func _draw() -> void:
		var y := size.y * 0.5
		var breit := size.x - INNEN * 2.0 - LINKS - RECHTS
		var x0 := INNEN + LINKS
		Stil.schreibe(self, Texte.t("begriff.quellen" if quellen else "begriff.abnehmer"), Vector2(INNEN, y + 5.0), Werte.KLEIN, Werte.MITTEL, Werte.TEXT if is_hovered() else Werte.LEISE)
		draw_rect(Rect2(x0, y - DICK * 0.5, breit, DICK), Werte.INNEN)
		var f := breit / maxf(_skala, 0.1)
		var x := x0
		for t: Array in _t:
			var b := minf(float(t[1]) * f, x0 + breit - x)
			if b < 0.5:
				continue
			var r := Rect2(x, y - DICK * 0.5, b, DICK)
			Streifen.stueck(self, r, t[0], t[2])
			if x > x0:
				draw_rect(Rect2(x, r.position.y, 1.5, DICK), Werte.AUF_FARBE)
			var schrift := Stil.schrift(Werte.FETT)
			var wert := Texte.zahl(t[1])
			var lang := "%s %s" % [t[3], wert]
			for w: String in [lang, wert]:
				if schrift.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 14.0 < b:
					Stil.schreibe(self, w, Vector2(x + 7.0, y + 5.0), Werte.KLEIN, Werte.FETT, Werte.AUF_FARBE)
					break
			x += b


## Alle Speicher und Lager zusammen, jedes mit eigenem Abschnitt im Balken
class Vorrat:
	extends Feld

	static func erzeuge(breit: float, tat_: Callable) -> Vorrat:
		var v := Vorrat.new()
		v._richte(breit, Begriffe.hole.bind("speicher"), tat_)
		v._was = func() -> Array: return Spiel.speicher().map(func(x: Dictionary) -> Array: return [snappedf(x.anteil, 0.005), x.farbe])
		return v

	func _draw() -> void:
		_grund()
		var m := 0.0
		for e: Array in _z:
			m += float(e[0]) / _z.size()
		Stil.schreibe(self, Texte.t("begriff.speicher"), Vector2(INNEN, 38), Werte.GROSS, Werte.FETT)
		Stil.schreibe(self, Texte.t("kopf.keiner") if _z.is_empty() else Texte.t("auftrag.prozent", [roundi(m * 100.0)]), Vector2(size.x - INNEN, 38), Werte.NORMAL, Werte.MITTEL, Werte.LEISE, 1.0)
		var breit := size.x - INNEN * 2.0
		var n := maxi(1, _z.size())
		var b := (breit - (n - 1) * 4.0) / n
		for i in n:
			var r := Rect2(INNEN + i * (b + 4.0), 51, b, 10)
			draw_rect(r, Werte.INNEN)
			if i < _z.size():
				draw_rect(Rect2(r.position, Vector2(r.size.x * float(_z[i][0]), r.size.y)), Werte.QUELLE[_z[i][1]])


class Tempotaste:
	extends BaseButton
	var _i := 0
	var _hell := 0.0
	var _an := false

	static func neu(i: int) -> Tempotaste:
		var t := Tempotaste.new()
		t._i = i
		t.custom_minimum_size = Vector2(42, 38)
		t.focus_mode = Control.FOCUS_NONE
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t.pressed.connect(func() -> void: Spiel.tempo = i)
		Tipp.an(t, Texte.t("kopf.tempo", [Texte.t("ecke.tempo_%d" % i), Texte.t("ecke.leertaste") if i == 0 else Texte.t("ecke.taste", [i])]))
		return t

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		var an := Spiel.tempo == _i
		if h != _hell or an != _an:
			_hell = h
			_an = an
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if _an or _hell > 0.0:
			draw_style_box(Stil.flaeche(Werte.STROM if _an else Color(Werte.INNEN, _hell)), r)
		var f := Stil.faktor(self)
		draw_texture_rect(Symbole.tempo(_i, roundi(20.0 * f)), Rect2(r.get_center() - Vector2(10, 7.3), Vector2(20, 14.6)), false, Werte.AUF_STROM if _an else Werte.TEXT)
