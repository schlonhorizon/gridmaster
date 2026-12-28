class_name Planlage
extends RefCounted
## Anordnung im Netzplan: Orte auf einem Raster, Leitungen nur waagerecht, senkrecht oder im Winkel von 45 Grad.
## Was einmal liegt, bleibt liegen. Neues kommt dazu, nur Leitungen unter einem neuen Ort suchen sich einen anderen Weg.

## Abstand der Wegpunkte in der Welt. Orte liegen auf jedem zweiten.
const FEIN := 4.4
const RICHTUNG: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
## Knicke kosten, damit die Linien ruhig bleiben. Zurueck geht nicht.
const KNICK := [0, 7, 24, 70, 9999, 70, 24, 7]
const GETEILT := 9
const NEBEN := 5
const RAND := 7

## Ort -> Rasterpunkt
var ort: Dictionary = {}
## Leitung -> {weg: Array[Vector2i] mit allen Rasterpunkten, ecken: Array[Vector2i], platz: int, a, b}
var wege: Dictionary = {}
## Zaehlt bei jeder Aenderung hoch
var stand := 0

var _punkt: Dictionary = {}
var _kante: Dictionary = {}


func vergiss() -> void:
	ort.clear()
	wege.clear()
	_punkt.clear()
	_kante.clear()
	stand += 1


func welt(id: String) -> Vector2:
	return Vector2(ort[id]) * FEIN


func gleiche_ab() -> void:
	var neu := false
	for id: String in ort.keys():
		if not Spiel.s.sites.has(id):
			_punkt.erase(ort[id])
			ort.erase(id)
			neu = true
	var da := {}
	for l: Dictionary in Spiel.s.lines:
		da[int(l.id)] = l
	for id: int in wege.keys():
		if not da.has(id) or da[id].a != wege[id].a or da[id].b != wege[id].b:
			_nimm_weg(id)
			neu = true
	var orte: Array = (Spiel.s.sites as Dictionary).keys().filter(func(i: String) -> bool: return not ort.has(i))
	## Umspannwerke zuerst, sie sollen in der Mitte ihrer Leitungen liegen.
	var rang := {k = 0, n = 1, c = 2, g = 3, r = 4}
	orte.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = rang[Spiel.art(Spiel.ort(a)).t]
		var rb: int = rang[Spiel.art(Spiel.ort(b)).t]
		return ra < rb if ra != rb else a < b)
	for id: String in orte:
		_setze(id)
		neu = true
	var offen: Array = da.values().filter(func(l: Dictionary) -> bool: return not wege.has(int(l.id)))
	offen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.v) != int(b.v):
			return int(a.v) > int(b.v)
		return float(a.d) < float(b.d) if float(a.d) != float(b.d) else int(a.id) < int(b.id))
	for l: Dictionary in offen:
		_lege(l)
		neu = true
	if neu:
		stand += 1


## Naechster freier Platz am echten Ort. Umlegen, was darunter durchlief.
func _setze(id: String) -> void:
	var w := Spiel.ort(id)
	var m := Vector2(w.x, w.z) / FEIN
	var c := Vector2i((m * 0.5).round())
	var best := Vector2i.ZERO
	var nah := 1e9
	for r in 7:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var p := (c + Vector2i(x, y)) * 2
				var d := Vector2(p).distance_to(m)
				if d < nah and not _punkt.has(p):
					nah = d
					best = p
		if nah < r * 2.0:
			break
	ort[id] = best
	_punkt[best] = id
	for l: int in wege.keys():
		if (wege[l].weg as Array).has(best):
			_nimm_weg(l)


func _nimm_weg(id: int) -> void:
	for k: Vector3i in wege[id].kanten:
		_kante[k].erase(id)
		if (_kante[k] as Dictionary).is_empty():
			_kante.erase(k)
	wege.erase(id)


## Kante unabhaengig von der Laufrichtung: Anfang und Richtung 0 bis 3
static func _name(p: Vector2i, d: int) -> Vector3i:
	if d >= 4:
		p += RICHTUNG[d]
		d -= 4
	return Vector3i(p.x, p.y, d)


func _lege(l: Dictionary) -> void:
	var weg: Array[Vector2i] = []
	## Die zweite Leitung laeuft neben der ersten her.
	for id: int in wege:
		var w: Dictionary = wege[id]
		if w.a == l.a and w.b == l.b:
			weg = w.weg
		elif w.a == l.b and w.b == l.a:
			weg = w.weg.duplicate()
			weg.reverse()
	if weg.is_empty():
		weg = _suche(ort[l.a], ort[l.b])
	var kanten: Array[Vector3i] = []
	var ecken: Array[Vector2i] = [weg[0]]
	var verboten := {}
	var alt := -1
	for i in weg.size() - 1:
		var d := RICHTUNG.find(weg[i + 1] - weg[i])
		if d != alt and i > 0:
			ecken.append(weg[i])
		alt = d
		if d < 0:
			continue
		var k := _name(weg[i], d)
		kanten.append(k)
		if _kante.has(k):
			for v: int in _kante[k].values():
				verboten[v if d < 4 else -v] = true
	ecken.append(weg[-1])
	var platz := 0
	for v: int in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
		if not verboten.has(v):
			platz = v
			break
	for i in weg.size() - 1:
		var d := RICHTUNG.find(weg[i + 1] - weg[i])
		if d >= 0:
			var k := _name(weg[i], d)
			if not _kante.has(k):
				_kante[k] = {}
			_kante[k][int(l.id)] = platz if d < 4 else -platz
	wege[int(l.id)] = {weg = weg, ecken = ecken, kanten = kanten, platz = platz, a = l.a, b = l.b}


static func _luft(p: Vector2i, q: Vector2i) -> int:
	var x := absi(p.x - q.x)
	var y := absi(p.y - q.y)
	return 10 * maxi(x, y) + 4 * mini(x, y)


## Guenstigster Weg auf dem Raster, um alle fremden Orte herum.
func _suche(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var o := Vector2i(mini(a.x, b.x), mini(a.y, b.y)) - Vector2i(RAND, RAND)
	var g := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y)) + Vector2i(RAND, RAND) - o + Vector2i.ONE
	var kosten := PackedInt32Array()
	kosten.resize(g.x * g.y * 8)
	kosten.fill(1 << 30)
	var her := PackedInt32Array()
	her.resize(kosten.size())
	## Zuschlag je Punkt: gesperrt oder dicht an einem fremden Ort
	var zu := PackedInt32Array()
	zu.resize(g.x * g.y)
	for p: Vector2i in _punkt:
		if p == a or p == b:
			continue
		for y in range(-1, 2):
			for x in range(-1, 2):
				var q := p + Vector2i(x, y) - o
				if q.x >= 0 and q.y >= 0 and q.x < g.x and q.y < g.y:
					zu[q.y * g.x + q.x] += 9999 if x == 0 and y == 0 else NEBEN
	var faecher := {}
	var start := a - o
	for d in 8:
		var i := (start.y * g.x + start.x) * 8 + d
		kosten[i] = 0
		her[i] = -1
	var f := _luft(a, b)
	faecher[f] = range((start.y * g.x + start.x) * 8, (start.y * g.x + start.x) * 8 + 8)
	var ende := -1
	var ziel := b - o
	var leer := 0
	while leer < 200:
		if not faecher.has(f) or (faecher[f] as Array).is_empty():
			f += 1
			leer += 1
			continue
		leer = 0
		var i: int = faecher[f].pop_back()
		@warning_ignore("integer_division")
		var n := i / 8
		var d := i & 7
		@warning_ignore("integer_division")
		var p := Vector2i(n % g.x, n / g.x)
		var c := kosten[i]
		if c + _luft(p, ziel) < f:
			continue
		if p == ziel:
			ende = i
			break
		for e in 8:
			var knick: int = KNICK[(e - d) & 7]
			if knick >= 9999 or p == start and e != d:
				continue
			var q := p + RICHTUNG[e]
			if q.x < 0 or q.y < 0 or q.x >= g.x or q.y >= g.y:
				continue
			var m := q.y * g.x + q.x
			if zu[m] >= 9999:
				continue
			var k := c + knick + (14 if e & 1 else 10) + zu[m]
			var teil: Variant = _kante.get(_name(p + o, e))
			if teil != null:
				k += GETEILT * (teil as Dictionary).size()
			var j := m * 8 + e
			if k < kosten[j]:
				kosten[j] = k
				her[j] = i
				var fj := k + _luft(q, ziel)
				if not faecher.has(fj):
					faecher[fj] = []
				faecher[fj].append(j)
	var weg: Array[Vector2i] = []
	if ende < 0:
		## Ganz eingebaut: direkt.
		weg.assign([a, b])
		return weg
	while ende >= 0:
		@warning_ignore("integer_division")
		var n := ende / 8
		@warning_ignore("integer_division")
		weg.append(Vector2i(n % g.x, n / g.x) + o)
		ende = her[ende]
	weg.reverse()
	return weg


## Eigene Orte, fuer den ersten Blick auf den ganzen Plan.
func umriss() -> Rect2:
	var r := Rect2()
	var erst := true
	for id: String in ort:
		if Spiel.meins(Spiel.ort(id)):
			var q := Rect2(welt(id), Vector2.ZERO)
			r = q if erst else r.merge(q)
			erst = false
	## Auch eigene Gebiete, in denen noch nichts steht
	for f: String in Spiel.s.own:
		if not erst:
			r = r.expand(Vector2(Spiel.felder()[f].x, Spiel.felder()[f].z))
	return r.grow(9.0)


## Linienzug im Bild, seitlich versetzt und mit gerundeten Knicken.
static func zug(p: PackedVector2Array, seite: float, rund: float) -> PackedVector2Array:
	var n := p.size()
	if n < 2:
		return p
	var v := PackedVector2Array()
	for i in n:
		var vor := (p[i] - p[maxi(0, i - 1)]).normalized()
		var nach := (p[mini(n - 1, i + 1)] - p[i]).normalized()
		if i == 0:
			vor = nach
		elif i == n - 1:
			nach = vor
		var m := vor.orthogonal() + nach.orthogonal()
		v.append(p[i] - (m / maxf(0.4, m.length_squared() * 0.5) * seite if m.length_squared() > 0.01 else Vector2.ZERO))
	var aus := PackedVector2Array([v[0]])
	for i in range(1, n - 1):
		var a := v[i - 1]
		var b := v[i + 1]
		var r := minf(rund, minf(a.distance_to(v[i]), b.distance_to(v[i])) * 0.45)
		var x := v[i] + (a - v[i]).normalized() * r
		var y := v[i] + (b - v[i]).normalized() * r
		for t in 5:
			aus.append(x.lerp(v[i], t / 4.0).lerp(v[i].lerp(y, t / 4.0), t / 4.0))
	aus.append(v[n - 1])
	return aus
