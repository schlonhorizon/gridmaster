class_name Baeume
extends Node3D
## Baeume, Buesche und Felsen. Sie weichen Bauten, Staedten und Trassen.

const ARTEN := ["nadelbaum_1", "nadelbaum_2", "nadelbaum_3", "laubbaum_1", "laubbaum_2", "laubbaum_3", "busch", "fels_1", "fels_2"]
const ANZAHL := 1700

var land: Land
var leitungen: Leitungen
var verkehr: Verkehr
var _wegstand := -1
var _boden := -1
var _alle: Array[Array] = []
var _mengen: Array[MultiMesh] = []
## Was gerade steht und wofuer schon Platz gemacht ist
var _stehen: Array[Array] = []
var _frei: Dictionary = {}


func baue() -> void:
	var stoffe := [ShaderMaterial.new(), ShaderMaterial.new()]
	for i in 2:
		stoffe[i].shader = preload("res://welt/shader/baum.gdshader")
		stoffe[i].set_shader_parameter("laub", float(i))
	for art: String in ARTEN:
		_alle.append([])
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = Modelle.netz(art)
		_mengen.append(m)
		var k := MultiMeshInstance3D.new()
		k.multimesh = m
		k.material_override = stoffe[1 if art.begins_with("laub") or art == "busch" else 0]
		add_child(k)
	_streue()
	pflanze()


func _rauschen(x: float, y: float) -> float:
	var i := floorf(x)
	var j := floorf(y)
	var f := smoothstep(0.0, 1.0, x - i)
	var g := smoothstep(0.0, 1.0, y - j)
	return lerpf(lerpf(Orte.zufall(i, j), Orte.zufall(i + 1, j), f), lerpf(Orte.zufall(i, j + 1), Orte.zufall(i + 1, j + 1), f), g)


func _streue() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 7
	var n := 0
	var versuche := 0
	var soll := roundi(ANZAHL * pow(float(Spiel.R.karte().R) / 32.0, 2.0))
	while n < soll and versuche < soll * 24:
		versuche += 1
		var x := land.x0 + z.randf() * land.nx * Land.SCHRITT
		var y := land.z0 + z.randf() * land.nz * Land.SCHRITT
		var h := land.hoehe(x, y)
		if h < 0.1 or h > 18.0 or land.fluss(x, y) < 5.2:
			continue
		var b := land.bodenart(x, y)
		var dicht := b.g * 0.66 + b.a * 0.2 + b.b * 0.05
		if _rauschen(x / 12.0 + 3.0, y / 11.0) > dicht + 0.18 and z.randf() > 0.05:
			continue
		var w := z.randf()
		var art := 0
		if w > 0.94:
			art = 7 + z.randi() % 2
		elif w > 0.85:
			art = 6
		elif h > 7.0 or z.randf() > 0.55:
			art = z.randi() % 3
		else:
			art = 3 + z.randi() % 3
		var gross := 0.55 + z.randf() * 0.5 if art < 6 else 0.5 + z.randf() * 0.5
		_alle[art].append([Vector3(x, h - 0.12, y), gross, z.randf()])
		n += 1


## Neu setzen, wenn sich Bauten oder Trassen geaendert haben.
## Kommt nur etwas dazu, muessen die stehenden Baeume nur gegen das Neue geprueft werden.
func pflanze() -> void:
	var frei: Dictionary = {}
	var alle := (Spiel.s.sites as Dictionary).merged(Spiel.planung.orte() if Spiel.planung.an else {})
	for id: String in alle:
		var o: Dictionary = alle[id]
		var r: float = Spiel.arten[o.k].r
		if Orte.STADT.has(o.k):
			r = Orte.STADT[o.k][0]
		if o.has("zellen"):
			for z: Dictionary in o.zellen:
				if z.st != "frei":
					frei["z%s,%s,%s" % [id, z.x, z.z]] = Vector3(z.x, 1.9 if o.k == "windpark" else 3.3, z.z)
			var p := Parkbild.anschluss(o)
			frei["o%s,%s" % [id, p]] = Vector3(p.x, 2.4, p.y)
			continue
		frei["o%s,%s,%s" % [id, o.x, o.z]] = Vector3(o.x, r + 1.2, o.z)
	for l: Dictionary in Spiel.s.lines:
		var w := leitungen.trassen.weg(int(l.id))
		for i in w.size() - 1:
			frei["l%d,%s,%s" % [int(l.id), w[i], w[i + 1]]] = [w[i], w[i + 1], [1.7, 3.0, 4.4][int(l.v)]]
	var fern := leitungen.fernwege()
	for id: String in fern:
		var w: PackedVector2Array = fern[id]
		for i in w.size() - 1:
			frei["f%s,%s,%s" % [id, w[i], w[i + 1]]] = [w[i], w[i + 1], 3.0]
	var weg := _frei.keys().any(func(k: String) -> bool: return not frei.has(k))
	if weg or _stehen.is_empty():
		_stehen = _alle.duplicate()
		_frei = {}
	var orte_: Array[Vector3] = []
	var trassen: Array[Array] = []
	for k: String in frei:
		if not _frei.has(k):
			if frei[k] is Vector3:
				orte_.append(frei[k])
			else:
				trassen.append(frei[k])
	## Strassen aendern sich selten, ihr Platz wird erst beim Setzen ausgespart.
	var wege := verkehr.nr if verkehr else 0
	weg = weg or _wegstand != wege or _boden != land.nr
	if _boden != land.nr:
		_boden = land.nr
		for l in _alle:
			for b: Array in l:
				b[0].y = land.hoehe(b[0].x, b[0].z) - 0.12
	_wegstand = wege
	if orte_.is_empty() and trassen.is_empty() and not weg:
		return
	_frei = frei
	for i in ARTEN.size():
		var vorher: int = _stehen[i].size()
		var da: Array = (_stehen[i] as Array).filter(func(b: Array) -> bool: return _platz(b[0], orte_, trassen))
		_stehen[i] = da
		var stand := da.size()
		da = da.filter(func(b: Array) -> bool: return verkehr == null or not verkehr.belegt(b[0]))
		var m := _mengen[i]
		if m.instance_count > 0 and stand == vorher and not weg:
			continue
		if m.instance_count < _alle[i].size():
			m.instance_count = _alle[i].size()
		m.visible_instance_count = da.size()
		for k in da.size():
			var b := Basis(Vector3.UP, da[k][2] * TAU).scaled(Vector3.ONE * da[k][1])
			m.set_instance_transform(k, Transform3D(b, da[k][0]))
			m.set_instance_custom_data(k, Color(0, da[k][2], 0, 0))


func _platz(p: Vector3, frei: Array[Vector3], trassen: Array[Array]) -> bool:
	for f in frei:
		var dx := p.x - f.x
		var dz := p.z - f.z
		if dx * dx + dz * dz < f.y * f.y:
			return false
	var q := Vector2(p.x, p.z)
	for t in trassen:
		if Geometry2D.get_closest_point_to_segment(q, t[0], t[1]).distance_squared_to(q) < t[2] * t[2]:
			return false
	return true
