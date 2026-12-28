class_name Parkbild
extends Node3D
## Die einzelnen Anlagen der Parks: ein Windrad oder ein Solarfeld je Zelle, dazu der Bagger im Tagebau.
## Eine feine Umrandung gibt es nur, wenn man auf den Park zeigt oder ihn ausgewaehlt hat.

const R := 2.5
## Nachbarn im Sechseck, in Grad
const SEITEN := [0.0, 60.0, 120.0, 180.0, 240.0, 300.0]

var orte: Orte
## Welcher Park gerade umrandet wird
var hervor := "":
	set(v):
		if v != hervor:
			hervor = v
			_zeichne_rand()
## Ort -> {Zelle -> {k, stand, rotoren, t}}
var _da: Dictionary = {}
## Tagebau -> {k, ziel}
var _bagger: Dictionary = {}
var _rand := MeshInstance3D.new()
var _rand_stoff := ShaderMaterial.new()


func _ready() -> void:
	_rand_stoff.shader = preload("res://welt/shader/marke.gdshader")
	_rand_stoff.set_shader_parameter("farbe", Color(1, 0.98, 0.92, 0.85))
	_rand.material_override = _rand_stoff
	_rand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rand.visible = false
	add_child(_rand)


static func hat(o: Dictionary, x: float, z: float) -> bool:
	for c: Dictionary in o.zellen:
		if absf(float(c.x) - x) < 0.5 and absf(float(c.z) - z) < 0.5:
			return true
	return false


## Der Anschluss steht am Rand der Flaeche: bei Wind noch in der Zelle, bei Solar gleich daneben.
static func anschluss(o: Dictionary) -> Vector2:
	var m := Vector2(o.anschluss.x, o.anschluss.z)
	return m + seite(o) * (3.5 if o.k == "solarpark" else 1.75 if o.k in ["windpark", "seepark"] else 0.0)


## Richtung vom Anschluss nach draussen, moeglichst weg von den anderen Zellen
static func seite(o: Dictionary) -> Vector2:
	var m := Vector2(o.anschluss.x, o.anschluss.z)
	var mitte := Vector2.ZERO
	for c: Dictionary in o.zellen:
		mitte += Vector2(c.x, c.z)
	mitte /= maxf(1.0, (o.zellen as Array).size())
	var best := Vector2(0, 1)
	var wert := -INF
	for g: float in SEITEN:
		var u := Vector2.from_angle(deg_to_rad(g))
		var n := m + u * R * sqrt(3.0)
		var w := u.dot((m - mitte).normalized()) + u.y * 0.05 - (5.0 if hat(o, n.x, n.y) else 0.0) - (3.0 if Spiel.R.hoehe(n.x, n.y) < Land.SPIEGEL + 0.3 and o.k != "seepark" else 0.0)
		if w > wert:
			wert = w
			best = u
	return best


static func modell(k: String, mw: float) -> String:
	match k:
		"windpark":
			return "windrad" if mw < 2.6 else "windrad_m" if mw < 4.0 else "windrad_g"
		"solarpark":
			return "solarfeld_1" if mw < 2.1 else "solarfeld_2" if mw < 3.2 else "solarfeld_3"
		"seepark":
			return "seerad" if mw < 7.5 else "seerad_g"
	return ""


## Wo die Anlage in ihrer Zelle steht: Windraeder ein wenig versetzt, Solarfelder genau im Raster
static func stelle(o: Dictionary, z: Dictionary) -> Vector2:
	var p := Vector2(z.x, z.z)
	if o.k == "solarpark" or o.k == "tagebau":
		return p
	if p.distance_to(Vector2(o.anschluss.x, o.anschluss.z)) < 0.5:
		return p - seite(o) * 1.0
	var q := p + Vector2.from_angle(TAU * Orte.zufall(p.x, p.y)) * (0.25 + 0.6 * Orte.zufall(p.y, p.x))
	## Am Ufer lieber genau in der Mitte, die liegt sicher trocken.
	return p if o.k == "windpark" and Spiel.R.hoehe(q.x, q.y) < 0.2 else q


func gleiche_ab(sofort: bool) -> void:
	for id: String in _da.keys():
		if not Spiel.s.sites.has(id):
			for z: Dictionary in _da[id].values():
				z.k.queue_free()
			_da.erase(id)
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if not o.has("zellen"):
			continue
		if not _da.has(id):
			_da[id] = {}
		for z: Dictionary in o.zellen:
			_setze(o, z, sofort)
		if o.k == "tagebau":
			_stelle_bagger(o, sofort)
	for id: String in _bagger.keys():
		if not Spiel.s.sites.has(id):
			_bagger[id].k.queue_free()
			_bagger.erase(id)
	_zeichne_rand()


## So tief liegt der ganze Tagebau: ein wenig unter dem mittleren Boden seiner Flaeche
static func sohle(o: Dictionary) -> float:
	var summe := 0.0
	for z: Dictionary in o.zellen:
		summe += maxf(Spiel.R.hoehe(float(z.x), float(z.z)), 0.6)
	return summe / maxf(1.0, (o.zellen as Array).size()) - 0.5


## Der Bagger arbeitet dort, wo am wenigsten uebrig ist, und zieht dann zur naechsten Zelle.
func _stelle_bagger(o: Dictionary, sofort: bool) -> void:
	var wo: Dictionary = {}
	for z: Dictionary in o.zellen:
		if z.st == "ok" and (wo.is_empty() or float(z.get("vorrat", 1e12)) < float(wo.get("vorrat", 1e12)) - 1.0):
			wo = z
	if wo.is_empty():
		if _bagger.has(o.id):
			_bagger[o.id].k.queue_free()
			_bagger.erase(o.id)
		return
	var ziel := Vector3(wo.x, sohle(o) + 0.08, wo.z)
	var erst := not _bagger.has(o.id)
	if erst:
		var k := Modelle.erzeuge("bagger")
		for c in k.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = orte.stoff()
		add_child(k)
		_bagger[o.id] = {k = k, ziel = Vector3.INF}
	if _bagger[o.id].ziel != ziel:
		_bagger[o.id].ziel = ziel
		_bagger[o.id].k.call("wandere", ziel, 0.0 if erst or sofort else 4.0)


func _setze(o: Dictionary, z: Dictionary, sofort: bool) -> void:
	var da: Dictionary = _da[o.id]
	var p := stelle(o, z)
	var land := orte.land
	var y := Land.SPIEGEL if o.k == "seepark" else sohle(o) if o.k == "tagebau" and z.st != "bau" else land.genau(p.x, p.y)
	var form := modell(o.k, float(z.get("mw", 0.0)))
	if o.k == "tagebau" and z.st != "bau":
		form = {ok = "tagebau_abbau", leer = "tagebau_leer"}.get(str(z.st), "")
	elif z.st == "bau":
		form = "bau"
	elif z.st != "ok":
		form = ""
	var stand := hash([form, p, snappedf(y, 0.02), land.nr if form.begins_with("solarfeld") else 0])
	if da.has(z.id) and da[z.id].stand == stand:
		return
	var alt: Dictionary = da.get(z.id, {})
	if not alt.is_empty():
		alt.k.queue_free()
		da.erase(z.id)
	if form.is_empty():
		return
	var k: Node3D
	match form:
		"bau":
			k = Modelle.erzeuge("baustelle_%d" % (2 if o.k == "seepark" else 1))
			k.scale = Vector3.ONE * 0.42
		_:
			k = Modelle.erzeuge(form)
	if form.begins_with("solarfeld"):
		var m := p
		(k.get_node("Koerper") as MeshInstance3D).mesh = Modelle.solarfeld(form, func(x: float, w: float) -> float: return land.hoehe(m.x + x, m.y + w) - y)
	elif form.begins_with("windrad") or form.begins_with("seerad"):
		k.rotation.y = -0.35 + (Orte.zufall(p.y, p.x + 3.0) - 0.5) * 0.3
	k.position = Vector3(p.x, y, p.y)
	var e := {k = k, stand = stand, rotoren = [], t = 1.0 if sofort else float(alt.t) if alt.get("form", "") == form else 0.0, form = form}
	for c in k.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = orte.stoff()
			if c.name.begins_with("Rotor"):
				c.rotation.z = TAU * Orte.zufall(p.x + 1.0, p.y)
				e.rotoren.append(c)
	add_child(k)
	da[z.id] = e


# ---------- Umrandung ----------
## Kanten, hinter denen keine Zelle desselben Parks mehr liegt. zellen: Array[Vector2]
static func umriss(zellen: Array) -> Array:
	var da := {}
	for p: Vector2 in zellen:
		da[Vector2i((p * 2.0).round())] = true
	var aus: Array = []
	for p: Vector2 in zellen:
		for g: float in SEITEN:
			var n := p + Vector2.from_angle(deg_to_rad(g)) * R * sqrt(3.0)
			var frei := true
			for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				frei = frei and not da.has(Vector2i((n * 2.0).round()) + d)
			if frei:
				aus.append([p + Vector2.from_angle(deg_to_rad(g - 30.0)) * R, p + Vector2.from_angle(deg_to_rad(g + 30.0)) * R])
	return aus


func _zeichne_rand() -> void:
	var o := Spiel.ort(hervor) if hervor and not Spiel.s.is_empty() else {}
	_rand.visible = o.has("zellen")
	if not _rand.visible:
		return
	_rand.mesh = band(umriss((o.zellen as Array).map(func(z: Dictionary) -> Vector2: return Vector2(z.x, z.z))), 0.11, 0.35)


## Schmale Streifen entlang der Kanten, dicht ueber dem Boden
func band(kanten: Array, halb: float, hoch: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in kanten:
		var u: Vector2 = (e[1] - e[0]).normalized()
		var n := Vector2(-u.y, u.x) * halb
		for i in 2:
			var a: Vector2 = (e[0] as Vector2).lerp(e[1], i * 0.5)
			var b: Vector2 = (e[0] as Vector2).lerp(e[1], (i + 1) * 0.5)
			for q: Array in [[a, -1.0], [b, -1.0], [b, 1.0], [a, -1.0], [b, 1.0], [a, 1.0]]:
				var p: Vector2 = q[0] + n * float(q[1])
				st.set_uv(Vector2(q[1], 0))
				st.add_vertex(Vector3(p.x, orte.land.boden(p.x, p.y) + hoch, p.y))
	return st.commit()


func _process(dt: float) -> void:
	if Spiel.s.is_empty():
		return
	var wind := Spiel.wind_jetzt()
	var lauf := 1.0 if Spiel.tempo > 0 else 0.45
	for id: String in _da:
		var am_netz: bool = Spiel.d.gen.has(id)
		var v := wind * float(Spiel.ort(id).get("q", 1.0))
		for e: Dictionary in _da[id].values():
			if e.t < 1.0:
				e.t = minf(1.0, e.t + dt * 0.9)
				if e.form != "bau":
					(e.k as Node3D).scale.y = maxf(0.02, Orte._feder(e.t))
			for g: MeshInstance3D in e.rotoren:
				g.rotation.z -= dt * lauf * (0.04 if v < 0.06 or not am_netz else 0.35 + v * 2.6)
