class_name Fahnen
extends Node3D
## Fahnen an den moeglichen Plaetzen offener Anfragen.

const BUCHSTABEN := ["A", "B", "C", "D", "E"]

var orte: Orte
var kamera: Spielkamera
## Platz, der gerade hervorgehoben ist: "q12:1"
var hervor := ""
var _da: Dictionary = {}


## Alle Plaetze: [{schluessel, id, platz, x, z, y, name, buchstabe}]
static func plaetze() -> Array:
	var aus: Array = []
	for q: Dictionary in Spiel.s.ask:
		for i in (q.spots as Array).size():
			var p: Dictionary = q.spots[i]
			aus.append({schluessel = "%s:%d" % [q.id, i], id = q.id, platz = i, x = float(p.x), z = float(p.z), k = q.k, name = q.n,
				buchstabe = BUCHSTABEN[i] if (q.spots as Array).size() > 1 else ""})
	return aus


func hoehe(schluessel: String) -> float:
	return (_da[schluessel] as Node3D).position.y if _da.has(schluessel) else 0.0


## Oberkante der Fahne, dort sitzt ihr Schild.
func spitze(schluessel: String) -> float:
	return hoehe(schluessel) + (5.6 * (_da[schluessel] as Node3D).scale.y if _da.has(schluessel) else 0.0)


func gleiche_ab() -> void:
	var soll := {}
	for p: Dictionary in plaetze():
		soll[p.schluessel] = p
	for k: String in _da.keys():
		if not soll.has(k):
			_da[k].queue_free()
			_da.erase(k)
	for k: String in soll:
		if _da.has(k):
			continue
		var p: Dictionary = soll[k]
		var m := Modelle.erzeuge("fahne", 1)
		for c in m.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = orte.stoff()
				(c as MeshInstance3D).set_instance_shader_parameter("glut", 0.35)
		m.position = Vector3(p.x, orte.standhoehe(p.x, p.z, Spiel.arten[p.k].r), p.z)
		add_child(m)
		_da[k] = m


func _process(dt: float) -> void:
	## Aus der Ferne groesser, damit man sie findet.
	var fern := clampf(kamera.weite / 95.0, 0.75, 2.4)
	for k: String in _da:
		var m: Node3D = _da[k]
		var gross := fern * (1.35 if k == hervor else 1.0)
		m.scale = m.scale.lerp(Vector3.ONE * gross, 1.0 - exp(-dt * 10.0))
		m.rotation.y = sin(Time.get_ticks_msec() * 0.0011 + m.position.x) * 0.25
