class_name SeiteWerke
extends Seite
## Links alle Kraftwerke, rechts das gewaehlte mit Kosten, Zustand und der Frage: weiter, modernisieren oder neu?


func baue() -> void:
	var alle: Array = []
	var kann := 0.0
	var kosten := 0.0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "g" and Spiel.meins(w):
			alle.append(w)
			if w.st == "ok":
				kann += _mw(w)
				kosten += float(Spiel.ertrag(w).get("ausgaben", 0.0))
	if alle.is_empty():
		kopf(Texte.t("lw.werke"), Texte.t("lw.keine_werke"))
		return
	kopf(Texte.t("lw.werke"), Texte.t("lw.werke_satz", [alle.size(), Texte.mw_rund(kann), Texte.geld(kosten)]))
	if Spiel.ort(str(merk.get("wahl", ""))).is_empty():
		merk.wahl = alle[0].id
	var r2 := Spiel.r2()
	var sp := spalten()
	## Ab einem Dutzend in Gruppen mit Suche, darunter reicht die blosse Tabelle.
	var viele := alle.size() > 12
	var z: Array = []
	for g: Array in _gruppen(alle) if viele else [["", alle]]:
		if viele:
			var mw := 0.0
			for w: Dictionary in g[1]:
				mw += _mw(w)
			z.append({kopf = g[0], gruppe = g[0], dazu = Texte.t("lw.n_kraftwerk_1" if g[1].size() == 1 else "lw.n_kraftwerk_n", [g[1].size()]), rechts = Texte.mw_rund(mw), ton = Werte.LEISE})
		for w: Dictionary in g[1]:
			z.append(_reihe(w, r2))
	var kopfzeile: Array = [[Texte.t("brett.werk"), 2.7], [Texte.t("brett.leistung"), 1.0, true], [Texte.t("lw.genutzt"), 1.9], [Texte.t("lw.kosten_monat"), 1.35, true], [Texte.t("lw.je_mwh_kopf"), 1.0, true]]
	if r2:
		kopfzeile.append([Texte.t("ort.zustand"), 1.2, true])
	if viele:
		liste(sp[0], ["art", "feld", "zustand"], kopfzeile, z, 1)
	else:
		sp[0].add_child(Tabelle.neu(kopfzeile, z, 1, merk))
	_werk(sp[1], Spiel.ort(merk.wahl))


## [[Name, Kraftwerke]] nach Quelle, Feld oder Zustand
func _gruppen(alle: Array) -> Array:
	var art: String = merk.get("gruppe", "art")
	var g := {}
	for w: Dictionary in alle:
		var k: String = Spiel.felder()[w.f].n if art == "feld" and Spiel.felder().has(w.f) else Texte.t("ort.zustand_%d" % Ortsfenster.zustand_stufe(Spiel.R.zustand(Spiel.s, w).wert)) if art == "zustand" else Texte.t("quelle." + str(Spiel.art(w).src))
		(g.get_or_add(k, []) as Array).append(w)
	return g.keys().map(func(k: String) -> Array: return [k, g[k]])


func _reihe(w: Dictionary, r2: bool) -> Dictionary:
	var e := Spiel.ertrag(w)
	var last := float(e.get("auslastung", 0.0))
	var bat := str(Spiel.art(w).get("src", "")) in ["bat", "psw"]
	var n := float(e.get("ausgaben", 0.0))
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
	var zellen: Array = [{bild = Modellbilder.bild(Groessen.form(w)), text = w.n}, Texte.mw_rund(_mw(w)), stand, Texte.geld(n), Texte.t("ort.euro", [roundi(k)]) if k > 0.0 else "–"]
	var sortier: Array = [null, _mw(w), last, n, k]
	if r2:
		var st := Ortsfenster.zustand_stufe(Spiel.R.zustand(Spiel.s, w).wert)
		var fremd: bool = Spiel.art(w).get("priv", 0)
		zellen.append("–" if fremd else [Texte.t("ort.zustand_%d" % st), [Werte.ROT, Werte.WARN, Werte.TEXT, Werte.GUT][st]])
		sortier.append(9.0 if fremd else float(Spiel.R.zustand(Spiel.s, w).wert))
	return {zellen = zellen, sortier = sortier, hell = merk.wahl == w.id, tat = func() -> void:
		merk.wahl = w.id
		lw.zeige_ruhig()}


static func _mw(w: Dictionary) -> float:
	return float(w.get("mw", Spiel.art(w).get("mw", 0.0)))


func _werk(v: VBoxContainer, w: Dictionary) -> void:
	var t := Spiel.art(w)
	var e := Spiel.ertrag(w)
	steckbrief(v, w.n, "%s, %s" % [Texte.t("art." + w.k), Texte.mw_rund(_mw(w))], "", Werte.TEXT, Modellbilder.bild(Groessen.form(w)))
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
	zeile(v, "lw.strom_monat", Texte.tausend(float(e.get("mwh_monat", 0.0))))
	for x: Array in [["brennstoff", "lw.brennstoff"], ["co2", "lw.co2"], ["ppa", "brett.fremd"], ["unterhalt", "lw.unterhalt"]]:
		if float(e.get(x[0], 0.0)) > 0.5:
			zeile(v, x[1], Texte.t("ecke.geld_monat", [Texte.geld(e[x[0]])]))
	if float(e.get("mwh_monat", 0.0)) > 0.5 and not t.src in ["bat", "psw"]:
		zeile(v, "ort.kosten", Texte.t("lw.kosten_schnitt", [roundi(float(e.kosten_je_mwh)), roundi(Spiel.kosten_schnitt())]))
	if Spiel.r2() and not t.get("priv", 0):
		_zukunft(v, w, e)
	v.add_child(Stil.luft())
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", w.id))


func _zukunft(v: VBoxContainer, w: Dictionary, e: Dictionary) -> void:
	var z: Dictionary = Spiel.R.zustand(Spiel.s, w)
	var st := Ortsfenster.zustand_stufe(z.wert)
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
	v.add_child(Stil.text(Texte.t("lw.rat_teuer" if rat == "ok" and float(e.get("kosten_je_mwh", 0.0)) > Strombild.summe(Spiel.strom.preise.import) / 24.0 and not str(Spiel.art(w).get("src", "")) in ["bat", "psw"] else "lw.rat_" + rat), "Leise", Color.TRANSPARENT, RECHTS))
	var g: String = Spiel.R.darf_modernisieren(Spiel.s, w)
	var mod: float = Spiel.R.modernisierungskosten(Spiel.s, w)
	_weg(v, Texte.t("knopf.modernisieren"), Texte.t("lw.spart", [Texte.geld(float(e.get("ersparnis_mod", 0.0)))]) if float(e.get("ersparnis_mod", 0.0)) > 0.5 else Texte.t("lw.fast_neu"), Texte.geld(mod), g, func() -> void: Spiel.modernisiere(w), rat == "modernisieren")
	if Spiel.kosten(w.k) > 0.0:
		_weg(v, Texte.t("lw.neu_bauen"), Texte.t("lw.haelt", [int(float(z.leben) / 12.0)]), Texte.geld(Spiel.kosten(w.k)), "", func() -> void:
			lw.leiste.oeffne("bauen")
			lw.leiste.bauen.nimm(w.k), rat == "ersetzen")
	var n := Ortsfenster.naechste_groesse(w.k)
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
