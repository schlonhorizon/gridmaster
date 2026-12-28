class_name Begleiter
extends RefCounted
## Wie weit die Einfuehrung ist und was sie freigibt. Alles ergibt sich aus der Reihenfolge in begleiter.json.
## Im Spielstand unter `begleiter`: {weg = {id: 1} fertige Schritte, gelesen = {id: 1}, erst = {id: 1} gezeigte Hinweise,
## aus = 0 oder 1, seit = Monat, seit dem der Schritt wartet, notfall = Grund}

## Danach sperrt die Einfuehrung nichts mehr.
const FREI_AB := 6
## So viele Monate wartet ein Schritt auf etwas, das vielleicht nie kommt.
const GEDULD := 4

static var _ab: Dictionary = {}


static func stand() -> Dictionary:
	if not Spiel.s.has("begleiter"):
		## Wer laengst spielt, faengt nicht von vorn an.
		Spiel.s.begleiter = {weg = {}, gelesen = {}, erst = {}, aus = 1 if int(Spiel.s.m) >= 12 else 0, seit = int(Spiel.s.m)}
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
	s.aus = 0
	s.seit = int(Spiel.s.m)
	Spiel.stand_neu.emit()


## Nummer des Schritts, der dran ist. Kommen spaeter vorn neue dazu, faengt niemand wieder dort an.
static func nummer() -> int:
	var alle := Begleiterdatei.schritte()
	var weg: Dictionary = stand().weg
	for i in range(alle.size() - 1, -1, -1):
		if weg.has(alle[i].id):
			return i + 1
	return 0


static func fertig(id: String) -> void:
	var s := stand()
	s.weg[id] = 1
	s.seit = int(Spiel.s.m)


## Haelt die Einfuehrung noch etwas zurueck? Der letzte Schritt wartet nur noch auf Post.
static func fuehrt() -> bool:
	return not Spiel.s.is_empty() and not aus() and nummer() < Begleiterdatei.schritte().size() - 1


## Ab welchem Schritt sich etwas benutzen laesst: sobald er darauf zeigt, danach fragt oder der naechste darauf wartet.
static func _lies_ab() -> void:
	var alle := Begleiterdatei.schritte()
	var letzte := 0
	for i in alle.size():
		var e: Dictionary = alle[i]
		var ziele: Array = (e.get("seiten", []) as Array).map(func(s: Dictionary) -> String: return str(s.get("zeige", "")))
		ziele.append(str(e.get("tun", {}).get("ziel", "")))
		for z: String in ziele:
			if z.begins_with("ui:") and not _ab.has(z.substr(3)):
				_ab[z.substr(3)] = i
		for b: String in e.get("wenn", []):
			var z := Begleiterdatei.zerlege(b)
			if z[0] in ["gewaehlt", "markiert", "beauftragt", "liefert"]:
				for x: String in z[1]:
					if not _ab.has(x):
						_ab[x] = maxi(0, i - 1)
				letzte = i
	_ab["*"] = letzte


## Laesst sich ein Bereich der Leiste oder ein Bauwerk schon benutzen?
static func frei(was: Variant) -> bool:
	if not fuehrt() or int(Spiel.s.m) >= FREI_AB:
		return true
	if _ab.is_empty():
		_lies_ab()
	var n := nummer()
	if was is String and was in ["karten", "baustellen"]:
		return n >= int(_ab.get("bauen", 0))
	if was is String and _ab.has(was):
		return n >= int(_ab[was])
	return n >= int(_ab["*"])


## [[Kapitel, fertig]] in der Reihenfolge der Datei
static func kapitel() -> Array:
	var alle := Begleiterdatei.schritte()
	var n := nummer()
	var l: Array = []
	for i in alle.size():
		var k: String = Begleiterdatei.hole().kapitel.get(alle[i].kapitel, "")
		if l.is_empty() or l[-1][0] != k:
			l.append([k, true])
		l[-1][1] = i < n
	return l


## Der Grund eines Notfalls bleibt gemerkt, bis er behoben ist (siehe Problemliste).
static func merke_notfall(n: Dictionary) -> void:
	stand().notfall = str(n.ursache)
