class_name SeiteGeld
extends Seite
## Oben die Summen, links der Weg des Geldes, rechts Verlauf und Strompreise. Umschaltbar: dieser Monat oder das letzte Jahr.

const GRAU := Color(Werte.LEISE, 0.75)


func baue() -> void:
	var h: Array = (Spiel.s.hist as Array).filter(func(e: Dictionary) -> bool: return e.has("einnahmen")).slice(-12)
	var jahr: bool = merk.get("jahr", false) and h.size() > 1
	var o := kopf(Texte.t("lw.geld"))
	if h.size() > 1:
		var w := Wahlschiene.neu([[Texte.t("lw.dieser_monat"), "", true], [Texte.t("lw.letztes_jahr") if h.size() == 12 else Texte.t("lw.letzte_monate", [h.size()]), "", true]], func(i: int) -> void:
			merk.jahr = i == 1
			lw.zeige_ruhig(), false)
		w.wahl = 1 if jahr else 0
		w._wo = w.wahl
		o.add_child(w)
	var p := _jahr(h) if jahr else _posten()
	var rein := Geldfluss._summe(p[0])
	var raus := Geldfluss._summe(p[1])
	_zahlen(rein, raus)
	var sp := spalten(620.0)
	block(sp[0], Texte.t("lw.geldfluss"))
	if rein + raus > 0.5:
		var g := Geldfluss.new()
		var n := rein - raus
		g.rein = p[0] + ([[Texte.t("lw.aus_kasse"), -n, "", Werte.ROT]] if n < -0.5 else [])
		g.raus = ([[Texte.t("lw.gewinn"), n, "", Werte.GUT]] if n > 0.5 else []) + p[1]
		g.geklickt.connect(func(s: String) -> void: lw.gehe(s))
		sp[0].add_child(g)
	else:
		leer(sp[0], "lw.noch_nichts")
	block(sp[1], Texte.t("lw.geld_verlauf"))
	verlauf(self, sp[1])
	_preise(sp[1])


func _zahlen(rein: float, raus: float) -> void:
	var schuld: float = RegelnFinanz.restschuld(Spiel.s)
	var h := Stil.reihe(8)
	add_child(h)
	for e: Array in [["geld", "zahl_kasse", float(Spiel.s.cash), Werte.ROT if float(Spiel.s.cash) < 0.0 else Werte.TEXT, false], ["plus", "rein", rein, Werte.TEXT, false], ["minus", "raus", raus, Werte.TEXT, false],
		["kurve", "gewinn" if rein >= raus else "verlust", rein - raus, geldton(rein - raus), true], ["bank", "schuld", schuld, Werte.TEXT, false]]:
		var k := Kennzahl.neu(e[0], Texte.t("lw." + e[1]), func(v: float) -> String: return Texte.geld_vz(v) if e[4] else Texte.geld(v), (func() -> void: lw.gehe("finanzen")) if e[0] == "bank" else Callable())
		k.setze(e[2], e[3])
		h.add_child(k)


# ---------- Posten ----------
func _posten() -> Array:
	var d := Spiel.d
	var roh: Dictionary = RegelnRohstoffe.berechne_monat(Spiel.s, d, false) if Spiel.r2() else {}
	var p: Dictionary = RegelnR2.monatsverlauf_details(Spiel.s, d, 0.0, 0.0, roh, Spiel.umwelt)
	var rein: Array = []
	var gruppen: Dictionary = {}
	for id: String in d.cust:
		var g: String = Spiel.art(Spiel.ort(id)).get("g", "Wohnen")
		gruppen[g] = float(gruppen.get(g, 0.0)) + float(Spiel.ertrag(Spiel.ort(id)).einnahmen)
	## Auf die Tagesrechnung abgeglichen, damit die Summe zur Leiste oben passt.
	var alle := 0.0
	for g: String in gruppen:
		alle += float(gruppen[g])
	for g: String in gruppen:
		rein.append([Texte.t("gruppe." + g), float(gruppen[g]) * float(d.rev) / maxf(alle, 0.001), "kunden", Werte.GUT])
	rein.append([Texte.t("lw.stromverkauf"), float(d.expr), "strom", Werte.QUELLE.imp])
	rein.append([Texte.t("lw.rohstoffverkauf"), float(p.einnahmen.get("rohstoffe", 0.0)), "rohstoffe", Werte.QUELLE.kohle])
	var raus: Array = []
	for q: String in d.fuel:
		raus.append([Texte.t("lw.brennstoff_von", [Texte.t("quelle." + q)]), float(d.fuel[q]), "rohstoffe", Werte.QUELLE.get(q, GRAU)])
	## Eigene Foerderung und Vorrat senken die Rechnung, Einkauf ins Lager erhoeht sie.
	var spart := float(roh.get("ersparnis", 0.0))
	rein.append([Texte.t("lw.eigene_rohstoffe"), maxf(0.0, spart), "rohstoffe", Werte.GUT])
	raus.append([Texte.t("lw.einkauf_lager"), maxf(0.0, -spart), "rohstoffe", GRAU])
	raus.append([Texte.t("lw.co2"), float(d.get("co2c", 0.0)), "werke", GRAU])
	raus.append([Texte.t("lw.stromkauf"), float(d.impc), "strom", Werte.QUELLE.imp])
	raus.append([Texte.t("brett.fremd"), float(d.ppa), "werke", GRAU])
	raus.append([Texte.t("brett.verluste"), float(d.lossc), "netz", GRAU])
	raus.append([Texte.t("brett.ausfall"), float(d.comp), "netz", Werte.ROT])
	var raten := 0.0
	for x: Dictionary in Spiel.s.loans:
		raten += float(RegelnFinanz.monatsrate_details(x).gesamt)
	var werke := 0.0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "g":
			werke += float(Spiel.ertrag(w).get("unterhalt", 0.0))
	raus.append([Texte.t("lw.unterhalt_werke"), werke, "werke", GRAU])
	raus.append([Texte.t("brett.verwaltung"), float(p.ausgaben.unterhalt) - raten - werke, "", GRAU])
	raus.append([Texte.t("brett.raten"), raten, "finanzen", GRAU])
	for e: Array in [["transport", "lw.transport", "rohstoffe"], ["umwelt", "lw.strafe", "umwelt"], ["steuer", "lw.steuer", ""]]:
		raus.append([Texte.t(e[1]), float(p.ausgaben.get(e[0], 0.0)), e[2], Werte.ROT if e[0] == "umwelt" else GRAU])
	return _ordne(rein, raus)


## Name, Seite und Farbe zu den Posten im Verlauf der Regeln
func _jahr(h: Array) -> Array:
	var art := {strom = ["lw.kunden", "kunden", Werte.GUT], export = ["lw.stromverkauf", "strom", Werte.QUELLE.imp], rohstoffe = ["lw.rohstoffverkauf", "rohstoffe", Werte.QUELLE.kohle],
		brennstoff = ["lw.brennstoff", "rohstoffe", Werte.QUELLE.gas], co2 = ["lw.co2", "werke", GRAU], ppa = ["brett.fremd", "werke", GRAU], verlust = ["brett.verluste", "netz", GRAU],
		ausfall = ["brett.ausfall", "netz", Werte.ROT], unterhalt = ["lw.unterhalt", "werke", GRAU], zinsen = ["lw.zins", "finanzen", GRAU], tilgung = ["lw.tilgung", "finanzen", GRAU],
		transport = ["lw.transport", "rohstoffe", GRAU], umwelt = ["lw.strafe", "umwelt", Werte.ROT], steuer = ["lw.steuer", "", GRAU]}
	art["import"] = ["lw.stromkauf", "strom", Werte.QUELLE.imp]
	var aus: Array = []
	for was: String in ["einnahmen", "ausgaben"]:
		var s := {}
		for e: Dictionary in h:
			for k: String in e[was]:
				s[k] = float(s.get(k, 0.0)) + float(e[was][k])
		var l: Array = []
		for k: String in s:
			var a: Array = art.get(k, ["lw.sonstiges", "", GRAU])
			l.append([Texte.t(a[0]), s[k], a[1], a[2]])
		aus.append(l)
	return _ordne(aus[0], aus[1])


static func _ordne(rein: Array, raus: Array) -> Array:
	var aus: Array = []
	for l: Array in [rein, raus]:
		l = l.filter(func(e: Array) -> bool: return e[1] > 0.5)
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		aus.append(l)
	return aus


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

