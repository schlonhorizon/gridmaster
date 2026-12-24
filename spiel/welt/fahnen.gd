class_name Fahnen
extends Node3D
## Moegliche Plaetze offener Anfragen: ein heller Umriss des Gebaeudes, das kommen soll, mit einem ruhigen Ring.

const BUCHSTABEN := ["A", "B", "C", "D", "E"]
const HELL := Color("#fff0c4")
const GELB := Color("#ffc933")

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
			aus.append({schluessel = "%s:%d" % [q.id, i], id = q.id, platz = i, x = float(p.x), z = float(p.z), k = q.k, form = Groessen.form(q), name = q.n,
				buchstabe = BUCHSTABEN[i] if (q.spots as Array).size() > 1 else ""})
	return aus


func hoehe(schluessel: String) -> float:
	return (_da[schluessel].m as Node3D).position.y if _da.has(schluessel) else 0.0


## Oberkante des Gebaeudes, dort sitzt das Schild.
func spitze(schluessel: String) -> float:
	return hoehe(schluessel) + (_da[schluessel].hoch as float if _da.has(schluessel) else 0.0)


func gleiche_ab() -> void:
	var soll := {}
	for p: Dictionary in plaetze():
		soll[p.schluessel] = p
	for k: String in _da.keys():
		if not soll.has(k):
			_da[k].m.queue_free()
			_da[k].ring.queue_free()
			_da.erase(k)
	for k: String in soll:
		if not _da.has(k):
			_da[k] = _baue(soll[k])


func _baue(p: Dictionary) -> Dictionary:
	var m := Modellbilder.modell(p.form)
	if m == null:
		m = Modelle.erzeuge("bauplatz", 1)
	var hoch := 1.0
	for c in m.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			var g := c as MeshInstance3D
			g.material_override = orte.stoff()
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.set_instance_shader_parameter("faerbung", Color(HELL, 0.52))
			hoch = maxf(hoch, (g.transform * g.mesh.get_aabb()).end.y)
	var r := float(Spiel.arten[p.k].r)
	m.position = Vector3(p.x, orte.standhoehe(p.x, p.z, r, p.k) + 0.05, p.z)
	add_child(m)
	var stoff := ShaderMaterial.new()
	stoff.shader = preload("res://welt/shader/marke_tief.gdshader")
	var ring := MeshInstance3D.new()
	ring.mesh = _ring(r + 0.7)
	ring.position = m.position + Vector3(0, 0.12, 0)
	ring.material_override = stoff
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return {m = m, ring = ring, stoff = stoff, hoch = hoch, hell = 0.0}


## Flacher Ring auf Hoehe des Sockels, damit er auch am Hang rund bleibt.
static func _ring(r: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 97:
		var u := Vector2.from_angle(TAU * i / 96.0)
		for seite: float in [-1.0, 1.0]:
			st.set_uv(Vector2(seite, 0))
			st.add_vertex(Vector3(u.x * (r + 0.24 * seite), 0, u.y * (r + 0.24 * seite)))
	return st.commit()


func _process(dt: float) -> void:
	var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0016) if Stil.bewegt else 0.5
	for k: String in _da:
		var e: Dictionary = _da[k]
		e.hell = lerpf(e.hell, 1.0 if k == hervor else 0.0, 1.0 - exp(-dt * 10.0))
		(e.stoff as ShaderMaterial).set_shader_parameter("farbe", Color(HELL.lerp(GELB, e.hell), 0.6 + 0.35 * e.hell))
		for c in (e.m as Node3D).get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).set_instance_shader_parameter("glut", 0.06 + 0.08 * puls + 0.14 * e.hell)
