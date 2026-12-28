class_name Begleiter
extends RefCounted
## Was der Begleiter schon gesagt hat. Ablauf und Texte stehen in begleiter.json, die Anzeige in Begleiterfenster.
## Im Spielstand unter `begleiter`:
## weg = {id: 1} fertige Schritte, gelesen = {id: 1} Schritte, deren Seiten gelesen sind, themen = {id: Monat} erklaerte Themen,
## still = {id: 1} weggelegte Aufforderungen, worte = {id: {Seite: Text}} Texte mit Zahlen, wie sie dastanden,
## einf = 1 solange die Einfuehrung laeuft, frei = 1 sobald Altdorf Strom hat, nochmal = 1 bei einer Wiederholung, aus = 0 oder 1,
## verlauf = [{id, art, durch, aus, m, sek}] fuer das Spielprotokoll: aus = Monat des Ausloesers, m = Monat der Anzeige.

## Danach geht es ohne Einfuehrung weiter, auch wenn jemand sie nie zu Ende gemacht hat.
const EINF_BIS := 18


static func stand() -> Dictionary:
	if not (Spiel.s.get("begleiter", {}) as Dictionary).has("themen"):
		## Wer laengst spielt, faengt nicht von vorn an.
		var spaet := int(Spiel.s.m) >= 12
		Spiel.s.begleiter = {weg = {}, gelesen = {}, themen = {}, still = {}, worte = {}, verlauf = [], frei = 1 if spaet else 0, einf = 0 if spaet else int(Spiel.s.get("einfuehrung", 1)), nochmal = 0, aus = 1 if spaet else 0}
	return Spiel.s.begleiter


static func aus() -> bool:
	return int(stand().aus) != 0 or not Spiel.r2()


static func schalte(an: bool) -> void:
	stand().aus = 0 if an else 1
	Spiel.stand_neu.emit()


static func von_vorn() -> void:
	var s := stand()
	s.weg = {}
	s.gelesen = {}
	s.still = {}
	s.aus = 0
	s.einf = 1
	s.nochmal = 1
	Spiel.stand_neu.emit()


## Laeuft die Einfuehrung noch?
static func fuehrt() -> bool:
	return not Spiel.s.is_empty() and not aus() and int(stand().einf) != 0


static func beende() -> void:
	var s := stand()
	s.einf = 0
	s.nochmal = 0
	Spiel.stand_neu.emit()


## Der Schritt, der dran ist. Fertige und uebersprungene fallen weg.
static func nummer() -> int:
	var alle := Begleiterdatei.schritte()
	var weg: Dictionary = stand().weg
	for i in alle.size():
		if not weg.has(alle[i].id):
			return i
	return alle.size()


static func fertig(id: String) -> void:
	stand().weg[id] = 1


static func erklaert(id: String) -> bool:
	return (stand().themen as Dictionary).has(id)


## Kommt dazu noch ein Thema? Dann braucht es kein eigenes Fenster.
static func kommt_noch(id: String) -> bool:
	return not aus() and not erklaert(id) and Begleiterdatei.themen().any(func(e: Dictionary) -> bool: return e.id == id)


## Nur bis der erste Ort Strom hat, sind die Knoepfe gesperrt.
static func frei(_was: Variant = "") -> bool:
	if not fuehrt() or int(stand().frei) != 0:
		return true
	for id: String in Spiel.d.get("cust", {}):
		if Spiel.ort(id).get("on", 0):
			stand().frei = 1
			return true
	return false


## [[Kapitel, fertig]] in der Reihenfolge der Datei
static func kapitel() -> Array:
	var weg: Dictionary = stand().weg
	var l: Array = []
	for e: Dictionary in Begleiterdatei.schritte():
		var k: String = Begleiterdatei.hole().kapitel.get(e.kapitel, "")
		if l.is_empty() or l[-1][0] != k:
			l.append([k, true])
		l[-1][1] = l[-1][1] and weg.has(e.id)
	return l


## Alles, was schon erklaert wurde, zum Nachlesen: [{name, m, seiten}]. Zuletzt Gezeigtes zuerst, die Einfuehrung am Ende.
static func nachlesen() -> Array:
	var s := stand()
	var l: Array = []
	for e: Dictionary in Begleiterdatei.themen():
		if (s.themen as Dictionary).has(e.id):
			l.append({id = e.id, name = Begleiterdatei.titel(e), m = int(s.themen[e.id]), seiten = _gesagt(e)})
	var reihe: Array = (s.verlauf as Array).map(func(x: Dictionary) -> String: return x.id)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return reihe.find(a.id) > reihe.find(b.id))
	var teile := {}
	for e: Dictionary in Begleiterdatei.schritte():
		if (s.gelesen as Dictionary).has(e.id):
			if not teile.has(e.kapitel):
				teile[e.kapitel] = []
			teile[e.kapitel].append_array(_gesagt(e))
	for k: String in teile:
		if not (teile[k] as Array).is_empty():
			l.append({id = "kapitel_" + k, name = Begleiterdatei.hole().kapitel[k], m = -1, seiten = teile[k]})
	return l


static func _gesagt(e: Dictionary) -> Array:
	var worte: Dictionary = stand().worte.get(e.id, {})
	var l: Array = []
	var seiten: Array = e.get("seiten", [])
	for i in seiten.size():
		var t: String = seiten[i].t
		if worte.has(str(i)):
			l.append(worte[str(i)])
		elif Begleiterdatei.worte(t).is_empty():
			l.append(t)
		elif Begleiterdatei.worte(t) == (["begleiter"] as Array[String]):
			l.append(t.format({begleiter = Begleiterdatei.hole().name}))
	return l


## Der Grund eines Notfalls bleibt gemerkt, bis er behoben ist (siehe Problemliste).
static func merke_notfall(n: Dictionary) -> void:
	stand().notfall = Notfallfenster.ursache(n)
