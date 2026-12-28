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
const KOHLE := ["kohle", "braun", "tagebau", "bergwerk", "lager_k"]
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
## Hoehe schon gelegter Wege je Stelle, damit gemeinsame Stuecke gleich hoch liegen
var _weg_hoehe: Dictionary = {}
## Ort -> Zellen, an denen Strassen hineinfuehren
var _eingaenge: Dictionary = {}
## Aufrunden von Weiten, die frueher fuer Felder mit Radius 32 gedacht waren
var _mass := 1.0


func _ready() -> void:
	_z.seed = 5
	_mass = float(Spiel.R.karte().R) / 32.0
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
			_land.set_point_solid(c, h < 0.35 or h > 19.0 or land.fluss(p.x, p.y) < 4.5)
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
	if nah > pow(30.0 * _mass, 2.0):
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
func gleiche_ab(sofort: bool = false) -> void:
	var land_: Array = []
	var see: Array = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		(see if Groessen.auf_see(o.k) else land_).append([id, o.k, o.x, o.z, Spiel.meins(o), (o.get("zellen", []) as Array).size()])
	see.append(_hat("lager_g"))
	see.append(_anleger())
	var h := hash(land_)
	if h != _stand:
		_stand = h
		_lege_wege()
		orte.mache_platz(self, sofort)
	h = hash(see)
	if h != _seestand:
		_seestand = h
		_lege_fahrwasser()


## Steht irgendwo ein fertiges eigenes Bauwerk dieser Bauart, egal wie gross
func _hat(modell: String) -> bool:
	return Spiel.s.sites.values().any(func(o: Dictionary) -> bool: return str(Spiel.arten[o.k].get("modell", o.k)) == modell and o.st == "ok" and Spiel.meins(o))


func _lege_wege() -> void:
	for c in _gesperrt:
		_land.set_point_solid(c, false)
	for c: Vector2i in _billig:
		_land.set_point_weight_scale(c, _billig[c])
	_gesperrt.clear()
	_billig.clear()
	_belegt.clear()
	_weg_hoehe.clear()
	_eingaenge.clear()
	var ziele: Array[Dictionary] = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if Groessen.auf_see(o.k):
			continue
		if o.has("zellen"):
			for z: Dictionary in o.zellen:
				_sperre(Vector2(z.x, z.z), 2.8)
			_sperre(Parkbild.anschluss(o), 2.4)
			continue
		_sperre(Vector2(o.x, o.z), radius(o) + 0.8)
		if Spiel.meins(o) and (Spiel.arten[o.k].t == "c" or id == "akw"):
			ziele.append(o)
	var neu := {}
	var spuren: Array[PackedVector3Array] = []
	for e: Array in _spannbaum(ziele):
		var w := _strasse(e[0], e[1])
		if w.size() < 3:
			continue
		var k := "%s|%s" % [e[0].id, e[1].id]
		var spur := _profil(w, land.platz_hoehe(e[0].id), land.platz_hoehe(e[1].id), 0.3)
		spuren.append(spur)
		neu[k] = {kurve = _kurve(spur, 0.1), von = e[0].id, nach = e[1].id}
		_merke(w, 1)
	var alt := _wege
	_wege = neu
	var gleis := _plane_gleis()
	if not gleis.is_empty():
		spuren.append(gleis)
	## Erst graben sich alle Wege in den Boden, dann liegen die Baender darauf.
	var nr_ := land.nr
	land.setze_strassen(spuren)
	if land.nr != nr_:
		orte.boden_neu()
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: String in neu:
		_band(b, neu[k].kurve, BREIT, ASPHALT, 0.0, 0.32, RAND)
	for o in ziele:
		if Orte.STADT.has(o.k):
			_pflastere(b, o)
	_lege_gleis(b, gleis)
	b.generate_normals()
	_netz.mesh = b.commit()
	_netz.visible = not neu.is_empty() or not _zug.is_empty()
	nr += 1
	for w in _wagen:
		if not neu.has(w.weg) or (alt[w.weg].kurve as Curve3D).get_baked_length() != (neu[w.weg].kurve as Curve3D).get_baked_length():
			_setze_irgendwo(w)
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
		if best < 62.0 * float(Spiel.R.karte().R) / 32.0:
			aus.append(paar)
		drin.append(paar[1])
		offen.erase(paar[1])
	return aus


## Punkte aller Strassen rund um diesen Ort
func spuren_bei(id: String) -> PackedVector2Array:
	var aus := PackedVector2Array()
	var o := Spiel.ort(id)
	var m := Vector2(o.x, o.z)
	for k: String in _wege:
		for p in (_wege[k].kurve as Curve3D).get_baked_points():
			var q := Vector2(p.x, p.z)
			if q.distance_to(m) < radius(o) + 3.0:
				aus.append(q)
	return aus


## Der Platz rund um Kirche oder Rathaus, in den die Strassen muenden
func _pflastere(b: SurfaceTool, o: Dictionary) -> void:
	var r: float = orte.platz_radius(o.id)
	var m := Vector3(o.x, land.platz_hoehe(o.id) + 0.12, o.z)
	for ring: Array in [[0.0, r + 0.75, ASPHALT, 0.012], [r + 0.75, r + 1.05, RAND, -0.05]]:
		b.set_color(ring[2])
		for i in 20:
			var u := Vector3.RIGHT.rotated(Vector3.UP, -TAU * i / 20.0)
			var v := Vector3.RIGHT.rotated(Vector3.UP, -TAU * (i + 1) / 20.0)
			var h := m + Vector3(0, ring[3], 0)
			for q: Vector3 in [h + u * ring[0], h + u * ring[1], h + v * ring[1]] + ([h + u * ring[0], h + v * ring[1], h + v * ring[0]] if ring[0] > 0.0 else []):
				b.add_vertex(q)


## Wo Fahrzeuge halten: in Siedlungen auf dem Platz in der Mitte, sonst am Tor. zu: Richtung der Einfahrt
func _halt(o: Dictionary, zu: Vector2) -> Vector2:
	var m := Vector2(o.x, o.z)
	if Orte.STADT.has(o.k):
		return m + zu * orte.platz_radius(o.id)
	## Bis unter die Bodenplatte, nie nur bis davor
	return m + _vorn(o) * (orte.tor_weite(o.id, -1.0 if Groessen.am_wasser(o.k) else 1.0) - 0.4)


## Vorn haben die Bauwerke ihr Tor. Am Wasser liegt es auf der Landseite.
func _vorn(o: Dictionary) -> Vector2:
	return Vector2(0, -1 if Groessen.am_wasser(o.k) else 1).rotated(-orte.dreh_von(o.id))


## Freie Zelle am Rand des Ortes. Siedlungen haben mehrere Einfahrten, Bauwerke nur das Tor.
func _tor(o: Dictionary, zu: Vector2) -> Vector2i:
	var m := Vector2(o.x, o.z)
	var stadt := Orte.STADT.has(o.k)
	var hin := (zu - m).angle() if stadt else _vorn(o).angle()
	for c: Vector2i in _eingaenge.get(o.id, []):
		if not stadt or absf(angle_difference((_punkt(c) - m).angle(), hin)) < 1.0:
			return c
	for weiter in 3:
		for i in 13:
			var w := hin + (0.26 * ceilf(i / 2.0)) * (1.0 if i % 2 else -1.0)
			var c := _zelle(m + Vector2.from_angle(w) * (radius(o) + 2.6 + weiter * 1.6))
			if not _land.is_point_solid(c):
				if not _eingaenge.has(o.id):
					_eingaenge[o.id] = []
				_eingaenge[o.id].append(c)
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
	if w.is_empty() or w.size() * Land.SCHRITT > pa.distance_to(pb) * 1.9 + 14.0:
		return PackedVector2Array()
	var p := PackedVector2Array([_halt(a, (_punkt(ta) - pa).normalized())])
	if not Orte.STADT.has(a.k):
		p.append(p[0] + _vorn(a) * clampf((_punkt(ta) - p[0]).dot(_vorn(a)) * 0.6, 0.5, 2.2))
	for c in w:
		p.append(_punkt(c))
		## Spaetere Strassen nehmen denselben Weg und zweigen erst dort ab, wo es noetig ist.
		if not _billig.has(c):
			_billig[c] = _land.get_point_weight_scale(c)
			_land.set_point_weight_scale(c, 0.3)
	var ende := _halt(b, (_punkt(tb) - pb).normalized())
	if not Orte.STADT.has(b.k):
		p.append(ende + _vorn(b) * clampf((_punkt(tb) - ende).dot(_vorn(b)) * 0.6, 0.5, 2.2))
	p.append(ende)
	return _glatt(p, 3)


## Punkte alle Einheit mit einer Hoehe, die sanft steigt und faellt. Enden liegen auf den Bauplaetzen.
func _profil(w: PackedVector2Array, ya: float, yb: float, steil: float) -> PackedVector3Array:
	var flach := Curve2D.new()
	flach.bake_interval = 0.5
	for q in w:
		flach.add_point(q)
	var lang := flach.get_baked_length()
	var n := maxi(2, roundi(lang))
	var aus := PackedVector3Array()
	var fest := PackedByteArray()
	for i in n + 1:
		var q := flach.sample_baked(lang * i / n)
		var c := Vector2i(roundi(q.x), roundi(q.y))
		var y := maxf(land.ohne_strasse(q.x, q.y), Land.SPIEGEL + 0.5)
		fest.append(1 if _weg_hoehe.has(c) else 0)
		aus.append(Vector3(q.x, _weg_hoehe.get(c, y), q.y))
	if not is_nan(ya):
		aus[0].y = ya
	if not is_nan(yb):
		aus[-1].y = yb
	fest[0] = 1
	fest[-1] = 1
	for runde in 14:
		for i in range(1, n):
			if not fest[i]:
				aus[i].y = (aus[i - 1].y + aus[i].y * 2.0 + aus[i + 1].y) * 0.25
	for runde in 6:
		for i in range(1, n):
			if not fest[i]:
				aus[i].y = clampf(aus[i].y, aus[i - 1].y - steil, aus[i - 1].y + steil)
		for i in range(n - 1, 0, -1):
			if not fest[i]:
				aus[i].y = clampf(aus[i].y, aus[i + 1].y - steil, aus[i + 1].y + steil)
	for p in aus:
		_weg_hoehe[Vector2i(roundi(p.x), roundi(p.z))] = p.y
	return aus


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


static func _kurve(p: PackedVector3Array, ueber: float) -> Curve3D:
	var k := Curve3D.new()
	k.bake_interval = 0.5
	k.up_vector_enabled = false
	for q in p:
		k.add_point(q + Vector3(0, ueber, 0))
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
			p.y = maxf(land.genau(p.x, p.z), m.y - 0.16) + 0.1 + ueber - (0.07 if absf(q[0]) > halb else 0.0)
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
func _plane_gleis() -> PackedVector3Array:
	for id: String in Spiel.s.sites:
		var a: Dictionary = Spiel.s.sites[id]
		if not (str(Spiel.arten[a.k].get("modell", a.k)) in KOHLE and Spiel.meins(a)):
			continue
		var m := Vector2(a.x, a.z)
		var b_ := _rand_nahe(m)
		var ta := _tor(a, _punkt(b_))
		if b_.x < 0 or ta.x < 0:
			continue
		var roh := _land.get_id_path(ta, b_)
		if roh.size() <= 12:
			continue
		var w := PackedVector2Array([_halt(a, Vector2.ZERO) + _vorn(a) * 0.5])
		## Nur jeder vierte Punkt, damit die Boegen weit werden
		for i in range(0, roh.size(), 4):
			w.append(_punkt(roh[i]))
		w.append(_punkt(roh[-1]))
		w = _glatt(w, 4)
		_merke(w, 1)
		return _profil(w, NAN, NAN, 0.16)
	return PackedVector3Array()


func _lege_gleis(b: SurfaceTool, spur: PackedVector3Array) -> void:
	var alt: Node3D = _zug.get("k")
	if spur.is_empty():
		if alt:
			alt.queue_free()
		_zug = {}
		return
	var k := _kurve(spur, 0.26)
	_band(b, k, 0.92, SCHOTTER, 0.04)
	var lang := k.get_baked_length()
	b.set_color(HOLZ)
	for i in int(lang / 0.95):
		var s := i * 0.95 + 0.4
		var p := k.sample_baked(s)
		var d := _richtung(k, s)
		var r := Vector3(-d.z, 0, d.x).normalized() * 0.74
		var v := d * 0.17
		p.y = maxf(land.genau(p.x, p.z), p.y - 0.3) + 0.2
		for q: Vector3 in [p - r - v, p - r + v, p + r - v, p + r - v, p - r + v, p + r + v]:
			b.add_vertex(q)
	for x: float in [-0.5, 0.5]:
		_band(b, k, 0.06, SCHIENE, 0.16, 0.0, Color.WHITE, x)
	## Nur zum Lager faehrt ein kurzer Zug.
	var kurz := not KOHLE.slice(0, 4).any(_hat)
	if alt and _zug.kurz != kurz:
		alt.queue_free()
		alt = null
	if alt == null:
		alt = _fahrzeug("kohlezug_kurz" if kurz else "kohlezug", 1.0)
	_zug = {kurz = kurz, k = alt, kurve = k, s = _zug.get("s", lang * 0.5), hin = _zug.get("hin", 1.0), warte = 0.0}


## Naechste freie Zelle am Kartenrand
func _rand_nahe(m: Vector2) -> Vector2i:
	var best := INF
	var aus := Vector2i(-1, -1)
	for i in maxi(land.nx, land.nz):
		for c: Vector2i in [Vector2i(i, 2), Vector2i(i, land.nz - 3), Vector2i(2, i), Vector2i(land.nx - 3, i)]:
			if _land.is_in_boundsv(c) and not _land.is_point_solid(c):
				var w := _punkt(c).distance_to(m)
				if w < best and w > 30.0 * _mass:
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
	for e: Array in [["frachter", 1.5, 1.15], ["gastanker", 1.5, 0.95] if _hat("lager_g") else ["kutter", 1.15, 0.8], ["kutter", 1.15, 0.7]]:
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
		var liegt := {}
		if e[0] == "frachter":
			liegt = _anlegen(frei)
		if not liegt.is_empty():
			## Vom Hafen los und am Ende wieder hin
			wp[0] = liegt.aus
			wp.append(liegt.ein)
			p.append_array(liegt.weg)
		for i in wp.size() - (0 if liegt.is_empty() else 1):
			var stueck := _meer.get_id_path(wp[i], wp[(i + 1) % wp.size()])
			for k in range(0, stueck.size() - 1, 4):
				p.append(_punkt(stueck[k]))
		if p.size() < 8:
			continue
		p = _glatt(p, 4, true)
		p.append(p[0])
		var spur := PackedVector3Array()
		for q in p:
			spur.append(Vector3(q.x, Land.SPIEGEL, q.y))
		var kurve := _kurve(spur, 0.0)
		_schiffe.append({k = _fahrzeug(e[0], e[1]), kurve = kurve, s = _z.randf() * kurve.get_baked_length(), tempo = e[2], halt = kurve.get_closest_offset(Vector3(liegt.platz.x, Land.SPIEGEL, liegt.platz.y)) if not liegt.is_empty() else -1.0, warte = 0.0})


## Der Hafen, den der Frachter anlaeuft: ein eigener, sonst der im eigenen Gebiet. Leer, wenn es keinen gibt.
func _anleger() -> String:
	var aus := ""
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		if Groessen.KAI.has(o.k) and o.st == "ok" and Spiel.gehoert(o.f):
			if o.k == "kohlehafen" or o.get("on", 0):
				return id
			aus = id
	return aus


## Weg am Kai entlang: {weg, platz, ein, aus}. Leer, wenn dort kein Schiff hinkommt.
func _anlegen(frei: Array[Vector2i]) -> Dictionary:
	var id := _anleger()
	if id.is_empty():
		return {}
	var o := Spiel.ort(id)
	var n := Vector2(0, 1).rotated(-orte.dreh_von(id))
	var q := Vector2(n.y, -n.x)
	var platz := Vector2(o.x, o.z) + n * (float(Groessen.KAI[o.k].kante) + 2.0)
	var enden: Array[PackedVector2Array] = []
	for seite: float in [-1.0, 1.0]:
		var gut := PackedVector2Array()
		## So flach wie moeglich hinaus, bei Land im Weg steiler
		for grad in range(15, 80, 8):
			var hin := (q * seite).rotated(deg_to_rad(grad) * signf((q * seite).cross(n)))
			var l := PackedVector2Array([platz + q * seite * 4.0, platz + q * seite * 5.0 + hin * 8.0, platz + q * seite * 5.0 + hin * 18.0])
			var nass := true
			for i in 19:
				nass = nass and land.hoehe(l[0].x + hin.x * i, l[0].y + hin.y * i) < Land.SPIEGEL - 0.4
			if nass:
				gut = l
				break
		if gut.is_empty():
			return {}
		enden.append(gut)
	var naechste := func(p: Vector2) -> Vector2i:
		var best := frei[0]
		for c in frei:
			if _punkt(c).distance_squared_to(p) < _punkt(best).distance_squared_to(p):
				best = c
		return best
	var weg := enden[0].duplicate()
	weg.reverse()
	weg.append(platz)
	weg.append_array(enden[1])
	return {weg = weg, platz = platz, ein = naechste.call(enden[0][2]), aus = naechste.call(enden[1][2])}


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


@warning_ignore_start("integer_division")
func _stelle_wagen() -> void:
	var soll := mini(HOECHSTENS, ceili(_wege.size() * 0.6))
	while _wagen.size() > soll:
		(_wagen.pop_back().k as Node3D).queue_free()
	## Jeder dritte ist ein Lastwagen. Gibt es Lager, bringen einige davon Gas, Oel oder Kohle.
	var schwer: Array[String] = ["lastwagen"]
	if _hat("lager_g") or _hat("lager_o"):
		schwer.append("tankwagen")
	if _hat("lager_k"):
		schwer.append("kohlelaster")
	schwer.reverse()
	for i in _wagen.size():
		if i % 3 == 1 and _wagen[i].art != schwer[(i / 3) % schwer.size()]:
			var alt: Node3D = _wagen[i].k
			_wagen[i].art = schwer[(i / 3) % schwer.size()]
			_wagen[i].k = _fahrzeug(_wagen[i].art, 0.8)
			(_wagen[i].k as Node3D).transform = alt.transform
			alt.queue_free()
	while _wagen.size() < soll:
		var last := _wagen.size() % 3 == 1
		var art := schwer[(_wagen.size() / 3) % schwer.size()] if last else "lieferwagen"
		var w := {art = art, k = _fahrzeug(art, 0.8), weg = "", s = 0.0, hin = true, tempo = 2.3 if last else 2.9, warte = 0.0, wende = {}}
		_wagen.append(w)
		_setze_irgendwo(w)


@warning_ignore_restore("integer_division")
func _setze_irgendwo(w: Dictionary) -> void:
	var l := _wege.keys()
	w.weg = l[_z.randi() % l.size()] if not l.is_empty() else ""
	w.wende = {}
	w.warte = 0.0
	w.hin = _z.randf() < 0.5
	w.s = _z.randf() * (_wege[w.weg].kurve as Curve3D).get_baked_length() if w.weg else 0.0
	(w.k as Node3D).visible = w.weg != ""


## Ort und Richtung auf der rechten Spur nach s Einheiten
func _auf_spur(weg: String, s: float, hin: bool) -> Array[Vector3]:
	var kurve: Curve3D = _wege[weg].kurve
	var t := s if hin else kurve.get_baked_length() - s
	var d := _richtung(kurve, t) * (1.0 if hin else -1.0)
	var p := kurve.sample_baked(t) + Vector3(-d.z, 0, d.x).normalized() * 0.36
	p.y = maxf(p.y - 0.1, land.hoehe(p.x, p.z)) + 0.11
	return [p, d]


## Angekommen: kurz stehen, dann auf dem Platz oder vor dem Tor wenden und auf dem naechsten Weg weiter
func _komme_an(w: Dictionary) -> void:
	var ort: String = _wege[w.weg].nach if w.hin else _wege[w.weg].von
	var da := _auf_spur(w.weg, (_wege[w.weg].kurve as Curve3D).get_baked_length(), w.hin)
	var l: Array = _wege.keys().filter(func(k: String) -> bool: return ort in [_wege[k].von, _wege[k].nach])
	## Lieber weiter als zurueck, wo er herkam
	if l.size() > 1:
		l.erase(w.weg)
	w.weg = l[_z.randi() % l.size()]
	w.hin = _wege[w.weg].von == ort
	w.s = 0.0
	w.warte = 3.0 + _z.randf() * 8.0
	var o := Spiel.ort(ort)
	w.wende = {a = da, b = _auf_spur(w.weg, 0.0, w.hin), m = Vector3(o.x, da[0].y, o.z), rund = Orte.STADT.has(o.k), t = 0.0}


## Um die Kirche herum oder auf der Stelle
func _wende(w: Dictionary, weiter: float) -> void:
	var q: Dictionary = w.wende
	var a: Vector3 = q.a[0] - q.m
	var b: Vector3 = q.b[0] - q.m
	var wa := atan2(a.z, a.x)
	var bogen := angle_difference(wa, atan2(b.z, b.x)) if q.rund else 0.0
	q.t += weiter / clampf(absf(bogen) * Vector2(a.x, a.z).length() / 1.6, 1.3, 6.0)
	if q.t >= 1.0:
		w.wende = {}
		return
	var t := smoothstep(0.0, 1.0, q.t)
	var p: Vector3 = (q.a[0] as Vector3).lerp(q.b[0], t)
	var von := atan2(q.a[1].x, q.a[1].z)
	var bis := atan2(q.b[1].x, q.b[1].z)
	var blick := lerp_angle(von, bis, t)
	if absf(bogen) > 0.5:
		var r := lerpf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length(), t)
		var g := wa + bogen * t
		p = q.m + Vector3(cos(g) * r, 0, sin(g) * r)
		var quer := atan2(-sin(g) * signf(bogen), cos(g) * signf(bogen))
		blick = lerp_angle(lerp_angle(von, quer, smoothstep(0.0, 0.25, q.t)), bis, smoothstep(0.75, 1.0, q.t))
	p.y = land.hoehe(p.x, p.z) + 0.11
	_setze(w.k, p, Vector3(sin(blick), 0, cos(blick)), float((w.k as Node3D).get_meta("gross")))


static func _setze(k: Node3D, p: Vector3, d: Vector3, gross: float) -> void:
	var x := Vector3.UP.cross(d).normalized()
	k.transform = Transform3D(Basis(x, d.cross(x).normalized(), d).scaled(Vector3.ONE * maxf(0.01, gross)), p)


func _process(dt: float) -> void:
	_fahrt = move_toward(_fahrt, 1.0 if Spiel.tempo > 0 and Spiel.halt == 0 else 0.45, dt)
	var weiter := dt * _fahrt
	for w in _wagen:
		if w.weg == "":
			continue
		if w.warte > 0.0:
			w.warte -= weiter
			continue
		if not w.wende.is_empty():
			_wende(w, weiter)
			continue
		w.s += weiter * w.tempo
		var lang := (_wege[w.weg].kurve as Curve3D).get_baked_length()
		var q := _auf_spur(w.weg, minf(w.s, lang), w.hin)
		_setze(w.k, q[0], q[1], float((w.k as Node3D).get_meta("gross")))
		if w.s >= lang:
			_komme_an(w)
	for f in _schiffe:
		var kurve: Curve3D = f.kurve
		var lang := kurve.get_baked_length()
		if f.warte > 0.0:
			f.warte -= weiter
		else:
			## Vor dem Kai langsamer, dann laden
			var rest := fposmod(float(f.halt) - f.s, lang) if f.halt >= 0.0 else INF
			var geht: float = weiter * f.tempo * clampf(minf(rest, lang - rest) / 9.0 + 0.12, 0.12, 1.0) if f.halt >= 0.0 else weiter * f.tempo
			if rest > 0.0 and geht >= rest:
				geht = rest + 0.001
				f.warte = 45.0
			f.s = fposmod(f.s + geht, lang)
		var a := kurve.sample_baked(fposmod(f.s - 2.5, lang))
		var b := kurve.sample_baked(fposmod(f.s + 2.5, lang))
		_setze(f.k, kurve.sample_baked(f.s) + Vector3(0, sin(Time.get_ticks_msec() * 0.0011 + f.tempo * 9.0) * 0.03, 0), (b - a).normalized(), f.k.get_meta("gross"))
	if not _zug.is_empty():
		_fahre_zug(weiter)


## Faehrt zum Kraftwerk, wird entladen und rollt wieder hinaus.
func _fahre_zug(weiter: float) -> void:
	var kurve: Curve3D = _zug.kurve
	var halb: float = 3.0 if _zug.kurz else 4.3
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
