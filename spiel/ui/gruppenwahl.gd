class_name Gruppenwahl
extends RefCounted
## Eine eigene Gruppe wird gerade zusammengestellt, in einer Liste der Leitwarte oder auf der Karte. Beide zeigen denselben Stand.

signal neu

var an := false
## Kennung der Gruppe, die geaendert wird, "" fuer eine neue
var id := ""
var name := ""
var orte: Array[String] = []


func beginne(id_: String = "") -> void:
	var g := Gruppen.eigene_mit(id_)
	an = true
	id = id_ if not g.is_empty() else ""
	name = g.get("name", "")
	orte.assign(g.get("orte", []))
	neu.emit()


func schalte(ort: String) -> void:
	if ort in orte:
		orte.erase(ort)
	else:
		orte.append(ort)
	neu.emit()


## Alle dazu, oder alle weg, wenn schon alle dabei sind
func schalte_alle(ids: Array) -> void:
	var weg := ids.all(func(x: String) -> bool: return x in orte)
	for x: String in ids:
		orte.erase(x)
		if not weg:
			orte.append(x)
	neu.emit()


func fertig() -> void:
	if orte.is_empty():
		return
	var liste := Gruppen.eigene().duplicate(true)
	var n := name.strip_edges()
	if n.is_empty():
		n = Texte.t("gruppen.name_n", [liste.size() + 1])
	var alt := liste.filter(func(g: Dictionary) -> bool: return g.id == id and id != "")
	if alt.is_empty():
		var nr := 1
		while liste.any(func(g: Dictionary) -> bool: return g.id == "g%d" % nr):
			nr += 1
		liste.append({id = "g%d" % nr, name = n, orte = orte.duplicate()})
	else:
		alt[0].name = n
		alt[0].orte = orte.duplicate()
	an = false
	Spiel.setze_gruppen(liste)
	neu.emit()


func loesche() -> void:
	an = false
	Spiel.setze_gruppen(Gruppen.eigene().filter(func(g: Dictionary) -> bool: return g.id != id))
	neu.emit()


func brich_ab() -> void:
	if an:
		an = false
		neu.emit()
