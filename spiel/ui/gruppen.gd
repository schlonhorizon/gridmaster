class_name Gruppen
extends RefCounted
## Teilt Orte in jeder Liste gleich ein: nach Gebiet, nach Art oder in eigene Gruppen.

const ARTEN: Array[String] = ["feld", "art", "eigen"]
const OHNE := "ohne"
const KUNDEN := ["Wohnen", "Gewerbe", "Industrie"]


static func eigene() -> Array:
	return Spiel.s.get("gruppen", [])


static func eigene_mit(id: String) -> Dictionary:
	for g: Dictionary in eigene():
		if g.id == id:
			return g
	return {}


## [{k, name, orte, eigen}] in fester Reihenfolge, leere fallen weg. Ein Ort kann in mehreren eigenen Gruppen stehen.
static func teile(orte: Array, art: String) -> Array:
	var g := {}
	match art:
		"feld":
			for f: String in Spiel.felder():
				g[f] = {name = Spiel.felder()[f].n, orte = []}
		"eigen":
			for e: Dictionary in eigene():
				g[e.id] = {name = e.name, orte = [], eigen = true}
			g[OHNE] = {name = Texte.t("gruppen.ohne"), orte = []}
		_:
			for k: String in KUNDEN + Werte.FOLGE + ["n", "k"]:
				g[k] = {name = _artname(k), orte = []}
	for w: Dictionary in orte:
		for k: String in _wohin(w, art):
			if not g.has(k):
				g[k] = {name = _artname(k), orte = []}
			(g[k].orte as Array).append(w)
	var l: Array = []
	for k: String in g:
		if not (g[k].orte as Array).is_empty():
			l.append({k = k, name = g[k].name, orte = g[k].orte, eigen = g[k].get("eigen", false)})
	return l


static func _wohin(w: Dictionary, art: String) -> Array:
	if art == "feld":
		return [w.f]
	if art == "eigen":
		var l := eigene().filter(func(e: Dictionary) -> bool: return (e.orte as Array).has(w.id)).map(func(e: Dictionary) -> String: return e.id)
		return l if not l.is_empty() else [OHNE]
	var t := Spiel.art(w)
	return [t.g if t.t == "c" else t.src if t.t == "g" else "n" if t.t == "n" else "k"]


static func _artname(k: String) -> String:
	if k in KUNDEN:
		return Texte.t("gruppe." + k)
	return Texte.t("begriff.netzanschluss" if k == "n" else "leiste.umspannwerke" if k == "k" else "quelle." + k)
