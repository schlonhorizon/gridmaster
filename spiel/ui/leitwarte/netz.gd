class_name SeiteNetz
extends Seite
## Leitungen und Umspannwerke: wie voll sie sind und wer dunkel wird, wenn sie ausfallen.

var _kritisch: Dictionary = {}
var _nr := -1


func baue() -> void:
	var linien: Array = Spiel.s.lines
	if linien.is_empty():
		kopf(Texte.t("lw.netz"), Texte.t("brett.keine_leitung"))
		return
	if _nr != Spiel.stand_nummer():
		_nr = Spiel.stand_nummer()
		_kritisch = {}
		var nr := _nr
		Spiel.frage_kritisch([], func(e: Dictionary) -> void:
			if nr == _nr:
				_kritisch = {fertig = true}
				for k: Variant in e:
					_kritisch[int(k)] = e[k]
				if is_visible_in_tree():
					lw.zeige_ruhig())
	var voll := 0
	var wichtig := 0
	for l: Dictionary in linien:
		voll += 1 if not Spiel.liegt(l) and Spiel.spitze_linie(l) > Spiel.kapazitaet(l) * 0.97 else 0
		wichtig += 0 if (_kritisch.get(int(l.id), []) as Array).is_empty() else 1
	var satz := Texte.t("lw.netz_voll_1" if voll == 1 else "lw.netz_voll_n", [voll]) if voll > 0 else Texte.t("lw.netz_gut")
	if wichtig > 0:
		satz += " " + Texte.t("lw.netz_wichtig_1" if wichtig == 1 else "lw.netz_wichtig_n", [wichtig])
	kopf(Texte.t("lw.netz"), satz, Werte.ROT if voll > 0 else Color.TRANSPARENT)
	var werke: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).has("tr") and Spiel.meins(w):
			werke.append(w)
	var wahl: Variant = merk.get("wahl")
	if wahl is String and Spiel.ort(wahl).is_empty() or not wahl is String and (wahl == null or Spiel.leitung(int(wahl)).is_empty()):
		var a := linien.duplicate()
		a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _last(x) > _last(y))
		wahl = int(a[0].id)
		merk.wahl = wahl
	var sp := spalten()
	var z: Array = [{kopf = Texte.t("leiste.leitungen"), rechts = str(linien.size())}]
	for l: Dictionary in linien:
		var id := int(l.id)
		var m := _last(l)
		var stand: Variant = {balken = m, text = Texte.t("brett.prozent", [roundi(m * 100.0)]), ton = _ton(m)}
		if Spiel.liegt(l):
			stand = [Texte.t("leitung.liegt"), Werte.ROT]
		elif l.st == "bau":
			stand = [Texte.t("leitung.bau"), Werte.LEISE]
		var wer: Array = _kritisch.get(id, [])
		z.append({zellen = [Merkzettel.name_linie(l), Texte.t("spannung.%d" % int(l.v)), stand, [_wer(wer), Werte.WARN] if not wer.is_empty() else ["–" if _kritisch.has("fertig") else "…", Werte.LEISE]],
			sortier = [null, int(l.v), m, wer.size()], hell = not wahl is String and int(wahl) == id, tat = _waehle.bind(id)})
	if not werke.is_empty():
		z.append({kopf = Texte.t("leiste.umspannwerke"), rechts = str(werke.size())})
	for w: Dictionary in werke:
		var m := float(Spiel.ertrag(w).get("auslastung", 0.0))
		var stand: Variant = {balken = m, text = Texte.t("brett.prozent", [roundi(m * 100.0)]), ton = _ton(m)}
		if w.st == "bau":
			stand = [Texte.t("leitung.bau"), Werte.LEISE]
		z.append({zellen = [w.n, Texte.mw_rund(Spiel.trafo_kapazitaet(w)), stand, ""], sortier = [null, 0, m, 0], hell = wahl is String and wahl == w.id, tat = _waehle.bind(w.id)})
	sp[0].add_child(Tabelle.neu([[Texte.t("lw.verbindung"), 3.0], [Texte.t("brett.spannung"), 0.9, true], [Texte.t("lw.heute_hoechstens"), 1.7], [Texte.t("lw.dunkel"), 2.6]], z, 2, merk))
	if wahl is String:
		_umspannwerk(sp[1], Spiel.ort(wahl))
	else:
		_leitung(sp[1], Spiel.leitung(int(wahl)))


func _waehle(id: Variant) -> void:
	merk.wahl = id
	lw.zeige_ruhig()


static func _last(l: Dictionary) -> float:
	return 0.0 if Spiel.liegt(l) or l.st == "bau" else Spiel.spitze_linie(l) / Spiel.kapazitaet(l)


static func _ton(m: float) -> Color:
	return Werte.ROT if m > 0.97 else Werte.WARN if m > 0.8 else Werte.LEISE


static func _wer(ids: Array, n: int = 2) -> String:
	var namen: Array = ids.slice(0, n).map(func(i: String) -> String: return Spiel.ort(i).get("n", i))
	return ", ".join(namen) + (" " + Texte.t("problem.weitere", [ids.size() - n]) if ids.size() > n else "")


func _leitung(v: VBoxContainer, l: Dictionary) -> void:
	var id := int(l.id)
	var m := _last(l)
	steckbrief(v, Merkzettel.name_linie(l), Texte.t("leitung.plan2", [Texte.t("spannung.%d" % int(l.v)), Texte.km(l.d)]), "", Werte.TEXT, null, "umgestuerzt" if Spiel.liegt(l) else "mast")
	if Spiel.liegt(l):
		v.add_child(Stil.text(Texte.t("leitung.liegt"), "Fett", Werte.ROT))
	elif l.st == "bau":
		v.add_child(Stil.text(Texte.t("leitung.bau"), "Leise"))
	else:
		var g := tageskurve(v, Spiel.reihe_linie(id).map(func(x: float) -> float: return absf(x)), _ton(m) if m > 0.8 else Werte.LEISE, 230.0)
		g.reihen = g.reihen + [{name = Texte.t("lw.traegt"), werte = _gleich(Spiel.kapazitaet(l)), ton = Werte.TEXT, art = "linie", strich = true}]
		zeile(v, "lw.heute_hoechstens", Texte.t("ort.von", [Texte.zahl(Spiel.spitze_linie(l)), Texte.mw_rund(Spiel.kapazitaet(l))]), _ton(m) if m > 0.8 else Werte.TEXT)
	var wer: Array = _kritisch.get(id, [])
	if _kritisch.has("fertig"):
		v.add_child(Stil.text(Texte.t("ort.dunkel", [_wer(wer, 5)]) if not wer.is_empty() else Texte.t("tafel.hell"), "" if not wer.is_empty() else "Leise", Werte.WARN if not wer.is_empty() else Color.TRANSPARENT, RECHTS))
	if l.get("verstaerkt", 0):
		v.add_child(Stil.text(Texte.t("ort.sturmfest"), "Leise"))
	v.add_child(Stil.luft())
	if Spiel.liegt(l):
		var r := Spiel.reparatur(l)
		if r.grund:
			v.add_child(Stil.text(Texte.grund(r.grund), "Leise"))
		if not r.laeuft:
			knopf(v, Texte.t("knopf.mit_preis", [Texte.t("knopf.reparieren"), Texte.geld(r.preis)]), r.grund, func() -> void: Spiel.repariere([id]), true)
	var q := Spiel.plane(l.a, l.b, int(l.v))
	if l.st == "ok" and not Spiel.liegt(l) and q.get("v", -1) == int(l.v) and int(q.n) < 2:
		knopf(v, Texte.t("knopf.mit_preis", [Texte.t("knopf.zweite"), Texte.geld(q.c)]), q.e, func() -> void: bed.verbinde(l.a, l.b, int(l.v)), m > 0.97)
	if Spiel.r2() and l.st == "ok" and not Spiel.liegt(l) and not l.get("verstaerkt", 0):
		knopf(v, Texte.t("knopf.mit_preis", [Texte.t("knopf.sturmfest"), Texte.geld(Spiel.R.verstaerken_kosten(Spiel.s, l))]), Spiel.R.darf_verstaerken(Spiel.s, l), func() -> void: Spiel.verstaerke(id))
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("linie", id))


static func _gleich(v: float) -> Array:
	var a: Array = []
	a.resize(24)
	a.fill(v)
	return a


func _umspannwerk(v: VBoxContainer, w: Dictionary) -> void:
	var m := float(Spiel.ertrag(w).get("auslastung", 0.0))
	steckbrief(v, w.n, Texte.t("art." + w.k), "", Werte.TEXT, Modellbilder.bild(Spiel.art(w).modell))
	if Spiel.d.tr.has(w.id):
		var g := tageskurve(v, Spiel.d.tr[w.id], _ton(m) if m > 0.8 else Werte.LEISE, 230.0)
		g.reihen = g.reihen + [{name = Texte.t("lw.schafft"), werte = _gleich(Spiel.trafo_kapazitaet(w)), ton = Werte.TEXT, art = "linie", strich = true}]
	zeile(v, "ort.schafft", Texte.mw_rund(Spiel.trafo_kapazitaet(w)))
	zeile(v, "leiste.leitungen", str(Spiel.leitungen_von(w.id).size()))
	v.add_child(Stil.luft())
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", w.id))
