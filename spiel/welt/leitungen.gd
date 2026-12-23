class_name Leitungen
extends Node3D
## Leitungen: Masten, durchhaengende Seile und wandernde Lichtpunkte in Flussrichtung.

const EBENE := ["20", "110", "380"]
## So heissen die umgefallenen Masten bei den Modellen
const LIEGT := ["mv", "hv", "ehv"]
const ABSTAND := [6.5, 11.0, 16.0]
const HANG := [0.5, 1.2, 1.9]
const DICKE := [0.055, 0.075, 0.1]
const PUNKT := [0.95, 1.3, 1.7]
const TEILE := 5

var land: Land
var trassen := Trassen.new()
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


func gleiche_ab() -> void:
	trassen.plane()
	var soll := {}
	for l: Dictionary in Spiel.s.lines:
		soll[int(l.id)] = l
	for id: int in _da.keys():
		if not soll.has(id):
			_da[id].k.queue_free()
			_da.erase(id)
	for id: int in soll:
		## Waechst ein Dorf oder kommt eine Leitung dazu, ruecken die Portale.
		if _da.has(id) and _da[id].strecke != trassen.weg(id):
			_da[id].k.queue_free()
			_da.erase(id)
		if not _da.has(id):
			_da[id] = _baue(soll[id])


## Verlauf eines Seils in der Mitte, zum Treffen mit der Maus.
func verlauf(id: int) -> PackedVector3Array:
	return _da[id].mitte if _da.has(id) else PackedVector3Array()


func _baue(l: Dictionary) -> Dictionary:
	var v := int(l.v)
	var strecke := trassen.weg(int(l.id))
	var k := Node3D.new()
	add_child(k)
	var orte := _maste(strecke, v)
	var felder := orte.size() - 1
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
	return {k = k, strecke = strecke, v = v, lose = null, seil = s, licht = g, masten = masten, orte = orte.slice(1, felder), mitte = mitte, weg = 0.0, last = 0.0, liegt = false, farbe = Color.BLACK, sichtbar = -1}


## Portale und Masten entlang der Strecke. Am Knick steht der Mast in der Winkelhalbierenden.
func _maste(strecke: PackedVector2Array, v: int) -> Array[Transform3D]:
	var orte: Array[Transform3D] = []
	for s in strecke.size() - 1:
		var p := strecke[s]
		var q := strecke[s + 1]
		var u := (q - p).normalized()
		var felder := maxi(1, roundi(p.distance_to(q) / ABSTAND[v]))
		for i in felder + (1 if s == strecke.size() - 2 else 0):
			var r := u
			if i == 0 and s > 0:
				r = (u + (p - strecke[s - 1]).normalized()).normalized()
			var o := p.lerp(q, float(i) / felder)
			orte.append(Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.y)), Vector3(o.x, land.boden(o.x, o.y), o.y)))
	return orte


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
		if liegt and e.lose == null:
			e.lose = _wirf_um(e, int(l.id))
			e.k.add_child(e.lose)
		elif not liegt and e.lose != null:
			e.lose.queue_free()
			e.lose = null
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
	m.mesh = Modelle.netz("mast_liegt_" + LIEGT[e.v] if liegt else "mast_" + EBENE[e.v])
	for i in m.instance_count:
		var t: Transform3D = e.orte[i]
		if liegt:
			## Mal nach links, mal nach rechts der Trasse umgefallen
			t.basis = t.basis * Basis(Vector3.UP, (1.0 if i % 2 else -1.0) * (1.1 + Orte.zufall(float(i), float(l.id)) * 0.7))
		m.set_instance_transform(i, t)


## Gerissene Seile: haengen von beiden Portalen herunter und liegen dazwischen in Schlangen am Boden.
func _wirf_um(e: Dictionary, id: int) -> Node3D:
	var k := Node3D.new()
	var v: int = e.v
	var tor := _seilpunkte("portal_" + EBENE[v])
	var strecke: PackedVector2Array = e.strecke
	var lang := 0.0
	for i in strecke.size() - 1:
		lang += strecke[i].distance_to(strecke[i + 1])
	var band := _Band.new()
	var maste := _maste(strecke, v)
	for j in tor.size():
		var seite: float = tor[j].x
		var riss := lang * (0.35 + 0.3 * Orte.zufall(float(j), float(id) + 0.5))
		## Vom einen Portal bis zum Riss, vom anderen zurueck bis kurz dahinter
		for ende in 2:
			var von: Vector3 = maste[0 if ende == 0 else -1] * tor[j]
			var bis := riss - 0.5 if ende == 0 else lang - riss - 0.5
			var alt := von
			var n := maxi(5, int(bis / 0.7))
			for i in range(1, n + 1):
				var d := bis * i / n
				var p := _auf(strecke, d if ende == 0 else lang - d)
				var quer: float = seite * 0.8 + sin(d * 0.9 + j * 2.1 + ende) * 0.55 * minf(1.0, d / 3.0)
				var q: Vector2 = p[0] + Vector2(-p[1].y, p[1].x) * -quer
				var boden := land.boden(q.x, q.y) + 0.16
				var o := Vector3(q.x, lerpf(boden, von.y, pow(maxf(0.0, 1.0 - d / 2.6), 2.0)), q.y)
				band.stueck(alt, o, 0.0, 1.0, DICKE[v] * 1.9, 0.0)
				alt = o
	var s := band.knoten(_seil)
	k.add_child(s)
	s.set_instance_shader_parameter("farbe", Color("#2c343b"))
	for i in [0, -1]:
		var f := _funken(v)
		f.position = maste[i] * tor[tor.size() >> 1] - Vector3(0, 0.6, 0)
		k.add_child(f)
	var m := _auf(strecke, lang * 0.5)
	## Kurze Leitungen haben keinen Mast, der umfallen koennte. Damit man den Schaden sieht, liegt trotzdem einer da.
	if (e.masten as MultiMesh).instance_count == 0:
		_menge("mast_liegt_" + LIEGT[v], [Transform3D(Basis(Vector3.UP, atan2(-m[1].x, -m[1].y) + 0.9), Vector3(m[0].x, land.boden(m[0].x, m[0].y), m[0].y))], k)
	var q := Vector3(m[0].x, land.boden(m[0].x, m[0].y) + 0.3, m[0].y)
	var r := _qualm()
	r.position = q
	k.add_child(r)
	return k


## Punkt und Richtung nach d Einheiten auf der Strecke
static func _auf(strecke: PackedVector2Array, d: float) -> Array[Vector2]:
	for i in strecke.size() - 1:
		var l := strecke[i].distance_to(strecke[i + 1])
		if d <= l or i == strecke.size() - 2:
			return [strecke[i].lerp(strecke[i + 1], clampf(d / maxf(l, 0.01), 0.0, 1.0)), (strecke[i + 1] - strecke[i]).normalized()]
		d -= l
	return [strecke[0], Vector2.RIGHT]


## Kurze helle Funken am abgerissenen Ende
func _funken(v: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var s := ParticleProcessMaterial.new()
	s.direction = Vector3.UP
	s.spread = 75.0
	s.initial_velocity_min = 1.5
	s.initial_velocity_max = 4.0
	s.gravity = Vector3(0, -7, 0)
	s.scale_min = 0.6
	s.scale_max = 1.3
	p.process_material = s
	var m := BoxMesh.new()
	m.size = Vector3.ONE * (0.09 + v * 0.03)
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.albedo_color = Color("#ffd96a") * 1.8
	m.material = stoff
	p.draw_pass_1 = m
	p.amount = 18
	p.lifetime = 0.75
	p.explosiveness = 0.8
	p.randomness = 0.6
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	return p


func _qualm() -> GPUParticles3D:
	var p := Orte.baue_rauch(0.7)
	p.emitting = true
	p.amount = 9
	var s := p.process_material as ParticleProcessMaterial
	var g := (s.color_ramp as GradientTexture1D).gradient
	g.set_color(1, Color(0.24, 0.25, 0.27, 0.6))
	g.set_color(0, Color(0.2, 0.2, 0.22, 0.0))
	g.set_color(2, Color(0.4, 0.42, 0.45, 0.0))
	return p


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
