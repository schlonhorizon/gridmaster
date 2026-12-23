class_name SeiteKunden
extends Seite
## Kunden nach Gruppen: was sie brauchen, was sie bringen, ob sie genug bekommen.


func baue() -> void:
	var gruppen: Dictionary = {}
	var dran := 0
	var warten := 0
	var netto := 0.0
	var erster := ""
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if not Spiel.meins(w) or Spiel.art(w).t != "c":
			continue
		if not gruppen.has(Spiel.art(w).g):
			gruppen[Spiel.art(w).g] = []
		gruppen[Spiel.art(w).g].append(w)
		if erster.is_empty():
			erster = id
		if w.get("on", 0):
			dran += 1
			netto += float(Spiel.ertrag(w).get("netto", 0.0))
		elif Spiel.wartet(w):
			warten += 1
	kopf(Texte.t("lw.kunden"), (Texte.t("lw.kunden_satz", [dran, Texte.geld_vz(netto)]) if dran > 0 else Texte.t("ecke.kein_kunde") + ".") + (" " + Texte.t("lw.kunden_warten_1" if warten == 1 else "lw.kunden_warten_n", [warten]) if warten > 0 else ""))
	if erster.is_empty():
		return
	if Spiel.ort(str(merk.get("wahl", ""))).is_empty():
		merk.wahl = erster
	var sp := spalten()
	var z: Array = []
	for g: String in ["Wohnen", "Gewerbe", "Industrie"]:
		if not gruppen.has(g):
			continue
		var summe_ := 0.0
		for w: Dictionary in gruppen[g]:
			summe_ += float(Spiel.ertrag(w).get("netto", 0.0)) if w.get("on", 0) else 0.0
		z.append({kopf = Texte.t("gruppe." + g), rechts = Texte.t("ecke.geld_monat", [Texte.geld_vz(summe_)])})
		for w: Dictionary in gruppen[g]:
			z.append(_zeile_kunde(w))
	sp[0].add_child(Tabelle.neu([[Texte.t("brett.kunde_kopf"), 2.7], [Texte.t("brett.max"), 1.1, true], [Texte.t("lw.preis_kopf"), 1.0, true], [Texte.t("lw.im_monat"), 1.4, true], [Texte.t("brett.versorgt"), 1.9]], z, 3, merk))
	_kunde(sp[1], Spiel.ort(merk.wahl))


func _zeile_kunde(w: Dictionary) -> Dictionary:
	var an: bool = w.get("on", 0)
	var e := Spiel.ertrag(w)
	var n := float(e.get("netto", 0.0)) if an else 0.0
	var a := float(e.get("auslastung", 0.0))
	var gut := a > 0.998
	var stand: Variant = [Texte.t("brett.wartet"), Werte.WARN] if Spiel.wartet(w) else [Texte.t("brett.spaeter"), Werte.LEISE]
	if an and Spiel.d.cust.has(w.id):
		stand = {balken = a, text = Texte.t("brett.prozent", [100 if gut else mini(99, int(a * 100.0))]), ton = Werte.GUT if gut else Werte.ROT}
	return {zellen = [{bild = Modellbilder.bild(Spiel.art(w).modell), text = w.n}, Texte.mw_rund(Spiel.R.spitze(w)), Texte.t("ort.euro", [int(w.get("pr", Spiel.art(w).pr))]), [Texte.geld_vz(n), geldton(n)] if an else ["–", Werte.LEISE], stand],
		sortier = [null, Spiel.R.spitze(w), float(w.get("pr", Spiel.art(w).pr)), n if an else -1e9, a], hell = merk.wahl == w.id, tat = func() -> void:
			merk.wahl = w.id
			lw.zeige_ruhig()}


func _kunde(v: VBoxContainer, w: Dictionary) -> void:
	var t := Spiel.art(w)
	var an: bool = w.get("on", 0)
	var e := Spiel.ertrag(w)
	var n := float(e.get("netto", 0.0))
	steckbrief(v, w.n, Texte.t("art." + w.k), Texte.geld_vz(n) if an else "", geldton(n), Modellbilder.bild(t.modell))
	if an and Spiel.d.cust.has(w.id):
		var q: Dictionary = Spiel.d.cust[w.id]
		var knapp := float(e.auslastung) < 0.998
		var g := tageskurve(v, q.s, Werte.ROT if knapp else Werte.GUT, 230.0)
		g.reihen = [{name = Texte.t("lw.bekommt"), werte = q.s, ton = Werte.ROT if knapp else Werte.GUT, art = "flaeche"}, {name = Texte.t("lw.braucht"), werte = q.l, ton = Werte.TEXT, art = "linie"}]
		g.legende = true
		zeile(v, "lw.strom_monat", Texte.t("brett.mwh", [roundi(float(e.mwh_monat))]))
		zeile(v, "lw.zahlt", Texte.geld_vz(float(e.einnahmen)), Werte.GUT)
		zeile(v, "lw.betreuung", Texte.geld_vz(-float(e.unterhalt)), Werte.ROT)
		if float(e.ausfall) > 0.5:
			zeile(v, "brett.ausfall", Texte.geld_vz(-float(e.ausfall)), Werte.ROT)
		if Spiel.leitungen_von(w.id).size() == 1:
			v.add_child(Stil.text(Texte.t("ort.eine_leitung"), "Leise"))
	else:
		v.add_child(Stil.text(Texte.t("ort.will" if Spiel.wartet(w) else "ort.spaeter"), "Leise"))
		var x := Spiel.erwartet(w)
		zeile(v, "ort.braucht", Texte.mw_rund(Spiel.R.spitze(w)))
		zeile(v, "ort.bringt", Texte.t("ort.etwa", [Texte.geld(x)]), geldton(x))
		if float(w.get("b", 0.0)) > 0.0:
			zeile(v, "ort.praemie", Texte.geld(Spiel.praemie(w)), Werte.GUT)
		if int(w.get("due", 0)) > 0:
			zeile(v, "ort.frist", Texte.monate(maxi(0, int(w.due) - int(Spiel.s.m))))
	v.add_child(Stil.luft())
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", w.id))
