class_name SeiteWerke
extends Seite
## Links alle Kraftwerke, rechts das gewaehlte mit Ertrag, Zustand und der Frage: weiter, modernisieren oder neu?


func baue() -> void:
	var alle: Array = []
	var kann := 0.0
	var netto := 0.0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "g" and Spiel.meins(w):
			alle.append(w)
			if w.st == "ok":
				kann += _mw(w)
				netto += float(Spiel.ertrag(w).get("netto", 0.0))
	if alle.is_empty():
		kopf(Texte.t("lw.werke"), Texte.t("lw.keine_werke"))
		return
	kopf(Texte.t("lw.werke"), Texte.t("lw.werke_satz", [alle.size(), Texte.mw_rund(kann), Texte.geld_vz(netto)]))
	if Spiel.ort(str(merk.get("wahl", ""))).is_empty():
		merk.wahl = alle[0].id
	var r2 := Spiel.r2()
	var sp := spalten()
	var z: Array = []
	for w: Dictionary in alle:
		var e := Spiel.ertrag(w)
		var last := float(e.get("auslastung", 0.0))
		var bat := str(Spiel.art(w).get("src", "")) in ["bat", "psw"]
		var n := float(e.get("netto", 0.0))
		var k := float(e.get("kosten_je_mwh", 0.0))
		var stand: Variant = {balken = last, text = Texte.t("brett.prozent", [roundi(last * 100.0)]), ton = Werte.QUELLE.get(Spiel.art(w).src, Werte.LEISE)}
		if w.st in ["bau", "umbau"]:
			stand = [Texte.t("leitung.bau"), Werte.LEISE]
		elif w.st == "defekt":
			stand = [Texte.t("ort.defekt"), Werte.ROT]
		elif not Spiel.d.gen.has(w.id):
			stand = [Texte.t("brett.ohne"), Werte.WARN]
		elif bat:
			stand = [Texte.t("lw.speichert"), Werte.LEISE]
		var zellen: Array = [{bild = Modellbilder.bild(Spiel.art(w).modell), text = w.n}, Texte.mw_rund(_mw(w)), stand, [Texte.geld_vz(n), geldton(n)], Texte.t("ort.euro", [roundi(k)]) if k > 0.0 else "–"]
		var sortier: Array = [null, _mw(w), last, n, k]
		if r2:
			var st := Ortskarte.zustand_stufe(Spiel.R.zustand(Spiel.s, w).wert)
			var fremd: bool = Spiel.art(w).get("priv", 0)
			zellen.append("–" if fremd else [Texte.t("ort.zustand_%d" % st), [Werte.ROT, Werte.WARN, Werte.TEXT, Werte.GUT][st]])
			sortier.append(9.0 if fremd else float(Spiel.R.zustand(Spiel.s, w).wert))
		z.append({zellen = zellen, sortier = sortier, hell = merk.wahl == w.id, tat = func() -> void:
			merk.wahl = w.id
			lw.zeige_ruhig()})
	var kopfzeile: Array = [[Texte.t("brett.werk"), 2.7], [Texte.t("brett.leistung"), 1.0, true], [Texte.t("lw.genutzt"), 1.9], [Texte.t("lw.im_monat"), 1.35, true], [Texte.t("lw.je_mwh_kopf"), 1.0, true]]
	if r2:
		kopfzeile.append([Texte.t("ort.zustand"), 1.2, true])
	sp[0].add_child(Tabelle.neu(kopfzeile, z, 1, merk))
	_werk(sp[1], Spiel.ort(merk.wahl))


static func _mw(w: Dictionary) -> float:
	return float(w.get("mw", Spiel.art(w).get("mw", 0.0)))


func _werk(v: VBoxContainer, w: Dictionary) -> void:
	var t := Spiel.art(w)
	var e := Spiel.ertrag(w)
	var netto := float(e.get("netto", 0.0))
	steckbrief(v, w.n, "%s, %s" % [Texte.t("art." + w.k), Texte.mw_rund(_mw(w))], Texte.geld_vz(netto), geldton(netto), Modellbilder.bild(t.modell))
	if Spiel.d.gen.has(w.id):
		tageskurve(v, Spiel.d.gen[w.id], Werte.QUELLE.get(t.src, Werte.LEISE), 170.0)
	else:
		var bau := Ortskarte.auftrag_an(w.id)
		if not bau.is_empty():
			v.add_child(Stil.text(Ortskarte.bau_satz(bau), "Fett", Werte.WARN))
		elif w.st == "defekt":
			v.add_child(Stil.text(Texte.t("ort.defekt"), "Fett", Werte.ROT))
		else:
			v.add_child(Stil.text(Texte.t("ort.ohne_leitung" if Spiel.leitungen_von(w.id).is_empty() else "ort.leitung_im_bau"), "Fett", Werte.WARN))
	zeile(v, "lw.strom_monat", Texte.t("brett.mwh", [roundi(float(e.get("mwh_monat", 0.0)))]))
	if not t.src in ["bat", "psw"]:
		zeile(v, "lw.strom_wert", Texte.geld_vz(float(e.get("einnahmen", 0.0))), Werte.GUT, Texte.t("lw.strom_wert_tipp"))
	for x: Array in [["brennstoff", "lw.brennstoff"], ["co2", "lw.co2"], ["ppa", "brett.fremd"], ["unterhalt", "lw.unterhalt"]]:
		if float(e.get(x[0], 0.0)) > 0.5:
			zeile(v, x[1], Texte.geld_vz(-float(e[x[0]])), Werte.ROT)
	if float(e.get("mwh_monat", 0.0)) > 0.5 and not t.src in ["bat", "psw"]:
		zeile(v, "ort.kosten", Texte.t("lw.kosten_schnitt", [roundi(float(e.kosten_je_mwh)), roundi(Spiel.kosten_schnitt())]))
	if Spiel.r2() and not t.get("priv", 0):
		_zukunft(v, w, e)
	v.add_child(Stil.luft())
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", w.id))


func _zukunft(v: VBoxContainer, w: Dictionary, e: Dictionary) -> void:
	var z: Dictionary = Spiel.R.zustand(Spiel.s, w)
	var st := Ortskarte.zustand_stufe(z.wert)
	v.add_child(Stil.strich())
	var h := block(v, Texte.t("lw.wie_weiter"))
	h.add_child(Stil.text(Texte.t("ort.zustand_%d" % st), "Fett", [Werte.ROT, Werte.WARN, Werte.TEXT, Werte.GUT][st]))
	var l := Lebensbalken.new()
	l.wert = z.wert
	l.text = Texte.t("ort.alter", [int(float(z.alter) / 12.0), int(float(z.leben) / 12.0)])
	l.ton = [Werte.ROT, Werte.WARN, Werte.LEISE, Werte.GUT][st]
	v.add_child(l)
	if w.st != "ok":
		return
	var rat: String = e.get("empfehlung", "ok")
	v.add_child(Stil.text(Texte.t("lw.rat_teuer" if rat == "ok" and float(e.get("netto", 0.0)) < 0.0 and not str(Spiel.art(w).get("src", "")) in ["bat", "psw"] else "lw.rat_" + rat), "Leise", Color.TRANSPARENT, RECHTS))
	var g: String = Spiel.R.darf_modernisieren(Spiel.s, w)
	var mod: float = Spiel.R.modernisierungskosten(Spiel.s, w)
	_weg(v, Texte.t("knopf.modernisieren"), Texte.t("lw.spart", [Texte.geld(float(e.get("ersparnis_mod", 0.0)))]) if float(e.get("ersparnis_mod", 0.0)) > 0.5 else Texte.t("lw.fast_neu"), Texte.geld(mod), g, func() -> void: Spiel.modernisiere(w), rat == "modernisieren")
	if Spiel.kosten(w.k) > 0.0:
		_weg(v, Texte.t("lw.neu_bauen"), Texte.t("lw.haelt", [int(float(z.leben) / 12.0)]), Texte.geld(Spiel.kosten(w.k)), "", func() -> void:
			lw.leiste.oeffne("bauen")
			lw.leiste.bauen.nimm(w.k), rat == "ersetzen")
	var n := Ortskarte.naechste_groesse(w.k)
	if n:
		_weg(v, Texte.t("lw.ausbauen"), Texte.t("lw.auf_mw", [Texte.mw_rund(Spiel.arten[n].get("mw", 0.0))]), Texte.geld(Spiel.R.ausbaukosten(Spiel.s, w)), Spiel.R.darf_ausbauen(Spiel.s, w), func() -> void: Spiel.baue_aus(w), false)


## Eine Moeglichkeit: was, was es bringt, und der Preis als Knopf.
func _weg(v: VBoxContainer, was: String, bringt: String, preis: String, grund: String, tat: Callable, haupt: bool) -> void:
	var h := Stil.reihe(12)
	var a := Stil.text(was, "Fett")
	a.custom_minimum_size.x = 130
	h.add_child(a)
	var b := Stil.text(Texte.grund(grund) if grund else bringt, "Leise")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	h.add_child(b)
	knopf(h, preis, grund, tat, haupt).custom_minimum_size.x = 120
	v.add_child(h)


class Lebensbalken:
	extends Control
	var wert := 1.0
	var text := ""
	var ton := Werte.GUT

	func _init() -> void:
		custom_minimum_size.y = 34
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(Stil.flaeche(Werte.INNEN, 4.0), Rect2(0, 4, size.x, 8))
		draw_style_box(Stil.flaeche(ton, 4.0), Rect2(0, 4, maxf(8.0, size.x * wert), 8))
		Stil.schreibe(self, text, Vector2(0, 30), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
