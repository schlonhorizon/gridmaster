class_name Orte
extends Node3D
## Bauwerke, Staedte und Doerfer. Haeuser stehen in MultiMeshes, alles andere sind einzelne Modelle.

const STADT := {dorf = [6.0, 2.35], kstadt = [8.4, 2.4], stadt = [11.6, 2.45], gstadt = [15.4, 2.5]}
## Um Kirche oder Rathaus bleibt so viel frei, dort ist der Platz.
const INNEN := {dorf = 3.3, kstadt = 3.9, stadt = 3.9, gstadt = 4.1}
const HOCH := {dorf = 0.0, kstadt = 1.6, stadt = 6.4, gstadt = 13.0}
const RUSS := Color("#2b2a2b")
const HAEUSER := ["haus_1", "haus_2", "haus_3", "haus_4", "haus_5", "haus_6", "stadthaus_1", "stadthaus_2", "stadthaus_3", "stadthaus_4", "hochhaus_1", "hochhaus_2", "hochhaus_3"]

var land: Land
var _da: Dictionary = {}
var _stoff := ShaderMaterial.new()
var _stoff_menge := ShaderMaterial.new()
var _sockel := ShaderMaterial.new()
var _haeuser: Array[Dictionary] = []
var _mengen: Dictionary = {}
var _strom: Dictionary = {}
var _haus_neu := true
var parks := Parkbild.new()
## Orte, in denen gerade das Licht angeht: {id: {t, von}}
var _welle: Dictionary = {}
const WELLE_DAUER := 3.2


func _ready() -> void:
	_stoff.shader = preload("res://welt/shader/bau.gdshader")
	_stoff_menge.shader = preload("res://welt/shader/bau_menge.gdshader")
	parks.orte = self
	add_child(parks)
	for art: String in HAEUSER:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = Modelle.netz(art)
		var k := MultiMeshInstance3D.new()
		k.multimesh = m
		k.material_override = _stoff_menge
		add_child(k)
		_mengen[art] = m


static func zufall(a: float, b: float) -> float:
	var v := sin(a * 127.1 + b * 311.7) * 43758.5453
	return v - floorf(v)


## Hoehe, auf der ein Bauwerk mit Radius r steht, ohne im Hang zu versinken.
func standhoehe(x: float, z: float, r: float, art: String = "") -> float:
	if Groessen.auf_see(art):
		return Land.SPIEGEL
	var y := land.boden(x, z)
	## Auch dicht an der Kante messen, sonst ragt ein kleiner Huegel durch den Sockel.
	for e: Array in [[6, 0.62], [12, 0.9]] if r > 3.0 else [[6, 0.62]]:
		for k: int in e[0]:
			var w: float = TAU * k / e[0]
			y = maxf(y, land.boden(x + cos(w) * r * e[1], z + sin(w) * r * e[1]))
	return y


func stoff() -> ShaderMaterial:
	return _stoff


func hoehe_von(id: String) -> float:
	return _da[id].k.position.y if _da.has(id) else 0.0


## Wo das Bauwerk steht. Beim Anschluss eines Parks liegt das neben der Zelle, die die Regeln nennen.
func mitte(id: String) -> Vector2:
	if _da.has(id):
		return Vector2(_da[id].k.position.x, _da[id].k.position.z)
	return Vector2(Spiel.ort(id).x, Spiel.ort(id).z)


func dreh_von(id: String) -> float:
	return (_da[id].modell as Node3D).rotation.y if _da.has(id) else 0.0


## Umspannwerke stehen so, wie ihre Leitungen es brauchen.
func drehe(id: String, w: float) -> void:
	if _da.has(id):
		(_da[id].modell as Node3D).rotation.y = w


## Punkte der wirklichen Grundflaeche in der Ebene. Bei Doerfern jedes Haus, das steht oder gleich steht.
func grundriss(id: String) -> PackedVector2Array:
	var aus := PackedVector2Array()
	if not _da.has(id):
		return aus
	var e: Dictionary = _da[id]
	var m := Vector2(e.k.position.x, e.k.position.z)
	if not e.has("riss"):
		e.riss = _umriss(e.modell)
	var dreh: float = -(e.modell as Node3D).rotation.y
	for q: Vector2 in e.riss:
		aus.append(m + q.rotated(dreh))
	if STADT.has(e.art):
		for h in _haeuser:
			if h.ort == id and h.soll:
				var w: float = roundf(h.r * 3.0) * PI * 0.5 + (h.r - 0.5) * 0.3
				var b: AABB = (_mengen[h.soll] as MultiMesh).mesh.get_aabb()
				_rand(aus, Transform2D(-w, Vector2(1.12, 1.12), 0.0, Vector2(h.pos.x, h.pos.z)), Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	return aus


## Punkte rund um ein Rechteck, dicht genug, dass kein schmaler Streifen dazwischen durchpasst
static func _rand(aus: PackedVector2Array, t: Transform2D, r: Rect2) -> void:
	for i in 5:
		var f := i / 4.0
		aus.append(t * Vector2(lerpf(r.position.x, r.end.x, f), r.position.y))
		aus.append(t * Vector2(lerpf(r.position.x, r.end.x, f), r.end.y))
		aus.append(t * Vector2(r.position.x, lerpf(r.position.y, r.end.y, f)))
		aus.append(t * Vector2(r.end.x, lerpf(r.position.y, r.end.y, f)))


## Huelle des Modells von oben, ohne Rotoren, alle halbe Einheit ein Punkt
func _umriss(m: Node3D) -> PackedVector2Array:
	var alle := PackedVector2Array()
	for c in m.get_children():
		if c is MeshInstance3D and c.name.begins_with("Koerper"):
			var g := c as MeshInstance3D
			for i in g.mesh.get_surface_count():
				for v: Vector3 in g.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var q := g.transform * v
					alle.append(Vector2(q.x, q.z))
	var huelle := Geometry2D.convex_hull(alle)
	var aus := PackedVector2Array()
	for i in huelle.size() - 1:
		var n := maxi(1, ceili(huelle[i].distance_to(huelle[i + 1]) / 0.5))
		for k in n:
			aus.append(huelle[i].lerp(huelle[i + 1], float(k) / n))
	return aus


## Je Ort ein Wert, der sich aendert, wenn dort etwas Neues steht oder waechst
func bau_stand() -> Dictionary:
	var t: Dictionary = {}
	for id: String in _da:
		t[id] = hash([_da[id].art, _da[id].k.position.x, _da[id].k.position.z, dreh_von(id)])
	for h in _haeuser:
		if h.soll:
			t[h.ort] = hash([t[h.ort], h.soll, h.pos.x])
	return t


# ---------- Abgleich mit dem Spielstand ----------
func gleiche_ab(sofort: bool = false) -> void:
	for id: String in _da.keys():
		if not Spiel.s.sites.has(id) or Spiel.s.sites[id].k != _da[id].art or Groessen.form(Spiel.s.sites[id]) != _da[id].form or _da[id].x != float(Spiel.s.sites[id].x):
			_da[id].k.queue_free()
			_da.erase(id)
			_haeuser = _haeuser.filter(func(h: Dictionary) -> bool: return h.ort != id)
			_haus_neu = true
	var daemme: Array = []
	var gruben: Array = []
	var meer: Array = []
	var trocken: Array = []
	for o: Dictionary in Spiel.s.sites.values():
		if Groessen.ist_staumauer(o.k):
			daemme.append({x = float(o.x), z = float(o.z), w = drehung(o.k, o.x, o.z), stufe = clampi(int(Spiel.arten[o.k].get("stufe", 1)) - 1, 0, 2)})
		elif o.k == "tagebau" and o.has("zellen"):
			var tief := Parkbild.sohle(o)
			for z: Dictionary in o.zellen:
				if z.st in ["ok", "leer"]:
					gruben.append({x = float(z.x), z = float(z.z), y = tief})
		elif o.k == "seepark":
			var p := Parkbild.anschluss(o)
			meer.append({x = p.x, z = p.y, r = 2.0})
			for z: Dictionary in o.zellen:
				var q := Parkbild.stelle(o, z)
				meer.append({x = q.x, z = q.y, r = 0.6})
		elif o.has("zellen"):
			for z: Dictionary in o.zellen:
				for q: Vector2 in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
					if Spiel.R.hoehe(z.x + q.x, z.z + q.y) < Land.SPIEGEL + 0.6:
						trocken.append(Vector2(z.x, z.z))
						break
		elif Groessen.auf_see(o.k):
			meer.append({x = float(o.x), z = float(o.z), r = float(Spiel.arten[o.k].r)})
	land.setze_wasserbau(daemme, gruben, meer, trocken)
	land.setze_plaetze(_plaetze())
	land.aktuell()
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if not _da.has(id):
			_da[id] = _setze(o)
			if sofort:
				_da[id].da = 0.0 if o.st == "bau" else 1.0
		elif o.has("zellen"):
			## Waechst die Flaeche, rueckt der Anschluss an ihren neuen Rand.
			var p := Parkbild.anschluss(o)
			_da[id].k.position = Vector3(p.x, _hoehe(o, p), p.y)
		_altere(_da[id], o)
		_fuelle(_da[id], o)
	_stelle_sockel()
	parks.gleiche_ab(sofort)
	_plane_haeuser(sofort)


## Neue Strassen schneiden sich in den Boden. Was daneben steht, richtet sich danach.
func boden_neu() -> void:
	_stelle_sockel()
	parks.gleiche_ab(false)


## Lager zeigen, wie voll sie sind.
func _fuelle(e: Dictionary, o: Dictionary) -> void:
	if not Brennstoff.ist_lager(o.k) or not Brennstoff.da():
		return
	var l := Brennstoff.eines(o.id)
	var stand := [snappedf(float(l.get("anteil", 0.0)), 0.02), str(l.get("roh", ""))]
	if e.get("voll") != stand:
		e.voll = stand
		Modelle.fuellstand(e.modell, stand[0], stand[1])


## Welche Flaechen der Boden eben machen muss. Auf dem Wasser, an der Staumauer und unter einem Mast keine.
func _plaetze() -> Array:
	var aus: Array = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if Groessen.auf_see(o.k) or o.k == "abzw" or Groessen.ist_staumauer(o.k) or o.k == "tagebau":
			continue
		if o.has("zellen"):
			var p := Parkbild.anschluss(o)
			aus.append({id = id, x = p.x, z = p.y, stadt = false, r = 1.9, platte = _platte_von(Groessen.station(o.k))})
			continue
		var stadt := STADT.has(o.k)
		if Groessen.KAI.has(o.k):
			var kai: Dictionary = Groessen.KAI[o.k].duplicate()
			kai.w = drehung(o.k, o.x, o.z)
			aus.append({id = id, x = float(o.x), z = float(o.z), stadt = false, nur_ab = true, r = float(Spiel.arten[o.k].r) + 1.5, kai = kai})
			continue
		aus.append({id = id, x = float(o.x), z = float(o.z), stadt = stadt, nur_ab = Groessen.am_wasser(o.k), r = float(STADT[o.k][0]) + 1.2 if stadt else float(Spiel.arten[o.k].r) + 1.5, platte = Rect2() if stadt else _platte_von(Groessen.form(o))})
	return aus


func _setze(o: Dictionary) -> Dictionary:
	var t: Dictionary = Spiel.arten[o.k]
	var k := Node3D.new()
	var wo := Parkbild.anschluss(o) if o.has("zellen") else Vector2(o.x, o.z)
	k.position = Vector3(wo.x, _hoehe(o, wo), wo.y)
	add_child(k)
	var e := {k = k, art = o.k, form = Groessen.form(o), x = float(o.x), da = 0.0, rotoren = [], lichter = [], ladung = [], rauch = [], teile = [], bau = null, stufe = 0, modell = null, alt = -1.0}
	var form := Groessen.form(o)
	if STADT.has(o.k):
		form = "kirche" if o.k == "dorf" else "wahrzeichen_" + str(o.id) if Modelle.ORTE.has("wahrzeichen_" + str(o.id)) else "rathaus"
		_lege_haeuser(o)
	if o.has("zellen"):
		form = Groessen.station(o.k)
	var m := Groessen.erzeuge(form, absi(hash(o.id)) % 100) if form else Node3D.new()
	if m == null:
		var q := MeshInstance3D.new()
		q.mesh = BoxMesh.new()
		(q.mesh as BoxMesh).size = Vector3(t.r, 2, t.r)
		m = Node3D.new()
		m.add_child(q)
	Stuetzen.ergaenze(m, form)
	k.add_child(m)
	e.modell = m
	m.rotation.y = drehung(o.k, o.x, o.z)
	_richte_ein(m, e)
	return e


## Jedes Bauwerk am Land steht auf einem Sockel, der bis in den Boden reicht. Aendert sich der Boden, waechst er mit.
func _stelle_sockel() -> void:
	for id: String in _da:
		var e: Dictionary = _da[id]
		if e.get("boden", -1) == land.nr or Groessen.auf_see(e.art) or STADT.has(e.art) or Groessen.ist_staumauer(e.art):
			continue
		e.boden = land.nr
		for c: Node in e.modell.get_children():
			if c is MeshInstance3D and c.name.begins_with("Koerper"):
				_baue_sockel(e.k, e.modell, c)


func _hoehe(o: Dictionary, wo: Vector2) -> float:
	if Groessen.ist_staumauer(o.k):
		return Land.SPIEGEL
	var y := land.platz_hoehe(o.id)
	return standhoehe(wo.x, wo.y, 1.6 if o.has("zellen") else float(Spiel.arten[o.k].r), o.k) if is_nan(y) else y


## Wie ein Bauwerk an dieser Stelle steht. Alles am Wasser dreht sich zum Wasser.
func drehung(k: String, x: float, z: float) -> float:
	if not Groessen.am_wasser(k):
		return 0.0
	if Groessen.ist_staumauer(k):
		var s: Dictionary = RegelnLand.finde_wasserstelle(x, z, 6.0)
		return land.flussrichtung(x, z) if s.is_empty() else float(s.winkel)
	return land.kairichtung(x, z, Groessen.KAI[k].kante, Groessen.KAI[k].halb)


func _richte_ein(m: Node3D, e: Dictionary) -> void:
	for c in m.get_children():
		if c is MeshInstance3D:
			var g := c as MeshInstance3D
			g.material_override = _stoff
			e.teile.append(g)
			if g.name.begins_with("Rotor"):
				e.rotoren.append(g)
			elif g.name.begins_with("Licht"):
				e.lichter.append(g)
			elif g.name.begins_with("Ladung"):
				e.ladung.append(g)
		elif c is Marker3D and c.name.begins_with("Rauch"):
			var r := baue_rauch(1.5 if str(Spiel.arten[e.art].get("modell", "")) in ["kohle", "braun", "atom"] else 0.8)
			c.add_child(r)
			e.rauch.append(r)


## Grundflaeche des Modells, so weit es auf dem Boden steht
static func _platte(netz: Mesh) -> AABB:
	var aus := AABB()
	var erst := true
	for i in netz.get_surface_count():
		for v: Vector3 in netz.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if v.y > 0.12:
				continue
			aus = AABB(v, Vector3.ZERO) if erst else aus.expand(v)
			erst = false
	return netz.get_aabb() if erst else aus


static var _platten: Dictionary = {}


## Bodenplatte einer Bauform, von oben gesehen. Was sich nach seinen Leitungen dreht, braucht rundherum Platz.
static func _platte_von(form: String) -> Rect2:
	if not _platten.has(form):
		var r := Rect2()
		var m := Groessen.erzeuge(form, 1) if form else null
		if m:
			for c in m.get_children():
				if c is MeshInstance3D and c.name.begins_with("Koerper"):
					var a := (c as MeshInstance3D).transform * _platte((c as MeshInstance3D).mesh)
					var q := Rect2(a.position.x, a.position.z, a.size.x, a.size.z)
					r = r.merge(q) if r.has_area() else q
			m.free()
		if form in ["uw", "sp", "netz", "netz_m", "netz_g", "abzw"]:
			var weit := maxf(r.position.length(), r.end.length()) * 0.94
			r = Rect2(-weit, -weit, weit * 2.0, weit * 2.0)
		_platten[form] = r
	return _platten[form]


## Wie weit die Bodenplatte zum Tor hin reicht
func tor_weite(id: String, vorn: float) -> float:
	var weit := 0.0
	for c in _da[id].modell.get_children() if _da.has(id) else []:
		if c is MeshInstance3D and c.name.begins_with("Koerper"):
			var a := (c as MeshInstance3D).transform * _platte((c as MeshInstance3D).mesh)
			weit = maxf(weit, a.end.z if vorn > 0.0 else -a.position.z)
	return weit


## Steinsockel bis in den Hang, damit nichts in der Luft haengt.
func _baue_sockel(k: Node3D, m: Node3D, g: MeshInstance3D) -> void:
	## Nur unter der Bodenplatte. Kranausleger ragen darueber hinaus.
	var a := g.transform * _platte(g.mesh)
	var tief := 0.0
	for i in 5:
		for j in 5:
			if i % 4 and j % 4:
				continue
			## Ohne die Hoehe des Modells, das beim Bauen aus dem Boden waechst
			var w := k.position + Vector3(lerpf(a.position.x, a.end.x, i / 4.0), 0.0, lerpf(a.position.z, a.end.z, j / 4.0)).rotated(Vector3.UP, m.rotation.y)
			tief = maxf(tief, k.position.y - minf(land.hoehe(w.x, w.z), land.genau(w.x, w.z)))
	tief = minf(tief + 0.25, 7.0)
	var alt := m.get_node_or_null("Sockel_" + g.name)
	if tief < 0.32:
		tief = 0.0
	if absf((float(alt.get_meta("tief")) if alt else 0.0) - tief) < 0.04:
		return
	if alt:
		m.remove_child(alt)
		alt.queue_free()
	if tief <= 0.0:
		return
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := BoxMesh.new()
	q.size = Vector3(a.size.x * 0.98, tief + 0.3, a.size.z * 0.98)
	var felder := q.get_mesh_arrays()
	var farben := PackedColorArray()
	farben.resize((felder[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	farben.fill(Color("#a9a396"))
	felder[Mesh.ARRAY_COLOR] = farben
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder)
	var s := MeshInstance3D.new()
	s.mesh = netz
	s.material_override = _stoff
	s.name = "Sockel_" + g.name
	s.set_meta("tief", tief)
	s.position = Vector3(a.get_center().x, -(tief + 0.3) * 0.5 + 0.02, a.get_center().z)
	m.add_child(s)


static var _rauch_netz: SphereMesh
static var _rauch_stoff: StandardMaterial3D


static func baue_rauch(gross: float) -> GPUParticles3D:
	if _rauch_netz == null:
		_rauch_netz = SphereMesh.new()
		_rauch_netz.radius = 0.5
		_rauch_netz.height = 0.9
		_rauch_netz.radial_segments = 7
		_rauch_netz.rings = 3
		_rauch_stoff = StandardMaterial3D.new()
		_rauch_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rauch_stoff.vertex_color_use_as_albedo = true
		_rauch_stoff.roughness = 1.0
		_rauch_netz.material = _rauch_stoff
	var p := GPUParticles3D.new()
	var s := ParticleProcessMaterial.new()
	s.direction = Vector3.UP
	s.spread = 8.0
	s.initial_velocity_min = 0.9 * gross
	s.initial_velocity_max = 1.3 * gross
	s.gravity = Vector3(0.4, 0.05, 0.0)
	s.scale_min = 1.1 * gross
	s.scale_max = 1.7 * gross
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 0.35))
	kurve.add_point(Vector2(1, 1.0))
	kurve.max_value = 1.0
	var kt := CurveTexture.new()
	kt.curve = kurve
	s.scale_curve = kt
	var v := Gradient.new()
	v.set_color(0, Color(0.97, 0.97, 0.97, 0.0))
	v.set_color(1, Color(0.95, 0.96, 0.97, 0.0))
	v.add_point(0.12, Color(0.96, 0.96, 0.96, 0.62))
	var vt := GradientTexture1D.new()
	vt.gradient = v
	s.color_ramp = vt
	p.process_material = s
	p.draw_pass_1 = _rauch_netz
	p.amount = 12
	p.lifetime = 5.0
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(16, 14, 12))
	return p


# ---------- Haeuser ----------
func _lege_haeuser(o: Dictionary) -> void:
	var weit: float = STADT[o.k][0]
	var enge: float = STADT[o.k][1]
	var n := ceili(weit / enge)
	var innen := INNEN[o.k] as float
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x: float = o.x + (i + (j & 1) * 0.4) * enge + (zufall(i + n, j + o.x) - 0.5) * 0.7
			var z: float = o.z + j * enge + (zufall(j + 3, i + o.z) - 0.5) * 0.7
			var w := Vector2(x - o.x, z - o.z).length()
			if w < innen or w > weit or land.fluss(x, z) < 4.4 or land.hoehe(x, z) < -0.76:
				continue
			var y := INF
			var oben := -INF
			for q: Vector2 in [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
				var b := maxf(Land.SPIEGEL, land.ohne_strasse(x + q.x, z + q.y))
				y = minf(y, b)
				oben = maxf(oben, b)
			## Am Rand kann ein Nachbarplatz hineinragen, dort bleibt es leer.
			if oben - y > 0.7:
				continue
			_haeuser.append({ort = o.id, art = o.k, pos = Vector3(x, y - 0.05, z), w = w / weit, r = zufall(i * 3 + o.x, j * 7 + o.z), mw0 = float(o.mw), form = "", da = 0.0, soll = "", weg = false, eck = Vector2(x, z)})
	_haus_neu = true


func _wunschform(h: Dictionary) -> String:
	if not Spiel.s.sites.has(h.ort) or h.weg:
		return ""
	var o: Dictionary = Spiel.s.sites[h.ort]
	var start: float = {dorf = 1.4, kstadt = 4.4, stadt = 11.0, gstadt = 22.0}[h.art]
	var wuchs := clampf(float(o.mw) / start, 0.7, 2.2)
	if h.w > 0.74 + 0.4 * (wuchs - 1.0) + (0.2 if h.art == "dorf" else 0.1) or h.r > 0.94:
		return ""
	var hoch: float = 1.15 + h.r * 0.5 + float(HOCH[h.art]) * (0.8 + (wuchs - 1.0)) * pow(maxf(0.0, 1.0 - h.w), 1.5) * (0.3 + h.r)
	var q := int(h.r * 97.0)
	if hoch < 2.5:
		return "haus_%d" % (1 + q % 6)
	if hoch < 5.4:
		return "stadthaus_%d" % (1 + q % 4)
	return "hochhaus_%d" % (1 + q % 3)


func _plane_haeuser(sofort: bool) -> void:
	for h in _haeuser:
		var f := _wunschform(h)
		if f != h.soll:
			h.soll = f
			_haus_neu = true
			if sofort:
				h.form = f
				h.da = 1.0 if f else 0.0


## So weit steht man mitten im Ort vor Kirche oder Rathaus.
func platz_radius(id: String) -> float:
	return float(INNEN[Spiel.ort(id).k]) - 1.1


## Haeuser ruecken von der Strasse ab. Ist daneben kein Platz mehr, bleibt die Stelle leer.
func mache_platz(verkehr: Verkehr, sofort: bool) -> void:
	var je_ort := {}
	for h in _haeuser:
		if not je_ort.has(h.ort):
			je_ort[h.ort] = []
		je_ort[h.ort].append(h)
	for id: String in je_ort:
		var spur := verkehr.spuren_bei(id)
		var o := Spiel.ort(id)
		var m := Vector2(o.x, o.z)
		var weit: float = STADT[o.k][0]
		var steht: Array[Vector2] = []
		for h: Dictionary in je_ort[id]:
			if _weg_abstand(spur, h.eck).x >= 1.75:
				steht.append(h.eck)
		for h: Dictionary in je_ort[id]:
			var p: Vector2 = h.eck
			var a := _weg_abstand(spur, p)
			h.weg = false
			if a.x < 1.75:
				var weg := Vector2(a.y, a.z)
				p = weg + (p - weg).normalized() * 1.8 if a.x > 0.05 else p + Vector2(1.8, 0)
				h.weg = _weg_abstand(spur, p).x < 1.7 or p.distance_to(m) > weit + 0.4 or p.distance_to(m) < float(INNEN[o.k]) - 0.2
				for q in steht:
					h.weg = h.weg or q.distance_to(p) < 1.75
				if not h.weg:
					steht.append(p)
			if not h.weg and p != Vector2(h.pos.x, h.pos.z):
				h.pos = Vector3(p.x, minf(land.ohne_strasse(p.x - 0.6, p.y - 0.6), land.ohne_strasse(p.x + 0.6, p.y + 0.6)) - 0.05, p.y)
				_haus_neu = true
	_plane_haeuser(sofort)


## Abstand zur naechsten Strasse und der Punkt darauf
static func _weg_abstand(spur: PackedVector2Array, p: Vector2) -> Vector3:
	var best := Vector3(INF, 0, 0)
	for q in spur:
		var d := q.distance_to(p)
		if d < best.x:
			best = Vector3(d, q.x, q.y)
	return best


func _zeichne_haeuser(dt: float) -> void:
	var bewegt := false
	for h in _haeuser:
		if h.form != h.soll:
			h.da = move_toward(h.da, 0.0, dt * 3.0) if h.form else 0.0
			if h.da <= 0.0:
				h.form = h.soll
			bewegt = true
		elif h.form and h.da < 1.0:
			h.da = move_toward(h.da, 1.0, dt * (1.0 + h.r))
			bewegt = true
	if not bewegt and not _haus_neu:
		return
	_haus_neu = false
	var listen := {}
	for h in _haeuser:
		if h.form:
			if not listen.has(h.form):
				listen[h.form] = []
			listen[h.form].append(h)
	for art: String in _mengen:
		var m: MultiMesh = _mengen[art]
		var l: Array = listen.get(art, [])
		if m.instance_count < l.size():
			m.instance_count = l.size() + 24
		m.visible_instance_count = l.size()
		for i in l.size():
			var h: Dictionary = l[i]
			var s := maxf(0.01, _feder(h.da))
			if _welle.has(h.ort):
				s *= 1.0 + 0.24 * sin(maxf(0.0, _huepf(h)) * PI)
			var b := Basis(Vector3.UP, roundf(h.r * 3.0) * PI * 0.5 + (h.r - 0.5) * 0.3).scaled(Vector3(1.12, 1.05 * s, 1.12))
			m.set_instance_transform(i, Transform3D(b, h.pos))
			var hell := _hell(h)
			m.set_instance_custom_data(i, Color(1.0 if hell else 0.0, zufall(h.pos.x, h.pos.z), 1.0 if not hell and not _welle.has(h.ort) and Spiel.ort(h.ort).get("on", 0) else 0.0, 0))


## Eigene Idee: Beim ersten Strom geht das Licht Haus fuer Haus an, von der Leitung aus durch den Ort.
func licht_an(id: String) -> void:
	var o := Spiel.ort(id)
	if o.is_empty() or not STADT.has(o.k):
		return
	var von := Vector2(o.x, o.z)
	for l: Dictionary in Spiel.s.lines:
		if l.a == id or l.b == id:
			var q := Spiel.ort(l.b if l.a == id else l.a)
			von += (Vector2(q.x, q.z) - von).normalized() * float(STADT[o.k][0])
			break
	_welle[id] = {t = 0.0, von = von}


## 0 bis 1 kurz nachdem die Welle bei diesem Haus war, sonst -1 davor und 1 danach
func _huepf(h: Dictionary) -> float:
	var w: Dictionary = _welle[h.ort]
	var weg: float = Vector2(h.pos.x, h.pos.z).distance_to(w.von) / (2.0 * float(STADT[h.art][0])) + (h.r - 0.5) * 0.12
	var t: float = (float(w.t) - weg * (WELLE_DAUER - 0.7)) / 0.45
	return -1.0 if t < 0.0 else minf(t, 1.0)


func _hell(h: Dictionary) -> bool:
	if _welle.has(h.ort) and _huepf(h) < 0.0:
		return false
	var p: float = _strom.get(h.ort, 0.0)
	return p > 0.98 or p > h.r * 0.95 + 0.02


static func _feder(t: float) -> float:
	return t * (1.0 + 0.22 * sin(t * PI)) if t < 1.0 else 1.0


# ---------- Bild fuer Bild ----------
func _process(dt: float) -> void:
	if Spiel.s.is_empty():
		return
	var wind := Spiel.wind_jetzt()
	var lauf := 1.0 if Spiel.tempo > 0 else 0.45
	for id: String in _da:
		if not Spiel.s.sites.has(id):
			continue
		var o: Dictionary = Spiel.s.sites[id]
		var e: Dictionary = _da[id]
		var t: Dictionary = Spiel.arten[o.k]
		_wachse(e, o, dt)
		var p := 0.0
		if t.t == "c":
			var r := Spiel.versorgung(id)
			p = 1.0 if r > 0.97 else 0.55 if r > 0.5 else 0.25 if r > 0.1 else 0.0
		elif o.st == "ok" and (Spiel.d.gen.has(id) or t.t == "r"):
			p = 1.0
		var alt: float = _strom.get(id, 0.0)
		if alt != p:
			var neu := move_toward(alt, p, dt * 2.5)
			_strom[id] = neu
			var aus := 1.0 - neu if t.t == "c" and o.get("on", 0) and not _welle.has(id) else 0.0
			for g: MeshInstance3D in e.teile:
				g.set_instance_shader_parameter("strom", neu)
				g.set_instance_shader_parameter("aus", aus)
			for g: MeshInstance3D in e.lichter:
				g.set_instance_shader_parameter("glut", neu * 1.2)
			if STADT.has(o.k):
				_haus_neu = true
		var v := wind * float(o.get("q", 1.0))
		for g: MeshInstance3D in e.rotoren:
			g.rotation.z -= dt * lauf * (0.04 if v < 0.06 or not Spiel.d.gen.has(id) else 0.35 + v * 3.2)
		if not e.rauch.is_empty():
			var u := 0.0
			if t.t == "g":
				u = Spiel.leistung(id) / float(o.get("mw", t.get("mw", 1.0)))
			elif t.t == "r":
				u = 0.5
			elif o.get("on", 0):
				u = 0.6
			for r: GPUParticles3D in e.rauch:
				r.emitting = u > 0.02 and o.st == "ok"
				r.amount_ratio = clampf(0.35 + u * 0.65, 0.0, 1.0)
				(r.process_material as ParticleProcessMaterial).gravity.x = 0.15 + wind * 1.5
		if not e.ladung.is_empty():
			var voll: float = Spiel.d.soc[mini(23, int(Spiel.zeit))]
			for i in e.ladung.size():
				var an: bool = voll * 3.0 > i % 3 + 0.12 and o.st == "ok"
				e.ladung[i].set_instance_shader_parameter("faerbung", Color("#49d3a5") if an else Color("#40505a"))
				e.ladung[i].set_instance_shader_parameter("glut", 0.8 if an else 0.0)
	for id: String in _welle.keys():
		_welle[id].t += dt
		_haus_neu = true
		if _welle[id].t > WELLE_DAUER:
			_welle.erase(id)
	_zeichne_haeuser(dt)


func _wachse(e: Dictionary, o: Dictionary, dt: float) -> void:
	## Umbau und Schaden aendern nichts daran, dass das Kraftwerk dasteht.
	var steht: bool = o.st != "bau"
	if steht and e.da < 1.0:
		e.da = move_toward(e.da, 1.0, dt * 1.1)
	elif not steht:
		e.da = 0.0
	var m: Node3D = e.modell
	m.visible = e.da > 0.01
	m.scale.y = maxf(0.01, _feder(e.da))
	var stufe := 0
	if o.st in ["bau", "umbau"]:
		stufe = clampi(1 + int(Spiel.baufortschritt(o.id) * 3.0), 1, 3)
	if stufe != e.stufe:
		e.stufe = stufe
		if e.bau != null:
			e.bau.queue_free()
			e.bau = null
		if stufe > 0:
			e.bau = _baue_baustelle(stufe, o)
			e.k.add_child(e.bau)


## Erst Aushub, dann Rohbau, dann Ausbau. Beim Umbau steht sie klein daneben.
func _baue_baustelle(stufe: int, o: Dictionary) -> Node3D:
	## Auf See gibt es nichts auszuheben, dort steht gleich der Kran.
	if Groessen.auf_see(o.k):
		stufe = maxi(stufe, 2)
	var b := Modelle.erzeuge("baustelle_%d" % stufe)
	var r := float(Spiel.arten[o.k].r)
	if o.st == "umbau" and o.k in Modelle.arten():
		b.free()
		b = Modelle.umbau(o.k)
		if not Groessen.auf_see(o.k):
			b.position.y = land.boden(o.x + b.position.x, o.z + b.position.z) - standhoehe(o.x, o.z, r, o.k)
	elif o.st == "umbau":
		var p := Vector2(r * 0.62, r * 0.78)
		b.position = Vector3(p.x, land.boden(o.x + p.x, o.z + p.y) - standhoehe(o.x, o.z, r, o.k), p.y)
		b.scale = Vector3.ONE * 0.8
	else:
		b.scale = Vector3.ONE * maxf(1.0, r / 4.0)
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = _stoff
	return b


## Alte Kraftwerke werden matt und braeunlich, kaputte dunkel.
func _altere(e: Dictionary, o: Dictionary) -> void:
	if Spiel.arten[o.k].t != "g" or not Spiel.r2():
		return
	var w := 0.0
	if o.st == "defekt":
		w = -2.0
	elif o.st == "ok" and Spiel.meins(o):
		w = clampf(remap(float(Spiel.R.zustand(Spiel.s, o).wert), 0.6, 0.1, 0.0, 1.0), 0.0, 1.0)
	if is_equal_approx(w, e.alt):
		return
	e.alt = w
	if w > 0.0:
		Modelle.setze_alter(e.modell, w)
	else:
		for g: MeshInstance3D in e.teile:
			g.set_instance_shader_parameter("alter", 0.0)
	var f := Color(RUSS, 0.6 if w < 0.0 else 0.0)
	for g: MeshInstance3D in e.teile:
		if not g in e.ladung:
			g.set_instance_shader_parameter("faerbung", f)
