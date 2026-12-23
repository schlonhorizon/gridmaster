class_name Meldungen
extends Control
## Alles, was passiert, unten rechts als Laschen. Probleme zuerst und bleibend, zusammengefasst und dort loesbar.
## Erledigtes laeuft durch. Alle gleich gross, Klick klappt auf.

signal kraftwerk_bauen

const SICHTBAR := 4
const DAUER := 9.0
## So viele Zeilen stehen hoechstens in einer aufgeklappten Meldung.
const ZEILEN := 5
const LUFT := 8.0
const UNTEN := 26.0

var bed: Bedienung
## Neben der grossen Leitwarte bleiben die Laschen zu.
var schmal := false
var _probleme: Array = []
var _neues: Array = []
var _laschen: Dictionary = {}
var _wahl := ""
var _alle := false
var _nr := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	Spiel.spiel_neu.connect(leere)
	frische_auf()


func leere() -> void:
	_neues.clear()


func melde(kopf: String, ton: Color = Werte.GUT, hin: Callable = Callable(), text: String = "", symbol: String = "", mehr: Array = []) -> void:
	_neues = _neues.filter(func(e: Dictionary) -> bool: return e.kopf != kopf)
	_nr += 1
	_neues.push_front({schluessel = "neu%d" % _nr, symbol = symbol if symbol else "achtung" if ton == Werte.ROT else "haken" if ton == Werte.GUT else "info", ton = ton, kopf = kopf, text = text, hin = hin, mehr = mehr, alter = 0.0})
	while _neues.size() > 12:
		_neues.pop_back()


## Was gerade schieflaeuft, das Schlimmste zuerst.
func probleme() -> Array:
	return _probleme


# ---------- Probleme ----------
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
	_probleme = l


func _last(id: int) -> String:
	var x := Spiel.leitung(id)
	return Texte.t("problem.last", [Texte.zahl(Spiel.spitze_linie(x)), Texte.mw_rund(Spiel.kapazitaet(x))])


func _volle_leitung(id: int, folge: String, ton: Color) -> Dictionary:
	var x := Spiel.leitung(id)
	var e := {schluessel = "voll:%d" % id, symbol = "mast", ton = ton, kopf = Texte.t("problem.voll"), text = Merkzettel.name_linie(x) + (", " + folge if folge else ""), mehr = [[Texte.t("problem.spitze"), _last(id)]], hin = func() -> void: bed.zeige("linie", id)}
	var q := Spiel.plane(x.a, x.b, int(x.v))
	if ton == Werte.ROT and int(q.get("v", -1)) == int(x.v) and int(q.get("n", 9)) < 2:
		var g: String = q.e
		e.loesung = [Texte.t("knopf.mit_preis", [Texte.t("knopf.zweite"), Texte.geld(q.c)]) if g.is_empty() else Texte.grund(g), func() -> void: bed.verbinde(x.a, x.b, int(x.v)), g.is_empty()]
	return e


# ---------- Anzeige ----------
func _liste() -> Array:
	var l: Array = _probleme + _neues
	var platz := maxi(SICHTBAR, int((size.y - 320.0) / (Lasche.HOCH + LUFT)))
	if l.size() <= SICHTBAR:
		_alle = false
	elif _alle:
		if l.size() > platz - 1:
			l = l.slice(0, platz - 1)
		l.append({schluessel = "mehr", symbol = "runter", ton = Werte.TEXT, kopf = Texte.t("meldung.weniger"), auf = false})
	else:
		var mehr := l.size() - SICHTBAR + 1
		l = l.slice(0, SICHTBAR - 1)
		l.append({schluessel = "mehr", symbol = "plus", ton = Werte.TEXT, kopf = Texte.t("problem.weitere", [mehr])})
	return l


func _process(dt: float) -> void:
	for e: Dictionary in _neues:
		## Unter der Maus und aufgeklappt bleibt eine Meldung stehen.
		var u: Lasche = _laschen.get(e.schluessel)
		if e.schluessel != _wahl and (u == null or not u.get_global_rect().has_point(get_global_mouse_position())):
			e.alter += dt
	_neues = _neues.filter(func(e: Dictionary) -> bool: return e.alter < DAUER)
	var liste := _liste()
	var soll := {}
	for i in liste.size():
		soll[liste[i].schluessel] = i
	for k: String in _laschen.keys():
		if not soll.has(k):
			var alt: Lasche = _laschen[k]
			_laschen.erase(k)
			alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var w := alt.create_tween()
			w.tween_property(alt, "position:x", size.x + 20.0, Werte.LANG if Stil.bewegt else 0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			w.tween_callback(alt.queue_free)
	if schmal or _wahl and not soll.has(_wahl):
		_wahl = ""
	var k := Stil.weich(dt, 0.075)
	var y := size.y - UNTEN
	for i in range(liste.size() - 1, -1, -1):
		var e: Dictionary = liste[i]
		var s: String = e.schluessel
		var l: Lasche = _laschen.get(s)
		var neu := l == null
		if neu:
			l = Lasche.new()
			l.geklickt.connect(_klick.bind(s))
			add_child(l)
			_laschen[s] = l
			l.set_meta("ein", 1.0)
		var muster := str([e.symbol, e.ton, e.kopf, e.get("text", ""), (e.get("loesung", [""]) as Array)[0], (e.get("loesung", [0, 0, true]) as Array)[2], e.get("mehr", [])])
		if l.get_meta("muster", "") != muster:
			l.set_meta("muster", muster)
			l.setze(e)
		l.auf = s == _wahl
		l.schmal = schmal
		l.lauf(1.0 if neu else k)
		var ein: float = l.get_meta("ein")
		ein = lerpf(ein, 0.0, k) if ein > 0.003 else 0.0
		l.set_meta("ein", ein)
		y -= l.hoch
		var ziel := Vector2(size.x - l.breit + ein * (l.breit + 24.0), y)
		l.position = Vector2(ziel.x, ziel.y if neu else lerpf(l.position.y, ziel.y, k) if absf(l.position.y - ziel.y) > 0.4 else ziel.y)
		y -= LUFT


func _klick(s: String) -> void:
	if s == "mehr":
		_alle = not _alle
		return
	_wahl = "" if s == _wahl or schmal else s
	if schmal:
		for e: Dictionary in _liste():
			if e.schluessel == s and (e.get("hin", Callable()) as Callable).is_valid():
				(e.hin as Callable).call()


func flaeche() -> Rect2:
	var r := Rect2(size.x, size.y - UNTEN, 0, 0)
	for k: String in _laschen:
		r = r.merge(_laschen[k].get_global_rect())
	return r
