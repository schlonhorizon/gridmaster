extends Node
## Die einzige Stelle, die mit den Regeln spricht. Haelt Spielstand, Tagesrechnung und Uhr.

const R := preload("res://regeln/regeln.gd")

## Orte, Leitungen oder Felder haben sich geaendert.
signal stand_neu
## Tagesrechnung und Ausblick sind frisch.
signal rechnung_neu

var karte_id := "buchtal"
var s: Dictionary = {}
var d: Dictionary = {}
var o: Dictionary = {}
var arten: Dictionary = {}
var zeit := 7.0
var tempo := 0


## Karte laden, ohne schon einen Spielstand zu haben.
func bereite_vor() -> void:
	R.lade_karte(karte_id)
	arten = R.arten()


func setze_stand(neu: Dictionary) -> void:
	s = neu
	zeit = float(s.get("h", 7.0))
	d = R.heute(s)
	o = R.ausblick(s)
	_merke_linien()
	stand_neu.emit()
	rechnung_neu.emit()


func felder() -> Dictionary:
	return R.karte().felder


func gehoert(feld: String) -> bool:
	return not s.is_empty() and (s.own as Array).has(feld)


func nachbarn(a: String, b: String) -> bool:
	var f := felder()
	return Vector2(f[a].x - f[b].x, f[a].z - f[b].z).length() < float(R.karte().R) * 2.0


func am_rand(feld: String) -> bool:
	for e: String in s.own:
		if nachbarn(e, feld):
			return not gehoert(feld)
	return false


func art(ort: Dictionary) -> Dictionary:
	return arten[ort.k]


func jahreszeit() -> int:
	@warning_ignore("integer_division")
	return (int(s.m) % 12) / 3 if not s.is_empty() else 0


## Wert einer 24-Stunden-Reihe zur Uhrzeit, weich zwischen den Stunden.
func zur_zeit(reihe: Array, t: float = -1.0) -> float:
	var x := clampf((zeit if t < 0.0 else t) - 0.5, 0.0, 23.0)
	var i := int(x)
	return lerpf(reihe[i], reihe[mini(23, i + 1)], x - i)


# ---------- Fragen an die Tagesrechnung ----------
var _linie_nr: Dictionary = {}


func _merke_linien() -> void:
	_linie_nr.clear()
	for i in (s.lines as Array).size():
		_linie_nr[int(s.lines[i].id)] = i


func reihe_linie(id: int) -> Array:
	var i: int = _linie_nr.get(id, -1)
	return d.line[i] if i >= 0 and i < (d.line as Array).size() else []


func fluss(l: Dictionary) -> float:
	var r := reihe_linie(int(l.id))
	return 0.0 if r.is_empty() or l.st != "ok" or liegt(l) else zur_zeit(r)


func kapazitaet(l: Dictionary) -> float:
	return [8.0, 40.0, 160.0][int(l.v)]


## Umgestuerzt, auch wenn der Sturm gerade erst zugeschlagen hat.
func liegt(l: Dictionary) -> bool:
	if l.st == "aus":
		return true
	return s.get("hit") != null and zeit >= float(s.hit.h) - 0.5 and _in(s.hit.ids, int(l.id))


func _in(ids: Array, id: int) -> bool:
	for i: Variant in ids:
		if int(i) == id:
			return true
	return false


## Anteil des Bedarfs, der gerade ankommt. 0, wenn nicht am Netz.
func versorgung(id: String) -> float:
	var q: Variant = d.cust.get(id)
	if q == null or not s.sites.has(id) or not s.sites[id].get("on", 0):
		return 0.0
	return clampf(zur_zeit(q.s) / maxf(0.01, zur_zeit(q.l)), 0.0, 1.0)


func leistung(id: String) -> float:
	var g: Variant = d.gen.get(id)
	return 0.0 if g == null else zur_zeit(g)


func wind_jetzt() -> float:
	return clampf(zur_zeit(s.wx.wind), 0.0, 1.0)


## Wie weit eine Baustelle ist, 0 bis 1.
func baufortschritt(id: Variant) -> float:
	for i in (s.proj as Array).size():
		var p: Dictionary = s.proj[i]
		if str(p.id) == str(id):
			return clampf((float(p.of) - float(p.left) + zeit / 24.0) / float(p.of), 0.0, 1.0)
	return 0.0


func feld_bei(x: float, z: float) -> String:
	var f: Variant = R.feld_bei(x, z)
	return f if f is String else ""
