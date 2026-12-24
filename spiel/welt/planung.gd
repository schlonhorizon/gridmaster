class_name Planung
extends RefCounted
## Planungsmodus: Neues sammeln und Altes zum Abriss vormerken, erst zusammen ansehen, dann bauen.
## Der Plan liegt im Spielstand: s.plan = {bau: [{a, b, v, sys, kabel} oder {k, x, z, id}], abriss: [Leitung]}.
## Geplante Bauwerke heissen "plan:1" und so weiter, damit Leitungen schon dorthin fuehren koennen.

signal neu

const VOR := "plan:"

var an := false:
	set(v):
		if v != an:
			an = v
			_geaendert()
## Siehe Regeln6.plan_vorschau, leer solange gerechnet wird
var vorschau: Dictionary = {}
## Kosten und Dauer je Eintrag, in der Reihenfolge von bau
var _nr := 0
var _orte: Dictionary = {}


static func ist(id: Variant) -> bool:
	return id is String and (id as String).begins_with(VOR)


func plan() -> Dictionary:
	if not Spiel.s.has("plan") or not Spiel.s.plan is Dictionary or not Spiel.s.plan.has("bau"):
		Spiel.s.plan = {bau = [], abriss = []}
	return Spiel.s.plan


func leer() -> bool:
	return (plan().bau as Array).is_empty() and (plan().abriss as Array).is_empty()


## Geplante Bauwerke wie Orte im Spielstand
func orte() -> Dictionary:
	return _orte


func ort(id: String) -> Dictionary:
	return _orte.get(id, {})


## Spielstand, in dem die geplanten Bauwerke schon stehen
func stand() -> Dictionary:
	if _orte.is_empty() or not an:
		return Spiel.s
	var t := Spiel.s.duplicate()
	t.sites = (Spiel.s.sites as Dictionary).duplicate()
	t.sites.merge(_orte)
	return t


## Beim Planen darf das Geld noch fehlen.
func ohne_geld(grund: String) -> String:
	return "" if an and grund.get_slice("|", 0) == "grund.kein_geld" else grund


## Gibt die Nummer des geplanten Bauwerks, leer wenn es dort nicht geht
func bauwerk(k: String, x: float, z: float) -> String:
	if not Spiel.R.darf_bauen(stand(), k, x, z).is_empty():
		return ""
	var n := 1
	for e: Dictionary in plan().bau:
		if e.has("k"):
			n = maxi(n, int(str(e.id).trim_prefix(VOR)) + 1)
	var id := VOR + str(n)
	plan().bau.append({k = k, x = x, z = z, id = id})
	_geaendert()
	return id


## Leer, wenn es geklappt hat, sonst der Grund
func leitung(a: String, b: String, wunsch: int, wie: int) -> String:
	var p := Spiel.plane(a, b, wunsch, wie)
	var g := ohne_geld(str(p.get("e", "")))
	if g:
		return g
	for e: Dictionary in plan().bau:
		if e.has("a") and (e.a == a and e.b == b or e.a == b and e.b == a) and int(e.v) == int(p.v):
			return "grund.max_leitungen"
	plan().bau.append({a = a, b = b, v = int(p.v)}.merged(Regeln6.als_werte(wie)))
	_geaendert()
	return ""


## Leitung zum Abriss vormerken oder doch behalten
func merke_abriss(id: int) -> void:
	var l: Array = plan().abriss
	for i in l.size():
		if int(l[i]) == id:
			l.remove_at(i)
			_geaendert()
			return
	l.append(id)
	_geaendert()


func abriss() -> Dictionary:
	var aus := {}
	for i: Variant in plan().abriss:
		aus[int(i)] = true
	return aus


## Einen Eintrag streichen, bei einem Bauwerk auch die Leitungen dorthin
func streiche(e: Dictionary) -> void:
	plan().bau.erase(e)
	if e.has("k"):
		plan().bau = (plan().bau as Array).filter(func(x: Dictionary) -> bool: return x.get("a", "") != e.id and x.get("b", "") != e.id)
	_geaendert()


func eintrag_von(id: String) -> Dictionary:
	for e: Dictionary in plan().bau:
		if e.get("id", "") == id:
			return e
	return {}


func verwirf() -> void:
	Regeln6.plan_verwirf(Spiel.s)
	_geaendert()


## Alles bauen. Leer, wenn es geklappt hat
func starte() -> String:
	var g := Regeln6.plan_starte(Spiel.s)
	an = false
	Spiel._geaendert()
	return g


## Nach einem neuen Monat kann etwas im Plan nicht mehr stimmen, zum Beispiel eine abgerissene Leitung.
func pruefe() -> void:
	var da := {}
	for l: Dictionary in Spiel.s.lines:
		da[int(l.id)] = true
	plan().abriss = (plan().abriss as Array).filter(func(i: Variant) -> bool: return da.has(int(i)))
	plan().bau = (plan().bau as Array).filter(func(e: Dictionary) -> bool:
		return e.has("k") or (ist(e.a) or Spiel.s.sites.has(e.a)) and (ist(e.b) or Spiel.s.sites.has(e.b)))
	_geaendert()


func _geaendert() -> void:
	_orte.clear()
	for e: Dictionary in plan().bau:
		if e.has("k"):
			_orte[e.id] = {id = e.id, k = e.k, x = float(e.x), z = float(e.z), f = Spiel.feld_bei(float(e.x), float(e.z)), n = Texte.t("art." + e.k), st = "bau"}
	_nr += 1
	vorschau = {}
	neu.emit()
	if an and not leer():
		var kopie := Spiel.s.duplicate(true)
		var nr := _nr
		Spiel._auftraege.append(WorkerThreadPool.add_task(func() -> void:
			_fertig.call_deferred(Regeln6.plan_vorschau(kopie), nr)))


func _fertig(e: Dictionary, nr: int) -> void:
	if nr == _nr:
		vorschau = e
		neu.emit()
