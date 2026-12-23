class_name SeiteGeld
extends Seite
## Gewinn und Verlust fuer den letzten Monat oder ein Jahr, mit Vergleich zum Vorjahr. Jede Zeile klappt auf.
## Rechts eine kleine Bilanz, der Verlauf und die Strompreise.


func baue() -> void:
	var h: Array = Spiel.s.hist
	var jahr: bool = merk.get("jahr", false) and h.size() > 1
	var o := kopf(Texte.t("lw.geld"))
	if h.size() > 1 and Spiel.r2():
		var w := Wahlschiene.neu([[Texte.t("lw.dieser_monat"), "", true], [Texte.t("lw.ein_jahr"), "", true]], func(i: int) -> void:
			merk.jahr = i == 1
			lw.zeige_ruhig(), false)
		w.wahl = 1 if jahr else 0
		w._wo = w.wahl
		o.add_child(w)
	_zahlen()
	var sp := spalten(620.0)
	if not Spiel.r2():
		## Alte Spielstaende kennen nur das Ergebnis, nicht die Posten.
		block(sp[0], Texte.t("lw.geld_verlauf"))
		verlauf(self, sp[0])
		_preise(sp[1])
		return
	if h.is_empty():
		block(sp[0], Texte.t("lw.guv"))
		leer(sp[0], "lw.noch_nichts")
	else:
		_guv(sp[0], jahr)
	_bilanz(sp[1])
	block(sp[1], Texte.t("lw.geld_verlauf"))
	verlauf(self, sp[1])
	_preise(sp[1])


func _zahlen() -> void:
	var g := Spiel.geld
	var h := Stil.reihe(8)
	add_child(h)
	for e: Array in [["geld", "zahl_kasse", float(Spiel.s.cash), Werte.ROT if float(Spiel.s.cash) < 0.0 else Werte.TEXT, false], ["kurve", "normaler_monat", g.erwartet, geldton(g.erwartet), true],
		["uhr", "letzter_monat", g.letzter, geldton(g.letzter), true], ["uebersicht", "schnitt_12", g.schnitt_12, geldton(g.schnitt_12), true]]:
		var k := Kennzahl.neu(e[0], Texte.t("lw." + e[1]), func(v: float) -> String: return Texte.geld_vz(v) if e[4] else Texte.geld(v))
		k.setze(e[2], e[3])
		h.add_child(k)
	if (Spiel.s.hist as Array).is_empty() or absf(float(g.letzter) - float(g.erwartet)) < maxf(20.0, absf(float(g.erwartet)) * 0.1):
		return
	var r := Stil.reihe(26)
	r.add_child(Stil.text(Texte.t("lw.abweichung"), "Leise"))
	for x: Dictionary in (g.gruende as Array).slice(0, 4):
		var z := Stil.reihe(6)
		z.add_child(Stil.text(Texte.geld_vz(x.betrag), "Fett", geldton(x.betrag)))
		z.add_child(Stil.text(Texte.t(x.schluessel), "Leise"))
		r.add_child(z)
	add_child(r)


# ---------- Gewinn und Verlust ----------
## Dieselbe Rechnung zwoelf Monate frueher, leer, wenn es sie nicht gibt
static func _vorjahr(monate_: int) -> Dictionary:
	var h: Array = Spiel.s.hist
	## Aeltere Spielstaende haben anfangs nur Summen, die waeren kein ganzes Vorjahr.
	if h.size() < 12 + monate_ or not (h[h.size() - 12 - monate_] as Dictionary).has("einnahmen"):
		return {}
	var s := Spiel.s.duplicate()
	s.hist = h.slice(0, h.size() - 12)
	return Spiel.R.guv(s, monate_)


func _guv(v: VBoxContainer, jahr: bool) -> void:
	var n := 12 if jahr else 1
	var g: Dictionary = Spiel.R.guv(Spiel.s, n)
	var alt := _vorjahr(n)
	var h: Array = Spiel.s.hist
	var letzter := int(h[-1].m)
	var titel := Texte.t("lw.letzte_monate", [mini(12, h.size())]) if jahr else Texte.t("lw.monat_jahr", [Texte.monat(letzter), floori(letzter / 12.0) + 1])
	v.add_child(Posten.kopf([titel, Texte.t("lw.betrag"), Texte.t("lw.vorjahr"), Texte.t("lw.unterschied")]))
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(r)
	var i := Stil.stapel(0)
	i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(i)
	for was: String in ["einnahmen", "ausgaben"]:
		var minus := -1.0 if was == "ausgaben" else 1.0
		var summe_ := 0.0
		var summe_alt := 0.0
		var frueher := {}
		for e: Dictionary in alt.get(was, []):
			frueher[e.schluessel] = float(e.betrag)
			summe_alt += float(e.betrag)
		var posten: Array = (g[was] as Array).filter(func(e: Dictionary) -> bool: return absf(float(e.betrag)) > 0.5 or frueher.has(e.schluessel))
		## Was es nur im Vorjahr gab, gehoert auch dazu.
		for k: String in frueher:
			if frueher[k] > 0.5 and not posten.any(func(e: Dictionary) -> bool: return e.schluessel == k):
				posten.append({schluessel = k, betrag = 0.0})
		posten.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.betrag > b.betrag)
		for e: Dictionary in posten:
			summe_ += float(e.betrag)
		i.add_child(Posten.neu(Texte.t("lw.rein" if was == "einnahmen" else "lw.raus"), summe_ * minus, summe_alt * minus if not alt.is_empty() else NAN, {fett = true}))
		for e: Dictionary in posten:
			var k: String = e.schluessel
			var teile := _teile(k.trim_prefix("guv."), float(e.betrag))
			var auf: bool = merk.get("auf", "") == k and not teile.is_empty()
			i.add_child(Posten.neu(Texte.t(k), float(e.betrag) * minus, frueher.get(k, 0.0) * minus if not alt.is_empty() else NAN, {klappt = not teile.is_empty(), auf = auf, tat = (func() -> void:
				merk.auf = "" if auf else k
				lw.zeige_ruhig()) if not teile.is_empty() else Callable()}))
			if auf:
				for x: Array in teile:
					i.add_child(Posten.neu(x[0], x[1] * minus, NAN, {tief = true, tat = x[2]}))
	v.add_child(Stil.strich())
	v.add_child(Posten.neu(Texte.t("lw.gewinn" if float(g.ergebnis) >= 0.0 else "lw.verlust"), g.ergebnis, float(alt.ergebnis) if not alt.is_empty() else NAN, {fett = true, ergebnis = true}))


## Wer hinter einem Posten steckt: [[Name, Betrag, Tat]]. Verteilt nach dem heutigen Stand.
func _teile(art: String, betrag: float) -> Array:
	if betrag < 0.5:
		return []
	var l: Array = []
	var feld: String = {strom = "einnahmen", brennstoff = "brennstoff", co2 = "co2", ppa = "ppa", ausfall = "ausfall", unterhalt = "unterhalt"}.get(art, "")
	if art in ["zinsen", "tilgung"]:
		for x: Dictionary in Spiel.s.loans:
			var d: Dictionary = RegelnFinanz.monatsrate_details(x)
			l.append([Texte.t("kredit." + str(x.get("art", "bank"))), float(d.get("zins" if art == "zinsen" else "tilgung", 0.0)), func() -> void: lw.gehe("finanzen")])
	elif feld:
		for id: String in Spiel.s.sites:
			var w := Spiel.ort(id)
			var kunde: bool = Spiel.art(w).t == "c"
			if art in ["strom", "ausfall"] and not kunde or art in ["brennstoff", "co2", "ppa"] and kunde:
				continue
			var x := float(Spiel.ertrag(w).get(feld, 0.0)) if Spiel.meins(w) and w.st == "ok" else 0.0
			if x > 0.05:
				l.append([w.n, x, lw.zur_karte.bind("ort", id)])
	var ganz := 0.0
	for e: Array in l:
		ganz += float(e[1])
	if l.is_empty() or ganz <= 0.0:
		return []
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if art == "unterhalt":
		## Der Rest ist Verwaltung, Netz und Umspannwerke.
		var n := betrag / maxf(1.0, _monate_im_betrag())
		if n > ganz * 1.02:
			l.append([Texte.t("brett.verwaltung"), n - ganz, Callable()])
			ganz = n
	for e: Array in l:
		e[1] = float(e[1]) * betrag / ganz
	if l.size() > 12:
		var rest := 0.0
		for e: Array in l.slice(11):
			rest += float(e[1])
		l = l.slice(0, 11) + [[Texte.t("lw.sonstiges"), rest, Callable()]]
	return l


func _monate_im_betrag() -> float:
	return minf(12.0, (Spiel.s.hist as Array).size()) if merk.get("jahr", false) else 1.0


## Eine Zeile der Rechnung: Name, Betrag, Vorjahr, Unterschied
class Posten:
	extends BaseButton
	const SPALTE := 130.0
	var _name := ""
	var _w := 0.0
	var _alt := NAN
	var _o: Dictionary
	var _titel: Array = []
	var _hell := 0.0

	static func neu(name_: String, wert: float, alt: float, o: Dictionary = {}) -> Posten:
		var p := Posten.new()
		p._name = name_
		p._w = wert
		p._alt = alt
		p._o = o
		p.custom_minimum_size.y = 44.0 if o.get("fett", false) else 30.0 if o.get("tief", false) else 36.0
		p.focus_mode = Control.FOCUS_NONE
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		var tat: Callable = o.get("tat", Callable())
		if tat.is_valid():
			p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			p.pressed.connect(tat)
		return p

	static func kopf(titel: Array) -> Posten:
		var p := neu("", 0.0, NAN)
		p._titel = titel
		return p

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() and (_o.get("tat", Callable()) as Callable).is_valid() else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		var y := size.y * 0.5 + 6.0
		var x := size.x - 16.0
		if not _titel.is_empty():
			Stil.schreibe(self, _titel[0], Vector2(0, y), Werte.NORMAL, Werte.FETT)
			for i in 3:
				Stil.schreibe(self, _titel[i + 1], Vector2(x - (2 - i) * SPALTE, y), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
			return
		if _hell > 0.0:
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell * 0.6)), Rect2(Vector2.ZERO, size))
		var fett: bool = _o.get("fett", false)
		var tief: bool = _o.get("tief", false)
		var g := Werte.FETT if fett else Werte.MITTEL
		var links := 0.0 if fett else 52.0 if tief else 26.0
		if _o.get("klappt", false):
			Symbole.zeichne(self, "runter" if _o.get("auf", false) else "weiter", Vector2(12, size.y * 0.5), 13, Werte.LEISE, 3.0)
		Stil.schreibe(self, _name, Vector2(links, y), Werte.KLEIN if tief else Werte.NORMAL, g, Werte.LEISE if tief else Werte.TEXT)
		var ton := Seite.geldton(_w) if _o.get("ergebnis", false) else Werte.LEISE if tief else Werte.TEXT
		Stil.schreibe(self, _geld(_w), Vector2(x - 2.0 * SPALTE, y), Werte.KLEIN if tief else Werte.NORMAL, g, ton, 1.0)
		if tief:
			return
		if is_nan(_alt):
			Stil.schreibe(self, "–", Vector2(x - SPALTE, y), Werte.NORMAL, g, Werte.LEISE, 1.0)
			return
		Stil.schreibe(self, _geld(_alt), Vector2(x - SPALTE, y), Werte.NORMAL, g, Werte.LEISE, 1.0)
		var d := _w - _alt
		if absf(d) > 0.5:
			Stil.schreibe(self, Texte.geld_vz(d), Vector2(x, y), Werte.NORMAL, g, Seite.geldton(d), 1.0)

	static func _geld(v: float) -> String:
		return Texte.geld(0.0) if absf(v) < 0.5 else ("−" if v < 0.0 else "") + Texte.geld(absf(v))


# ---------- Bilanz ----------
func _bilanz(v: VBoxContainer) -> void:
	var b: Dictionary = Spiel.R.vermoegen(Spiel.s)
	block(v, Texte.t("lw.bilanz"))
	var w := Waage.new()
	w.b = b
	v.add_child(w)


## Oben, was da ist, unten, wem es gehoert. Beide Balken sind gleich lang.
class Waage:
	extends Control
	var b: Dictionary

	func _init() -> void:
		custom_minimum_size.y = 116
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var kasse := maxf(0.0, float(b.kasse))
		var ganz := maxf(1.0, float(b.anlagen) + kasse)
		var schuld := float(b.schulden) - minf(0.0, float(b.kasse))
		_zeile(0.0, ganz, [["anlagen", b.anlagen, Werte.QUELLE.wind], ["kasse", b.kasse, Werte.STROM]])
		_zeile(60.0, ganz, [["eigenkapital", b.eigenkapital, Werte.GUT], ["schulden", schuld, Werte.ROT]])

	func _zeile(y: float, ganz: float, teile: Array) -> void:
		var x := 0.0
		draw_style_box(Stil.flaeche(Werte.INNEN, 3.0), Rect2(0, y, size.x, 14))
		for i in 2:
			var e: Array = teile[i]
			var l := size.x * clampf(float(e[1]) / ganz, 0.0, 1.0)
			if l > 1.0:
				draw_style_box(Stil.flaeche(e[2], 3.0), Rect2(x, y, maxf(2.0, l - (2.0 if i == 0 else 0.0)), 14))
			x += l
			var p := Vector2(0.0 if i == 0 else size.x * 0.5 + 10.0, y + 38.0)
			draw_style_box(Stil.flaeche(e[2], 2.0), Rect2(p + Vector2(0, -10), Vector2(10, 10)))
			Stil.schreibe(self, Texte.t("lw.b_" + str(e[0])), p + Vector2(18, 0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
			Stil.schreibe(self, Posten._geld(float(e[1])), Vector2(size.x * 0.5 - 20.0 if i == 0 else size.x, p.y), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)


# ---------- Verlauf ----------
## Die letzten 24 Monate. Mit Regelwerk 2 getrennt nach rein und raus. Auch fuer die Uebersicht.
static func verlauf(s: Seite, in_: Control) -> Graph:
	var h: Array = (Spiel.s.hist as Array).slice(-24)
	if h.is_empty():
		s.leer(in_, "lw.noch_nichts")
		return null
	var reihen: Array = []
	if h[-1].has("einnahmen"):
		reihen = [{name = Texte.t("lw.rein"), werte = h.map(func(e: Dictionary) -> float: return _alles(e, "einnahmen")), ton = Werte.GUT, art = "balken"},
			{name = Texte.t("lw.raus"), werte = h.map(func(e: Dictionary) -> float: return -_alles(e, "ausgaben")), ton = Werte.KONTUR, art = "balken"},
			{name = Texte.t("lw.gewinn"), werte = h.map(func(e: Dictionary) -> float: return e.pf), ton = Werte.TEXT, art = "linie"}]
	else:
		reihen = [{name = Texte.t("lw.gewinn"), werte = h.map(func(e: Dictionary) -> float: return maxf(0.0, e.pf)), ton = Werte.GUT, art = "balken"},
			{name = Texte.t("lw.verlust"), werte = h.map(func(e: Dictionary) -> float: return minf(0.0, e.pf)), ton = Werte.ROT, art = "balken"}]
	var g := s.graph(in_, reihen)
	monate(g, h)
	g.y_text = func(v: float) -> String: return Texte.geld_kurz(v)
	return g


static func _alles(e: Dictionary, was: String) -> float:
	var s := 0.0
	for v: Variant in (e.get(was, {}) as Dictionary).values():
		s += float(v)
	return s


static func monate(g: Graph, h: Array) -> void:
	g.x_text = func(i: int) -> String: return Texte.monat(int(h[i].m)).left(3) if h.size() < 8 or int(h[i].m) % 3 == 0 else ""
	@warning_ignore("integer_division")
	g.x_lang = func(i: int) -> String: return Texte.t("zeit.datum", [Texte.monat(int(h[i].m)), int(h[i].m) / 12 + 1])


# ---------- Preise ----------
func _preise(v: VBoxContainer) -> void:
	var heute: Dictionary = RegelnR2.monatsverlauf_details(Spiel.s, Spiel.d, 0.0, 0.0).preise
	block(v, Texte.t("lw.preise"), Texte.t("lw.je_mwh_kopf"))
	var arten := [["kunde_avg", "lw.preis_kunde", Werte.GUT], ["verkauf_avg", "lw.preis_verkauf", Werte.QUELLE.wind], ["einkauf_avg", "lw.preis_einkauf", Werte.QUELLE.imp], ["eigen_avg", "lw.preis_eigen", Werte.STROM]]
	var h: Array = (Spiel.s.hist as Array).filter(func(e: Dictionary) -> bool: return e.has("preise")).slice(-24)
	if h.size() >= 2:
		var g := graph(v, arten.map(func(a: Array) -> Dictionary: return {name = Texte.t(a[1]), werte = h.map(func(e: Dictionary) -> float: return NAN if float(e.preise[a[0]]) <= 0.0 else float(e.preise[a[0]])), ton = a[2], art = "linie"}))
		monate(g, h)
		g.y_text = func(x: float) -> String: return Texte.t("ort.euro", [roundi(x)])
		return
	for a: Array in arten:
		var x := float(heute[a[0]])
		zeile(v, a[1], Texte.t("ort.euro", [roundi(x)]) if x > 0.0 else "–")

