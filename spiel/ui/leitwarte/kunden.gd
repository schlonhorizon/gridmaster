class_name SeiteKunden
extends Seite
## Kunden nach Gruppen: was sie brauchen, was sie bringen, ob sie genug bekommen.


func baue() -> void:
	var alle: Array = []
	var dran := 0
	var netto := 0.0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if not Spiel.meins(w) or Spiel.art(w).t != "c":
			continue
		alle.append(w)
		if w.get("on", 0):
			dran += 1
			netto += float(Spiel.ertrag(w).get("netto", 0.0))
	kopf(Texte.t("lw.kunden"))
	if alle.is_empty():
		add_child(Stil.text(Texte.t("ecke.kein_kunde"), "Leise"))
		return
	var n := {knapp = 0, wartet = 0}
	for w: Dictionary in alle:
		var x := _stand(w)
		if n.has(x):
			n[x] += 1
	var h := Stil.reihe(8)
	add_child(h)
	for e: Array in [["kunden", "am_netz", func(v: float) -> String: return str(roundi(v)), float(dran), Werte.TEXT], ["kurve", "ergebnis", func(v: float) -> String: return Texte.geld_vz(v), netto, geldton(netto)],
		["achtung", "knapp", func(v: float) -> String: return str(roundi(v)), float(n.knapp), Werte.ROT if n.knapp else Werte.TEXT], ["stecker", "wartet", func(v: float) -> String: return str(roundi(v)), float(n.wartet), Werte.WARN if n.wartet else Werte.TEXT]]:
		var k := Kennzahl.neu(e[0], Texte.t("lw.kunde_" + e[1]), e[2])
		k.setze(e[3], e[4])
		h.add_child(k)
	if Spiel.ort(str(merk.get("wahl", ""))).is_empty():
		merk.wahl = alle[0].id
	var sp := spalten()
	liste(sp[0], ["feld", "art", "eigen", "stand"], [[Texte.t("brett.kunde_kopf"), 2.7], [Texte.t("brett.max"), 1.1, true], [Texte.t("lw.preis_kopf"), 1.0, true], [Texte.t("lw.im_monat"), 1.4, true], [Texte.t("brett.versorgt"), 1.9]], _gruppen(alle), 3)
	_kunde(sp[1], Spiel.ort(merk.wahl))


static func _stand(w: Dictionary) -> String:
	if not w.get("on", 0):
		return "wartet" if Spiel.wartet(w) else "spaeter"
	return "gut" if not Spiel.d.cust.has(w.id) or float(Spiel.ertrag(w).get("auslastung", 0.0)) > 0.998 else "knapp"


func _gruppen(alle: Array) -> Array:
	var art: String = merk.get("gruppe", "feld")
	var teile: Array = Gruppen.teile(alle, art) if art in Gruppen.ARTEN else ["knapp", "wartet", "gut", "spaeter"].map(func(x: String) -> Dictionary:
		return {k = x, name = Texte.t("lw.kunde_" + x), orte = alle.filter(func(w: Dictionary) -> bool: return _stand(w) == x), eigen = false})
	var z: Array = []
	for g: Dictionary in teile:
		if g.orte.is_empty():
			continue
		var geld := 0.0
		var mw := 0.0
		var knapp := 0
		for w: Dictionary in g.orte:
			geld += float(Spiel.ertrag(w).get("netto", 0.0)) if w.get("on", 0) else 0.0
			mw += Spiel.R.spitze(w)
			knapp += 1 if _stand(w) == "knapp" else 0
		z.append(gruppenkopf(g, Texte.t("lw.n_kunde_1" if g.orte.size() == 1 else "lw.n_kunde_n", [g.orte.size()]),
			[null, Texte.mw_rund(mw), null, [Texte.geld_vz(geld), geldton(geld)], [Texte.t("lw.sum_knapp", [knapp]), Werte.ROT] if knapp else null], alle.size() > VIELE or g.k == "spaeter"))
		for w: Dictionary in g.orte:
			z.append(_zeile_kunde(w))
	return z


func _zeile_kunde(w: Dictionary) -> Dictionary:
	var an: bool = w.get("on", 0)
	var e := Spiel.ertrag(w)
	var n := float(e.get("netto", 0.0)) if an else 0.0
	var a := float(e.get("auslastung", 0.0))
	var gut := a > 0.998
	var stand: Variant = [Texte.t("brett.wartet"), Werte.WARN] if Spiel.wartet(w) else [Texte.t("brett.spaeter"), Werte.LEISE]
	if an and Spiel.d.cust.has(w.id):
		stand = {balken = a, text = Texte.t("brett.prozent", [100 if gut else mini(99, int(a * 100.0))]), ton = Werte.GUT if gut else Werte.ROT}
	return {ort = w.id, zellen = [{bild = Modellbilder.bild(Groessen.form(w)), text = w.n}, Texte.mw_rund(Spiel.R.spitze(w)), Texte.t("ort.euro", [int(w.get("pr", Spiel.art(w).pr))]), [Texte.geld_vz(n), geldton(n)] if an else ["–", Werte.LEISE], stand],
		sortier = [null, Spiel.R.spitze(w), float(w.get("pr", Spiel.art(w).pr)), n if an else -1e9, a], hell = merk.wahl == w.id, tat = func() -> void:
			merk.wahl = w.id
			lw.zeige_ruhig()}


func _vertrag(v: VBoxContainer, w: Dictionary) -> void:
	var rest := Spiel.vertrag_rest(w.id)
	if rest > 0:
		zeile(v, "ort.vertrag", Texte.t("ort.vertrag_bis", [Texte.monate(rest)]), Werte.GUT, Texte.t("ort.vertrag_tipp"))
	elif (Spiel.R.darf_grosskunden_vertrag(Spiel.s, w.id) as String).is_empty():
		block(v, Texte.t("ort.vertrag"))
		var l := Stil.text(Texte.t("ort.vertrag_tipp"), "Leise")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		knopf(v, Texte.t("ort.vertrag_ab"), "", func() -> void: Spiel.grosskunde(w.id))
	abschaltvertrag(v, w)


func _kunde(v: VBoxContainer, w: Dictionary) -> void:
	var t := Spiel.art(w)
	var an: bool = w.get("on", 0)
	var e := Spiel.ertrag(w)
	var n := float(e.get("netto", 0.0))
	steckbrief(v, w.n, Texte.t("art." + w.k), Texte.geld_vz(n) if an else "", geldton(n), Modellbilder.bild(Groessen.form(w)))
	if an and Spiel.d.cust.has(w.id):
		var q: Dictionary = Spiel.d.cust[w.id]
		var knapp := float(e.auslastung) < 0.998
		var g := tageskurve(v, q.s, Werte.ROT if knapp else Werte.GUT, 230.0)
		g.reihen = [{name = Texte.t("lw.bekommt"), werte = q.s, ton = Werte.ROT if knapp else Werte.GUT, art = "flaeche"}, {name = Texte.t("lw.braucht"), werte = q.l, ton = Werte.TEXT, art = "linie"}]
		g.legende = true
		zeile(v, "lw.strom_kunde", Texte.tausend(float(e.mwh_monat)))
		zeile(v, "lw.zahlt", Texte.geld_vz(float(e.einnahmen)), Werte.GUT)
		zeile(v, "lw.betreuung", Texte.geld_vz(-float(e.unterhalt)), Werte.ROT)
		if float(e.ausfall) > 0.5:
			zeile(v, "brett.ausfall", Texte.geld_vz(-float(e.ausfall)), Werte.ROT)
		_vertrag(v, w)
		if Spiel.leitungen_von(w.id).size() == 1:
			v.add_child(Stil.text(Texte.t("ort.eine_leitung"), "Leise"))
	else:
		v.add_child(Stil.text(Texte.t("ort.gekuendigt" if w.get("gekuendigt", 0) else "ort.will" if Spiel.wartet(w) else "ort.spaeter"), "Leise"))
		var x := Spiel.erwartet(w)
		zeile(v, "ort.braucht", Texte.mw_rund(Spiel.R.spitze(w)))
		zeile(v, "ort.bringt", Texte.t("ort.etwa", [Texte.geld(x)]), geldton(x))
		if float(w.get("b", 0.0)) > 0.0:
			zeile(v, "ort.praemie", Texte.geld(Spiel.praemie(w)), Werte.GUT)
		if int(w.get("due", 0)) > 0:
			zeile(v, "ort.frist", Texte.monate(maxi(0, int(w.due) - int(Spiel.s.m))))
	v.add_child(Stil.luft())
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", w.id))
