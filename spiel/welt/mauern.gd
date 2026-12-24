class_name Mauern
extends Node3D
## Stuetzmauern an steilen Bauplaetzen: oben am Hang gegen das Gelaende, unten unter der Kante des Platzes.

const FORMEN := ["terrasse_gerade_1", "terrasse_gerade_2", "terrasse_ende_1", "terrasse_ende_2"]
const HOCH := [0.72, 1.44]
## Ab diesem Hoehenunterschied zwischen Platz und Hang steht eine Mauer.
const AB := 1.45

var land: Land
var verkehr: Verkehr
var orte: Orte
var _mengen: Array[MultiMesh] = []
var _nr := -1


func _ready() -> void:
	for f: String in FORMEN:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = Modelle.netz(f)
		_mengen.append(m)
		var k := MultiMeshInstance3D.new()
		k.multimesh = m
		add_child(k)


func gleiche_ab() -> void:
	if land.nr == _nr:
		return
	_nr = land.nr
	var liste: Array = [[], [], [], []]
	for id: String in land.plaetze:
		_um_platz(land.plaetze[id], id, liste)
	for i in FORMEN.size():
		_mengen[i].instance_count = liste[i].size()
		for k in liste[i].size():
			_mengen[i].set_instance_transform(k, liste[i][k])


func _um_platz(p: Dictionary, id: String, liste: Array) -> void:
	var r: float = float(p.r) + 0.7
	var n := maxi(6, floori(TAU * r / 1.96))
	var art := PackedInt32Array()
	var hoehen := PackedFloat32Array()
	for i in n:
		var u := Vector2.from_angle(TAU * i / n)
		var q: Vector2 = p.m + u * r
		var y := land._platz_y(p, u * float(p.r))
		var weit: Vector2 = p.m + u * (r + 2.3)
		var d := land.hoehe(weit.x, weit.y) - y
		var a := 0
		if absf(d) > AB and not verkehr.belegt(Vector3(q.x, 0, q.y)) and not verkehr.belegt(Vector3(weit.x, 0, weit.y)) and not _besetzt(q, id) and minf(land.hoehe(weit.x, weit.y), y) > Land.SPIEGEL + 0.1:
			a = (2 if absf(d) > 2.0 else 1) * (1 if d > 0.0 else -1)
		art.append(a)
		hoehen.append(y)
	for i in n:
		var a := art[i]
		var links := signi(art[(i + n - 1) % n]) == signi(a)
		var rechts := signi(art[(i + 1) % n]) == signi(a)
		## Ein einzelner Klotz ist keine Mauer.
		if a == 0 or not links and not rechts:
			continue
		var w := TAU * i / n
		var u := Vector2.from_angle(w)
		var stufe := absi(a) - 1
		## +Z zeigt zur Schauseite: am Hang zum Platz hin, unter der Kante nach draussen.
		var vorn := -u if a > 0 else u
		var b := Basis(Vector3.UP, atan2(vorn.x, vorn.y))
		## +X laeuft bei der Mauer am Hang mit dem Winkel, unter der Kante dagegen.
		var ende := not rechts if a > 0 else not links
		var mitte: Vector2 = p.m + u * (r + (0.75 if a > 0 else -0.55))
		var y: float = hoehen[i] - (0.08 if a > 0 else HOCH[stufe] - 0.03)
		(liste[stufe + (2 if ende else 0)] as Array).append(Transform3D(b, Vector3(mitte.x, y, mitte.y)))


func _besetzt(q: Vector2, id: String) -> bool:
	for a: String in land.plaetze:
		if a != id and q.distance_to(land.plaetze[a].m) < float(land.plaetze[a].r) + 0.8:
			return true
	return false
