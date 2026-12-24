class_name Regeln6
extends RefCounted
## Bruecke zu den Regeln aus Runde 6. Gibt es eine Funktion dort schon, gilt sie. Sonst steht hier eine einfache Uebergangsloesung.

## Leitungsarten: Einzelleitung, zwei Stromkreise auf einem Mast, Erdkabel
const EINFACH := 1
const DOPPELT := 2
const KABEL := 3

static var _da: Dictionary = {}


## Gibt es die Funktion in den Regeln, mit mindestens so vielen Werten?
static func kann(name_: String, werte: int = 0) -> bool:
	if _da.is_empty():
		for m: Dictionary in (Spiel.R as GDScript).get_script_method_list():
			_da[m.name] = (m.args as Array).size()
	return _da.has(name_) and int(_da[name_]) >= werte


static func wie_von(l: Dictionary) -> int:
	return KABEL if l.get("kabel", 0) else DOPPELT if int(l.get("sys", 1)) == 2 else EINFACH


static func als_werte(wie: int) -> Dictionary:
	return {sys = 2 if wie == DOPPELT else 1, kabel = 1 if wie == KABEL else 0}


## Welche Leitungsarten man bei dieser Spannung waehlen kann. v = -1: Spannung noch offen
static func leitungsarten(v: int) -> Array[int]:
	var aus: Array[int] = [EINFACH]
	if kann("plane_leitung", 5) and Spiel.r2():
		if Ideen.an("doppel_stromkreis"):
			aus.append(DOPPELT)
		if Ideen.an("erdkabel") and v <= 0:
			aus.append(KABEL)
	return aus


static func plane_leitung(s: Dictionary, a: String, b: String, wunsch: int, wie: int) -> Dictionary:
	if wie == EINFACH or not kann("plane_leitung", 5):
		return Spiel.R.plane_leitung(s, a, b, wunsch)
	return (Spiel.R as GDScript).call("plane_leitung", s, a, b, 0 if wie == KABEL else wunsch, als_werte(wie))


static func baue_leitung(s: Dictionary, a: String, b: String, wunsch: int, wie: int) -> Dictionary:
	if wie == EINFACH or not kann("baue_leitung", 5):
		return Spiel.R.baue_leitung(s, a, b, wunsch)
	return (Spiel.R as GDScript).call("baue_leitung", s, a, b, 0 if wie == KABEL else wunsch, als_werte(wie))


## Vorschlaege fuer eine volle Leitung: [{art, text, kosten, nachher, a, b}]
static func entlastung(s: Dictionary, l: Dictionary) -> Array:
	return (Spiel.R as GDScript).call("entlastung", s, l) if kann("entlastung") and Ideen.an("entlastung") else []


# ---------- Planungsmodus ----------
## {kosten, monate, reserve: [vorher, nachher], grund}. Darf in einem anderen Faden laufen.
static func plan_vorschau(s: Dictionary) -> Dictionary:
	if kann("plan_vorschau"):
		return (Spiel.R as GDScript).call("plan_vorschau", s)
	var t := s.duplicate(true)
	t.cash = 1e9
	var alt := (t.proj as Array).size()
	var grund := _setze_um(t)
	var kosten := 1e9 - float(t.cash)
	var monate := _dauer(t, alt)
	## Fuer die Reserve steht alles schon.
	for i in range(alt, (t.proj as Array).size()):
		var p: Dictionary = t.proj[i]
		if p.t == "site":
			t.sites[p.id].st = "ok"
		for l: Dictionary in t.lines:
			if p.t == "line" and int(l.id) == int(p.id):
				l.st = "ok"
	t.proj = (t.proj as Array).slice(0, alt)
	if grund.is_empty():
		grund = RegelnBauen.darf_zahlen(s, kosten)
	return {kosten = kosten, monate = monate, reserve = [float(Spiel.R.reserve(s).reserve), float(Spiel.R.reserve(t).reserve)], grund = grund}


static func plan_starte(s: Dictionary) -> String:
	if kann("plan_starte"):
		return (Spiel.R as GDScript).call("plan_starte", s)
	var g := _setze_um(s)
	plan_verwirf(s)
	return g


static func plan_verwirf(s: Dictionary) -> void:
	if kann("plan_verwirf"):
		(Spiel.R as GDScript).call("plan_verwirf", s)
	s.plan = {bau = [], abriss = []}


## Erst die Bauwerke, dann der Abriss, dann die Leitungen. Gibt den ersten Grund, warum etwas nicht ging.
static func _setze_um(s: Dictionary) -> String:
	var plan: Dictionary = (s.plan as Dictionary).duplicate(true)
	var name_ := {}
	var grund := ""
	for e: Dictionary in plan.bau:
		if e.has("k"):
			var n: Dictionary = Spiel.R.baue(s, e.k, float(e.x), float(e.z))
			if n.is_empty():
				grund = grund if grund else str(Spiel.R.darf_bauen(s, e.k, float(e.x), float(e.z)))
			else:
				name_[e.id] = n.id
	for id: Variant in plan.abriss:
		for l: Dictionary in s.lines:
			if int(l.id) == int(id):
				Spiel.R.reisse_ab(s, l)
				break
	for e: Dictionary in plan.bau:
		if e.has("a"):
			var a: String = name_.get(e.a, e.a)
			var b: String = name_.get(e.b, e.b)
			var wie := wie_von(e)
			if baue_leitung(s, a, b, int(e.v), wie).is_empty():
				grund = grund if grund else str(plane_leitung(s, a, b, int(e.v), wie).get("e", ""))
	return grund


## Monate, bis der letzte Auftrag ab Stelle alt fertig ist
static func _dauer(s: Dictionary, alt: int) -> int:
	var rest: Array = (s.proj as Array).map(func(p: Dictionary) -> int: return int(p.left))
	var trupps := maxi(1, int(Spiel.R.bautrupps(s)))
	var neu: Array = range(rest.size()).map(func(i: int) -> bool: return i >= alt)
	var m := 0
	while neu.has(true) and m < 600:
		m += 1
		for i in mini(trupps, rest.size()):
			rest[i] -= 1
		for i in range(rest.size() - 1, -1, -1):
			if rest[i] <= 0:
				rest.remove_at(i)
				neu.remove_at(i)
	return m
