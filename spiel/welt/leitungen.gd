class_name Leitungen
extends Node3D
## Leitungen: Masten, durchhaengende Seile und wandernde Lichtpunkte in Flussrichtung.

const EBENE := ["20", "110", "380"]
const ABSTAND := [6.5, 11.0, 16.0]
const HANG := [0.5, 1.2, 1.9]
const DICKE := [0.055, 0.075, 0.1]
const PUNKT := [0.95, 1.3, 1.7]
const NEBEN := [1.7, 3.4, 5.2]
const TEILE := 5

var land: Land
var _da: Dictionary = {}
var _mast := ShaderMaterial.new()
var _seil := ShaderMaterial.new()
var _punkte := ShaderMaterial.new()
## Leitung unter der Maus oder ausgewaehlt
var hervor := -1


func _ready() -> void:
	_mast.shader = preload("res://welt/shader/bau_menge.gdshader")
	_seil.shader = preload("res://welt/shader/seil.gdshader")
	_punkte.shader = preload("res://welt/shader/strom.gdshader")


## Anfang und Ende am Rand der Bauwerke, eine zweite Leitung laeuft daneben.
func enden(l: Dictionary) -> Array[Vector2]:
	var a: Dictionary = Spiel.s.sites[l.a]
	var b: Dictionary = Spiel.s.sites[l.b]
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	var d := maxf(p.distance_to(q), 0.01)
	var u := (q - p) / d
	var n := Vector2(-u.y, u.x)
	var ra := minf(d * 0.4, float(Spiel.arten[a.k].r) * 0.86)
	var rb := minf(d * 0.4, float(Spiel.arten[b.k].r) * 0.86)
	var neben: Vector2 = n * (NEBEN[int(l.v)] if int(l.get("n", 0)) > 0 else 0.0)
	return [p + u * ra + neben, q - u * rb + neben]


func gleiche_ab() -> void:
	var soll := {}
	for l: Dictionary in Spiel.s.lines:
		soll[int(l.id)] = l
	for id: int in _da.keys():
		if not soll.has(id):
			_da[id].k.queue_free()
			_da.erase(id)
	for id: int in soll:
		if not _da.has(id):
			_da[id] = _baue(soll[id])


## Verlauf eines Seils in der Mitte, zum Treffen mit der Maus.
func verlauf(id: int) -> PackedVector3Array:
	return _da[id].mitte if _da.has(id) else PackedVector3Array()


func _baue(l: Dictionary) -> Dictionary:
	var v := int(l.v)
	var e := enden(l)
	var p := e[0]
	var q := e[1]
	var lang := p.distance_to(q)
	var u := (q - p) / maxf(lang, 0.01)
	var n := Vector2(-u.y, u.x)
	var drehung := Basis(Vector3.UP, atan2(-n.y, n.x))
	var felder := maxi(1, roundi(lang / ABSTAND[v]))
	var k := Node3D.new()
	add_child(k)
	var orte: Array[Transform3D] = []
	for i in felder + 1:
		var o := p.lerp(q, float(i) / felder)
		orte.append(Transform3D(drehung, Vector3(o.x, land.boden(o.x, o.y), o.y)))
	var masten := _menge("mast_" + EBENE[v], orte.slice(1, felder), k)
	_menge("portal_" + EBENE[v], [orte[0], orte[felder]], k)
	var oben := _seilpunkte("mast_" + EBENE[v])
	var tor := _seilpunkte("portal_" + EBENE[v])
	var seil := _Band.new()
	var licht := _Band.new()
	var mitte := PackedVector3Array()
	for j in oben.size():
		var weg := 0.0
		var alt := Vector3.INF
		var versatz := Orte.zufall(float(j), float(l.id))
		for i in felder:
			var ha: Vector3 = oben[j]
			var hb: Vector3 = oben[j]
			if i == 0:
				ha = tor[j]
			if i == felder - 1:
				hb = tor[j]
			var a: Vector3 = orte[i] * ha
			var b: Vector3 = orte[i + 1] * hb
			var h: float = HANG[v] * minf(1.0, a.distance_to(b) / ABSTAND[v])
			for t in TEILE + 1:
				if t == 0 and i > 0:
					continue
				var f := float(t) / TEILE
				var o := a.lerp(b, f) - Vector3(0, h * 4.0 * f * (1.0 - f), 0)
				if alt != Vector3.INF:
					var naechster := weg + alt.distance_to(o)
					seil.stueck(alt, o, weg, naechster, DICKE[v], 0.0)
					licht.stueck(alt, o, weg, naechster, PUNKT[v], versatz)
					weg = naechster
				if j == 0:
					mitte.append(o)
				alt = o
	var s := seil.knoten(_seil)
	var g := licht.knoten(_punkte)
	k.add_child(s)
	k.add_child(g)
	return {k = k, seil = s, licht = g, masten = masten, orte = orte.slice(1, felder), mitte = mitte, weg = 0.0, last = 0.0, liegt = false, farbe = Color.BLACK, sichtbar = -1}


## Die Konstante enthaelt je nach Ladeweg einfache Arrays, darum Punkt fuer Punkt.
func _seilpunkte(art: String) -> PackedVector3Array:
	var roh: Variant = Modelle.SEILPUNKTE.get(art)
	var aus := PackedVector3Array()
	for q: Vector3 in roh:
		aus.append(q)
	return aus


func _menge(art: String, orte: Array, k: Node3D) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = Modelle.netz(art)
	m.instance_count = orte.size()
	for i in orte.size():
		m.set_instance_transform(i, orte[i])
		m.set_instance_custom_data(i, Color(0, 0.5, 0, 0))
	var g := MultiMeshInstance3D.new()
	g.multimesh = m
	g.material_override = _mast
	k.add_child(g)
	return m


func _process(dt: float) -> void:
	if Spiel.s.is_empty():
		return
	var ruhe := Color("#4a5560")
	for l: Dictionary in Spiel.s.lines:
		var e: Dictionary = _da.get(int(l.id), {})
		if e.is_empty():
			continue
		var bau: bool = l.st == "bau"
		var liegt := Spiel.liegt(l)
		var f := 0.0 if bau or liegt else Spiel.fluss(l)
		var u := absf(f) / Spiel.kapazitaet(l)
		e.last = lerpf(e.last, u, 1.0 - exp(-dt * 5.0))
		e.weg = fposmod(e.weg + signf(f) * dt * (2.0 + 7.0 * sqrt(u)) * (1.0 if Spiel.tempo > 0 else 0.5), 7.0)
		(e.seil as MeshInstance3D).visible = not bau and not liegt
		(e.licht as MeshInstance3D).visible = u > 0.004
		var c := ruhe
		if e.last > 0.8:
			c = Color("#e8391f") if e.last > 0.97 else Color("#f08a2c")
		if hervor == int(l.id):
			c = Color.WHITE
		if c != e.farbe:
			e.farbe = c
			(e.seil as MeshInstance3D).set_instance_shader_parameter("farbe", c)
			(e.licht as MeshInstance3D).set_instance_shader_parameter("farbe", Color("#ff5a3a") if e.last > 0.97 else Color("#ffc13d"))
		(e.licht as MeshInstance3D).set_instance_shader_parameter("weg", e.weg)
		(e.licht as MeshInstance3D).set_instance_shader_parameter("groesse", clampf(0.45 + 0.55 * sqrt(e.last), 0.0, 1.0))
		_stelle_masten(e, l, bau, liegt)


func _stelle_masten(e: Dictionary, l: Dictionary, bau: bool, liegt: bool) -> void:
	var m: MultiMesh = e.masten
	var zahl := m.instance_count
	if bau:
		zahl = roundi(m.instance_count * Spiel.baufortschritt(int(l.id)))
	if zahl != e.sichtbar:
		e.sichtbar = zahl
		m.visible_instance_count = zahl
	if liegt == e.liegt:
		return
	e.liegt = liegt
	for i in m.instance_count:
		var t: Transform3D = e.orte[i]
		if liegt:
			var kipp := (1.0 if i % 2 else -1.0) * (1.2 + Orte.zufall(float(i), float(l.id)) * 0.25)
			t.basis = t.basis * Basis(Vector3.RIGHT, kipp)
		m.set_instance_transform(i, t)


## Flaches Band, das der Shader zur Kamera dreht.
class _Band:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func stueck(a: Vector3, b: Vector3, wa: float, wb: float, breite: float, versatz: float) -> void:
		var r := (b - a).normalized()
		p.append_array([a, a, b, a, b, b])
		n.append_array([r, r, r, r, r, r])
		uv.append_array([Vector2(-1, wa), Vector2(1, wa), Vector2(1, wb), Vector2(-1, wa), Vector2(1, wb), Vector2(-1, wb)])
		for i in 6:
			uv2.append(Vector2(breite, versatz))

	func knoten(stoff: Material) -> MeshInstance3D:
		var f := []
		f.resize(Mesh.ARRAY_MAX)
		f[Mesh.ARRAY_VERTEX] = p
		f[Mesh.ARRAY_NORMAL] = n
		f[Mesh.ARRAY_TEX_UV] = uv
		f[Mesh.ARRAY_TEX_UV2] = uv2
		var netz := ArrayMesh.new()
		netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
		var m := MeshInstance3D.new()
		m.mesh = netz
		m.material_override = stoff
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return m
