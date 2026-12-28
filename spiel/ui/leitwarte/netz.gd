class_name SeiteNetz
extends Seite
## Leitungen und Umspannwerke, gruppiert nach Problem, Feld oder Spannung. Rechts die gewaehlte.

const PROBLEME: Array[String] = ["liegt", "voll", "knapp", "einzeln", "bau", "gut"]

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
	kopf(Texte.t("lw.netz"))
	_zahlen(linien)
	var wahl: Variant = merk.get("wahl")
	if wahl is String and Spiel.ort(wahl).is_empty() or not wahl is String and (wahl == null or Spiel.leitung(int(wahl)).is_empty()):
		var a := linien.duplicate()
		a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _rang(x) > _rang(y))
		wahl = int(a[0].id)
		merk.wahl = wahl
	var sp := spalten()
	liste(sp[0], ["problem", "feld", "eigen", "spannung"], [[Texte.t("lw.von"), 2.5], [Texte.t("lw.nach"), 2.5], [Texte.t("brett.spannung"), 0.95, true], [Texte.t("lw.auslastung"), 1.6], [Texte.t("lw.dunkel"), 2.2]], _gruppen(linien), 3)
	if wahl is String:
		_umspannwerk(sp[1], Spiel.ort(wahl))
	else:
		_leitung(sp[1], Spiel.leitung(int(wahl)))


## Vier Zahlen oben. Klick zeigt die passende Gruppe.
func _zahlen(linien: Array) -> void:
	var n := {liegt = 0, voll = 0, einzeln = 0}
	for l: Dictionary in linien:
		n.liegt += 1 if Spiel.liegt(l) else 0
		n.voll += 1 if _last(l) > 0.97 else 0
		n.einzeln += 0 if (_kritisch.get(int(l.id), []) as Array).is_empty() else 1
	var h := Stil.reihe(8)
	add_child(h)
	for e: Array in [["leitungen", "", float(linien.size()), Werte.TEXT], ["achtung", "voll", float(n.voll), Werte.ROT if n.voll else Werte.TEXT], ["umgestuerzt", "liegt", float(n.liegt), Werte.ROT if n.liegt else Werte.TEXT], ["netzplan", "einzeln", float(n.einzeln), Werte.WARN if n.einzeln else Werte.TEXT]]:
		var k := Kennzahl.neu(e[0], Texte.t("lw.netz_" + (e[1] if e[1] else "alle")), func(v: float) -> String: return "…" if e[1] == "einzeln" and not _kritisch.has("fertig") else str(roundi(v)), func() -> void:
			merk.gruppe = "problem"
			merk.rolle = 0
			merk.zu = {}
			if e[1]:
				for g: String in PROBLEME:
					merk.zu[g] = g != e[1]
			lw.zeige_ruhig())
		k.setze(e[2], e[3])
		h.add_child(k)


func _problem(l: Dictionary) -> String:
	if Spiel.liegt(l):
		return "liegt"
	if l.st == "bau":
		return "bau"
	var m := _last(l)
	return "voll" if m > 0.97 else "knapp" if m > 0.8 else "einzeln" if not (_kritisch.get(int(l.id), []) as Array).is_empty() else "gut"


static func _rang(l: Dictionary) -> float:
	return 9.0 if Spiel.liegt(l) else _last(l)


static func _werklast(w: Dictionary) -> float:
	return float(Spiel.ertrag(w).get("auslastung", 0.0))


func _gruppen(linien: Array) -> Array:
	var art: String = merk.get("gruppe", "problem")
	## Name der Gruppe -> [Leitungen, Umspannwerke], in der Reihenfolge der Anzeige
	var g := {}
	var namen := {}
	match art:
		"problem":
			for x in PROBLEME:
				g[x] = [[], []]
				namen[x] = Texte.t("lw.netz_" + x)
		"feld":
			for x: String in Spiel.felder():
				g[x] = [[], []]
				namen[x] = Spiel.felder()[x].n
			g["quer"] = [[], []]
			namen["quer"] = Texte.t("lw.netz_quer")
		"eigen":
			for x: Dictionary in Gruppen.eigene():
				g[x.id] = [[], []]
				namen[x.id] = x.name
			g[Gruppen.OHNE] = [[], []]
			namen[Gruppen.OHNE] = Texte.t("gruppen.ohne")
		"spannung":
			for x: String in ["2", "1", "0", "tr"]:
				g[x] = [[], []]
				namen[x] = Texte.t("leiste.umspannwerke") if x == "tr" else Texte.t("spannung." + x)
	for l: Dictionary in linien:
		var fa: String = Spiel.ort(l.a).f
		var wohin: String = _problem(l) if art == "problem" else str(int(l.v)) if art == "spannung" else fa if fa == Spiel.ort(l.b).f else "quer"
		if art == "eigen":
			## Eine Leitung gehoert zu jeder Gruppe, aus der einer ihrer Orte kommt.
			var in_ := _eigene_von([l.a, l.b])
			for x: String in in_:
				g[x][0].append(l)
			continue
		g[wohin][0].append(l)
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).has("tr") and Spiel.meins(w):
			if art == "eigen":
				for x: String in _eigene_von([w.id]):
					g[x][1].append(w)
				continue
			var m := _werklast(w)
			g["tr" if art == "spannung" else w.f if art == "feld" else "bau" if w.st == "bau" else "voll" if m > 0.97 else "knapp" if m > 0.8 else "gut"][1].append(w)
	## Felder und Spannungen mit Problemen stehen oben.
	var z: Array = []
	var gut: Array = []
	for x: String in g:
		if g[x][0].is_empty() and g[x][1].is_empty():
			continue
		var hoch := 0.0
		var liegt := 0
		var voll := 0
		for l: Dictionary in g[x][0]:
			liegt += 1 if Spiel.liegt(l) else 0
			voll += 1 if _last(l) > 0.97 else 0
			hoch = maxf(hoch, _last(l))
		for w: Dictionary in g[x][1]:
			voll += 1 if _werklast(w) > 0.97 else 0
			hoch = maxf(hoch, _werklast(w))
		var dazu: Array = []
		if not g[x][0].is_empty():
			dazu.append(Texte.t("lw.n_leitung_1" if g[x][0].size() == 1 else "lw.n_leitung_n", [g[x][0].size()]))
		if not g[x][1].is_empty():
			dazu.append(Texte.t("lw.n_werk_1" if g[x][1].size() == 1 else "lw.n_werk_n", [g[x][1].size()]))
		var hin := z if liegt or voll or art == "problem" else gut
		hin.append({kopf = namen[x], gruppe = x, dazu = ", ".join(dazu), zu = x == "gut" and z.size() > 0,
			rechts = Texte.t("lw.sum_liegt", [liegt]) if liegt else Texte.t("lw.sum_voll", [voll]) if voll else Texte.t("lw.sum_hoch", [roundi(hoch * 100.0)]) if x != "bau" else "",
			ton = Werte.ROT if liegt or voll else Werte.LEISE})
		for l: Dictionary in g[x][0]:
			hin.append(_zeile_linie(l))
		for w: Dictionary in g[x][1]:
			hin.append(_zeile_werk(w))
	return z + gut


static func _eigene_von(ids: Array) -> Array:
	var l := Gruppen.eigene().filter(func(e: Dictionary) -> bool: return ids.any(func(i: String) -> bool: return i in e.orte)).map(func(e: Dictionary) -> String: return e.id)
	return l if not l.is_empty() else [Gruppen.OHNE]


func _zeile_linie(l: Dictionary) -> Dictionary:
	var id := int(l.id)
	var m := _last(l)
	var stand: Variant = {balken = m, text = Texte.t("brett.prozent", [roundi(m * 100.0)]), ton = _ton(m)}
	if Spiel.liegt(l):
		stand = [Texte.t("lw.umgestuerzt"), Werte.ROT]
	elif l.st == "bau":
		stand = [Texte.t("leitung.bau"), Werte.LEISE]
	var wer: Array = _kritisch.get(id, [])
	return {zellen = [Spiel.ort(l.a).n, Spiel.ort(l.b).n, Texte.t("spannung.%d" % int(l.v)), stand, [_wer(wer), Werte.WARN] if not wer.is_empty() else ["–" if _kritisch.has("fertig") else "…", Werte.LEISE]],
		sortier = [null, null, int(l.v), _rang(l), wer.size()], hell = not merk.wahl is String and int(merk.wahl) == id, tat = _waehle.bind(id)}


func _zeile_werk(w: Dictionary) -> Dictionary:
	var m := _werklast(w)
	var stand: Variant = {balken = m, text = Texte.t("brett.prozent", [roundi(m * 100.0)]), ton = _ton(m)}
	if w.st == "bau":
		stand = [Texte.t("leitung.bau"), Werte.LEISE]
	return {zellen = [w.n, [Texte.t("art." + w.k), Werte.LEISE], Texte.mw_rund(Spiel.trafo_kapazitaet(w)), stand, ""], sortier = [null, null, -1, m, 0], hell = merk.wahl is String and merk.wahl == w.id, tat = _waehle.bind(w.id)}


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
		zeile(v, "lw.auslastung", Texte.t("ort.von", [Texte.zahl(Spiel.spitze_linie(l)), Texte.mw_rund(Spiel.kapazitaet(l))]), _ton(m) if m > 0.8 else Werte.TEXT)
	var wer: Array = _kritisch.get(id, [])
	if _kritisch.has("fertig"):
		if wer.is_empty():
			zeile(v, "lw.dunkel", Texte.t("lw.niemand"))
		else:
			v.add_child(Stil.text(Texte.t("lw.dunkel"), "Leise"))
			v.add_child(Stil.text(_wer(wer, 6), "", Werte.WARN, RECHTS))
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
	steckbrief(v, w.n, Texte.t("art." + w.k), "", Werte.TEXT, Modellbilder.bild(Groessen.form(w)))
	if Spiel.d.tr.has(w.id):
		var g := tageskurve(v, Spiel.d.tr[w.id], _ton(m) if m > 0.8 else Werte.LEISE, 230.0)
		g.reihen = g.reihen + [{name = Texte.t("lw.schafft"), werte = _gleich(Spiel.trafo_kapazitaet(w)), ton = Werte.TEXT, art = "linie", strich = true}]
	zeile(v, "ort.schafft", Texte.mw_rund(Spiel.trafo_kapazitaet(w)))
	zeile(v, "leiste.leitungen", str(Spiel.leitungen_von(w.id).size()))
	v.add_child(Stil.luft())
	knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", w.id))
