class_name Leitungen
extends Node3D
## Leitungen: Masten, durchhaengende Seile und wandernde Lichtpunkte in Flussrichtung.

const EBENE := ["20", "110", "380"]
## So heissen die umgefallenen Masten bei den Modellen
const LIEGT := ["mv", "hv", "ehv"]
const ABSTAND := Trassen.ABSTAND
const HANG := [0.35, 0.85, 1.35]
const DICKE := [0.045, 0.062, 0.082]
const PUNKT := [0.8, 1.1, 1.45]
const TEILE := 5
## So viele Masten gehen vom Netzanschluss nach aussen
const FERNMASTEN := 14

## Ab dieser Entfernung wird aus vielen Seilen nach und nach eine einzige kraeftige Linie.
const FERN := Vector2(105.0, 165.0)
const FERN_BREITE := [2.6, 4.0, 5.6]
const RUHE := Color("#4a5560")
const LEISE := Color("#8d9a94")
const KAPUTT := Color("#e0301c")
const IM_BAU := Color("#f1ead8")
const FERN_FARBE := [Color("#5b4636"), Color("#2f4a63"), Color("#27324a")]

var land: Land
var trassen := Trassen.new()
var _da: Dictionary = {}
var _mast := ShaderMaterial.new()
var _seil := ShaderMaterial.new()
var _punkte := ShaderMaterial.new()
## Je Modell alle Masten, die so aussehen
var _mengen: Dictionary = {}
var _mast_stand := 0
## Fernleitungen vom Netzanschluss aus der Karte hinaus: Ort -> wie _da, dazu weg und masten
var _fern: Dictionary = {}
## Diese Leitungen leuchten, alle anderen treten zurueck. Leer: alle gleich.
var hervor: Dictionary = {}
## Abstand der Kamera, setzt die Szene
var weite := 0.0
## Vereinfacht: die Linien der Fernansicht in jeder Entfernung
var einfach := false
## Beim Bauen von Leitungen sind auch die Erdkabel zu sehen.
var kabel_an := false
## Im Plan zum Abriss vorgemerkte Leitungen
var weg_damit: Dictionary = {}
var _einfach := 0.0


func _ready() -> void:
	_mast.shader = preload("res://welt/shader/bau_menge.gdshader")
	_seil.shader = preload("res://welt/shader/seil.gdshader")
	_punkte.shader = preload("res://welt/shader/strom.gdshader")


func gleiche_ab() -> void:
	trassen.land = land
	trassen.plane()
	var soll := {}
	for l: Dictionary in Spiel.s.lines:
		soll[int(l.id)] = l
	for id: int in _da.keys():
		## Kommt eine Leitung dazu, koennen Nachbarn auf andere Masten oder Felder wechseln.
		if not soll.has(id) or _da[id].stuetzen != trassen.punkte(id):
			_da[id].k.queue_free()
			_da.erase(id)
	for id: int in soll:
		if not _da.has(id):
			_da[id] = _baue(trassen.punkte(id).duplicate(true), int(soll[id].v), id)
	_lege_fernleitungen()
	_mast_stand = 0


## Verlauf eines Seils in der Mitte, zum Treffen mit der Maus.
func verlauf(id: int) -> PackedVector3Array:
	return _da[id].mitte if _da.has(id) else PackedVector3Array()


## Alle Leitungen, die mit dieser zusammenhaengen, bis zum naechsten Bauwerk. Abzweige sind keine Bauwerke.
static func strang(id: int) -> Dictionary:
	var aus := {id: true}
	var offen: Array = [id]
	while not offen.is_empty():
		var q: int = offen.pop_back()
		var l: Dictionary = Spiel.leitung(q)
		if l.is_empty():
			continue
		for ort: String in [l.a, l.b]:
			if Spiel.ort(ort).get("k", "") == "abzw":
				for n: Dictionary in Spiel.s.lines:
					if (n.a == ort or n.b == ort) and not aus.has(int(n.id)):
						aus[int(n.id)] = true
						offen.append(int(n.id))
	return aus


static func straenge_von(ort: String) -> Dictionary:
	var aus := {}
	for l: Dictionary in Spiel.s.lines:
		if l.a == ort or l.b == ort:
			aus.merge(strang(int(l.id)))
	return aus


## Vom Netzanschluss laeuft eine Fernleitung nach aussen, bis sie im Dunst verschwindet.
func _lege_fernleitungen() -> void:
	var soll := {}
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.ort(id)
		if o.k in ["netz", "netz_m", "netz_g"] and o.st != "bau":
			soll[id] = "%s|%.2f" % [o.k, trassen.orte.dreh_von(id)]
	for id: String in _fern.keys():
		if soll.get(id, "") != _fern[id].stand:
			_fern[id].k.queue_free()
			_fern.erase(id)
	for id: String in soll:
		if not _fern.has(id):
			_fern[id] = _fernleitung(Spiel.ort(id), soll[id])


func _fernleitung(o: Dictionary, stand: String) -> Dictionary:
	var a := Modelle.aussenanschluss(o.k)
	var v := 2 if o.k == "netz_g" else 1
	var art := Stuetzen.mast([v])
	var m := Vector2(o.x, o.z)
	var u := (a.richtung as Vector2).rotated(-trassen.orte.dreh_von(o.id))
	## Langsam nach aussen drehen, damit sie die Karte auf kurzem Weg verlaesst, aber moeglichst ueber Land
	var hinaus := m.normalized() if m.length() > 1.0 else u
	var best := INF
	for grad in range(-80, 81, 10):
		var r := (m.normalized() if m.length() > 1.0 else u).rotated(deg_to_rad(grad))
		var k := _fernkosten(m, u, r, float(ABSTAND[v])) + absf(grad) * 0.02
		if k < best:
			best = k
			hinaus = r
	var lage := Transform3D(Basis(Vector3.UP, trassen.orte.dreh_von(o.id)), Vector3(m.x, trassen.orte.hoehe_von(o.id), m.y))
	var tor := PackedVector3Array()
	for q: Vector3 in a.seile:
		tor.append(lage * q)
	var stuetzen: Array = [Stuetzen.ordne_balken(Trassen._gleiche_zahl(tor, v), u)]
	var masten: Array[Transform3D] = []
	var weg := PackedVector2Array([m])
	var p := m
	for i in FERNMASTEN:
		p += u * float(ABSTAND[v]) * (0.8 if i == 0 else 1.05)
		var neu := u.slerp(hinaus, 0.3) if u.dot(hinaus) > -0.9 else u
		var quer := (u + neu).normalized()
		var t := Transform3D(Basis(Vector3.UP, atan2(-quer.x, -quer.y)).scaled(Vector3.ONE * Stuetzen.mass()), Vector3(p.x, maxf(land.boden(p.x, p.y), -0.2), p.y))
		masten.append(t)
		weg.append(p)
		var roh := Stuetzen.sitze_fuer(art, v, true)
		for j in roh.size():
			roh[j] = t * roh[j]
		stuetzen.append(Stuetzen.ordne(Trassen._gleiche_zahl(roh, v), quer))
		u = neu
	var e := _baue(stuetzen, v, 7)
	e.merge({stand = stand, art = art, masten = masten, weg_flach = weg})
	return e


## Masten im Wasser und mitten in Orten kosten, je naeher, desto mehr
func _fernkosten(m: Vector2, u: Vector2, hinaus: Vector2, schritt: float) -> float:
	var k := 0.0
	var p := m
	for i in FERNMASTEN:
		p += u * schritt * (0.8 if i == 0 else 1.05)
		if p.x < land.x0 or p.y < land.z0 or p.x > land.x0 + land.nx * Land.SCHRITT or p.y > land.z0 + land.nz * Land.SCHRITT:
			break
		if land.hoehe(p.x, p.y) < Land.SPIEGEL + 0.05:
			k += 2.0
		for o: Dictionary in Spiel.s.sites.values():
			if p.distance_to(Vector2(o.x, o.z)) < Verkehr.radius(o) + 4.0 and p.distance_to(m) > 8.0:
				k += 4.0
		u = u.slerp(hinaus, 0.3) if u.dot(hinaus) > -0.9 else u
	return k


## Wege der Fernleitungen in der Ebene, damit dort keine Baeume stehen
func fernwege() -> Dictionary:
	var aus := {}
	for id: String in _fern:
		aus[id] = _fern[id].weg_flach
	return aus


func _baue(stuetzen: Array, v: int, saat: int) -> Dictionary:
	var k := Node3D.new()
	add_child(k)
	var seil := _Band.new()
	var licht := _Band.new()
	var fern := _Band.new()
	var fern_licht := _Band.new()
	var mitte := PackedVector3Array()
	var zahl: int = stuetzen[0].size()
	for j in zahl + 1:
		var einzeln := j < zahl
		var weg := 0.0
		var alt := Vector3.INF
		var versatz := Orte.zufall(float(j), float(saat))
		for i in stuetzen.size() - 1:
			var a: Vector3 = stuetzen[i][j] if einzeln else _schnitt(stuetzen[i])
			var b: Vector3 = stuetzen[i + 1][j] if einzeln else _schnitt(stuetzen[i + 1])
			var h: float = HANG[v] * minf(1.0, pow(a.distance_to(b) / ABSTAND[v], 2.0))
			for t in TEILE + 1:
				if t == 0 and i > 0:
					continue
				var f := float(t) / TEILE
				var o := a.lerp(b, f) - Vector3(0, h * 4.0 * f * (1.0 - f), 0)
				if alt != Vector3.INF:
					var naechster := weg + alt.distance_to(o)
					if einzeln:
						seil.stueck(alt, o, weg, naechster, DICKE[v], 0.0)
						licht.stueck(alt, o, weg, naechster, PUNKT[v], versatz)
					else:
						fern.stueck(alt, o, weg, naechster, DICKE[v], 0.0)
						fern_licht.stueck(alt, o, weg, naechster, PUNKT[v] * 2.6, 0.0)
					weg = naechster
				if not einzeln:
					mitte.append(o)
				alt = o
	var e := {k = k, kabel = zahl == 1, stuetzen = stuetzen, v = v, lose = null, mitte = mitte, weg = 0.0, last = 0.0, stark = 0.0, leise = 0.0}
	for q: Array in [["seil", seil, _seil], ["licht", licht, _punkte], ["fern", fern, _seil], ["fern_licht", fern_licht, _punkte]]:
		e[q[0]] = (q[1] as _Band).knoten(q[2])
		k.add_child(e[q[0]])
	return e


static func _schnitt(p: PackedVector3Array) -> Vector3:
	var m := Vector3.ZERO
	for q in p:
		m += q
	return m / p.size()


func _process(dt: float) -> void:
	if Spiel.s.is_empty():
		return
	_einfach = move_toward(_einfach, 1.0 if einfach else 0.0, dt / 0.25)
	var weit := maxf(smoothstep(FERN.x, FERN.y, weite), _einfach)
	var stand := 17
	for l: Dictionary in Spiel.s.lines:
		var id := int(l.id)
		var e: Dictionary = _da.get(id, {})
		if e.is_empty():
			continue
		var bau: bool = l.st == "bau"
		var liegt := Spiel.unten(l)
		stand = hash([stand, id, liegt, roundi(trassen.masten_von(id).size() * Spiel.baufortschritt(id)) if bau else -1])
		var f := 0.0 if bau or liegt else Spiel.fluss(l)
		if liegt and e.lose == null:
			e.lose = _wirf_um(e, id)
			e.k.add_child(e.lose)
		elif not liegt and e.lose != null:
			e.lose.queue_free()
			e.lose = null
		if e.lose:
			e.lose.visible = weit < 0.7
		_zeige(e, "bau" if bau else "liegt" if liegt else "ok", f, absf(f) / Spiel.kapazitaet(l), hervor.has(id), weit, dt, id)
	for id: String in _fern:
		## Import kommt von draussen herein, die Leitung ist von innen nach aussen gelegt.
		var f := -Spiel.leistung(id)
		var n: Dictionary = Spiel.arten[Spiel.ort(id).k]
		_zeige(_fern[id], "ok", f, clampf(absf(f) / maxf(0.1, float(n.mw)), 0.0, 1.0) * 0.79, false, weit, dt)
	if stand != _mast_stand:
		_mast_stand = stand
		_stelle_masten()
	var fern := smoothstep(FERN.x, FERN.y, weite)
	for art: String in _mengen:
		## In der vereinfachten Ansicht bleiben die Anschluesse stehen, sonst enden die Linien in der Luft.
		var bleibt := art.begins_with("anschluss_") or art.begins_with("abzweig_") or art == "kabelende_20"
		(_mengen[art] as MultiMeshInstance3D).visible = (fern if bleibt else weit) < 0.95


## Farbe, Dicke und Lichtpunkte einer Leitung. f in MW mit Richtung, u die Auslastung.
func _zeige(e: Dictionary, stand: String, f: float, u: float, vorn: bool, weit: float, dt: float, id: int = -1) -> void:
	var da := stand == "ok"
	var kabel: bool = e.kabel
	var zeit := 1.0 - exp(-dt * 12.0)
	e.last = lerpf(e.last, u, 1.0 - exp(-dt * 5.0))
	e.stark = lerpf(e.stark, 1.0 if vorn else 0.0, zeit)
	e.leise = lerpf(e.leise, 1.0 if not hervor.is_empty() and not vorn else 0.0, zeit)
	e.weg = fposmod(e.weg + signf(f) * dt * (2.0 + 7.0 * sqrt(u)) * (1.0 if Spiel.tempo > 0 else 0.5), 7.0)
	var heiss := Color("#e8391f") if e.last > 0.97 else Color("#f08a2c")
	var c := heiss if e.last > 0.8 else RUHE
	var cf: Color = heiss if e.last > 0.8 else FERN_FARBE[e.v]
	var strom := Color("#ff5a3a") if e.last > 0.97 else Color("#ffc13d")
	var gross: float = clampf(0.45 + 0.55 * sqrt(e.last), 0.0, 1.0) * (1.0 - 0.75 * e.leise) * (1.0 + 0.25 * e.stark)
	if kabel:
		## Erdkabel sieht man nur beim Bauen und Ueberfahren, dann als kraeftigen Strang.
		da = da and (vorn or kabel_an or weg_damit.has(id))
		weit = 1.0
	(e.seil as MeshInstance3D).visible = da and weit < 0.7
	(e.fern as MeshInstance3D).visible = (da or stand != "ok" and (not kabel or kabel_an or vorn)) and weit > 0.02
	(e.licht as MeshInstance3D).visible = da and u > 0.004 and weit < 0.7
	(e.fern_licht as MeshInstance3D).visible = da and u > 0.004 and weit >= 0.7
	if stand != "ok":
		cf = KAPUTT if stand == "liegt" else IM_BAU
	if weg_damit.has(id):
		c = KAPUTT
		cf = KAPUTT
	(e.fern as MeshInstance3D).set_instance_shader_parameter("strich", 0.0 if stand == "ok" and not kabel else maxf(1.6, weite * 0.03))
	_faerbe(e.seil, c, e, 1.25)
	_faerbe(e.fern, cf, e, FERN_BREITE[e.v] * weit)
	for g: MeshInstance3D in [e.licht, e.fern_licht]:
		if g.visible:
			g.set_instance_shader_parameter("farbe", strom)
			g.set_instance_shader_parameter("weg", e.weg)
			g.set_instance_shader_parameter("groesse", gross * (lerpf(0.45, 1.0, smoothstep(35.0, FERN.y, weite)) if g == e.fern_licht else 1.0))


func _faerbe(g: MeshInstance3D, farbe: Color, e: Dictionary, dick: float) -> void:
	if not g.visible:
		return
	var c := farbe.lerp(Color.WHITE, e.stark).lerp(LEISE, e.leise * 0.85)
	g.set_instance_shader_parameter("farbe", c)
	g.set_instance_shader_parameter("mindest", dick * (1.0 + 1.1 * e.stark) * (1.0 - 0.45 * e.leise))


## Alle Masten neu aufstellen. Ein gemeinsamer Mast steht, solange eine seiner Leitungen steht.
func _stelle_masten() -> void:
	var lagen: Dictionary = {}
	var steht: Dictionary = {}
	for l: Dictionary in Spiel.s.lines:
		var id := int(l.id)
		var m := trassen.masten_von(id)
		var fertig := m.size()
		if l.st == "bau":
			fertig = roundi(m.size() * Spiel.baufortschritt(id))
		for i in fertig:
			if not Spiel.unten(l):
				steht[m[i]] = "ja"
			elif not steht.has(m[i]):
				steht[m[i]] = "nein"
	for m: int in steht:
		var e: Dictionary = trassen.masten[m]
		var art := trassen.art_von(e)
		var lage := trassen.lage_von(e)
		if steht[m] == "nein":
			## Mal nach links, mal nach rechts der Trasse umgefallen
			art = "mast_liegt_" + LIEGT[trassen.spannung_von(e)]
			lage.basis = Basis(Vector3.UP, atan2(-e.u.x, -e.u.y) + (1.0 if m % 2 else -1.0) * (1.1 + Orte.zufall(float(m), 3.0) * 0.7)).scaled(Vector3.ONE * Stuetzen.mass())
		if not lagen.has(art):
			lagen[art] = []
		lagen[art].append(lage)
	for id: String in _fern:
		if not lagen.has(_fern[id].art):
			lagen[_fern[id].art] = []
		lagen[_fern[id].art].append_array(_fern[id].masten)
	for a: Dictionary in trassen.anschluesse():
		var art: String = a.art
		if not lagen.has(art):
			lagen[art] = []
		lagen[art].append(a.lage)
	for art: String in _mengen:
		if not lagen.has(art):
			(_mengen[art] as MultiMeshInstance3D).multimesh.instance_count = 0
	for art: String in lagen:
		if not _mengen.has(art):
			_mengen[art] = _menge(art, self)
		var mm: MultiMesh = (_mengen[art] as MultiMeshInstance3D).multimesh
		mm.instance_count = lagen[art].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, lagen[art][i])
			mm.set_instance_custom_data(i, Color(0, 0.5, 0, 0))


func _menge(art: String, k: Node3D) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = Stuetzen.netz(art)
	var g := MultiMeshInstance3D.new()
	g.multimesh = m
	g.material_override = _mast
	k.add_child(g)
	return g


## Gerissene Seile: haengen von beiden Enden herunter und liegen dazwischen in Schlangen am Boden.
func _wirf_um(e: Dictionary, id: int) -> Node3D:
	var k := Node3D.new()
	var v: int = e.v
	var strecke := trassen.weg(id)
	var enden: Array = [e.stuetzen[0], e.stuetzen[-1]]
	var lang := 0.0
	for i in strecke.size() - 1:
		lang += strecke[i].distance_to(strecke[i + 1])
	var band := _Band.new()
	var zahl: int = enden[0].size()
	for j in zahl:
		var seite: float = lerpf(-0.8, 0.8, j / (zahl - 1.0))
		var riss := lang * (0.35 + 0.3 * Orte.zufall(float(j), float(id) + 0.5))
		## Vom einen Ende bis zum Riss, vom anderen zurueck bis kurz dahinter
		for ende in 2:
			var von: Vector3 = enden[ende][j]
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
		f.position = _schnitt(enden[i]) - Vector3(0, 0.6, 0)
		k.add_child(f)
	var m := _auf(strecke, lang * 0.5)
	## Kurze Leitungen haben keinen Mast, der umfallen koennte. Damit man den Schaden sieht, liegt trotzdem einer da.
	if trassen.masten_von(id).is_empty():
		var g := _menge("mast_liegt_" + LIEGT[v], k)
		g.multimesh.instance_count = 1
		g.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.UP, atan2(-m[1].x, -m[1].y) + 0.9).scaled(Vector3.ONE * Stuetzen.mass()), Vector3(m[0].x, land.boden(m[0].x, m[0].y), m[0].y)))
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
