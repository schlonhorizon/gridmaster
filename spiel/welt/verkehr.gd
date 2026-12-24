class_name Verkehr
extends Node3D
## Etwas Leben auf der Karte: Strassen zwischen den Orten mit wenigen Lieferwagen und Lastwagen,
## Schiffe auf dem Meer und ein Kohlezug, sobald es Kohle gibt. Reine Zier, rechnet nichts.

const BREIT := 0.72
const FEIN := 1.0
const ASPHALT := Color("#a59d8e")
const RAND := Color("#c3b797")
const SCHOTTER := Color("#a0968a")
const HOLZ := Color("#6d5a46")
const SCHIENE := Color("#565452")
const KOHLE := ["kohle", "braun", "tagebau", "bergwerk"]
const HOECHSTENS := 9

var land: Land
var orte: Orte
## Aendert sich, wenn Wege neu liegen. Die Baeume machen dann Platz.
var nr := 0
var _land := AStarGrid2D.new()
var _meer := AStarGrid2D.new()
## Zellen, die nur wegen eines Bauwerks gesperrt oder wegen einer Strasse billiger sind: {Zelle: Gewicht}
var _gesperrt: Array[Vector2i] = []
var _billig: Dictionary = {}
var _stand := 0
var _seestand := 0
## {Schluessel: {kurve, von, nach}}
var _wege: Dictionary = {}
var _belegt: Dictionary = {}
var _netz := MeshInstance3D.new()
var _wagen: Array[Dictionary] = []
var _schiffe: Array[Dictionary] = []
var _zug: Dictionary = {}
var _z := RandomNumberGenerator.new()
var _fahrt := 0.45


func _ready() -> void:
	_z.seed = 5
	add_child(_netz)
	_netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_netz.material_override = orte.stoff()
	for g: AStarGrid2D in [_land, _meer]:
		g.region = Rect2i(0, 0, land.nx, land.nz)
		g.cell_size = Vector2.ONE * Land.SCHRITT
		g.offset = Vector2(land.x0, land.z0)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.update()
	for j in land.nz:
		for i in land.nx:
			var c := Vector2i(i, j)
			var p := _punkt(c)
			var h := land.hoehe(p.x, p.y)
			var steil := maxf(absf(land.hoehe(p.x + 2.0, p.y) - land.hoehe(p.x - 2.0, p.y)), absf(land.hoehe(p.x, p.y + 2.0) - land.hoehe(p.x, p.y - 2.0)))
			_land.set_point_solid(c, h < 0.35 or h > 15.0 or land.fluss(p.x, p.y) < 4.5)
			_land.set_point_weight_scale(c, 1.0 + steil * 1.6 + Orte.zufall(floorf(p.x / 7.0), floorf(p.y / 7.0)) * 0.9)
			_meer.set_point_solid(c, not _tief(p))


func _punkt(c: Vector2i) -> Vector2:
	return Vector2(land.x0 + c.x * Land.SCHRITT, land.z0 + c.y * Land.SCHRITT)


func _zelle(p: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi((p.x - land.x0) / Land.SCHRITT), 0, land.nx - 1), clampi(roundi((p.y - land.z0) / Land.SCHRITT), 0, land.nz - 1))


## Offenes Wasser, auch rundherum, und nicht draussen im Dunst
func _tief(p: Vector2) -> bool:
	if land.fluss(p.x, p.y) < 7.0 or land.hoehe(p.x, p.y) > Land.SPIEGEL - 0.5:
		return false
	var nah := INF
	for f: Dictionary in Spiel.felder().values():
		nah = minf(nah, p.distance_squared_to(Vector2(f.x, f.z)))
	if nah > 30.0 * 30.0:
		return false
	for q: Vector2 in [Vector2.ZERO, Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
		if land.hoehe(p.x + q.x, p.y + q.y) > Land.SPIEGEL - 0.5:
			return false
	return true


static func radius(o: Dictionary) -> float:
	return float(Orte.STADT[o.k][0]) if Orte.STADT.has(o.k) else float(Spiel.arten[o.k].r)


## Liegt hier eine Strasse oder ein Gleis?
func belegt(p: Vector3) -> bool:
	return _belegt.has(Vector2i(roundi(p.x), roundi(p.z)))


# ---------- Wege legen ----------
func gleiche_ab() -> void:
	var land_: Array = []
	var see: Array = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		(see if Groessen.auf_see(o.k) else land_).append([id, o.k, o.x, o.z, Spiel.meins(o)])
	var h := hash(land_)
	if h != _stand:
		_stand = h
		_lege_wege()
	h = hash(see)
	if h != _seestand:
		_seestand = h
		_lege_fahrwasser()


func _lege_wege() -> void:
	for c in _gesperrt:
		_land.set_point_solid(c, false)
	for c: Vector2i in _billig:
		_land.set_point_weight_scale(c, _billig[c])
	_gesperrt.clear()
	_billig.clear()
	_belegt.clear()
	var ziele: Array[Dictionary] = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if Groessen.auf_see(o.k):
			continue
		_sperre(Vector2(o.x, o.z), radius(o) + 0.8)
		if Spiel.meins(o) and (Spiel.arten[o.k].t == "c" or id == "akw"):
			ziele.append(o)
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var neu := {}
	for e: Array in _spannbaum(ziele):
		var w := _strasse(e[0], e[1])
		if w.size() < 3:
			continue
		var k := "%s|%s" % [e[0].id, e[1].id]
		var kurve := _kurve(w, 0.1)
		neu[k] = {kurve = kurve, von = e[0].id, nach = e[1].id}
		_band(b, kurve, BREIT, ASPHALT, 0.0, 0.32, RAND)
		_merke(w, 1)
	var alt := _wege
	_wege = neu
	_lege_gleis(b)
	b.generate_normals()
	_netz.mesh = b.commit()
	_netz.visible = not neu.is_empty() or not _zug.is_empty()
	nr += 1
	for w in _wagen:
		if not neu.has(w.weg) or (alt[w.weg].kurve as Curve3D).get_baked_length() != (neu[w.weg].kurve as Curve3D).get_baked_length():
			w.weg = ""
			(w.k as Node3D).visible = false
	_stelle_wagen()


func _sperre(p: Vector2, r: float) -> void:
	var m := _zelle(p)
	var n := ceili(r / Land.SCHRITT)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var c := m + Vector2i(i, j)
			if _land.is_in_boundsv(c) and not _land.is_point_solid(c) and _punkt(c).distance_to(p) < r:
				_land.set_point_solid(c, true)
				_gesperrt.append(c)


## Kuerzestes Netz, das alle Orte verbindet
static func _spannbaum(ziele: Array[Dictionary]) -> Array:
	var aus: Array = []
	if ziele.is_empty():
		return aus
	var drin: Array[Dictionary] = [ziele[0]]
	var offen := ziele.slice(1)
	while not offen.is_empty():
		var best := INF
		var paar: Array = []
		for a in drin:
			for b: Dictionary in offen:
				var w := Vector2(a.x - b.x, a.z - b.z).length()
				if w < best:
					best = w
					paar = [a, b]
		if best < 62.0:
			aus.append(paar)
		drin.append(paar[1])
		offen.erase(paar[1])
	return aus


## Freie Zelle am Rand des Ortes, moeglichst in Richtung des Ziels
func _tor(o: Dictionary, zu: Vector2) -> Vector2i:
	var m := Vector2(o.x, o.z)
	var hin := (zu - m).angle()
	for weiter in 3:
		for i in 13:
			var w := hin + (0.26 * ceilf(i / 2.0)) * (1.0 if i % 2 else -1.0)
			var c := _zelle(m + Vector2.from_angle(w) * (radius(o) + 2.6 + weiter * 1.6))
			if not _land.is_point_solid(c):
				return c
	return Vector2i(-1, -1)


func _strasse(a: Dictionary, b: Dictionary) -> PackedVector2Array:
	var pa := Vector2(a.x, a.z)
	var pb := Vector2(b.x, b.z)
	var ta := _tor(a, pb)
	var tb := _tor(b, pa)
	if ta.x < 0 or tb.x < 0:
		return PackedVector2Array()
	var w := _land.get_id_path(ta, tb)
	if w.is_empty() or w.size() * Land.SCHRITT > pa.distance_to(pb) * 2.4 + 20.0:
		return PackedVector2Array()
	var p := PackedVector2Array([pa.lerp(_punkt(ta), (radius(a) * 0.8) / maxf(1.0, pa.distance_to(_punkt(ta))))])
	for c in w:
		p.append(_punkt(c))
		## Spaetere Strassen nehmen denselben Weg und zweigen erst dort ab, wo es noetig ist.
		if not _billig.has(c):
			_billig[c] = _land.get_point_weight_scale(c)
			_land.set_point_weight_scale(c, 0.3)
	p.append(pb.lerp(_punkt(tb), (radius(b) * 0.8) / maxf(1.0, pb.distance_to(_punkt(tb)))))
	return _glatt(p, 3)


## Ecken abschneiden
static func _glatt(p: PackedVector2Array, mal: int, zu: bool = false) -> PackedVector2Array:
	for n in mal:
		var q := PackedVector2Array()
		if not zu:
			q.append(p[0])
		for i in p.size() if zu else p.size() - 1:
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			q.append(a.lerp(b, 0.25))
			q.append(a.lerp(b, 0.75))
		if not zu:
			q.append(p[-1])
		p = q
	return p


func _kurve(p: PackedVector2Array, ueber: float, wasser: bool = false) -> Curve3D:
	var k := Curve3D.new()
	k.bake_interval = 0.5
	for q in p:
		k.add_point(Vector3(q.x, Land.SPIEGEL if wasser else land.hoehe(q.x, q.y) + ueber, q.y))
	return k


func _merke(p: PackedVector2Array, breit: int) -> void:
	for i in p.size() - 1:
		var n := maxi(1, ceili(p[i].distance_to(p[i + 1])))
		for k in n:
			var q := p[i].lerp(p[i + 1], float(k) / n)
			for x in range(-breit, breit + 1):
				for z in range(-breit, breit + 1):
					_belegt[Vector2i(roundi(q.x) + x, roundi(q.y) + z)] = true


## Ein Band laengs der Kurve, das jedem Buckel folgt. seite: Abstand der Bandmitte von der Kurve
func _band(b: SurfaceTool, kurve: Curve3D, halb: float, farbe: Color, ueber: float, saum: float = 0.0, saumfarbe: Color = Color.WHITE, seite: float = 0.0) -> void:
	var lang := kurve.get_baked_length()
	var n := maxi(1, ceili(lang / FEIN))
	var quer: Array = [[-halb, farbe], [0.0, farbe], [halb, farbe]]
	if saum > 0.0:
		quer = [[-halb - saum, saumfarbe], [-halb, saumfarbe]] + quer + [[halb, saumfarbe], [halb + saum, saumfarbe]]
	var vorher: Array = []
	for i in n + 1:
		var s := lang * i / n
		var m := kurve.sample_baked(s)
		var d := _richtung(kurve, s)
		var rechts := Vector3(-d.z, 0, d.x).normalized()
		var reihe: Array = []
		for q: Array in quer:
			var p := m + rechts * (float(q[0]) + seite)
			p.y = maxf(land.hoehe(p.x, p.z), m.y - 0.16) + 0.1 + ueber - (0.07 if absf(q[0]) > halb else 0.0)
			reihe.append(p)
		if not vorher.is_empty():
			for k in quer.size() - 1:
				if is_equal_approx(quer[k][0], quer[k + 1][0]):
					continue
				b.set_color(quer[k + 1][1] if quer[k][1] == quer[k + 1][1] else quer[k][1])
				for v: Vector3 in [vorher[k], reihe[k], vorher[k + 1], vorher[k + 1], reihe[k], reihe[k + 1]]:
					b.add_vertex(v)
		vorher = reihe


static func _richtung(k: Curve3D, s: float) -> Vector3:
	var lang := k.get_baked_length()
	var d := k.sample_baked(minf(lang, s + 0.6)) - k.sample_baked(maxf(0.0, s - 0.6))
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


# ---------- Gleis und Kohlezug ----------
func _lege_gleis(b: SurfaceTool) -> void:
	var alt: Node3D = _zug.get("k")
	var kohle: Array[Dictionary] = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if str(Spiel.arten[o.k].get("modell", o.k)) in KOHLE and Spiel.meins(o):
			kohle.append(o)
	var w := PackedVector2Array()
	for a in kohle:
		var m := Vector2(a.x, a.z)
		var b_ := _rand_nahe(m)
		var ta := _tor(a, _punkt(b_))
		if b_.x >= 0 and ta.x >= 0:
			var roh := _land.get_id_path(ta, b_)
			## Nur jeder vierte Punkt, damit die Boegen weit werden
			for i in range(0, roh.size(), 4):
				w.append(_punkt(roh[i]))
			if roh.size() > 12:
				w.append(_punkt(roh[-1]))
				w = _glatt(w, 4)
				break
			w.clear()
	if w.size() < 4:
		if alt:
			alt.queue_free()
		_zug = {}
		return
	var k := _kurve(w, 0.26)
	_band(b, k, 0.92, SCHOTTER, 0.04)
	var lang := k.get_baked_length()
	b.set_color(HOLZ)
	for i in int(lang / 0.95):
		var s := i * 0.95 + 0.4
		var p := k.sample_baked(s)
		var d := _richtung(k, s)
		var r := Vector3(-d.z, 0, d.x).normalized() * 0.74
		var v := d * 0.17
		p.y = land.hoehe(p.x, p.z) + 0.2
		for q: Vector3 in [p - r - v, p - r + v, p + r - v, p + r - v, p - r + v, p + r + v]:
			b.add_vertex(q)
	for x: float in [-0.5, 0.5]:
		_band(b, k, 0.06, SCHIENE, 0.16, 0.0, Color.WHITE, x)
	_merke(w, 1)
	if alt == null:
		alt = _fahrzeug("kohlezug", 1.0)
	_zug = {k = alt, kurve = k, s = _zug.get("s", lang * 0.5), hin = _zug.get("hin", 1.0), warte = 0.0}


## Naechste freie Zelle am Kartenrand
func _rand_nahe(m: Vector2) -> Vector2i:
	var best := INF
	var aus := Vector2i(-1, -1)
	for i in maxi(land.nx, land.nz):
		for c: Vector2i in [Vector2i(i, 2), Vector2i(i, land.nz - 3), Vector2i(2, i), Vector2i(land.nx - 3, i)]:
			if _land.is_in_boundsv(c) and not _land.is_point_solid(c):
				var w := _punkt(c).distance_to(m)
				if w < best and w > 30.0:
					best = w
					aus = c
	return aus


# ---------- Schiffe ----------
func _lege_fahrwasser() -> void:
	for j in land.nz:
		for i in land.nx:
			_meer.set_point_solid(Vector2i(i, j), not _tief(_punkt(Vector2i(i, j))))
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if Groessen.auf_see(o.k):
			_meer.fill_solid_region(Rect2i(_zelle(Vector2(o.x, o.z)) - Vector2i.ONE * 5, Vector2i.ONE * 11), true)
	for s in _schiffe:
		(s.k as Node3D).queue_free()
	_schiffe.clear()
	var frei := _groesstes_meer()
	if frei.size() < 150:
		return
	_z.seed = 11
	for e: Array in [["frachter", 1.5, 1.15], ["kutter", 1.15, 0.8], ["kutter", 1.15, 0.7]]:
		var wp: Array[Vector2i] = [frei[_z.randi() % frei.size()]]
		for n in 3:
			## Der entfernteste aus einer Handvoll, damit die Runde gross wird
			var best := frei[0]
			var weit := -1.0
			for v in 14:
				var c := frei[_z.randi() % frei.size()]
				var w := INF
				for q in wp:
					w = minf(w, Vector2(c - q).length())
				if w > weit:
					weit = w
					best = c
			wp.append(best)
		var p := PackedVector2Array()
		for i in wp.size():
			var stueck := _meer.get_id_path(wp[i], wp[(i + 1) % wp.size()])
			for k in range(0, stueck.size() - 1, 4):
				p.append(_punkt(stueck[k]))
		if p.size() < 8:
			continue
		p = _glatt(p, 4, true)
		p.append(p[0])
		var kurve := _kurve(p, 0.0, true)
		_schiffe.append({k = _fahrzeug(e[0], e[1]), kurve = kurve, s = _z.randf() * kurve.get_baked_length(), tempo = e[2]})


func _groesstes_meer() -> Array[Vector2i]:
	var gesehen := {}
	var best: Array[Vector2i] = []
	for j in range(0, land.nz, 3):
		for i in range(0, land.nx, 3):
			var c := Vector2i(i, j)
			if gesehen.has(c) or _meer.is_point_solid(c):
				continue
			var hier: Array[Vector2i] = [c]
			gesehen[c] = true
			var n := 0
			while n < hier.size():
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := hier[n] + d
					if _meer.is_in_boundsv(q) and not gesehen.has(q) and not _meer.is_point_solid(q):
						gesehen[q] = true
						hier.append(q)
				n += 1
			if hier.size() > best.size():
				best = hier
	return best


# ---------- Fahren ----------
func _fahrzeug(art: String, gross: float) -> Node3D:
	var m := Modelle.erzeuge(art)
	for c in m.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = orte.stoff()
			(c as MeshInstance3D).set_instance_shader_parameter("strom", 1.0)
	var k := Node3D.new()
	k.set_meta("gross", gross)
	k.add_child(m)
	add_child(k)
	return k


func _stelle_wagen() -> void:
	var soll := mini(HOECHSTENS, ceili(_wege.size() * 0.6))
	while _wagen.size() > soll:
		(_wagen.pop_back().k as Node3D).queue_free()
	while _wagen.size() < soll:
		var last := _wagen.size() % 3 == 1
		var k := _fahrzeug("lastwagen" if last else "lieferwagen", 0.8)
		k.visible = false
		_wagen.append({k = k, weg = "", ort = "", s = 0.0, hin = true, tempo = 2.3 if last else 2.9, warte = _z.randf() * 9.0})


## Der naechste Weg ab dem Ort, an dem der Wagen steht
func _naechster(w: Dictionary) -> void:
	var l: Array = _wege.keys().filter(func(k: String) -> bool: return w.ort in [_wege[k].von, _wege[k].nach])
	if l.is_empty():
		l = _wege.keys()
	if l.is_empty():
		return
	var k: String = l[_z.randi() % l.size()]
	w.hin = _wege[k].nach != w.ort
	w.weg = k
	w.s = 0.0


static func _setze(k: Node3D, p: Vector3, d: Vector3, gross: float) -> void:
	var x := Vector3.UP.cross(d).normalized()
	k.transform = Transform3D(Basis(x, d.cross(x).normalized(), d).scaled(Vector3.ONE * maxf(0.01, gross)), p)


func _process(dt: float) -> void:
	_fahrt = move_toward(_fahrt, 1.0 if Spiel.tempo > 0 and Spiel.halt == 0 else 0.45, dt)
	var weiter := dt * _fahrt
	for w in _wagen:
		var k: Node3D = w.k
		if w.warte > 0.0:
			w.warte -= weiter
			continue
		if w.weg == "":
			_naechster(w)
			if w.weg == "":
				continue
			k.visible = true
		var kurve: Curve3D = _wege[w.weg].kurve
		var lang := kurve.get_baked_length()
		w.s += weiter * w.tempo
		if w.s >= lang:
			w.ort = _wege[w.weg].nach if w.hin else _wege[w.weg].von
			w.weg = ""
			w.warte = 3.0 + _z.randf() * 9.0
			k.visible = false
			continue
		var s: float = w.s if w.hin else lang - w.s
		var d := _richtung(kurve, s) * (1.0 if w.hin else -1.0)
		var p := kurve.sample_baked(s) + Vector3(-d.z, 0, d.x).normalized() * 0.36
		p.y = maxf(p.y - 0.1, land.hoehe(p.x, p.z)) + 0.11
		_setze(k, p, d, float(k.get_meta("gross")) * smoothstep(0.0, 1.4, minf(w.s, lang - w.s)))
	for f in _schiffe:
		var kurve: Curve3D = f.kurve
		var lang := kurve.get_baked_length()
		f.s = fposmod(f.s + weiter * f.tempo, lang)
		var a := kurve.sample_baked(fposmod(f.s - 2.5, lang))
		var b := kurve.sample_baked(fposmod(f.s + 2.5, lang))
		_setze(f.k, kurve.sample_baked(f.s) + Vector3(0, sin(Time.get_ticks_msec() * 0.0011 + f.tempo * 9.0) * 0.03, 0), (b - a).normalized(), f.k.get_meta("gross"))
	if not _zug.is_empty():
		_fahre_zug(weiter)


## Faehrt zum Kraftwerk, wird entladen und rollt wieder hinaus.
func _fahre_zug(weiter: float) -> void:
	var kurve: Curve3D = _zug.kurve
	var halb := 4.3
	var ende := kurve.get_baked_length() - halb
	if _zug.warte > 0.0:
		_zug.warte -= weiter
	else:
		_zug.s = clampf(_zug.s + weiter * 2.0 * _zug.hin, halb, ende)
		if _zug.s <= halb or _zug.s >= ende:
			_zug.hin = 1.0 if _zug.s <= halb else -1.0
			_zug.warte = 12.0
	var a := kurve.sample_baked(_zug.s - 2.8)
	var b := kurve.sample_baked(_zug.s + 2.8)
	## Die Kurve beginnt am Kraftwerk, die Lok zeigt dorthin.
	_setze(_zug.k, (a + b) * 0.5 + Vector3(0, 0.05, 0), (a - b).normalized(), 1.0)
