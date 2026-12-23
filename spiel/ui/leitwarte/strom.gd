class_name SeiteStrom
extends Seite
## Vom Jahr zum Tag zur Stunde: Monat anklicken, Stunde anklicken, rechts steht, wer dann laeuft.

const FOLGE := ["atom", "geo", "kohle", "braun", "bio", "wasser", "gas", "wind", "solar", "psw", "oel", "bat", "imp"]

var _tage: Dictionary = {}
var _tage_nr := -1


## Erzeugung gestapelt, der Bedarf als Linie darueber
static func tagesreihen(d: Dictionary) -> Array:
	var r: Array = []
	for q: String in FOLGE:
		if d.has(q) and (d[q] as Array).any(func(v: float) -> bool: return v > 0.02):
			r.append({name = Texte.t("quelle." + q), werte = d[q], ton = Werte.QUELLE[q], art = "stapel"})
	var fehlt: Array = []
	for i in 24:
		var f := float(d.load[i]) - float(d.srv[i])
		fehlt.append(f if f > 0.045 else 0.0)
	if fehlt.max() > 0.0:
		r.append({name = Texte.t("lw.fehlt"), werte = fehlt, ton = Werte.ROT, art = "stapel", luecke = true})
	r.append({name = Texte.t("lw.bedarf"), werte = d.load, ton = Werte.TEXT, art = "linie"})
	return r


func baue() -> void:
	if _tage_nr != Spiel.stand_nummer():
		_tage_nr = Spiel.stand_nummer()
		_tage.clear()
	var b := Spiel.schlimmste
	var r := Spiel.reserve()
	if float(b.bedarf) <= 0.0:
		kopf(Texte.t("lw.strom"), Texte.t("ecke.kein_kunde"))
	elif r < -0.05:
		kopf(Texte.t("lw.strom"), Texte.t("lw.strom_fehlt", [Texte.monat(b.monat), int(b.stunde), Texte.mw(-r)]), Werte.ROT)
	else:
		kopf(Texte.t("lw.strom"), Texte.t("lw.strom_reicht", [Texte.monat(b.monat), int(b.stunde), Texte.mw(r)]))
	var jetzt := int(Spiel.s.m) % 12
	var m: int = merk.get("monat", jetzt)
	var h: int = merk.get("stunde", int(Spiel.zeit) % 24)
	var sp := spalten()
	if float(b.bedarf) > 0.0:
		_jahr(sp[0], m)
		_tag(sp[0], m, h)
		_stunde(sp[1], m, h)
	else:
		leer(sp[0], "lw.noch_kein_strom")
	_regeln(sp[1])


func _jahr(v: VBoxContainer, m: int) -> void:
	block(v, Texte.t("lw.jahr"))
	var mon: Array = Spiel.o.mon
	var b := Spiel.bilanz()
	## Dieselbe Zahl wie oben links: gesichert ist, was auch durchs Netz passt.
	var sicher := Spiel.reserve() + float(Spiel.schlimmste.bedarf)
	var g := graph(v, [
		{name = Texte.t("lw.mit_wetter"), werte = mon.map(func(_x: Dictionary) -> float: return b.mittel), ton = Werte.QUELLE.wind, art = "linie", strich = true},
		{name = Texte.t("lw.gesichert"), werte = mon.map(func(_x: Dictionary) -> float: return sicher), ton = Werte.GUT, art = "flaeche"},
		{name = Texte.t("lw.bedarf_hoechst"), werte = mon.map(func(x: Dictionary) -> float: return x.pk), ton = Werte.TEXT, art = "linie"},
	])
	g.size_flags_stretch_ratio = 0.8
	g.x_text = func(i: int) -> String: return Texte.monat(i).left(3)
	g.x_lang = func(i: int) -> String: return Texte.monat(i)
	g.y_text = func(x: float) -> String: return Texte.mw_rund(x)
	g.gewaehlt = m
	g.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	g.geklickt.connect(func(i: int) -> void:
		merk.monat = i
		lw.zeige_ruhig())


func _tagesbild(m: int) -> Dictionary:
	if m == int(Spiel.s.m) % 12:
		return Spiel.d
	if _tage.has(m):
		return _tage[m]
	_tage[m] = {}
	var nr := _tage_nr
	Spiel.rechne_monat(m, func(d: Dictionary) -> void:
		if nr == _tage_nr:
			_tage[m] = d
			if is_visible_in_tree():
				lw.zeige_ruhig())
	return {}


func _tag(v: VBoxContainer, m: int, h: int) -> void:
	var heute := m == int(Spiel.s.m) % 12
	var b := block(v, Texte.t("lw.heute") if heute else Texte.t("lw.tag_im", [Texte.monat(m)]))
	for e: Array in [["zurueck", -1], ["weiter", 1]]:
		b.add_child(Symbolknopf.neu(e[0], "", func() -> void:
			merk.monat = posmod(m + int(e[1]), 12)
			lw.zeige_ruhig(), Vector2(34, 30), 16.0))
	var d := _tagesbild(m)
	var g := graph(v, tagesreihen(d) if not d.is_empty() else [])
	stunden(g)
	g.gewaehlt = h
	if heute:
		g.marke = clampf(Spiel.zeit - 0.5, 0.0, 23.0)
	g.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	g.geklickt.connect(func(i: int) -> void:
		merk.stunde = i
		lw.zeige_ruhig())


func _stunde(v: VBoxContainer, m: int, h: int) -> void:
	block(v, Texte.t("lw.einsatz", [h])).add_child(Stil.text(Texte.t("lw.je_mwh_kopf"), "Klein"))
	var d := _tagesbild(m)
	var bild := Einsatz.new()
	bild.stunde = h
	bild.d = d
	v.add_child(bild)
	if d.is_empty():
		return
	var last := float(d.load[h])
	var fehlt := last - float(d.srv[h])
	zeile(v, "lw.bedarf", Texte.mw(last))
	if fehlt > 0.045:
		zeile(v, "lw.fehlt", Texte.mw(fehlt), Werte.ROT)
		var frei := 0.0
		for x: Dictionary in d.off[h] if d.off[h] != null else []:
			frei += maxf(0.0, float(x.c) - float(x.g))
		zeile(v, "lw.ursache", Texte.t("lw.ursache_netz" if frei > fehlt else "lw.ursache_werke"))


func _regeln(v: VBoxContainer) -> void:
	v.add_child(Stil.strich())
	for e: Array in [["bat", "brett.speicher", "brett.speicher_abend", "brett.speicher_not"], ["imp", "brett.import_regel", "brett.import_billig", "brett.import_not"]]:
		var h := Stil.reihe(12)
		var t := Stil.text(Texte.t(e[1]), "Fett")
		t.custom_minimum_size.x = 96
		h.add_child(t)
		var w := Wahlschiene.neu([[Texte.t(e[2]), "", true, Texte.t("lw.regel_%s_1" % e[0])], [Texte.t(e[3]), "", true, Texte.t("lw.regel_%s_0" % e[0])]], func(i: int) -> void: Spiel.setze_regel(e[0], 1 - i))
		w.wahl = 1 - int(Spiel.s.rule[e[0]])
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(w)
		v.add_child(h)
	_grenze(v)


## Kauf und Verkauf ueber die Grenze im letzten Monat
func _grenze(v: VBoxContainer) -> void:
	v.add_child(Stil.strich())
	var g: Dictionary = Spiel.stromhandel
	if not g.angeschlossen:
		block(v, Texte.t("lw.grenze"), Texte.t("lw.grenze_ohne"))
		var id := grenzort()
		if id:
			zeile(v, "lw.grenze_braucht", Texte.t("lw.grenze_110"))
			knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", id))
		return
	block(v, Texte.t("lw.grenze"), Texte.t("lw.bis_mw", [Texte.mw_rund(g.grenze_mw)]))
	zeile(v, "lw.kauf", _menge(g.import_mwh, -float(g.kosten)))
	zeile(v, "lw.export", _menge(g.export_mwh, g.erloes))
	var e := float(g.erloes) - float(g.kosten)
	zeile(v, "lw.ertrag", Texte.geld_vz(e), geldton(e))


static func _menge(mwh: float, geld: float) -> String:
	if absf(geld) < 0.5 and mwh < 0.5:
		return "–"
	return Texte.t("lw.menge_geld", [Texte.tausend(mwh), Texte.geld_vz(geld)]) if mwh > 0.5 else Texte.geld_vz(geld)


static func grenzort() -> String:
	for id: String in Spiel.s.sites:
		if Spiel.ort(id).k == "grenz":
			return id
	return ""
