extends RefCounted
## Nur Ressourcen im Speicher halten. Knoten und schaltbare Materialien
## gehören immer genau einer Instanz.

const B := preload("res://modelle/baukasten.gd")

class Teil:
	var name: String
	var mesh: Mesh
	var ort: Vector3
	var winkel: float

var rumpf: Mesh
var rauch := PackedVector3Array()
var teile: Array[Teil] = []


func teil(name: String, mesh: Mesh, ort: Vector3, winkel: float = 0.0) -> void:
	var neu := Teil.new()
	neu.name = name
	neu.mesh = mesh
	neu.ort = ort
	neu.winkel = winkel
	teile.append(neu)


func instanz(art: String) -> Node3D:
	var bewegt: bool = art in ["bagger", "tagebau", "bergwerk", "gasfeld", "bohrinsel", "kohlehafen"]
	var wurzel: Node3D = preload("res://modelle/antrieb.gd").new() if bewegt else Node3D.new()
	wurzel.name = art
	var koerper := MeshInstance3D.new()
	koerper.name = "Koerper"
	koerper.mesh = rumpf
	wurzel.add_child(koerper)
	for t: Teil in teile:
		var teilknoten := MeshInstance3D.new()
		teilknoten.name = t.name
		teilknoten.mesh = t.mesh
		teilknoten.position = t.ort
		teilknoten.rotation.z = t.winkel
		if t.name.begins_with("Licht") or t.name.begins_with("Ladung"):
			teilknoten.material_override = B.material().duplicate()
		wurzel.add_child(teilknoten)
	for i: int in rauch.size():
		var marker := Marker3D.new()
		marker.name = "Rauch%d" % (i + 1)
		marker.position = rauch[i]
		wurzel.add_child(marker)
	return wurzel
