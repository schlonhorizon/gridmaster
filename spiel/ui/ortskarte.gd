class_name Ortskarte
extends Zeigerkarte
## Kleine Karte direkt neben dem, was angeklickt ist: Ort, Leitung oder Feld.
## Name und Monatsergebnis, Tageskurve, das Wichtigste in Worten und was man damit tun kann.

const BREIT := 236.0

var bed: Bedienung
var _auf := 0.0
var _kurve: Graph
var _dunkel: Label
var _kritisch_fuer := -1
var _wer := ""


func _ready() -> void:
	bed.auswahl_neu.connect(baue)
	Spiel.stand_neu.connect(baue)
	Spiel.rechnung_neu.connect(baue)
	visible = false


func baue() -> void:
	Stil.leere(inhalt)
	_kurve = null
	_dunkel = null
	var a := bed.auswahl
	if not a.is_empty() and ((a.art == "ort" and Spiel.ort(a.id).is_empty()) or (a.art == "linie" and Spiel.leitung(a.id).is_empty())):
		bed.auswahl = {}
		a = {}
	visible = not a.is_empty()
	if str(a) != _wer:
		_wer = str(a)
		_auf = 0.0
	if a.is_empty():
		return
	inhalt.custom_minimum_size.x = BREIT
	match str(a.art):
		"ort":
			_ort(Spiel.ort(a.id))
		"linie":
			_linie(Spiel.leitung(a.id))
		"feld":
			_feld(a.id)


## Mitte im Bild und Abstand, den die Karte halten soll.
func _stelle_im_bild() -> Array:
	var a := bed.auswahl
	match str(a.art):
		"ort":
			var w := Spiel.ort(a.id)
			return [bed.ort_im_bild(w) - Vector2(0, 14.0 * (1.0 - bed.kamera.plan)), clampf(float(Spiel.art(w).r) * bed.kamera.massstab() * 0.9, 22.0, 190.0) if bed.kamera.plan < 0.5 else 26.0]
		"linie":
			var v := bed.linie_im_bild(Spiel.leitung(a.id))
			return [size * 0.5, 0.0] if v.is_empty() else [v[v.size() >> 1], 14.0]
	var f: Dictionary = Spiel.felder()[a.id]
	return [bed.im_bild(f.x, f.z), 90.0]


func folge(dt: float, belegt: Array[Rect2]) -> void:
	if not visible or bed.auswahl.is_empty():
		return
	_auf = lerpf(_auf, 1.0, Stil.weich(dt)) if _auf < 0.997 else 1.0
	modulate.a = _auf
	if _kurve:
		_kurve.marke = clampf(Spiel.zeit - 0.5, 0.0, 23.0)
	var p := _stelle_im_bild()
	stelle(p[0], p[1], belegt)
	## Weggeschoben: die Karte wartet, bis der Ort wieder im Bild ist.
	if not Rect2(Vector2.ZERO, get_viewport_rect().size).grow(minf(float(p[1]), 60.0)).has_point(p[0]):
		position = Vector2(-9999, 0)


# ---------- Bausteine ----------
func _kopf(titel: String, rechts: String = "", ton: Color = Werte.TEXT, unter: String = "") -> void:
	var h := Stil.reihe(14)
	var n := Stil.text(titel, "Zahl")
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	if rechts:
		var r := Stil.text(rechts, "Fett", ton)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		Tipp.an(r, Texte.t("ort.im_monat"))
		h.add_child(r)
	inhalt.add_child(h)
	if unter:
		inhalt.add_child(Stil.text(unter, "Klein"))


func _satz(t: String, art: String = "Leise", ton: Color = Color.TRANSPARENT) -> Label:
	var l := Stil.text(t, art, ton, BREIT)
	inhalt.add_child(l)
	return l


func _zeile(k: String, w: Variant, ton: Color = Werte.TEXT, tipp: Variant = "") -> void:
	inhalt.add_child(Zeile.neu(Texte.t(k), w, ton, tipp))


func _kurven(reihen: Array) -> void:
	_kurve = Graph.neu(54)
	_kurve.klein = true
	_kurve.reihen = reihen
	_kurve.x_lang = func(i: int) -> String: return Texte.t("ort.uhr", [i])
	_kurve.y_text = func(v: float) -> String: return Texte.mw(v)
	inhalt.add_child(_kurve)


func _knopf(t: String, grund: String, tat: Callable, haupt: bool = false) -> void:
	var b := Stil.knopf(t, tat, "KnopfHaupt" if haupt else "")
	b.disabled = not grund.is_empty()
	if grund:
		Tipp.an(b, Texte.grund(grund))
	inhalt.add_child(b)


## Erst fragen, dann abreissen.
func _abreissen(was: Dictionary) -> void:
	var h := Stil.reihe(4)
	h.alignment = BoxContainer.ALIGNMENT_END
	var ja := Stil.knopf(Texte.t("knopf.sicher"), func() -> void:
		bed.waehle("", "")
		Spiel.reisse_ab(was))
	ja.add_theme_color_override("font_color", Werte.ROT)
	ja.add_theme_color_override("font_hover_color", Werte.ROT)
	ja.visible = false
	ja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ja)
	var b := Symbolknopf.neu("abriss", Texte.t("knopf.abreissen"), func() -> void: ja.visible = not ja.visible, Vector2(34, 34), 20.0)
	h.add_child(b)
	## Neben dem letzten Knopf ist Platz, sonst eine eigene Zeile.
	var davor := inhalt.get_child(-1)
	if davor is Button:
		inhalt.remove_child(davor)
		(davor as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(davor)
		h.move_child(davor, 0)
		b.pressed.connect(func() -> void: davor.visible = not ja.visible)
	inhalt.add_child(h)


## Will der Buergermeister hier etwas, steht es gleich unter dem Namen.
func _wunsch(id: String) -> void:
	var wu: Dictionary = Spiel.R.buergermeister_wunsch(Spiel.s)
	if wu.is_empty() or str(wu.ort) != id:
		return
	var vorher := inhalt.get_child_count()
	_satz(Texte.t("wunsch.titel"), "Fett", Werte.STROM)
	_satz(Texte.t("wunsch." + str(wu.art), [int(wu.ziel)]), "Fett")
	if int(wu.ziel) > 1:
		_zeile("wunsch.z_stand", Texte.t("wunsch.stand_prozent" if wu.art == "gruen_anteil" else "wunsch.stand", [int(wu.fortschritt), int(wu.ziel)]))
	_zeile("wunsch.z_praemie", Texte.geld(wu.belohnung), Werte.GUT)
	_zeile("wunsch.z_frist", Texte.monate(maxi(0, int(wu.bis) - int(Spiel.s.m))))
	inhalt.add_child(HSeparator.new())
	## Hinter die Kopfzeile schieben, sonst liest man es zuletzt.
	for i in range(vorher, inhalt.get_child_count()):
		inhalt.move_child(inhalt.get_child(i), 1 + i - vorher)


## Alles, was man selbst gebaut hat, auch waehrend daran gebaut wird
static func abreissbar(w: Dictionary) -> bool:
	var t := Spiel.art(w)
	return Spiel.meins(w) and t.has("b") and not t.get("priv", 0)


## Was an diesem Ort gerade gebaut, modernisiert oder ausgebaut wird, sonst leer
static func auftrag_an(id: String) -> Dictionary:
	for was: String in ["site", "mod", "ausbau"]:
		var p := Spiel.auftrag(was, id)
		if not p.is_empty():
			return p
	return {}


static func bau_satz(p: Dictionary) -> String:
	var trupps: int = Spiel.R.bautrupps(Spiel.s)
	var i := (Spiel.s.proj as Array).find(p)
	return Texte.t("ort.im_bau", [Texte.monate(int(p.left))]) if i < trupps else Texte.t("ort.schlange", [i - trupps + 1])


func _im_bau(p: Dictionary, zurueck: bool) -> void:
	_satz(bau_satz(p))
	if zurueck and int(p.m) == int(Spiel.s.m):
		_knopf(Texte.t("knopf.zurueck"), "", func() -> void:
			bed.waehle("", "")
			Spiel.nimm_zurueck(p))


# ---------- Ort ----------
func _ort(w: Dictionary) -> void:
	var t := Spiel.art(w)
	if not Spiel.meins(w):
		_kopf(w.n)
		_satz(Texte.t("ort.fremd", [Spiel.felder()[w.f].n]))
		_knopf(Texte.t("knopf.feld"), "", func() -> void: bed.zeige("feld", w.f))
		return
	var bau := auftrag_an(w.id)
	if w.st == "bau" and not bau.is_empty():
		_kopf(w.n)
		_im_bau(bau, Spiel.leitungen_von(w.id).is_empty())
		if abreissbar(w):
			_abreissen(w)
		return
	match str(t.t):
		"c":
			_kunde(w, t)
		"g":
			_erzeuger(w, t)
		"n":
			_grenze(w)
		"r":
			_rohstoff(w, t)
		_:
			_netz(w, t)
	_wunsch(w.id)
	for u: Dictionary in Spiel.umwandlungen(w.id):
		_knopf(Texte.t("ort.umwandeln", [Texte.t("art." + u.ziel), Texte.geld(u.preis)]), u.grund, func() -> void: Spiel.wandle_um(w.id, u.ziel))
	if not bau.is_empty():
		_im_bau(bau, true)
	elif t.t in ["g", "k"] and w.st == "ok":
		_ausbauen(w)
	if abreissbar(w):
		_abreissen(w)


func _kunde(w: Dictionary, _t: Dictionary) -> void:
	var id: String = w.id
	if not w.get("on", 0):
		var v := Spiel.erwartet(w)
		_kopf(w.n)
		_satz(Texte.t("ort.will" if Spiel.wartet(w) else "ort.spaeter"))
		_zeile("ort.braucht", Texte.mw_rund(Spiel.R.spitze(w)))
		_zeile("ort.bringt", Texte.t("ort.etwa", [Texte.geld(v)]), Werte.GUT if v >= 0.0 else Werte.ROT, Texte.t("ort.je_mwh", [int(w.get("pr", _t.pr))]))
		if float(w.get("b", 0.0)) > 0.0:
			_zeile("ort.praemie", Texte.geld(Spiel.praemie(w)), Werte.GUT)
		if int(w.get("due", 0)) > 0:
			var r := maxi(0, int(w.due) - int(Spiel.s.m))
			_zeile("ort.frist", Texte.monate(r), Werte.ROT if r < 4 else Werte.TEXT)
		return
	var e := Spiel.ertrag(w)
	var netto: float = e.get("netto", 0.0)
	_kopf(w.n, Texte.geld_vz(netto), Werte.GUT if netto >= 0.0 else Werte.ROT)
	if not Spiel.d.cust.has(id):
		return
	var q: Dictionary = Spiel.d.cust[id]
	var knapp := float(e.get("auslastung", 1.0)) < 0.998
	var reihen: Array = [{name = "", werte = q.l, ton = Werte.LEISE, art = "linie" if knapp else "flaeche"}]
	if knapp:
		reihen.append({name = "", werte = q.s, ton = Werte.ROT, art = "flaeche"})
	_kurven(reihen)
	var satz := _satz("")
	_laufend(satz, func() -> String: return Texte.t("ort.von_hoechstens", [Texte.zahl(Spiel.zur_zeit(Spiel.d.cust[id].l) if Spiel.d.cust.has(id) else 0.0), Texte.mw(Spiel.R.spitze(w))]))
	if knapp:
		_satz(Texte.t("ort.knapp", [int(float(e.auslastung) * 100.0)]), "Fett", Werte.ROT)
	elif Spiel.leitungen_von(id).size() == 1:
		_satz(Texte.t("ort.eine_leitung"), "Fett", Werte.WARN)
	_oekostrom(id)
	_vertrag(id)


## Tarif des Orts und wie viel Oekostrom er bekommt
func _oekostrom(id: String) -> void:
	var o: Dictionary = (Spiel.oeko.get("orte", {}) as Dictionary).get(id, {})
	if not Spiel.r2() or o.is_empty() or float(Spiel.oeko.erzeugt) <= 0.0 and o.tarif != "gruen":
		return
	var gruen: bool = o.tarif == "gruen"
	var reicht := float(o.anteil) >= 0.95
	_zeile("oeko.titel", Texte.t("brett.prozent", [roundi(float(o.anteil) * 100.0)]), Werte.WARN if gruen and not reicht else Werte.GUT if float(o.anteil) >= 0.5 else Werte.TEXT)
	var w := Wahlschiene.neu([[Texte.t("oeko.normal"), "", true], [Texte.t("oeko.gruen"), "", true, Texte.t("oeko.gruen_tipp")]], func(i: int) -> void: Spiel.setze_tarif(id, "gruen" if i == 1 else "normal"), true, 32.0)
	w.wahl = 1 if gruen else 0
	w._wo = w.wahl
	inhalt.add_child(w)
	if gruen:
		_satz(Texte.t("oeko.reicht" if reicht else "oeko.reicht_nicht"), "Klein", Werte.GUT if reicht else Werte.WARN)


## Laeuft ein Projektkredit auf dieses Kraftwerk, stehen Rate und Rest dabei.
func _kredit(id: String) -> void:
	var x := Spiel.projektkredit(id)
	if x.is_empty():
		return
	_zeile("kredit.projekt", Texte.t("projekt.noch", [Texte.geld(x.c), Texte.monate(int(x.n))]))
	if int(x.get("rueckstand", 0)) > 0:
		_satz(Texte.t("projekt.rueckstand", [int(x.rueckstand)]), "Fett", Werte.WARN)


## Liefervertrag mit einem Grosskunden: laeuft er, wie lange noch, sonst abschliessen
func _vertrag(id: String) -> void:
	var rest := Spiel.vertrag_rest(id)
	if rest > 0:
		_zeile("ort.vertrag", Texte.t("ort.vertrag_bis", [Texte.monate(rest)]), Werte.GUT, Texte.t("ort.vertrag_tipp"))
	elif (Spiel.R.darf_grosskunden_vertrag(Spiel.s, id) as String).is_empty():
		_knopf(Texte.t("ort.vertrag_ab"), "", func() -> void: Spiel.grosskunde(id))
		Tipp.an(inhalt.get_child(-1), Texte.t("ort.vertrag_tipp"))


## Ein Text, der mit der Uhr laeuft.
func _laufend(l: Label, f: Callable) -> void:
	l.text = f.call()
	var u := Timer.new()
	u.wait_time = 0.2
	u.autostart = true
	u.timeout.connect(func() -> void: l.text = f.call())
	l.add_child(u)


func _erzeuger(w: Dictionary, t: Dictionary) -> void:
	var id: String = w.id
	var mw := float(w.get("mw", t.get("mw", 0.0)))
	var am_netz: bool = Spiel.d.gen.has(id)
	var e := Spiel.ertrag(w)
	var netto: float = e.get("netto", 0.0)
	if str(t.get("src", "")) in ["bat", "psw"]:
		_kopf(w.n, Texte.geld_vz(-float(e.get("unterhalt", 0.0))), Werte.LEISE)
	else:
		_kopf(w.n, Texte.geld_vz(netto), Werte.GUT if netto >= 0.0 else Werte.ROT)
	if w.st == "defekt":
		_satz(Texte.t("ort.defekt"), "Fett", Werte.ROT)
		return
	if not am_netz:
		if auftrag_an(id).is_empty():
			_satz(Texte.t("ort.ohne_leitung") if Spiel.leitungen_von(id).is_empty() else Texte.t("ort.leitung_im_bau"), "Fett", Werte.WARN)
		_zeile("ort.leistung", Texte.mw_rund(mw))
		return
	var src := str(t.get("src", ""))
	_kurven([{name = "", werte = Spiel.d.gen[id], ton = Werte.QUELLE.get(src, Werte.LEISE), art = "flaeche"}])
	var satz := _satz("")
	_laufend(satz, func() -> String: return Texte.t("ort.liefert", [Texte.zahl(Spiel.leistung(id)), Texte.mw_rund(mw)]) if Spiel.leistung(id) >= -0.05 else Texte.t("ort.laedt", [Texte.mw(-Spiel.leistung(id))]))
	if src in ["bat", "psw"]:
		_zeile("ort.geladen", func() -> String: return Texte.t("brett.prozent", [roundi(Spiel.zur_zeit(Spiel.d.soc) * 100.0)]))
	else:
		_zeile("ort.genutzt", Texte.t("brett.prozent", [roundi(float(e.auslastung) * 100.0)]))
		var k := float(e.kosten_je_mwh)
		var s := Spiel.kosten_schnitt()
		if float(e.mwh_monat) > 0.5:
			_zeile("ort.kosten", Texte.t("ort.euro", [roundi(k)]), Werte.TEXT if k <= s * 1.15 else Werte.WARN, Texte.t("ort.schnitt", [roundi(s)]))
	_kredit(id)
	if int(Spiel.s.get("regelwerk", 1)) >= 2 and not t.get("priv", 0):
		var z: Dictionary = Spiel.R.zustand(Spiel.s, w)
		_zeile("ort.zustand", Texte.t("ort.zustand_%d" % zustand_stufe(z.wert)), [Werte.ROT, Werte.WARN, Werte.TEXT, Werte.GUT][zustand_stufe(z.wert)], Texte.t("ort.alter", [int(float(z.alter) / 12.0), int(float(z.leben) / 12.0)]))
		if str(e.get("empfehlung", "ok")) != "ok" and (Spiel.R.darf_modernisieren(Spiel.s, w) as String).get_slice("|", 0) in ["", "grund.kein_geld"]:
			_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.modernisieren"), Texte.geld(Spiel.R.modernisierungskosten(Spiel.s, w))]), Spiel.R.darf_modernisieren(Spiel.s, w), func() -> void: Spiel.modernisiere(w), true)


## 3 gut, 0 schlecht
static func zustand_stufe(wert: float) -> int:
	return 3 if wert > 0.85 else 2 if wert > 0.65 else 1 if wert > 0.45 else 0


func _ausbauen(w: Dictionary) -> void:
	if int(Spiel.s.get("regelwerk", 1)) < 2:
		return
	var naechste := naechste_groesse(w.k)
	if naechste.is_empty():
		return
	var g: String = Spiel.R.darf_ausbauen(Spiel.s, w)
	## Was man noch nicht kann, steht in der Entwicklung, nicht hier.
	if g.get_slice("|", 0) in ["grund.braucht_faehigkeit", "grund.kein_ausbau"]:
		return
	_knopf(Texte.t("ort.ausbauen", [Texte.mw_rund(Spiel.arten[naechste].get("mw", 0.0)), Texte.geld(Spiel.R.ausbaukosten(Spiel.s, w))]), g, func() -> void: Spiel.baue_aus(w))


static func naechste_groesse(k: String) -> String:
	var g: Array = Spiel.R.groessen_fuer(k.trim_suffix("_m").trim_suffix("_g"))
	var i := g.find(k)
	return g[i + 1] if i >= 0 and i + 1 < g.size() else ""


func _netz(w: Dictionary, t: Dictionary) -> void:
	var id: String = w.id
	var e := Spiel.ertrag(w)
	var aus: float = e.get("ausgaben", 0.0)
	_kopf(w.n, Texte.geld_vz(-aus) if aus > 0.5 else "", Werte.LEISE)
	if not t.has("tr"):
		_satz(Texte.t("tipp.leitungen", [Spiel.leitungen_von(id).size()]))
		return
	var voll := Spiel.trafo_kapazitaet(w)
	if not Spiel.d.tr.has(id):
		if auftrag_an(id).is_empty():
			_satz(Texte.t("ort.ohne_leitung"), "Fett", Werte.WARN)
		_zeile("ort.schafft", Texte.mw_rund(voll))
		return
	_kurven([{name = "", werte = Spiel.d.tr[id], ton = Werte.LEISE, art = "flaeche"}])
	var satz := _satz("")
	_laufend(satz, func() -> String: return Texte.t("ort.von", [Texte.zahl(Spiel.zur_zeit(Spiel.d.tr[id])) if Spiel.d.tr.has(id) else "0", Texte.mw_rund(voll)]))
	var m := float(e.get("auslastung", 0.0))
	if m > 0.8:
		_satz(Texte.t("ort.voll" if m > 0.98 else "ort.fast_voll"), "Fett", Werte.ROT if m > 0.98 else Werte.WARN)


func _grenze(w: Dictionary) -> void:
	var id: String = w.id
	var e := Spiel.ertrag(w)
	var netto: float = e.get("netto", 0.0)
	_kopf(w.n, Texte.geld_vz(netto) if Spiel.d.gen.has(id) else "", Werte.GUT if netto >= 0.0 else Werte.ROT)
	if not Spiel.d.gen.has(id):
		_satz(Texte.t("ort.grenze"))
		_zeile("lw.grenze_braucht", Texte.t("lw.grenze_110"))
		return
	_kurven([{name = "", werte = Spiel.d.gen[id], ton = Werte.QUELLE.imp, art = "flaeche"}])
	var satz := _satz("")
	_laufend(satz, func() -> String:
		var v := Spiel.leistung(id)
		return Texte.t("tafel.grenze_ruhe") if absf(v) < 0.03 else Texte.t("tafel.grenze_kauf" if v > 0.0 else "tafel.grenze_verkauf", [Texte.mw(absf(v))]))


## Foerderanlage, Lager oder Hafen: was herauskommt und was sie kostet
func _rohstoff(w: Dictionary, t: Dictionary) -> void:
	_kopf(w.n)
	var alle: Dictionary = RegelnRohstoffe.uebersicht(Spiel.s, Spiel.d)
	if w.k == "kohlehafen":
		_zeile("ort.hafen", Texte.t("ort.hafen_wert"), Werte.GUT)
	elif t.has("kap"):
		var drin := 0.0
		for r: String in ["braunkohle", "steinkohle"] if w.k == "lager_k" else ["gas", "oel"]:
			drin += float(alle[r].vorrat) if r != "oel" else 0.0
		_zeile("ort.lagert", Texte.t("ort.lagert_wert", [Texte.punkte(drin), Texte.tausend(t.kap)]))
	else:
		_zeile("ort.foerdert", Texte.t("rohstoff." + str(w.get("roh", t.roh))))
		_zeile("lw.foerderung", Texte.t("ort.foerdert_wert", [Texte.tausend(float(t.foerd) * float(w.get("q", 1.0)))]))
	_zeile("lw.unterhalt", Texte.t("ecke.geld_monat", [Texte.geld_vz(-float(t.up))]))


# ---------- Leitung ----------
func _linie(l: Dictionary) -> void:
	var sp: Dictionary = Spiel.spannungen[int(l.v)]
	var id := int(l.id)
	_kopf(Merkzettel.name_linie(l), "", Werte.TEXT, Texte.t("leitung.plan2", [Texte.t("spannung.%d" % int(l.v)), Texte.km(l.d)]))
	var p := Spiel.auftrag("line", id)
	if Spiel.liegt(l):
		_satz(Texte.t("leitung.liegt"), "Fett", Werte.ROT)
		var r := Spiel.reparatur(l)
		var f := Spiel.auftrag("fix", id)
		if not f.is_empty():
			_im_bau(f, true)
			_abreissen(l)
			return
		if r.grund:
			_satz(Texte.grund(r.grund))
		if not r.laeuft:
			_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.reparieren"), Texte.geld(r.preis)]), r.grund, func() -> void: Spiel.repariere([id]), true)
		_abreissen(l)
		return
	if not p.is_empty():
		_im_bau(p, true)
		_abreissen(l)
		return
	var reihe := Spiel.reihe_linie(id).map(func(x: float) -> float: return absf(x))
	if not reihe.is_empty():
		_kurven([{name = "", werte = reihe, ton = Werte.LEISE, art = "flaeche"}])
	var satz := _satz("")
	_laufend(satz, func() -> String:
		var x := Spiel.leitung(id)
		return Texte.t("ort.von", [Texte.zahl(absf(Spiel.fluss(x))), Texte.mw_rund(sp.cap)]) if not x.is_empty() else "")
	var m := Spiel.spitze_linie(l) / float(sp.cap)
	if m > 0.8:
		_satz(Texte.t("ort.voll" if m > 0.97 else "ort.fast_voll"), "Fett", Werte.ROT if m > 0.97 else Werte.WARN)
	if l.get("verstaerkt", 0):
		_satz(Texte.t("ort.sturmfest"), "Leise")
	_dunkel = _satz("")
	_dunkel.visible = false
	_kritisch_fuer = id
	Spiel.frage_kritisch([id], func(e: Dictionary) -> void:
		if _kritisch_fuer != id or not is_instance_valid(_dunkel):
			return
		var wer: Array = []
		for k: Variant in e:
			if int(k) == id:
				for i: String in e[k]:
					wer.append(Spiel.ort(i).get("n", i))
		if not wer.is_empty():
			_dunkel.visible = true
			_dunkel.text = Texte.t("ort.dunkel", [", ".join(wer.slice(0, 3)) + (" " + Texte.t("problem.weitere", [wer.size() - 3]) if wer.size() > 3 else "")])
			_dunkel.add_theme_color_override("font_color", Werte.WARN))
	var q := Spiel.plane(l.a, l.b, int(l.v))
	if q.get("v", -1) == int(l.v) and int(q.n) < 2:
		_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.zweite"), Texte.geld(q.c)]), q.e, func() -> void: bed.verbinde(l.a, l.b, int(l.v)))
	if int(Spiel.s.get("regelwerk", 1)) >= 2 and not l.get("verstaerkt", 0) and int(Spiel.s.m) >= 5:
		_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.sturmfest"), Texte.geld(Spiel.R.verstaerken_kosten(Spiel.s, l))]), Spiel.R.darf_verstaerken(Spiel.s, l), func() -> void: Spiel.verstaerke(id))
	_abreissen(l)


# ---------- Feld ----------
func _feld(id: String) -> void:
	var f: Dictionary = Spiel.felder()[id]
	_kopf(f.n)
	if Texte.gibt_es("feld." + id):
		_satz(Texte.t("feld." + id))
	for i: String in Spiel.s.sites:
		var w := Spiel.ort(i)
		if w.f == id and Spiel.art(w).t != "n":
			inhalt.add_child(Zeile.neu(w.n, Texte.mw_rund(Spiel.R.spitze(w)) if Spiel.art(w).t == "c" else ""))
	_zeile("tafel.wind", Texte.guete(Spiel.R.wind(f.x, f.z)))
	var roh := Merkzettel.vorkommen_in(id)
	for r: String in roh:
		inhalt.add_child(Zeile.neu(Texte.t("feld.vorkommen") if r == roh[0] else "", Texte.t("rohstoff." + r)))
	if Merkzettel.hat_grenze(id):
		_zeile("feld.grenze", Texte.t("ort.grenze"))
		_zeile("lw.grenze_braucht", Texte.t("feld.grenze_110"))
	if Spiel.gehoert(id):
		return
	var c: Dictionary = f.cond
	var wert: float = RegelnBauen.bedingung_wert(Spiel.s, c)
	if wert < float(c.v):
		inhalt.add_child(Zeile.neu(Texte.t("bedingung." + c.k, [int(c.v)]), Texte.t("ecke.von", [Texte.zahl(wert, 1 if c.k == "mw" else 0), int(c.v)]), Werte.WARN))
	var g: String = Spiel.R.darf_feld(Spiel.s, id)
	_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.freischalten"), Texte.geld(f.preis)]), g, func() -> void:
		if Spiel.kaufe_feld(id):
			bed.waehle("", "")
			bed.meldung.emit(Texte.t("meldung.feld", [f.n]), Werte.GUT), true)
