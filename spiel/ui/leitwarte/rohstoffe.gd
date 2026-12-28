class_name SeiteRohstoffe
extends Seite
## Je Brennstoff eine Spalte: woher er kommt, wohin er geht, was er kostet und was mit dem Rest passiert.

const ART := {braunkohle = ["braun", "kohle", ""], steinkohle = ["kohle", "kohle", "kohle"], gas = ["gas", "flamme", "gas"], oel = ["oel", "tropfen", ""]}
## Bis zur Hoechstmenge eines Lieferanten
const STUFEN := 20
const BREIT := 380.0
const REGELN: Array[String] = ["nichts", "ueberschuss", "alles"]


func baue() -> void:
	if Brennstoff.da():
		_versorgung()
		return
	kopf(Texte.t("lw.rohstoffe"))
	var alle: Dictionary = RegelnRohstoffe.uebersicht(Spiel.s, Spiel.d)
	var h := Stil.reihe(24)
	add_child(h)
	var erst := true
	for r: String in alle:
		if r == "oel" and not Spiel.arten.has("oel"):
			continue
		if not erst:
			var l := VSeparator.new()
			l.add_theme_stylebox_override("separator", Stil.senkrecht())
			l.add_theme_constant_override("separation", 1)
			h.add_child(l)
		erst = false
		var v := Stil.stapel(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.custom_minimum_size.x = 240
		h.add_child(v)
		_spalte(v, r, alle[r])
	add_child(Stil.strich())
	_preise()


func _spalte(v: VBoxContainer, r: String, x: Dictionary) -> void:
	var h := Stil.reihe(10)
	h.custom_minimum_size.y = 34
	var b := Symbolbild.neu(ART[r][1], 26)
	b.modulate = Werte.QUELLE.get(ART[r][0], Werte.LEISE)
	h.add_child(b)
	h.add_child(Stil.text(Texte.t("rohstoff." + r), "Zahl"))
	v.add_child(h)
	var m := Mengen.new()
	m.x = x
	m.ton = Werte.QUELLE.get(ART[r][0], Werte.LEISE)
	v.add_child(m)
	zeile(v, "lw.vorrat", (Texte.t("lw.vorrat_reicht", [Texte.tausend(x.vorrat), Texte.monate(int(x.reicht_monate))]) if float(x.verbrauch) > 0.5 and float(x.reicht_monate) >= 1.0 else Texte.tausend(x.vorrat)) if float(x.vorrat) > 0.5 else "–")
	zeile(v, "lw.einkaufspreis", Texte.t("lw.je_mwh", [Texte.zahl(x.preis, 0)]))
	zeile(v, "lw.verkaufspreis", Texte.t("lw.je_mwh", [Texte.zahl(x.verkaufspreis, 0)]))
	if Spiel.r2():
		var l := Stil.text(Texte.t("lw.verkaufsregel"), "Leise")
		v.add_child(l)
		var w := Wahlschiene.neu(REGELN.map(func(k: String) -> Array: return [Texte.t("lw.verkauf_" + k), "", true, Texte.t("lw.verkauf_%s_tipp" % k)]), func(i: int) -> void: Spiel.setze_rohstoffhandel(r, REGELN[i]))
		w.wahl = REGELN.find(x.regel)
		w._wo = w.wahl
		v.add_child(w)
	var k: String = ART[r][2]
	if k.is_empty():
		return
	if Spiel.s.vt.has(k):
		zeile(v, "lw.festpreis", Texte.t("lw.fest_bis", [Texte.zahl(x.preis, 0), Texte.monate(int(Spiel.s.vt[k].n))]))
	else:
		knopf(v, Texte.t("lw.festschreiben", [RegelnLand.js_round(float(Spiel.s.px[k]) * 1.06)]), "" if Spiel.hat("vertrag") else "grund.braucht_faehigkeit", func() -> void: Spiel.vertrag(k))


func _preise() -> void:
	block(self, Texte.t("lw.brennstoffpreise"), Texte.t("lw.je_mwh_kopf"))
	var h: Array = (Spiel.s.hist as Array).filter(func(e: Dictionary) -> bool: return e.has("preise")).slice(-36)
	if h.size() < 2:
		leer(self, "lw.noch_nichts")
		return
	var reihen: Array = []
	for q: String in ["gas", "kohle", "oel", "co2"]:
		if h[-1].preise.has(q):
			reihen.append({name = Texte.t("lw.co2") if q == "co2" else Texte.t("quelle." + q), werte = h.map(func(e: Dictionary) -> float: return float(e.preise.get(q, NAN))), ton = Werte.TEXT if q == "co2" else Werte.QUELLE.get(q, Werte.LEISE), art = "linie", strich = q == "co2"})
	var g := graph(self, reihen)
	SeiteGeld.monate(g, h)
	g.y_text = func(x: float) -> String: return Texte.t("ort.euro", [roundi(x)])


# ---------- Mit Lagern ----------
## Ein Brennstoff nach dem anderen, aufgebaut wie die Seite Strom: links Verlauf und Lager, rechts Zahlen und Lieferanten
func _versorgung() -> void:
	var da := Brennstoff.wichtig()
	var alle: Array[String] = []
	alle.assign(da if not da.is_empty() else Brennstoff.ART.keys())
	var r := str(merk.get("wahl", alle[0]))
	if not Brennstoff.ART.has(r):
		r = alle[0]
	if not r in alle:
		alle.append(r)
	var v := Brennstoff.verlauf(r)
	var im_land := Brennstoff.lager().filter(func(l: Dictionary) -> bool: return l.roh == r)
	var leer_im := int(v.get("leer_im", -1))
	var o := kopf(Texte.t("lw.rohstoffe"), Texte.t("vorrat.kein_brennstoff") if da.is_empty() else "" if im_land.is_empty() else Texte.t("vorrat.land_leer") if (v.gewesen as Array).is_empty() or float(v.gewesen[-1]) < 1.0 else Texte.t("vorrat.reicht_das_jahr") if leer_im < 0 else Texte.t("vorrat.satz", [Texte.t("rohstoff." + r), Texte.monat(leer_im % 12)]), Werte.WARN if leer_im >= 0 and leer_im - int(Spiel.s.m) <= 2 else Color.TRANSPARENT)
	var w := Wahlschiene.neu(alle.map(func(x: String) -> Array: return [Texte.t("rohstoff." + x), "", true]), func(i: int) -> void:
		merk.wahl = alle[i]
		lw.zeige_ruhig(), false)
	w.wahl = alle.find(r)
	w._wo = w.wahl
	o.add_child(w)
	var sp := spalten()
	_land(sp[0], r, im_land)
	_jahrespreis(sp[0], r)
	_zahlen(sp[1], r, im_land)
	_lieferanten(sp[1], r)


func _land(v: VBoxContainer, r: String, l: Array) -> void:
	var b := block(v, Texte.t("vorrat.im_land"))
	if Spiel.R.bauarten(Spiel.s).has(_bauart(r)):
		b.add_child(Stil.knopf(Texte.t("vorrat.lager_bauen"), func() -> void: lw.mach.emit("bauen", _bauart(r))))
	if l.is_empty():
		leer(v, "vorrat.kein_lager")
		return
	var g := Brennstoff.stapel_bild(r, "", 120.0)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not frisch:
		g.ruhig()
	v.add_child(g)
	var z: Array = l.map(func(x: Dictionary) -> Dictionary:
		var n := float(x.reicht_monate)
		var braucht := float(x.abgang) > 0.5
		return {zellen = [{bild = Modellbilder.bild(Spiel.ort(x.id).k), text = x.name}, {balken = float(x.anteil), platz = 104.0, text = Texte.tausend(x.stand), ton = Brennstoff.farbe(r)}, str((x.ziele as Array).size()), Texte.punkte(x.zugang), Texte.punkte(x.abgang), [Brennstoff.reicht_text(n), Brennstoff.reicht_ton(n)] if braucht else "–"],
			sortier = [x.name, x.anteil, (x.ziele as Array).size(), x.zugang, x.abgang, n if braucht else 999.0], tat = lw.zur_karte.bind("ort", x.id)})
	var t := Tabelle.neu([[Texte.t("vorrat.alle_lager"), 2.0], [Texte.t("lw.vorrat"), 1.8], [Texte.t("vorrat.werke"), 0.9, true], [Texte.t("vorrat.zugang"), 1.0, true], [Texte.t("vorrat.abgang"), 1.0, true], [Texte.t("vorrat.reicht"), 1.2, true]], z, 5, merk.get_or_add("lager", {ab = false}))
	t.size_flags_vertical = Control.SIZE_FILL
	t.custom_minimum_size.y = Tabelle.KOPF + Tabelle.HOCH * clampi(l.size(), 1, 6) + 4.0
	v.add_child(t)


static func _bauart(r: String) -> String:
	return "lager_g" if r == "gas" else "lager_o" if r == "oel" else "lager_k"


## Letzte und naechste zwoelf Monate unter der Vorratskurve, damit man sieht, wann Fuellen guenstig ist
func _jahrespreis(v: VBoxContainer, r: String) -> void:
	block(v, Texte.t("vorrat.preis_jahr"), Texte.t("lw.je_mwh_kopf"))
	var q: String = "braun" if r == "braunkohle" else ART[r][0]
	var m := int(Spiel.s.m)
	var alt: Dictionary = {}
	for e: Dictionary in (Spiel.s.hist as Array).slice(-12):
		if e.has("preise"):
			alt[int(e.m)] = float((e.preise as Dictionary).get(q, RegelnRohstoffe.marktpreis(Spiel.s, r))) * RegelnRohstoffe.saison_preis_faktor(int(e.m), r)
	var hafen: bool = RegelnRohstoffe.hafen_kapazitaet(Spiel.s) > 0.0
	var war: Array = range(m - 11, m).map(func(i: int) -> float: return alt.get(i, NAN))
	var kommt: Array = range(m, m + 13).map(func(i: int) -> float: return RegelnRohstoffe.tagespreis(Spiel.s, r, i, hafen))
	war.append(kommt[0])
	var leer_: Array = []
	leer_.resize(11)
	leer_.fill(NAN)
	var g := graph(v, [{name = Texte.t("vorrat.bisher"), werte = war, ton = Brennstoff.farbe(r), art = "linie"}, {name = Texte.t("vorrat.voraus"), werte = leer_ + kommt, ton = Brennstoff.farbe(r), art = "linie", strich = true}])
	g.x_text = func(i: int) -> String: return Texte.monat(posmod(m - 11 + i, 12)).left(3) if (i - 11) % 3 == 0 else ""
	g.x_lang = func(i: int) -> String: return Texte.monat(posmod(m - 11 + i, 12))
	g.y_text = func(x: float) -> String: return Texte.t("ort.euro", [roundi(x)])
	g.marken = [{stelle = 11.0, text = Texte.t("vorrat.heute"), ton = Werte.LEISE}]


func _zahlen(v: VBoxContainer, r: String, l: Array) -> void:
	var x: Dictionary = RegelnRohstoffe.uebersicht(Spiel.s, Spiel.d)[r]
	steckbrief(v, Texte.t("rohstoff." + r), Texte.t("vorrat.werke_1" if Brennstoff.werke(r).size() == 1 else "vorrat.werke_n", [Brennstoff.werke(r).size()]), "", Werte.TEXT, null, Brennstoff.ART[r][1])
	var stand := 0.0
	var kap := 0.0
	for y: Dictionary in l:
		stand += float(y.stand)
		kap += float(y.kap)
	zeile(v, "lw.vorrat", Texte.t("ort.lagert_wert", [Texte.punkte(stand), Texte.tausend(kap)]) if kap > 0.0 else "–")
	zeile(v, "vorrat.verbrauch", Texte.tausend(x.verbrauch) if float(x.verbrauch) > 0.5 else "–")
	if float(x.foerderung) > 0.5:
		zeile(v, "vorrat.foerderung", Texte.tausend(x.foerderung))
	zeile(v, "vorrat.preis_heute", Texte.t("lw.je_mwh", [Texte.zahl(x.preis, 0)]))
	if float(x.foerderung) > 0.5:
		v.add_child(Stil.text(Texte.t("lw.verkaufsregel"), "Leise"))
		var w := Wahlschiene.neu(REGELN.map(func(k: String) -> Array: return [Texte.t("lw.verkauf_" + k), "", true, Texte.t("lw.verkauf_%s_tipp" % k)]), func(i: int) -> void: Spiel.setze_rohstoffhandel(r, REGELN[i]))
		w.wahl = REGELN.find(x.regel)
		w._wo = w.wahl
		v.add_child(w)


## Je Lieferant Preis, Menge und wie verlaesslich er ist, darunter der Vertrag
func _lieferanten(v: VBoxContainer, r: String) -> void:
	v.add_child(Stil.strich())
	block(v, Texte.t("vorrat.lieferanten"))
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	var i := Stil.stapel(12)
	i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(i)
	var alle := Brennstoff.lieferanten(r)
	## Ohne Vertrag steht das erste moegliche Angebot offen da.
	if not alle.any(func(l: Dictionary) -> bool: return l.vertrag is Dictionary or l.id == merk.get("auf", "")):
		for l: Dictionary in alle:
			if str(l.get("grund", "")).is_empty():
				merk.auf = l.id
				break
	for l: Dictionary in alle:
		i.add_child(_lieferant(l, r))


func _lieferant(l: Dictionary, r: String) -> Control:
	var aus := Stil.stapel(4)
	var h := Stil.reihe(12)
	h.add_child(Stil.text(l.name, "Fett"))
	h.add_child(Stil.luft())
	var z := float(l.zuverlaessig)
	h.add_child(Stil.text(Texte.t("vorrat.zuverlaessig", [roundi(z * 100.0)]), "Leise", Werte.GUT if z >= 0.92 else Werte.WARN if z >= 0.8 else Werte.ROT))
	aus.add_child(h)
	if int(l.get("ausfall_monate", 0)) > 0:
		aus.add_child(Stil.text(Texte.t("vorrat.faellt_aus", [Texte.monate(int(l.ausfall_monate))]), "Klein", Werte.ROT))
	if l.vertrag is Dictionary:
		_vertrag(aus, l.vertrag)
		return aus
	var u := Stil.reihe(12)
	var t := Stil.text(Texte.t("vorrat.liefert", [roundi(l.preis), Texte.tausend(l.menge_max)]), "Klein")
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	u.add_child(t)
	u.add_child(Stil.luft())
	aus.add_child(u)
	if str(merk.get("auf", "")) == str(l.id) and str(l.get("grund", "")).is_empty():
		_angebot(aus, l, r)
	else:
		knopf(u, Texte.t("vorrat.angebot"), str(l.get("grund", "")), func() -> void:
			merk.auf = l.id
			lw.zeige_ruhig())
	return aus


## Laufender Vertrag: Menge, Preis, Ende, ob er sich verlaengert und was zu viel bestellt ist
func _vertrag(aus: VBoxContainer, da: Dictionary) -> void:
	aus.add_child(Stil.text(Texte.t("vorrat.vertrag", [Texte.tausend(da.menge), roundi(da.preis)]), "", Werte.GUT))
	var ende := int(da.ende_monat)
	aus.add_child(Stil.text(Texte.t("vorrat.vertrag_bis", [Texte.datum(ende), Texte.monate(int(da.rest_monate))]), "Klein", Werte.WARN if int(da.rest_monate) <= 2 and not da.verlaengern else Color.TRANSPARENT))
	if float(da.zu_viel_kosten) > 0.05:
		aus.add_child(Stil.text(Texte.t("vorrat.zu_viel", [Texte.tausend(da.zu_viel_mwh), Texte.geld(da.zu_viel_kosten)]), "Fett", Werte.WARN, BREIT))
	var u := Stil.reihe(12)
	u.add_child(_verlaengert(da.verlaengern, func(an: bool) -> void: _melde(Brennstoff.setze_vertrag(str(da.id), {verlaengern = an}))))
	u.add_child(Stil.luft())
	knopf(u, Texte.t("vorrat.kuendigen", [Texte.geld(Regeln.kuendigungskosten(Spiel.s, str(da.id)))]), "", func() -> void: _melde(Brennstoff.kuendige_vertrag(str(da.id))))
	aus.add_child(u)


static func _verlaengert(an: bool, tat: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = Texte.t("vorrat.verlaengert")
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = an
	c.toggled.connect(tat)
	return c


## Menge und Laufzeit waehlen, darunter, was ein Jahr mit und ohne Vertrag kostet
func _angebot(aus: VBoxContainer, l: Dictionary, r: String) -> void:
	var je := float(l.menge_max) / STUFEN
	var rat := float(Brennstoff.vertrag_vorschau(l.id, r, je, 1).menge_rat)
	var w: Dictionary = merk.get_or_add("vertrag " + str(l.id), {menge = clampi(floori(rat / maxf(je, 1.0)), 1, STUFEN), jahre = 1, verlaengern = true})
	var satz := Stil.stapel(2)
	var zeige := func() -> void:
		Stil.leere(satz)
		var v := Brennstoff.vertrag_vorschau(l.id, r, je * int(w.menge), int(w.jahre))
		if je * int(w.menge) > rat * 1.02:
			satz.add_child(Stil.text(Texte.t("vorrat.mehr_als_ruhig", [Texte.tausend(rat)]), "Klein", Werte.WARN, BREIT))
		if float(v.tagespreis_jahr) < 0.5:
			return
		var mit := float(v.kosten_jahr)
		var ohne := float(v.tagespreis_jahr)
		var krise := float(v.krise_jahr)
		satz.add_child(Tipp.Reihe.neu([Texte.t("vorrat.mit_vertrag"), "Reihe", Texte.t("vorrat.im_jahr", [Texte.geld(mit)]), Color.TRANSPARENT, Werte.GUT if mit <= ohne else Werte.WARN]))
		satz.add_child(Tipp.Reihe.neu([Texte.t("vorrat.ohne_vertrag"), "Reihe", Texte.t("vorrat.im_jahr", [Texte.geld(ohne)])]))
		if krise > ohne * 1.01:
			satz.add_child(Tipp.Reihe.neu([Texte.t("vorrat.in_gaskrise" if r == "gas" else "vorrat.in_krise"), "Reihe", Texte.t("vorrat.im_jahr", [Texte.geld(krise)])]))
	aus.add_child(Zaehler.neu(Texte.t("vorrat.menge"), 1, STUFEN, int(w.menge), func(x: int) -> void:
		w.menge = x
		zeige.call(), func(x: int) -> String: return Texte.tausend(je * x), 130.0))
	var lz: Array = l.laufzeiten
	var s := Wahlschiene.neu(lz.map(func(x: Dictionary) -> Array: return [Texte.t("vorrat.jahr_1" if int(x.jahre) == 1 else "vorrat.jahr_n", [int(x.jahre)]), Texte.t("ort.euro", [Texte.zahl(x.preis, 0)]), true]), func(i: int) -> void:
		w.jahre = int(lz[i].jahre)
		zeige.call())
	for i in lz.size():
		if int(lz[i].jahre) == int(w.jahre):
			s.wahl = i
			s._wo = i
	aus.add_child(s)
	aus.add_child(satz)
	zeige.call()
	var u := Stil.reihe(12)
	u.add_child(_verlaengert(w.verlaengern, func(an: bool) -> void: w.verlaengern = an))
	u.add_child(Stil.luft())
	knopf(u, Texte.t("vorrat.vertrag_ab"), "", func() -> void: _melde(Brennstoff.schliesse_vertrag(l.id, r, je * int(w.menge), int(w.jahre), w.verlaengern)), true)
	aus.add_child(u)


func _melde(g: String) -> void:
	if g:
		bed.meldung.emit(Texte.grund(g), Werte.ROT)
	lw.zeige_ruhig()


## Zwei Balken: oben, woher (Foerderung, Einkauf), unten, wohin (Verbrauch, Verkauf)
class Mengen:
	extends Control
	var x: Dictionary = {}
	var ton := Werte.LEISE

	func _init() -> void:
		custom_minimum_size.y = 128
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var hoch := maxf(1.0, maxf(float(x.foerderung) + float(x.einkauf), float(x.verbrauch) + float(x.verkauf)))
		var y := 0.0
		for paar: Array in [["foerderung", "einkauf"], ["verbrauch", "verkauf"]]:
			for i in 2:
				var w := float(x[paar[i]])
				Stil.schreibe(self, Texte.t("lw." + paar[i]), Vector2(0, y + 17.0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
				Stil.schreibe(self, Texte.tausend(w) if w > 0.5 else "–", Vector2(size.x, y + 17.0), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
				y += 22.0
			draw_style_box(Stil.flaeche(Werte.INNEN, 3.0), Rect2(0, y + 3.0, size.x, 8))
			var a := size.x * float(x[paar[0]]) / hoch
			var b := size.x * float(x[paar[1]]) / hoch
			if a > 1.0:
				draw_style_box(Stil.flaeche(ton, 3.0), Rect2(0, y + 3.0, a - (2.0 if b > 1.0 else 0.0), 8))
			if b > 1.0:
				draw_style_box(Stil.flaeche(Color(ton, 0.5), 3.0), Rect2(a, y + 3.0, b, 8))
			y += 20.0
