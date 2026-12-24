class_name Trassen
extends RefCounted
## Wo Leitungen wirklich langlaufen. Jedes Bauwerk hat einen Anschluss, Umspannwerke haben Felder.
## Dazwischen steht jede Leitung auf einer Folge von Masten. Masten gehoeren niemandem allein:
## Laufen zwei Leitungen ein Stueck gemeinsam, stehen sie auf denselben. Rechnerisch bleiben es zwei.
## Was einmal steht, bleibt stehen. Neue Leitungen lehnen sich an bestehende an.

## Halbe Breite eines Masts mit Seilen je Spannung
const HALB := [0.8, 1.35, 2.0]
const ABSTAND := [5.4, 9.0, 13.0]
## Ein Meter auf einem vorhandenen Mast kostet nur so viel wie auf eigenen.
const GEMEINSAM := 0.45
## Hoechstens so viel laenger darf eine Leitung werden, um sich einen Mast zu teilen.
const UMWEG := 1.22
const RICHTUNGEN := 12
## So weit steht der Anschlussmast vor der Wand.
const VOR := 0.75
## Um so viel hoeher stehen Masten, die eine gleich hohe Leitung ueberqueren.
const HOCH := 1.42

var orte: Orte
var land: Land
var _huellen: Dictionary = {}
var _ort_stand: Dictionary = {}
## Je Bauwerk {werk, p, w, nr, v}: Anschlussmast oder gedrehtes Umspannwerk
var _enden: Dictionary = {}
## Je Leitung {k, von, bis, m}: Enden und die Nummern ihrer Masten
var _wege: Dictionary = {}
## Je Mast {p, u, l, hoch, links}: Platz, Blickrichtung, Leitungen, ueberhoeht, welche Leitung links haengt
var masten: Dictionary = {}
var _naechster := 0
var _felder: Dictionary = {}
var _punkte: Dictionary = {}
## Woraus zuletzt gerechnet wurde, insgesamt und je Bauwerk
var _stand := 0
var _boden := -1
var _wahl_stand: Dictionary = {}
## Die Leitung, die gerade gelegt wird, braucht ihre Masten fuer sich allein.
var _allein := false


# ---------- Fragen ----------
## Verlauf in der Ebene von Anschluss zu Anschluss
func weg(id: int) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for q: PackedVector3Array in _punkte.get(id, []):
		var m := Vector3.ZERO
		for p in q:
			m += p
		m /= q.size()
		aus.append(Vector2(m.x, m.z))
	return aus


## Je Stuetze die Seilpunkte in fester Reihenfolge
func punkte(id: int) -> Array:
	return _punkte.get(id, [])


## Einzelleitung, zwei Stromkreise oder Erdkabel
static func _wie(l: Dictionary) -> int:
	return 3 if l.get("kabel", 0) else int(l.get("sys", 1))


func masten_von(id: int) -> Array:
	return _wege[id].m if _wege.has(id) else []


## Bauwerke mit Anschlussmast: [{ort, v, lage}]
func anschluesse() -> Array:
	var aus: Array = []
	for id: String in _enden:
		var e: Dictionary = _enden[id]
		if not e.werk:
			var kabel := Spiel.leitungen_von(id).all(func(l: Dictionary) -> bool: return bool(l.get("kabel", 0)))
			aus.append({ort = id, art = "kabelende_20" if kabel else ("abzweig_" if e.mast else "anschluss_") + Stuetzen.KV[e.v], lage = Transform3D(Basis(Vector3.UP, atan2(e.aus.x, e.aus.y)).scaled(Vector3.ONE * Stuetzen.mass()), Vector3(e.p.x, land.boden(e.p.x, e.p.y), e.p.y))})
	return aus


## So wird ein Mast gebaut: seine Leitungen, die hoechste Spannung zuerst.
func art_von(m: Dictionary) -> String:
	if m.l.size() == 1 and _wege[m.l[0]].wie == 2:
		return "mast_%s_2" % Leitungen.EBENE[_wege[m.l[0]].v]
	var v := (m.l as Array).map(func(id: int) -> int: return int(_wege[id].v))
	v.sort()
	v.reverse()
	return Stuetzen.mast(v)


func spannung_von(m: Dictionary) -> int:
	return (m.l as Array).map(func(id: int) -> int: return int(_wege[id].v)).max()


func lage_von(m: Dictionary) -> Transform3D:
	var b := Basis(Vector3.UP, atan2(-m.u.x, -m.u.y))
	b = b.scaled(Vector3.ONE * Stuetzen.mass())
	if m.hoch:
		b = b.scaled_local(Vector3(1.0, HOCH, 1.0))
	return Transform3D(b, Vector3(m.p.x, land.boden(m.p.x, m.p.y), m.p.y))


# ---------- Planen ----------
## Rechnet nur neu, was sich geaendert hat.
func plane() -> void:
	var stand := hash([orte.bau_stand(), Spiel.s.lines.map(func(l: Dictionary) -> Array: return [l.id, l.a, l.b, l.v, _wie(l)])])
	if stand == _stand:
		## Nur der Boden ist anders: dieselben Masten, neue Hoehen
		if _boden != land.nr:
			_boden = land.nr
			_rechne_punkte()
		return
	_boden = land.nr
	_plane()
	## Beim Planen drehen sich Werke, darum danach noch einmal lesen.
	_stand = hash([orte.bau_stand(), Spiel.s.lines.map(func(l: Dictionary) -> Array: return [l.id, l.a, l.b, l.v, _wie(l)])])


func _plane() -> void:
	var von_ort: Dictionary = {}
	for l: Dictionary in Spiel.s.lines:
		for ort: String in [l.a, l.b]:
			if not von_ort.has(ort):
				von_ort[ort] = []
			von_ort[ort].append(l)
	## Erst drehen sich die Werke, danach stehen die Grundrisse fest.
	var frisch: Array[String] = []
	for ort: String in von_ort:
		var q := hash(von_ort[ort].map(func(l: Dictionary) -> Array: return [l.id, l.a, l.b, l.v]))
		if _wahl_stand.get(ort) != q:
			_wahl_stand[ort] = q
			frisch.append(ort)
			if Stuetzen.ist_werk(Spiel.ort(ort).k):
				_drehe_werk(ort, von_ort[ort])
	var neu := _lies_grundrisse()
	for ort: String in _enden.keys():
		if not von_ort.has(ort):
			_enden.erase(ort)
			_wahl_stand.erase(ort)
	for ort: String in von_ort:
		if (ort in frisch or neu.has(ort)) and not Stuetzen.ist_werk(Spiel.ort(ort).k):
			_waehle_anschluss(ort, von_ort[ort])
	_verteile_felder(von_ort)
	_lege_wege(neu)
	_ordne_seiten()
	_rechne_punkte()


func _lies_grundrisse() -> Dictionary:
	var stand := orte.bau_stand()
	var neu: Dictionary = {}
	for id: String in _ort_stand.keys():
		if not stand.has(id):
			_ort_stand.erase(id)
			_huellen.erase(id)
	for id: String in stand:
		if _ort_stand.get(id) != stand[id]:
			_ort_stand[id] = stand[id]
			var p := orte.grundriss(id)
			var h := Geometry2D.convex_hull(p) if p.size() > 2 else p
			if h.size() > 3 and h[0] == h[-1]:
				h.remove_at(h.size() - 1)
			_huellen[id] = h
			neu[id] = true
	return neu


static func _mitte(id: String) -> Vector2:
	var o := Spiel.ort(id)
	return Vector2(o.x, o.z)


static func _anderes(l: Dictionary, ort: String) -> Vector2:
	return _mitte(l.b if l.a == ort else l.a)


# ---------- Umspannwerke ----------
## Das Werk steht so, dass seine Leitungen moeglichst gerade herauskommen. Es dreht sich nur, wenn es sich lohnt.
func _drehe_werk(ort: String, liste: Array) -> void:
	var m := _mitte(ort)
	var felder := Stuetzen.felder(Spiel.ort(ort).k)
	var alt: float = _enden[ort].w if _enden.has(ort) else 0.0
	var best := alt
	var best_kosten := _drehkosten(ort, felder, liste, alt)
	if _enden.has(ort):
		best_kosten -= 0.9
	for i in 8:
		var w := i * PI * 0.25
		var k := _drehkosten(ort, felder, liste, w) + (0.12 if i % 2 else 0.0)
		if k < best_kosten - 0.01:
			best_kosten = k
			best = w
	if not _enden.has(ort) or _enden[ort].w != best:
		_enden[ort] = {werk = true, mast = false, p = m, w = best}
		orte.drehe(ort, best)


static func _drehkosten(ort: String, felder: Array, liste: Array, w: float) -> float:
	var summe := 0.0
	for l: Dictionary in liste:
		var u := (_anderes(l, ort) - _mitte(ort)).normalized()
		var best := 4.0
		for f: Dictionary in felder:
			if int(f.v) == int(l.v):
				var d := (f.richtung as Vector2).rotated(-w).dot(u)
				best = minf(best, 1.0 - d + maxf(0.0, -d) * 1.5)
		summe += best
	return summe


## Jede Leitung bekommt ein Feld auf der passenden Seite. Von links nach rechts sortiert kreuzt sich nichts.
func _verteile_felder(von_ort: Dictionary) -> void:
	_felder.clear()
	for ort: String in von_ort:
		if not _enden[ort].werk:
			continue
		var m := _mitte(ort)
		var w: float = _enden[ort].w
		var seiten: Dictionary = {}
		for f: Dictionary in Stuetzen.felder(Spiel.ort(ort).k):
			var k := "%d|%s" % [int(f.v), f.richtung]
			if not seiten.has(k):
				seiten[k] = {v = int(f.v), richtung = (f.richtung as Vector2), felder = [], leitungen = []}
			seiten[k].felder.append(f)
		for l: Dictionary in von_ort[ort]:
			var u := (_anderes(l, ort) - m).normalized()
			var wahl: Dictionary = {}
			var best := -INF
			for s: Dictionary in seiten.values():
				var d := (s.richtung as Vector2).rotated(-w).dot(u) - (0.35 if s.leitungen.size() >= s.felder.size() else 0.0)
				if s.v == int(l.v) and d > best:
					best = d
					wahl = s
			if wahl.is_empty():
				wahl = seiten.values()[0]
			wahl.leitungen.append([(wahl.richtung as Vector2).rotated(-w).angle_to(u), int(l.id)])
		for s: Dictionary in seiten.values():
			var r: Vector2 = s.richtung
			var quer := Vector2(-r.y, r.x)
			s.felder.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.ort.x, a.ort.z).dot(quer) < Vector2(b.ort.x, b.ort.z).dot(quer))
			s.leitungen.sort()
			var n: int = s.leitungen.size()
			var z: int = s.felder.size()
			var platz := _plaetze(s.leitungen.map(func(e: Array) -> float: return e[0]), z)
			for i in n:
				var f: Dictionary = s.felder[platz[i]]
				_felder["%d|%s" % [s.leitungen[i][1], ort]] = {f = f, aus = r.rotated(-w)}


## Verteilt n sortierte Winkel auf z Plaetze, ohne die Reihenfolge zu aendern.
static func _plaetze(winkel: Array, z: int) -> Array:
	var n := winkel.size()
	if n >= z:
		return range(n).map(func(i: int) -> int: return mini(z - 1, i * z / n))
	var aus: Array = []
	for i in n:
		var soll := (clampf(winkel[i] / 1.1, -1.0, 1.0) * 0.5 + 0.5) * (z - 1)
		aus.append(clampi(roundi(soll), i if aus.is_empty() else aus[-1] + 1, z - n + i))
	return aus


# ---------- Anschlussmast ----------
## Ein Platz am Rand, der fuer alle Leitungen zusammen am kuerzesten ist. Gewechselt wird nur, wenn es nicht anders geht.
func _waehle_anschluss(ort: String, liste: Array) -> void:
	var m := orte.mitte(ort)
	var h: PackedVector2Array = _huellen.get(ort, PackedVector2Array())
	var v := 0
	for l: Dictionary in liste:
		v = maxi(v, int(l.v))
	## Ein Abzweig ist selbst nur ein Mast.
	if Spiel.ort(ort).k == "abzw" or h.size() < 3:
		_enden[ort] = {werk = false, mast = Spiel.ort(ort).k == "abzw", p = m, v = v, nr = 0, aus = Vector2(0, 1)}
		return
	var plaetze := _plaetze_am_rand(ort, h, m)
	var kosten := plaetze.map(func(q: Array) -> float: return _platzkosten(ort, q[0], liste, h))
	var best := 0
	for i in kosten.size():
		if kosten[i] < kosten[best]:
			best = i
	if _enden.has(ort) and _enden[ort].nr < plaetze.size():
		var alt: int = _enden[ort].nr
		## Erst wenn der alte Platz mehrere Bauwerke laenger waere, lohnt der Umzug.
		if kosten[alt] < kosten[best] + 9.0:
			best = alt
	_enden[ort] = {werk = false, mast = false, p = plaetze[best][0], v = v, nr = best, aus = plaetze[best][1]}


func _plaetze_am_rand(ort: String, h: PackedVector2Array, m: Vector2) -> Array:
	if Stuetzen.kann("anschlussplaetze"):
		var dreh := orte.dreh_von(ort)
		var liste: Array = Stuetzen.modelle().call("anschlussplaetze", Groessen.anschlussform(Spiel.ort(ort)))
		if not liste.is_empty() and not Orte.STADT.has(Spiel.ort(ort).k):
			return liste.map(func(q: Dictionary) -> Array: return [m + Vector2(q.ort.x, q.ort.z).rotated(-dreh), (q.richtung as Vector2).rotated(-dreh)])
	var aus: Array = []
	for i in RICHTUNGEN:
		var u := Vector2.from_angle(TAU * i / RICHTUNGEN)
		var weit := 1.0
		for k in h.size():
			var s: Variant = Geometry2D.segment_intersects_segment(m, m + u * 60.0, h[k], h[(k + 1) % h.size()])
			if s != null:
				weit = maxf(weit, m.distance_to(s))
		## Bei schraegen Kanten zaehlt der Abstand senkrecht zur Wand.
		var p := m + u * (weit + VOR)
		aus.append([p, u])
	return aus


func _platzkosten(ort: String, p: Vector2, liste: Array, h: PackedVector2Array) -> float:
	var summe := 0.0
	for l: Dictionary in liste:
		var ziel := _anderes(l, ort)
		summe += p.distance_to(ziel)
		var drin := 0.0
		for t: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, ziel]), h):
			drin += t[0].distance_to(t[-1])
		summe += drin * 1.2 + (2.0 if drin > 0.3 else 0.0)
	if land.hoehe(p.x, p.y) < Land.SPIEGEL + 0.05:
		summe += 25.0
	for id: String in _huellen:
		if id != ort and _huellen[id].size() > 2 and _mitte(id).distance_to(p) < 16.0:
			if Geometry2D.is_point_in_polygon(p, _huellen[id]):
				summe += 60.0
	return summe


# ---------- Wege ----------
## Wo eine Leitung ihr Bauwerk verlaesst: am Anschlussmast oder vor der Seite des Umspannwerks
func _tor(l: Dictionary, ort: String) -> Vector2:
	var e: Dictionary = _enden[ort]
	if not e.werk:
		return e.p
	var f: Dictionary = _felder["%d|%s" % [int(l.id), ort]]
	var tief := 0.0
	for q: Vector2 in _huellen[ort]:
		tief = maxf(tief, (q - e.p).dot(f.aus))
	var ort_f := Vector2(f.f.ort.x, f.f.ort.z).rotated(-e.w)
	return e.p + f.aus * (tief + 0.6) + (ort_f - f.aus * ort_f.dot(f.aus)) * 0.7


func _lege_wege(neu: Dictionary) -> void:
	var da: Dictionary = {}
	var offen: Array = []
	for l: Dictionary in Spiel.s.lines:
		var id := int(l.id)
		da[id] = true
		## Die Seite des Werks zaehlt, das genaue Feld nicht. So bleibt der Weg liegen, wenn ein Nachbar dazukommt.
		var k := [l.a, l.b, int(l.v), _seite(l, l.a), _seite(l, l.b), _wie(l)]
		if not _wege.has(id) or _wege[id].k != k or _verbaut(id, neu):
			_loesche_weg(id)
			offen.append([l, k])
	for id: int in _wege.keys():
		if not da.has(id):
			_loesche_weg(id)
	## Beim Laden zuerst die hohen Spannungen und langen Wege, kurze lehnen sich dann an.
	offen.sort_custom(func(x: Array, y: Array) -> bool:
		if int(x[0].v) != int(y[0].v):
			return int(x[0].v) > int(y[0].v)
		var dx := _mitte(x[0].a).distance_to(_mitte(x[0].b))
		var dy := _mitte(y[0].a).distance_to(_mitte(y[0].b))
		return dx > dy if not is_equal_approx(dx, dy) else int(x[0].id) < int(y[0].id))
	for e: Array in offen:
		_lege(e[0], e[1])


func _seite(l: Dictionary, ort: String) -> Vector2:
	var e: Dictionary = _enden[ort]
	return (_felder["%d|%s" % [int(l.id), ort]].aus as Vector2).snappedf(0.01) if e.werk else (e.p as Vector2).snappedf(0.01)


func _loesche_weg(id: int) -> void:
	if not _wege.has(id):
		return
	for m: int in _wege[id].m:
		(masten[m].l as Array).erase(id)
		if (masten[m].l as Array).is_empty():
			masten.erase(m)
	_wege.erase(id)


## Steht jetzt etwas im Weg, das vorher nicht da war?
func _verbaut(id: int, neu: Dictionary) -> bool:
	if neu.is_empty():
		return false
	var w := _linie(id)
	for ort: String in neu:
		if ort == _wege[id].k[0] or ort == _wege[id].k[1] or _huellen[ort].size() < 3:
			continue
		if not Geometry2D.intersect_polyline_with_polygon(w, _huellen[ort]).is_empty():
			return true
	return false


## Der Weg als Linie ueber die Masten
func _linie(id: int) -> PackedVector2Array:
	var e: Dictionary = _wege[id]
	var w := PackedVector2Array([e.von])
	for m: int in e.m:
		w.append(masten[m].p)
	w.append_array(e.mitte)
	w.append(e.bis)
	return w


func _lege(l: Dictionary, k: Array) -> void:
	var id := int(l.id)
	var v := int(l.v)
	var von := _tor(l, l.a)
	var bis := _tor(l, l.b)
	var wie := _wie(l)
	if wie == 3:
		_wege[id] = {k = k, von = von, bis = bis, v = v, m = [], wie = wie, mitte = _umweg(l, von, bis, 0.6).slice(1, -1)}
		return
	_allein = wie == 2
	var nachbarn := _nachbarn(von, bis, v)
	var stuecke := _suche(l, von, bis, v, nachbarn, 0)
	var liste: Array[int] = []
	var zuletzt := von
	for i in stuecke.size():
		var s: Dictionary = stuecke[i]
		if s.has("masten"):
			for m: int in s.masten:
				if not m in liste:
					liste.append(m)
			zuletzt = masten[liste[-1]].p
		else:
			var plaetze := _setze_masten(s.weg, v, l, nachbarn)
			for k_ in plaetze.size():
				var q: Array = plaetze[k_]
				## Steht dort schon ein Mast mit freiem Platz, haengt sich die Leitung mit dran.
				var da := _in_der_naehe(q[0], v, liste)
				if da >= 0:
					liste.append(da)
					continue
				## Zwei eigene dicht hintereinander braucht es nicht, wenn auch einer reicht.
				if not liste.is_empty() and (masten[liste[-1]].p as Vector2).distance_to(q[0]) < HALB[v] * 2.4:
					var weiter: Vector2 = plaetze[k_ + 1][0] if k_ + 1 < plaetze.size() else s.weg[-1]
					if _haeuser_frei(l, masten[liste[-1]].p, weiter):
						continue
				_naechster += 1
				masten[_naechster] = {p = q[0], u = q[1], l = [], v = v, hoch = false, links = -1}
				liste.append(_naechster)
	for m in liste:
		(masten[m].l as Array).append(id)
		masten[m].v = maxi(masten[m].v, v)
	_wege[id] = {k = k, von = von, bis = bis, v = v, m = liste, wie = wie, mitte = PackedVector2Array()}
	_ueberhoehe(id, nachbarn)


func _in_der_naehe(p: Vector2, v: int, schon: Array) -> int:
	var best := -1
	var weit: float = HALB[v] * 2.3
	for m: int in masten:
		var d := p.distance_to(masten[m].p)
		if d < weit and not m in schon and _passt(m, v):
			weit = d
			best = m
	return best


## Eigene Enden zaehlen nicht, dort muss die Leitung ohnehin hin.
func _haeuser_frei(l: Dictionary, a: Vector2, b: Vector2) -> bool:
	for id: String in _huellen:
		if _huellen[id].size() > 2 and id != l.a and id != l.b and not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), _huellen[id]).is_empty():
			return false
	return true


## Leitungen, die in der Naehe verlaufen: {id: Linie}
func _nachbarn(a: Vector2, b: Vector2, v: int) -> Dictionary:
	var r := Rect2(a, Vector2.ZERO).expand(b).grow(9.0 + ABSTAND[v])
	var aus: Dictionary = {}
	for id: int in _wege:
		if _wege[id].wie == 3:
			continue
		var w := _linie(id)
		var q := Rect2(w[0], Vector2.ZERO)
		for p in w:
			q = q.expand(p)
		if q.grow(0.1).intersects(r):
			aus[id] = w
	return aus


## Teilt den Weg in freie Stuecke {weg} und Stuecke auf vorhandenen Masten {masten}.
func _suche(l: Dictionary, a: Vector2, b: Vector2, v: int, nachbarn: Dictionary, tief: int) -> Array:
	var frei := _umweg(l, a, b, HALB[v])
	var lang := _laenge(frei)
	var ohne: float = lang + (frei.size() - 2) * 1.5 + _kreuzungen(frei, v, nachbarn)
	if lang < ABSTAND[v] * 0.8 or tief > 2:
		return [{weg = frei}]
	var kandidaten: Array = []
	for id: int in nachbarn:
		_vergleiche(l, id, a, b, v, lang, kandidaten)
	kandidaten.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var versuche := 0
	for q: Array in kandidaten:
		if q[0] >= ohne or versuche >= 6:
			break
		versuche += 1
		var liste: Array = q[1]
		var rein: Vector2 = masten[liste[0]].p
		var raus: Vector2 = masten[liste[-1]].p
		var hin := _umweg(l, a, rein, HALB[v] * 0.7)
		var her := _umweg(l, raus, b, HALB[v] * 0.7)
		var echt := _laenge(hin) + _laenge(her)
		var auf := 0.0
		for i in liste.size() - 1:
			auf += (masten[liste[i]].p as Vector2).distance_to(masten[liste[i + 1]].p)
		if echt + auf > lang * UMWEG + 1.5:
			continue
		var kosten: float = q[0] + (echt - a.distance_to(rein) - raus.distance_to(b)) + _kreuzungen(hin, v, nachbarn) + _kreuzungen(her, v, nachbarn)
		if kosten >= ohne:
			continue
		var aus := _suche(l, a, rein, v, nachbarn, tief + 1)
		aus.append({masten = liste})
		aus.append_array(_suche(l, raus, b, v, nachbarn, tief + 1))
		return aus
	return [{weg = frei}]


## Wo man auf eine Nachbarleitung auf- und wieder absteigen koennte
func _vergleiche(l: Dictionary, id: int, a: Vector2, b: Vector2, v: int, lang: float, kandidaten: Array) -> void:
	var m: Array = _wege[id].m
	if m.is_empty():
		return
	var ende_gleich: bool = l.a in [_wege[id].k[0], _wege[id].k[1]] or l.b in [_wege[id].k[0], _wege[id].k[1]]
	var schritt: float = ABSTAND[v]
	for i in m.size():
		if not _passt(m[i], v):
			continue
		var p: Vector2 = masten[m[i]].p
		var hin := a.distance_to(p)
		if hin > lang:
			continue
		var best := INF
		var wahl: Array = []
		if ende_gleich and hin > 0.8 and p.distance_to(b) > 0.8:
			best = hin + p.distance_to(b) - schritt * 0.3 + _knick(p - a, b - p, schritt)
			wahl = [m[i]]
		for r: int in [1, -1]:
			var auf := 0.0
			var kette: Array = [m[i]]
			var j := i + r
			while j >= 0 and j < m.size() and _passt(m[j], v):
				var alt: Vector2 = masten[m[j - r]].p
				var q: Vector2 = masten[m[j]].p
				auf += alt.distance_to(q)
				kette.append(m[j])
				var kosten: float = hin + auf * GEMEINSAM + q.distance_to(b) + _knick(p - a, (masten[kette[1]].p as Vector2) - p, schritt) + _knick(q - alt, b - q, schritt)
				if kosten < best:
					best = kosten
					wahl = kette.duplicate()
				j += r
		if best < INF:
			kandidaten.append([best, wahl])


## Traegt der Mast noch eine Leitung dieser Spannung?
func _passt(m: int, v: int) -> bool:
	var l: Array = masten[m].l
	if _allein or l.size() != 1 or not _wege.has(l[0]) or _wege[l[0]].wie == 2:
		return false
	var w: int = _wege[l[0]].v
	return w == v or w + v == 1


## Scharfe Knicke sehen schlecht aus und kosten.
static func _knick(r: Vector2, s: Vector2, schritt: float) -> float:
	if r.length() < 0.8 or s.length() < 0.8:
		return 0.0
	var c := r.normalized().dot(s.normalized())
	return INF if c < 0.2 else schritt * 0.7 * (1.0 - c)


static func _laenge(w: PackedVector2Array) -> float:
	var s := 0.0
	for i in w.size() - 1:
		s += w[i].distance_to(w[i + 1])
	return s


func _kreuzungen(w: PackedVector2Array, v: int, nachbarn: Dictionary) -> float:
	var summe := 0.0
	for id: int in nachbarn:
		var z: PackedVector2Array = nachbarn[id]
		for i in w.size() - 1:
			for j in z.size() - 1:
				var s: Variant = Geometry2D.segment_intersects_segment(w[i], w[i + 1], z[j], z[j + 1])
				## Am gemeinsamen Mast oder Anschluss beruehren sie sich nur.
				if s != null and w[0].distance_to(s) > 0.7 and w[-1].distance_to(s) > 0.7:
					summe += 4.0 if int(_wege[id].v) == v else 1.5
	return summe


## Stellt Masten auf ein freies Stueck. An den Enden steht schon etwas, an Knicken steht immer einer.
## Dazwischen weichen sie Wasser, Haeusern und anderen Leitungen aus. Gibt [Platz, Richtung].
func _setze_masten(w: PackedVector2Array, v: int, l: Dictionary, nachbarn: Dictionary) -> Array:
	var aus: Array = []
	for s in w.size() - 1:
		var p := w[s]
		var q := w[s + 1]
		var u := (q - p).normalized()
		var n := Vector2(-u.y, u.x)
		if s > 0:
			aus.append([p, (u + (p - w[s - 1]).normalized()).normalized()])
		## Ein Mast mehr oder weniger ist erlaubt, wenn dafuer alle besser stehen.
		var lang := p.distance_to(q)
		var soll := maxi(1, roundi(lang / ABSTAND[v] - 0.15))
		var best := INF
		var wahl: Array = []
		for felder: int in [soll, soll - 1, soll + 1]:
			if felder < 1 or felder != soll and (lang / felder > ABSTAND[v] * 1.75 or lang / felder < ABSTAND[v] * 0.6):
				continue
			var k := absf(felder - soll) * 1.5
			var reihe: Array = []
			for i in range(1, felder):
				var e := _bester_platz(p + u * (lang * i / felder), u, lang / felder * 0.4, v, nachbarn, aus + reihe)
				k += e[1]
				reihe.append([e[0], u])
			if k < best:
				best = k
				wahl = reihe
			if best < 0.6:
				break
		aus.append_array(wahl)
	## Verschobene Masten schauen dorthin, wo die Leitung wirklich laeuft.
	for i in aus.size():
		var davor: Vector2 = aus[i - 1][0] if i > 0 else w[0]
		var danach: Vector2 = aus[i + 1][0] if i + 1 < aus.size() else w[-1]
		aus[i][1] = ((aus[i][0] - davor).normalized() + (danach - aus[i][0]).normalized()).normalized()
	return aus


## Sucht rund um den gedachten Platz einen freien. Gibt [Platz, Kosten].
func _bester_platz(m: Vector2, u: Vector2, spiel: float, v: int, nachbarn: Dictionary, eigene: Array) -> Array:
	var n := Vector2(-u.y, u.x)
	var best := INF
	var ort := m
	for a: float in [0.0, -0.3, 0.3, -0.6, 0.6, -0.95, 0.95]:
		for c: float in [0.0, -1.3, 1.3]:
			var o: Vector2 = m + u * a * spiel + n * c * float(HALB[v])
			var k := _mastkosten(o, v, nachbarn) + absf(a) * 0.8 + absf(c) * 1.1
			for e: Array in eigene:
				if (e[0] as Vector2).distance_to(o) < 2.0 * HALB[v]:
					k += 4.0
			if k < best:
				best = k
				ort = o
		if best < 0.3:
			break
	return [ort, best]


func _mastkosten(o: Vector2, v: int, nachbarn: Dictionary) -> float:
	var k := 0.0
	if land.hoehe(o.x, o.y) < Land.SPIEGEL + 0.02:
		k += 6.0
	## Masten verschiedener Leitungen stehen nicht dicht an dicht.
	for m: int in masten:
		var eng: float = (HALB[v] + HALB[masten[m].v]) * 1.35
		var d: float = o.distance_to(masten[m].p)
		if d < eng:
			k += 4.0 * (1.0 - d / eng) + 0.5
	for id: int in nachbarn:
		var w: PackedVector2Array = nachbarn[id]
		var nah := INF
		for i in w.size() - 1:
			nah = minf(nah, Geometry2D.get_closest_point_to_segment(o, w[i], w[i + 1]).distance_squared_to(o))
		var soll: float = (HALB[v] + HALB[int(_wege[id].v)]) * 0.9
		if nah < soll * soll:
			k += 4.0 * (1.0 - sqrt(nah) / soll) + 0.4
	for id: String in _huellen:
		var h: PackedVector2Array = _huellen[id]
		if h.size() > 2 and _mitte(id).distance_squared_to(o) < 260.0:
			if Geometry2D.is_point_in_polygon(o, h):
				k += 20.0
			else:
				for i in h.size():
					if Geometry2D.get_closest_point_to_segment(o, h[i], h[(i + 1) % h.size()]).distance_to(o) < HALB[v] * 0.6:
						k += 3.0
						break
	return k


## Kreuzt eine Leitung eine andere auf gleicher Hoehe, geht sie auf hoeheren Masten darueber.
func _ueberhoehe(id: int, nachbarn: Dictionary) -> void:
	var w := _linie(id)
	var m: Array = _wege[id].m
	if m.is_empty():
		return
	for n: int in nachbarn:
		if int(_wege[n].v) != int(_wege[id].v):
			continue
		var z := _linie(n)
		for i in w.size() - 1:
			for j in z.size() - 1:
				var s: Variant = Geometry2D.segment_intersects_segment(w[i], w[i + 1], z[j], z[j + 1])
				if s == null or minf(w[i].distance_to(s), w[i + 1].distance_to(s)) < 0.5 or minf(z[j].distance_to(s), z[j + 1].distance_to(s)) < 0.5:
					continue
				for k: int in [i - 1, i]:
					if k >= 0 and k < m.size() and not n in masten[m[k]].l:
						masten[m[k]].hoch = true


# ---------- Um Bauwerke herum ----------
func _umweg(l: Dictionary, a: Vector2, b: Vector2, h: float) -> PackedVector2Array:
	var gerade := PackedVector2Array([a, b])
	var nahe: Array = []
	for id: String in _huellen:
		var p: PackedVector2Array = _huellen[id]
		if p.size() < 3 or id == l.a and Spiel.ort(id).k == "abzw" or id == l.b and Spiel.ort(id).k == "abzw":
			continue
		var m := _mitte(id)
		if Geometry2D.get_closest_point_to_segment(m, a, b).distance_to(m) < 16.0 + h:
			## Vor der eigenen Tuer darf es eng sein.
			nahe.append([p, 0.1 if id == l.a or id == l.b else h * 0.8 + 0.2])
	var sperren: Array[PackedVector2Array] = []
	var ecken := gerade.duplicate()
	var w := gerade
	for runde in 6:
		var mehr := false
		for i in range(nahe.size() - 1, -1, -1):
			var innen := Geometry2D.offset_polygon(nahe[i][0], nahe[i][1], Geometry2D.JOIN_MITER)
			if innen.is_empty() or Geometry2D.intersect_polyline_with_polygon(w, innen[0]).is_empty():
				continue
			## Liegt ein Ende schon im Sperrkreis, zaehlt nur das Haus selbst.
			var sperre: PackedVector2Array = innen[0]
			if Geometry2D.is_point_in_polygon(a, sperre) or Geometry2D.is_point_in_polygon(b, sperre):
				sperre = nahe[i][0]
				if Geometry2D.is_point_in_polygon(a, sperre) or Geometry2D.is_point_in_polygon(b, sperre):
					nahe.remove_at(i)
					continue
			sperren.append(sperre)
			for q in Geometry2D.offset_polygon(nahe[i][0], (h + 0.5 if nahe[i][1] > 0.1 else 0.8), Geometry2D.JOIN_SQUARE)[0]:
				ecken.append(q)
			nahe.remove_at(i)
			mehr = true
		if not mehr:
			break
		w = _kuerzester(ecken, sperren)
		if w.is_empty():
			return gerade
	return _glaette(w, sperren, h * 2.4)


## Ecken, die dicht beieinander oder dicht am Ende liegen, fallen weg, wenn der Weg auch ohne sie frei ist.
static func _glaette(w: PackedVector2Array, sperren: Array[PackedVector2Array], eng: float) -> PackedVector2Array:
	var aus := w.duplicate()
	var i := 1
	while i < aus.size() - 1:
		var nah := minf(aus[i].distance_to(aus[i - 1]), aus[i].distance_to(aus[i + 1]))
		if nah < 1.6 or nah < eng and _frei(aus[i - 1], aus[i + 1], sperren):
			aus.remove_at(i)
		else:
			i += 1
	return aus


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
	if kosten[1] > ecken[0].distance_to(ecken[1]) * 1.7 + 16.0:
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


# ---------- Seile ----------
## Wer auf einem gemeinsamen Mast links haengt. Entschieden wird je gemeinsamer Strecke danach,
## wohin die beiden vorher und nachher laufen. So kreuzen sich ihre Seile nicht.
func _ordne_seiten() -> void:
	for id: int in _wege:
		var m: Array = _wege[id].m
		var i := 0
		while i < m.size():
			var l: Array = masten[m[i]].l
			if l.size() != 2 or l[0] != id:
				i += 1
				continue
			var j := i
			while j + 1 < m.size() and masten[m[j + 1]].l.size() == 2 and l[1] in masten[m[j + 1]].l:
				j += 1
			var summe := 0.0
			for ende: Array in [[i, -1], [j, 1]]:
				var hier: Vector2 = masten[m[ende[0]]].p
				var eins := (_daneben(id, m[ende[0]], ende[1]) - hier).normalized()
				var zwei := _daneben_fremd(l[1], m[ende[0]], hier, m, i, j)
				var u: Vector2 = eins * float(ende[1])
				summe += (eins - (zwei - hier).normalized()).dot(Vector2(-u.y, u.x))
			for k in range(i, j + 1):
				var e: Dictionary = masten[m[k]]
				var vorn := _daneben(id, m[k], 1) - _daneben(id, m[k], -1)
				var gleich := vorn.dot(e.u) >= 0.0
				e.links = id if (summe < 0.0) == gleich else int(l[1])
			i = j + 1


## Die Stuetze vor (-1) oder nach (1) diesem Mast
func _daneben(id: int, m: int, r: int) -> Vector2:
	var e: Dictionary = _wege[id]
	var i: int = e.m.find(m) + r
	if i < 0:
		return e.von
	if i >= e.m.size():
		return e.bis
	return masten[e.m[i]].p


## Wohin die andere Leitung geht, wenn sie die gemeinsame Strecke verlaesst
func _daneben_fremd(id: int, m: int, hier: Vector2, gemeinsam: Array, i: int, j: int) -> Vector2:
	var e: Dictionary = _wege[id]
	for r: int in [1, -1]:
		var k: int = e.m.find(m) + r
		if k < 0 or k >= e.m.size() or not e.m[k] in gemeinsam.slice(i, j + 1):
			return _daneben(id, m, r)
	return hier


func _rechne_punkte() -> void:
	var arten: Dictionary = {}
	var lagen: Dictionary = {}
	for m: int in masten:
		arten[m] = art_von(masten[m])
		lagen[m] = lage_von(masten[m])
	_punkte.clear()
	for l: Dictionary in Spiel.s.lines:
		var id := int(l.id)
		var e: Dictionary = _wege[id]
		var liste: Array = []
		var linie := _linie(id)
		if e.wie == 3:
			_punkte[id] = _am_boden(linie)
			continue
		liste.append(_endpunkte(l, l.a, (linie[1] - linie[0]).normalized()))
		for i: int in e.m.size():
			var m: int = e.m[i]
			var u := (linie[i + 2] - linie[i]).normalized()
			if e.wie == 2:
				liste.append(_beide(arten[m], lagen[m], u, e.v))
				continue
			var roh := Stuetzen.sitze_fuer(arten[m], e.v, masten[m].links == id)
			for k in roh.size():
				roh[k] = lagen[m] * roh[k]
			liste.append(_gleiche_zahl(Stuetzen.ordne(roh, u), e.v))
		liste.append(_endpunkte(l, l.b, (linie[-1] - linie[-2]).normalized()))
		if e.wie == 2:
			## Am Bauwerk enden beide Stromkreise an denselben Klemmen.
			for i: int in [0, liste.size() - 1]:
				var p: PackedVector3Array = liste[i]
				p.append_array(liste[i].duplicate())
				liste[i] = p
		_punkte[id] = liste


## Beide Stromkreise an einem Mast, der linke in Laufrichtung zuerst
func _beide(art: String, lage: Transform3D, u: Vector2, v: int) -> PackedVector3Array:
	var n := Vector2(-u.y, u.x)
	var seiten: Array = []
	for links: bool in [true, false]:
		var roh := Stuetzen.sitze_fuer(art, v, links)
		var quer := 0.0
		for k in roh.size():
			roh[k] = lage * roh[k]
			quer += roh[k].x * n.x + roh[k].z * n.y
		seiten.append([quer, _gleiche_zahl(Stuetzen.ordne(roh, u), v)])
	if seiten[0][0] > seiten[1][0]:
		seiten.reverse()
	var aus: PackedVector3Array = seiten[0][1]
	aus.append_array(seiten[1][1])
	return aus


## Erdkabel: ein Strang knapp ueber dem Boden, damit man ihn beim Ueberfahren sieht
func _am_boden(w: PackedVector2Array) -> Array:
	var aus: Array = []
	for i in w.size() - 1:
		var teile := maxi(1, ceili(w[i].distance_to(w[i + 1]) / 1.6))
		for k in teile + (1 if i == w.size() - 2 else 0):
			var q := w[i].lerp(w[i + 1], float(k) / teile)
			aus.append(PackedVector3Array([Vector3(q.x, maxf(land.boden(q.x, q.y), Land.SPIEGEL) + 0.35, q.y)]))
	return aus


## Seilpunkte am Bauwerk. u ist die Laufrichtung der Leitung.
func _endpunkte(l: Dictionary, ort: String, u: Vector2) -> PackedVector3Array:
	var e: Dictionary = _enden[ort]
	if not e.werk:
		var fuss := Vector3(e.p.x, land.boden(e.p.x, e.p.y), e.p.y)
		return _gleiche_zahl(Stuetzen.anschluss_punkte(fuss, u, int(l.v)), int(l.v))
	var f: Dictionary = _felder["%d|%s" % [int(l.id), ort]].f
	var lage := Transform3D(Basis(Vector3.UP, e.w), Vector3(e.p.x, orte.hoehe_von(ort), e.p.y))
	var punkte_ := PackedVector3Array()
	for q: Vector3 in f.seile:
		punkte_.append(lage * q)
	return Stuetzen.ordne_balken(_gleiche_zahl(punkte_, int(l.v)), u)


## Hat eine Stuetze mehr oder weniger Seilpunkte als die Leitung Seile, gleichmaessig verteilen.
static func _gleiche_zahl(p: PackedVector3Array, v: int) -> PackedVector3Array:
	var soll: int = [3, 4, 6][v]
	if p.size() == soll or p.is_empty():
		return p
	var aus := PackedVector3Array()
	for i in soll:
		var t := i / (soll - 1.0) * (p.size() - 1)
		aus.append(p[int(t)].lerp(p[mini(int(t) + 1, p.size() - 1)], t - int(t)))
	return aus


## Zum Nachsehen beim Entwickeln: welche Leitung ueber welche Masten laeuft
func liste() -> String:
	var aus := ""
	for id: int in _wege:
		var e: Dictionary = _wege[id]
		aus += "\n%d %s - %s %s kV: %s" % [id, Spiel.ort(e.k[0]).n, Spiel.ort(e.k[1]).n, Leitungen.EBENE[e.v], e.von.round()]
		for m: int in e.m:
			aus += " %d%s%s" % [m, masten[m].p.round(), "h" if masten[m].hoch else ""]
		aus += " %s" % e.bis.round()
	return aus
