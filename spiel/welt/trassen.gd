class_name Trassen
extends RefCounted
## Wo Leitungen wirklich langlaufen: Portale stehen ausserhalb der Gebaeude und verteilen sich um den Ort,
## die Strecke geht um fremde Bauwerke herum. Liefern die Regeln `l.weg`, gilt der.

## Halbe Breite von Portal und Seilen je Spannung
const HALB := [1.15, 1.9, 2.8]
const LUFT := 0.7
## Eine zweite Leitung zwischen denselben Orten laeuft daneben.
const NEBEN := [2.6, 4.2, 6.2]
## Hoechstens so weit darf ein Portal von der geraden Richtung abweichen.
const SCHWENK := 1.25

var orte: Orte
var _wege: Dictionary = {}
var _punkte: Dictionary = {}
var _huellen: Dictionary = {}
var _ort_stand: Dictionary = {}
var _mitten: Dictionary = {}
var _portale: Dictionary = {}


## Verlauf in der Ebene von Portal zu Portal
func weg(id: int) -> PackedVector2Array:
	return _wege.get(id, PackedVector2Array())


## Rechnet nur neu, was sich geaendert hat: neue Orte, gewachsene Doerfer, neue Leitungen und was daneben liegt.
func plane() -> void:
	var stand := orte.bau_stand()
	var neu: Array[Vector2] = []
	for id: String in _ort_stand.keys():
		if not stand.has(id):
			neu.append(_punkte[id][0] if not (_punkte[id] as PackedVector2Array).is_empty() else Vector2.ZERO)
			_ort_stand.erase(id)
			_punkte.erase(id)
			_huellen.erase(id)
	for id: String in stand:
		if _ort_stand.get(id) != stand[id]:
			_ort_stand[id] = stand[id]
			var p := orte.grundriss(id)
			_punkte[id] = p
			_huellen[id] = Geometry2D.convex_hull(p) if p.size() > 2 else p
			neu.append(_mitte(id))
	var enden: Dictionary = {}
	var da := {}
	for l: Dictionary in Spiel.s.lines:
		var id := int(l.id)
		da[id] = true
		var a := _mitte(l.a)
		var b := _mitte(l.b)
		var m := _mitten_von(l, a, b, neu)
		var u := (b - a).normalized()
		var neben: Vector2 = Vector2(-u.y, u.x) * (NEBEN[int(l.v)] if int(l.get("n", 0)) > 0 else 0.0)
		_merke_ende(enden, l, l.a, (m[0] if not m.is_empty() else b) + neben, neben, a.distance_to(b))
		_merke_ende(enden, l, l.b, (m[-1] if not m.is_empty() else a) + neben, neben, a.distance_to(b))
	for id: int in _mitten.keys():
		if not da.has(id):
			_mitten.erase(id)
			_wege.erase(id)
	for ort: String in enden:
		var liste: Array = enden[ort]
		var k := [_ort_stand[ort], liste.map(func(e: Dictionary) -> Array: return [e.id, e.ziel, e.halb, e.weit])]
		if not _portale.has(ort) or _portale[ort][0] != k:
			_verteile(ort, liste)
			var p := {}
			for e: Dictionary in liste:
				p[e.id] = e.p
			_portale[ort] = [k, p]
	for l: Dictionary in Spiel.s.lines:
		var id := int(l.id)
		var w := PackedVector2Array([_portale[l.a][1][id]])
		w.append_array(_mitten[id].punkte)
		w.append(_portale[l.b][1][id])
		_wege[id] = w


## Knicke einer Leitung, gemerkt, bis in ihrer Naehe gebaut wird
func _mitten_von(l: Dictionary, a: Vector2, b: Vector2, neu: Array[Vector2]) -> PackedVector2Array:
	var k := [l.a, l.b, a, b, l.get("weg")]
	var alt: Dictionary = _mitten.get(int(l.id), {})
	if not alt.is_empty() and alt.k == k and not neu.any(func(p: Vector2) -> bool: return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 34.0):
		return alt.punkte
	var p := _knicke(l, a, b)
	_mitten[int(l.id)] = {k = k, punkte = p}
	return p


static func _mitte(id: String) -> Vector2:
	var o := Spiel.ort(id)
	return Vector2(o.x, o.z)


func _merke_ende(enden: Dictionary, l: Dictionary, ort: String, ziel: Vector2, neben: Vector2, d: float) -> void:
	if not enden.has(ort):
		enden[ort] = []
	var m := _mitte(ort)
	enden[ort].append({id = int(l.id), ziel = ziel, soll = (ziel - m + neben * 0.2).angle(), w = 0.0, halb = HALB[int(l.v)], weit = maxf(2.0, d * 0.5 - 0.6), p = Vector2.ZERO})


## Erst zeigt jedes Portal zum Ziel, dann schieben sich zu enge Nachbarn auseinander.
func _verteile(ort: String, liste: Array) -> void:
	var m := _mitte(ort)
	liste.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.soll < y.soll if not is_equal_approx(x.soll, y.soll) else x.id < y.id)
	for e: Dictionary in liste:
		e.w = e.soll
	if liste.size() > 1:
		for runde in 24:
			var ruhig := true
			for i in liste.size():
				var e: Dictionary = liste[i]
				var f: Dictionary = liste[(i + 1) % liste.size()]
				if liste.size() == 2 and i == 1:
					break
				var platz := _abstand(m, ort, e) + _abstand(m, ort, f)
				var braucht := 2.0 * asin(minf(0.95, (e.halb + f.halb + 0.35) / maxf(platz, 0.1)))
				var da := wrapf(f.w - e.w, 0.0, TAU)
				if da > PI and liste.size() == 2:
					da -= TAU
				if absf(da) < braucht:
					var schub := (braucht - absf(da)) * 0.5
					var r := 1.0 if da >= 0.0 else -1.0
					e.w = e.soll + clampf(wrapf(e.w - r * schub - e.soll, -PI, PI), -SCHWENK, SCHWENK)
					f.w = f.soll + clampf(wrapf(f.w + r * schub - f.soll, -PI, PI), -SCHWENK, SCHWENK)
					ruhig = false
			if ruhig:
				break
	for e: Dictionary in liste:
		var u := Vector2.from_angle(e.w)
		var t := _abstand(m, ort, e)
		## Auch das Stueck vom Portal zum naechsten Mast darf nicht durchs Dach gehen.
		for versuch in 12:
			e.p = m + u * t
			var r: Vector2 = (e.ziel - e.p).normalized()
			if t >= e.weit or _tiefe(e.p, r, _punkte[ort], e.halb) < -LUFT * 0.5:
				break
			t = minf(t + 0.5, e.weit)


## So weit ist es von der Mitte bis hinter das letzte Haus in dieser Richtung.
func _abstand(m: Vector2, ort: String, e: Dictionary) -> float:
	return clampf(_tiefe(m, Vector2.from_angle(e.w), _punkte[ort], e.halb) + LUFT, 1.2, e.weit)


## Fernster Punkt eines Grundrisses in einem Streifen der halben Breite h, gemessen ab p entlang u.
static func _tiefe(p: Vector2, u: Vector2, punkte: PackedVector2Array, h: float) -> float:
	var n := Vector2(-u.y, u.x)
	var weit := -INF
	for q in punkte:
		var d := q - p
		if absf(d.dot(n)) < h:
			weit = maxf(weit, d.dot(u))
	return weit


# ---------- Um fremde Bauwerke herum ----------
func _knicke(l: Dictionary, a: Vector2, b: Vector2) -> PackedVector2Array:
	var aus := PackedVector2Array()
	if l.has("weg"):
		for q: Variant in l.weg:
			aus.append(Vector2(float(q[0]), float(q[1])))
		return aus
	var h: float = HALB[int(l.v)]
	var nahe: Array[PackedVector2Array] = []
	for id: String in _huellen:
		var p: PackedVector2Array = _huellen[id]
		if id == l.a or id == l.b or p.size() < 3:
			continue
		var m := _mitte(id)
		if Geometry2D.get_closest_point_to_segment(m, a, b).distance_to(m) < 16.0 + h:
			nahe.append(p)
	## Nur was wirklich im Weg steht, kommt dazu. Trifft der Umweg das naechste, noch einmal.
	var sperren: Array[PackedVector2Array] = []
	var ecken := PackedVector2Array([a, b])
	var weg_ := PackedVector2Array([a, b])
	for runde in 6:
		var mehr := false
		for i in range(nahe.size() - 1, -1, -1):
			var innen := Geometry2D.offset_polygon(nahe[i], h + 0.3, Geometry2D.JOIN_MITER)
			if innen.is_empty() or _frei_weg(weg_, innen[0]):
				continue
			sperren.append(innen[0])
			ecken.append_array(Geometry2D.offset_polygon(nahe[i], h + 0.8, Geometry2D.JOIN_MITER)[0])
			nahe.remove_at(i)
			mehr = true
		if not mehr:
			break
		weg_ = _kuerzester(ecken, sperren)
		if weg_.is_empty():
			return aus
	return weg_.slice(1, weg_.size() - 1)


static func _frei_weg(w: PackedVector2Array, sperre: PackedVector2Array) -> bool:
	return Geometry2D.intersect_polyline_with_polygon(w, sperre).is_empty()


## Kuerzester Weg von der ersten zur zweiten Ecke, jeder Knick kostet etwas. Leer, wenn es zu weit wird.
static func _kuerzester(ecken: PackedVector2Array, sperren: Array[PackedVector2Array]) -> PackedVector2Array:
	var n := ecken.size()
	var kosten := PackedFloat32Array()
	kosten.resize(n)
	kosten.fill(INF)
	kosten[0] = 0.0
	var vor := PackedInt32Array()
	vor.resize(n)
	vor.fill(-1)
	var fertig := {}
	while true:
		var k := -1
		for i in n:
			if not fertig.has(i) and kosten[i] < INF and (k < 0 or kosten[i] < kosten[k]):
				k = i
		if k < 0 or k == 1:
			break
		fertig[k] = true
		for i in n:
			var neu := kosten[k] + ecken[k].distance_to(ecken[i]) + 1.5
			if not fertig.has(i) and neu < kosten[i] and _frei(ecken[k], ecken[i], sperren):
				kosten[i] = neu
				vor[i] = k
	var aus := PackedVector2Array()
	if kosten[1] > ecken[0].distance_to(ecken[1]) * 1.6 + 6.0:
		return aus
	var i := 1
	while i >= 0:
		aus.insert(0, ecken[i])
		i = vor[i]
	return aus


static func _frei(p: Vector2, q: Vector2, sperren: Array[PackedVector2Array]) -> bool:
	for s in sperren:
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, q]), s).is_empty():
			return false
	return true
