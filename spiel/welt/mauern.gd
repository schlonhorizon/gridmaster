class_name Mauern
extends Node3D
## Stuetzmauern an steilen Bauplaetzen: ein kurzer Bogen dort, wo der Hang am steilsten ist.

const FORMEN := ["terrasse_gerade_1", "terrasse_gerade_2", "terrasse_ende_1", "terrasse_ende_2"]
## Ab diesem Hoehenunterschied zwischen Platz und Hang steht eine Mauer.
const AB := 1.45
## Kuerzer ist es nur ein Klotz, laenger als dieser Anteil des Umfangs wird es ein Ring.
const KURZ := 3
const ANTEIL := 0.22

var land: Land
var verkehr: Verkehr
var orte: Orte
var _mengen: Array[MultiMesh] = []
var _nr := -1


func _ready() -> void:
	var stoff := ShaderMaterial.new()
	stoff.shader = preload("res://welt/shader/mauer.gdshader")
	for f: String in FORMEN:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = Modelle.netz(f)
		_mengen.append(m)
		var k := MultiMeshInstance3D.new()
		k.multimesh = m
		k.material_override = stoff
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
			_mengen[i].set_instance_transform(k, liste[i][k][0])
			_mengen[i].set_instance_custom_data(k, liste[i][k][1])


## Eine Mauer steht nur oben am Hang. Unter der Kante laeuft der Boden weich aus.
func _um_platz(p: Dictionary, id: String, liste: Array) -> void:
	var r: float = float(p.r) + 0.7
	var n := maxi(6, floori(TAU * r / 1.96))
	var steil := PackedFloat32Array()
	for i in n:
		var u := Vector2.from_angle(TAU * i / n)
		var q: Vector2 = p.m + u * r
		var weit: Vector2 = p.m + u * (r + 2.3)
		var d := land.hoehe(weit.x, weit.y) - _platz(p, i, n)
		var frei := d > AB and not verkehr.belegt(Vector3(q.x, 0, q.y)) and not verkehr.belegt(Vector3(weit.x, 0, weit.y)) and not _besetzt(q, id)
		steil.append(d if frei else 0.0)
	var bogen := _bogen(steil, maxi(KURZ, floori(n * ANTEIL)))
	for a in bogen.y:
		var i := (bogen.x + a) % n
		var u := Vector2.from_angle(TAU * i / n)
		var stufe := 1 if steil[i] > 2.0 else 0
		## +Z zeigt zur Schauseite, also zum Platz. +X laeuft mit dem Winkel, das Ende faellt dorthin ab.
		var b := Basis(Vector3.UP, atan2(-u.x, -u.y))
		var mitte: Vector2 = p.m + u * (r + 0.75)
		var hinten: Vector2 = p.m + u * (r + 1.2)
		(liste[stufe + (2 if a == bogen.y - 1 else 0)] as Array).append([Transform3D(b, Vector3(mitte.x, _platz(p, i, n) - 0.08, mitte.y)), land.farbe_bei(hinten.x, hinten.y)])


func _platz(p: Dictionary, i: int, n: int) -> float:
	return land._platz_y(p, Vector2.from_angle(TAU * i / n) * float(p.r))


## Das steilste zusammenhaengende Stueck: Anfang und Laenge, hoechstens so viele Abschnitte. Laenge 0, wenn keines lang genug ist.
static func _bogen(steil: PackedFloat32Array, laengstens: int) -> Vector2i:
	var n := steil.size()
	var best := Vector2i.ZERO
	var wert := 0.0
	for i in n:
		var summe := 0.0
		for a in laengstens:
			if steil[(i + a) % n] <= 0.0:
				break
			summe += steil[(i + a) % n]
			if a + 1 >= KURZ and summe > wert:
				wert = summe
				best = Vector2i(i, a + 1)
	return best


func _besetzt(q: Vector2, id: String) -> bool:
	for a: String in land.plaetze:
		if a != id and q.distance_to(land.plaetze[a].m) < float(land.plaetze[a].r) + 0.8:
			return true
	return false
