extends Node
## Die einzige Stelle, die mit den Regeln spricht. Haelt Spielstand, Tagesrechnung und Uhr.

const R := preload("res://welt/regeln_ersatz.gd")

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
