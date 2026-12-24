class_name Problemliste
extends Node
## Was gerade schieflaeuft, nach Ursache zusammengefasst, das Schlimmste zuerst.
## Je Eintrag: schluessel, symbol, ton, kopf, text, mehr = [[links, rechts, Farbe]], hin = Tat,
## loesung = [Text, Tat, geht], kurz = Preis fuer den kleinen Knopf

signal kraftwerk_bauen
signal neu

## So viele Zeilen stehen hoechstens in den Einzelheiten.
const ZEILEN := 6

var bed: Bedienung
var liste: Array = []


func _ready() -> void:
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	frische_auf()


func _summe(ids: Array) -> float:
	var k := 0.0
	for i: int in ids:
		k += RegelnBauen.reparaturkosten(Spiel.leitung(i), Spiel.s)
	return k


## Zeilen fuers Aufklappen, was nicht passt, wird gezaehlt.
static func _kuerze(l: Array) -> Array:
	if l.size() <= ZEILEN:
		return l
	return l.slice(0, ZEILEN - 1) + [[Texte.t("problem.weitere", [l.size() - ZEILEN + 1]), "", Werte.LEISE]]


func _fehlende(a: Array) -> Array:
	return _kuerze(a.map(func(p: Dictionary) -> Array: return [Spiel.ort(p.ort).n, Texte.t("problem.fehlt", [Texte.mw(float(p.get("fehlt", 0.0)))]), Werte.ROT]))


func _orte(n: int, was: String) -> String:
	return Texte.t(was + ("_1" if n == 1 else "_n"), [n])


func frische_auf() -> void:
	if Spiel.s.is_empty():
		return
	var l: Array = []
	var liegen: Array = []
	var offen: Array = []
	for x: Dictionary in Spiel.s.lines:
		if Spiel.liegt(x):
			liegen.append(int(x.id))
			if not Spiel.reparatur(x).laeuft:
				offen.append(int(x.id))
	## Was fehlt, nach Ursache zusammengefasst
	var nach: Dictionary = {}
	for p: Dictionary in Spiel.probleme:
		var k := str(p.grund)
		if k == "umgestuerzt" and liegen.is_empty():
			k = "erzeugung"
		elif k == "leitung_voll":
			k += ":%d" % int(p.leitung)
		elif k == "trafo_voll":
			k += ":" + str(p.trafo)
		if not nach.has(k):
			nach[k] = []
		nach[k].append(p)
	if not liegen.is_empty():
		var dunkel: int = (nach.get("umgestuerzt", []) as Array).size()
		var e := {schluessel = "liegt", symbol = "umgestuerzt", ton = Werte.ROT, kopf = Texte.t("problem.liegt") if liegen.size() == 1 else Texte.t("problem.liegen", [liegen.size()]),
			text = _orte(dunkel, "problem.dunkel") if dunkel > 0 else Merkzettel.name_linie(Spiel.leitung(liegen[0])), hin = func() -> void: bed.zeige("linie", liegen[0])}
		if not offen.is_empty():
			var c := _summe(offen)
			var g := Spiel.zahlbar(c)
			e.kurz = Texte.geld(c)
			e.loesung = [Texte.t("knopf.mit_preis", [Texte.t("knopf.alle_reparieren" if offen.size() > 1 else "knopf.reparieren"), Texte.geld(c)]) if g.is_empty() else Texte.grund(g), func() -> void: Spiel.repariere(offen), g.is_empty()]
		else:
			e.ton = Werte.WARN
			e.text = Texte.t("problem.wird_repariert")
		e.mehr = _kuerze(liegen.map(func(i: int) -> Array:
			var x := Spiel.leitung(i)
			var r := Spiel.reparatur(x)
			return [Merkzettel.name_linie(x), Texte.t("problem.repariert_kurz") if r.laeuft else Texte.geld(r.preis), Werte.WARN if r.laeuft else Werte.TEXT]))
		l.append(e)
	nach.erase("umgestuerzt")
	if nach.has("erzeugung"):
		var a: Array = nach.erzeugung
		var fehlt := 0.0
		var ab := 24
		for p: Dictionary in a:
			fehlt += float(p.fehlt)
			ab = mini(ab, int(p.ab))
		l.append({schluessel = "erzeugung", symbol = "strom", ton = Werte.ROT, kopf = Texte.t("problem.zu_wenig", [Texte.mw(fehlt)]), text = Texte.t("problem.ab", [_orte(a.size(), "problem.orte"), ab]),
			mehr = _fehlende(a), hin = func() -> void: bed.zeige("ort", a[0].ort), loesung = [Texte.t("knopf.kraftwerk"), func() -> void: kraftwerk_bauen.emit(), true]})
	nach.erase("erzeugung")
	var genannt := {}
	for k: String in nach:
		var a: Array = nach[k]
		if a[0].has("leitung"):
			var id := int(a[0].leitung)
			genannt[id] = true
			var e := _volle_leitung(id, _orte(a.size(), "problem.knapp"), Werte.ROT)
			e.mehr = _kuerze((e.mehr as Array) + _fehlende(a))
			l.append(e)
		else:
			var tr: String = a[0].trafo
			l.append({schluessel = k, symbol = "umspannwerke", ton = Werte.ROT, kopf = Texte.t("problem.trafo_voll"), text = "%s, %s" % [Spiel.ort(tr).n, _orte(a.size(), "problem.knapp")], mehr = _fehlende(a), hin = func() -> void: bed.zeige("ort", tr)})
	var kaputt: Array = []
	for id: String in Spiel.s.sites:
		if str(Spiel.ort(id).st) == "defekt":
			kaputt.append(id)
	if not kaputt.is_empty():
		l.append({schluessel = "defekt", symbol = "werkzeug", ton = Werte.ROT, kopf = Texte.t("problem.defekt_1") if kaputt.size() == 1 else Texte.t("problem.defekt_n", [kaputt.size()]), text = Texte.t("problem.defekt_text", [Spiel.ort(kaputt[0]).n]) if kaputt.size() == 1 else "", mehr = _kuerze(kaputt.map(func(id: String) -> Array: return [Spiel.ort(id).n, ""])) if kaputt.size() > 1 else [], hin = func() -> void: bed.zeige("ort", kaputt[0])})
	## Ein Kraftwerk ohne Leitung liefert nichts und kostet trotzdem Unterhalt.
	var ohne: Array = Spiel.s.sites.keys().filter(func(id: String) -> bool:
		var o := Spiel.ort(id)
		return o.st == "ok" and Spiel.meins(o) and Spiel.art(o).t == "g" and Spiel.art(o).has("b") and not Spiel.art(o).get("priv", 0) and Spiel.leitungen_von(id).is_empty())
	if not ohne.is_empty():
		l.append({schluessel = "ohne_leitung", symbol = "stecker", ton = Werte.WARN, kopf = Texte.t("problem.ohne_1") if ohne.size() == 1 else Texte.t("problem.ohne_n", [ohne.size()]), text = Spiel.ort(ohne[0]).n, mehr = _kuerze(ohne.map(func(id: String) -> Array: return [Spiel.ort(id).n, ""])) if ohne.size() > 1 else [], hin = func() -> void: bed.zeige("ort", ohne[0])})
	var voll: Array = []
	for x: Dictionary in Spiel.s.lines:
		if x.st == "ok" and not Spiel.liegt(x) and not genannt.has(int(x.id)) and Spiel.spitze_linie(x) > Spiel.kapazitaet(x) * 0.985:
			voll.append(int(x.id))
	if voll.size() == 1:
		l.append(_volle_leitung(voll[0], "", Werte.WARN))
	elif voll.size() > 1:
		l.append({schluessel = "voll", symbol = "mast", ton = Werte.WARN, kopf = Texte.t("problem.volle", [voll.size()]), text = Merkzettel.name_linie(Spiel.leitung(voll[0])), mehr = _kuerze(voll.map(func(i: int) -> Array: return [Merkzettel.name_linie(Spiel.leitung(i)), _last(i)])), hin = func() -> void:
			var i := voll.find(bed.auswahl.get("id", -1) if bed.auswahl.get("art") == "linie" else -1)
			bed.zeige("linie", voll[(i + 1) % voll.size()])})
	_notfall(l)
	liste = l
	neu.emit()


## Nach einem Notfall bleibt der Grund stehen, bis er behoben ist.
func _notfall(l: Array) -> void:
	var lehre: Dictionary = Spiel.s.get("begleiter", {})
	var grund := str(lehre.get("notfall", ""))
	if grund.is_empty():
		return
	var jetzt := Spiel.notfall_entschieden(Spiel.s)
	var r := Spiel.reserve()
	if not jetzt:
		var da: bool = l.any(func(e: Dictionary) -> bool: return e.schluessel == "liegt") if grund == "sturm" else l.any(func(e: Dictionary) -> bool: return str(e.schluessel).begins_with("voll") or e.ton == Werte.ROT) if grund == "engpass" else r < 0.0
		if not da:
			lehre.erase("notfall")
			return
		## Fuer Leitungen steht der Grund schon als eigener Eintrag da.
		if grund in ["sturm", "engpass"]:
			return
	var n: Dictionary = Spiel.s.notfall if jetzt else {}
	var e := {schluessel = "notfall", symbol = "notfall", ton = Werte.ROT, kopf = Texte.t("notfall.kurz." + grund), mehr = [], text = Texte.t("notfall.reserve_fehlt", [Texte.mw(-r)]) if not jetzt else Texte.t("notfall.laeuft") if n.wahl == "notstrom" else _orte((n.abgeschaltet as Array).size(), "notfall.dunkel")}
	if jetzt:
		e.mehr = [[Texte.t("notfall.fehlt"), Texte.mw(n.fehlt_mw), Werte.ROT], [Texte.t("notfall.dauer"), Texte.t("notfall.von_bis", [int(n.von), int(n.bis)])]]
		for id: String in n.abgeschaltet:
			(e.mehr as Array).append([Spiel.ort(id).n, Texte.t("notfall.aus")])
		e.mehr = _kuerze(e.mehr)
		if not (n.abgeschaltet as Array).is_empty():
			e.hin = func() -> void: bed.zeige("ort", n.abgeschaltet[0])
	if grund not in ["sturm", "engpass"]:
		if r < 0.0:
			(e.mehr as Array).append([Texte.t("begriff.reserve"), "−" + Texte.mw(-r), Werte.ROT])
		e.loesung = [Texte.t("knopf.kraftwerk"), func() -> void: kraftwerk_bauen.emit(), true]
		## Derselbe Mangel steht sonst doppelt da.
		for i in range(l.size() - 1, -1, -1):
			if l[i].schluessel == "erzeugung":
				l.remove_at(i)
	l.push_front(e)


func _last(id: int) -> String:
	var x := Spiel.leitung(id)
	return Texte.t("problem.last", [Texte.zahl(Spiel.spitze_linie(x)), Texte.mw_rund(Spiel.kapazitaet(x))])


func _volle_leitung(id: int, folge: String, ton: Color) -> Dictionary:
	var x := Spiel.leitung(id)
	var e := {schluessel = "voll:%d" % id, symbol = "mast", ton = ton, kopf = Texte.t("problem.voll"), text = Merkzettel.name_linie(x) + (", " + folge if folge else ""), mehr = [[Texte.t("problem.spitze"), _last(id)]], hin = func() -> void: bed.zeige("linie", id)}
	var q := Spiel.plane(x.a, x.b, int(x.v))
	if ton == Werte.ROT and int(q.get("v", -1)) == int(x.v) and int(q.get("n", 9)) < 2:
		var g: String = q.e
		e.kurz = Texte.geld(q.c)
		e.loesung = [Texte.t("knopf.mit_preis", [Texte.t("knopf.zweite"), Texte.geld(q.c)]) if g.is_empty() else Texte.grund(g), func() -> void: bed.verbinde(x.a, x.b, int(x.v)), g.is_empty()]
	return e
