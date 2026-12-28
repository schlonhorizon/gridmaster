class_name Land
extends Node3D
## Gelaende, Wasser und Feldgrenzen. Kennt danach die Hoehe an jeder Stelle ohne erneutes Rechnen.

const SCHRITT := 2.0
## So breit ist das Land um die Felder herum, in Feldradien
const RAND := 1.94
## Zellen je Kachel. Nur Kacheln, in denen sich der Boden aendert, werden neu gezeichnet.
const KACHEL := 16
## So steil darf es neben einem Bauplatz und neben einer Strasse hoechstens werden.
const STEIL := 0.9
const STEIL_WEG := 0.75
## So weit ueber dem Wasser liegt ein Bauplatz mindestens.
const UFER := 0.75
const SPIEGEL := -0.85
## So weit ist der Boden rund um eine Bodenplatte noch eben. Die Dreiecke am Rand brauchen das.
const PLATTE_RAND := 3.3
const KARTE_N := 200

const WIESE := ["#97c47a", "#9dca80", "#90bf73", "#a4cd85"]
const FELD := ["#d8cd88", "#b7cd7d", "#c5d38a", "#a6c97a", "#d0c37f"]
const WALD := ["#83b16d", "#7baa67", "#8bb874"]
const FELS := ["#aaa598", "#b5b0a4", "#a09b8e"]
const REVIER := ["#b89c78", "#ab8f6e", "#c0a883"]

## Hoehen, Flussabstand und Bodenart je Gitterpunkt
var x0 := 0.0
var z0 := 0.0
var nx := 0
var nz := 0
var hoehen := PackedFloat32Array()
## Zaehlt hoch, wenn sich der Boden aendert.
var nr := 0
## Wie es ohne Bauten waere
var _roh := PackedFloat32Array()
## Mit Bauplaetzen, aber ohne Strassen. fest: Hier liegt ein Bauplatz.
var _eben := PackedFloat32Array()
var _fest := PackedByteArray()
## Ort -> {m, r, y, g, k}: Mitte, Radius der ebenen Flaeche, Hoehe, Neigung
var plaetze: Dictionary = {}
var _strassen: Array[PackedVector3Array] = []
## Staumauern [{x, z, w, stufe}] und Tagebauzellen [{x, z, y}]
var _daemme: Array = []
var _gruben: Array = []
## [{x, z, r}]
var _im_meer: Array = []
## Zellen von Wind- und Solarparks dicht am Ufer, dort wird aufgeschuettet: [Vector2]
var _trocken: Array = []
var _grube := PackedByteArray()
var _kacheln: Dictionary = {}
var _schmutz: Dictionary = {}
## Bauplaetze sind neu gerechnet, die Strassen darauf noch nicht.
var _offen := false
var _stoff := ShaderMaterial.new()
var _tiefe: ImageTexture
var _wasser := ShaderMaterial.new()
var _px := PackedFloat32Array()
var _pz := PackedFloat32Array()
var _fluss := PackedFloat32Array()
var _boden := PackedColorArray()

var grenzen: Dictionary = {}
var _grenz_stoff := ShaderMaterial.new()
var _anteil: Dictionary = {}
var _zellen := PackedInt32Array()
var _misch := PackedFloat32Array()
## Rund um die Haefen der Karte geht der Dunst zurueck, sie stehen dicht am Rand ihres Gebiets: Staerke und Feld
var _klar := PackedFloat32Array()
var _klar_wer := PackedInt32Array()
var _weg := PackedByteArray()
var _namen: Array[String] = []
var _bild: Image
var _textur: ImageTexture
var _grenz_ziel: Dictionary = {}


func baue() -> void:
	var f := Spiel.felder()
	var lx := INF
	var hx := -INF
	var lz := INF
	var hz := -INF
	for i: String in f:
		_namen.append(i)
		_anteil[i] = 1.0 if Spiel.gehoert(i) else 0.0
		lx = minf(lx, f[i].x)
		hx = maxf(hx, f[i].x)
		lz = minf(lz, f[i].z)
		hz = maxf(hz, f[i].z)
	var rand := RAND * float(Spiel.R.karte().R)
	x0 = lx - rand
	z0 = lz - rand
	nx = ceili((hx + rand - x0) / SCHRITT) + 1
	nz = ceili((hz + rand - z0) / SCHRITT) + 1
	_rechne_gitter()
	_roh = hoehen.duplicate()
	_eben = hoehen.duplicate()
	_fest.resize(nx * nz)
	_grube.resize(nx * nz)
	_stoff.shader = preload("res://welt/shader/land.gdshader")
	for j in range(0, nz - 1, KACHEL):
		for i in range(0, nx - 1, KACHEL):
			var m := MeshInstance3D.new()
			m.material_override = _stoff
			add_child(m)
			_kacheln[Vector2i(i / KACHEL, j / KACHEL)] = m
	_baue_wasser()
	_baue_karte()


func _rechne_gitter() -> void:
	var n := nx * nz
	hoehen.resize(n)
	_px.resize(n)
	_pz.resize(n)
	_fluss.resize(n)
	_boden.resize(n)
	var zeilen: Array = []
	zeilen.resize(nz)
	var auftrag := WorkerThreadPool.add_group_task(func(j: int) -> void: zeilen[j] = _zeile(j), nz, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(auftrag)
	for j in nz:
		var z: Array = zeilen[j]
		for i in nx:
			var k := j * nx + i
			_px[k] = z[0][i]
			_pz[k] = z[1][i]
			hoehen[k] = z[2][i]
			_fluss[k] = z[3][i]
			_boden[k] = z[4][i]


func _zufall(a: float, b: float) -> float:
	var v := sin(a * 127.1 + b * 311.7) * 43758.5453
	return v - floorf(v)


func _zeile(j: int) -> Array:
	var ax := PackedFloat32Array()
	var az := PackedFloat32Array()
	var ah := PackedFloat32Array()
	var af := PackedFloat32Array()
	var ab := PackedColorArray()
	for i in nx:
		var rand := i == 0 or j == 0 or i == nx - 1 or j == nz - 1
		var x := x0 + i * SCHRITT + (0.0 if rand else (_zufall(i, j) - 0.5) * 0.7)
		var z := z0 + j * SCHRITT + (0.0 if rand else (_zufall(j, i + 7) - 0.5) * 0.7)
		var w := Spiel.R.gelaende(x, z)
		ax.append(x)
		az.append(z)
		ah.append(Spiel.R.hoehe(x, z))
		af.append(Spiel.R.fluss_abstand(x, z))
		## r: Meer, g: Wald und Berg, b: Revier, a: Ebene und Kueste
		ab.append(Color(w.get("M", 0.0), w.get("W", 0.0) + w.get("G", 0.0), w.get("C", 0.0), w.get("E", 0.0) + w.get("K", 0.0)))
	return [ax, az, ah, af, ab]


## Hoehe des gebauten Bodens, liegt genau auf den Dreiecken (bis auf das leichte Verrutschen der Punkte).
func hoehe(x: float, z: float) -> float:
	return _hoch(hoehen, x, z)


## Genau auf dem gezeichneten Dreieck, fuer Strassen und alles, was flach aufliegt
func genau(x: float, z: float) -> float:
	var i := clampi(int((x - x0) / SCHRITT), 1, nx - 3)
	var j := clampi(int((z - z0) / SCHRITT), 1, nz - 3)
	for q: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var a := (j + q.y) * nx + i + q.x
		var b := a + nx
		var schraeg := (i + q.x + j + q.y) & 1
		for d in 2:
			var u := a if d == 0 or not schraeg else a + 1
			var v := (a + 1 if d == 0 else b + 1)
			var w := (b if schraeg else b + 1) if d == 0 else b
			var ax := _px[v] - _px[u]
			var az := _pz[v] - _pz[u]
			var bx := _px[w] - _px[u]
			var bz := _pz[w] - _pz[u]
			var cx := x - _px[u]
			var cz := z - _pz[u]
			var det := ax * bz - bx * az
			if absf(det) < 0.0001:
				continue
			var s := (cx * bz - bx * cz) / det
			var t := (ax * cz - cx * az) / det
			if s >= -0.001 and t >= -0.001 and s + t <= 1.001:
				return hoehen[u] + s * (hoehen[v] - hoehen[u]) + t * (hoehen[w] - hoehen[u])
	return hoehe(x, z)


func _hoch(hoehen_: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - x0) / SCHRITT, 0.0, nx - 1.001)
	var v := clampf((z - z0) / SCHRITT, 0.0, nz - 1.001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var k := j * nx + i
	return lerpf(lerpf(hoehen_[k], hoehen_[k + 1], a), lerpf(hoehen_[k + nx], hoehen_[k + nx + 1], a), b)


## Wie ein Hafen steht: So dreht man +Z zum Meer. Vor der Kaikante soll Wasser sein, dahinter trockenes Land.
## Gerechnet wird mit dem Boden ohne Bauten, damit Vorschau und fertiges Bauwerk gleich stehen.
func kairichtung(x: float, z: float, kante: float, halb: float) -> float:
	var best := -INF
	var aus := 0.0
	for i in 72:
		var w := TAU * i / 72.0
		var n := Vector2(sin(w), cos(w))
		var q := Vector2(n.y, -n.x) * halb
		var gut := 0.0
		for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var m := Vector2(x, z) + q * u
			for t: float in [1.2, 3.0, 6.0, 9.0, 14.0, 20.0]:
				var p := m + n * (kante + t)
				gut += clampf((SPIEGEL - _hoch(_roh, p.x, p.y)) / 1.5, 0.0, 1.0) / (1.0 + t * 0.05)
			for t: float in [1.0, 3.5, 6.0]:
				var p := m + n * (kante - t)
				gut += clampf((_hoch(_roh, p.x, p.y) - SPIEGEL) / 0.8, 0.0, 1.0)
		if gut > best + 0.001:
			best = gut
			aus = w
	return aus


## Trockene Punkte dicht am Meer, auf Hundertstel gerundet wie in den Regeln
func uferpunkte() -> Array[Vector2]:
	var aus: Array[Vector2] = []
	var weit := ceili(5.0 / SCHRITT)
	for j in range(weit, nz - weit):
		for i in range(weit, nx - weit):
			var k := j * nx + i
			if _roh[k] < SPIEGEL or _roh[k] > SPIEGEL + 3.5 or _fluss[k] < 6.0:
				continue
			for q: int in [weit, -weit, weit * nx, -weit * nx, weit * (nx + 1), -weit * (nx + 1), weit * (nx - 1), -weit * (nx - 1)]:
				if _roh[k + q] < SPIEGEL - 0.1 and _fluss[k + q] > 5.0:
					aus.append(Vector2(snappedf(_px[k], 0.01), snappedf(_pz[k], 0.01)))
					break
	return aus


## Wie hoehe, aber nie unter dem Wasserspiegel.
func boden(x: float, z: float) -> float:
	return maxf(SPIEGEL, hoehe(x, z))


func fluss(x: float, z: float) -> float:
	var i := clampi(roundi((x - x0) / SCHRITT), 0, nx - 1)
	var j := clampi(roundi((z - z0) / SCHRITT), 0, nz - 1)
	return _fluss[j * nx + i]


func bodenart(x: float, z: float) -> Color:
	var i := clampi(roundi((x - x0) / SCHRITT), 0, nx - 1)
	var j := clampi(roundi((z - z0) / SCHRITT), 0, nz - 1)
	return _boden[j * nx + i]


## Farbe der Flaeche, die an dieser Stelle gezeichnet wird
func farbe_bei(x: float, z: float) -> Color:
	var fx := clampf((x - x0) / SCHRITT, 0.0, nx - 1.001)
	var fz := clampf((z - z0) / SCHRITT, 0.0, nz - 1.001)
	var a := floori(fz) * nx + floori(fx)
	var u := fposmod(fx, 1.0)
	var v := fposmod(fz, 1.0)
	## Dieselben Dreiecke wie in _baue_kachel
	if (floori(fx) + floori(fz)) & 1:
		return _farbe(a, a + 1, a + nx) if u + v < 1.0 else _farbe(a + 1, a + nx + 1, a + nx)
	return _farbe(a, a + 1, a + nx + 1) if u > v else _farbe(a, a + nx + 1, a + nx)


func _farbe(a: int, b: int, c: int) -> Color:
	var ha := hoehen[a]
	var hb := hoehen[b]
	var hc := hoehen[c]
	var x := (_px[a] + _px[b] + _px[c]) / 3.0
	var z := (_pz[a] + _pz[b] + _pz[c]) / 3.0
	var y := (ha + hb + hc) / 3.0
	var w := (_boden[a] + _boden[b] + _boden[c]) / 3.0
	var steil := maxf(ha, maxf(hb, hc)) - minf(ha, minf(hb, hc))
	var h := _zufall(floorf(x / 7.0), floorf(z / 7.0))
	var fein := _zufall(x * 1.7, z * 2.3)
	var f: Color
	if _grube[a] + _grube[b] + _grube[c] > 1 and steil < 9.0:
		f = Color(["#7d6853", "#735f4c", "#877159"][int(h * 3.0)])
	elif y < -0.3:
		f = Color("#dccb9d")
	elif y < 0.32 and (w.r > 0.2 or _fluss[a] < 5.0):
		f = Color("#e9d9ab")
	elif y > 21.0:
		f = Color("#f0f3f4")
	elif y > 13.0 or steil > 3.4:
		f = Color(FELS[int(h * 3.0)])
	elif w.b > 0.55:
		f = Color(REVIER[int(h * 3.0)])
	elif w.g > 0.5:
		f = Color(WALD[int(h * 3.0)])
	else:
		var cx := floorf((x + z * 0.2) / 9.0)
		var cz := floorf((z - x * 0.1) / 6.0)
		var acker := _zufall(cx + 3.0, cz)
		if w.a > 0.5 and acker > 0.6:
			f = Color(FELD[int(acker * 97.0) % 5])
		else:
			f = Color(WIESE[int(h * 4.0)])
	return f.lightened((fein - 0.5) * 0.05) if fein > 0.5 else f.darkened((0.5 - fein) * 0.05)


# ---------- Boden einebnen ----------
## Jeder Ort bekommt eine ebene Flaeche, Siedlungen eine leicht geneigte. liste: [{id, x, z, r, k, stadt}]
## Haefen haben dazu kai = {w, kante, halb}: Richtung zum Meer, Abstand der Kaikante, halbe Breite
## platte (Rect2 um die Mitte): Auch ihre Ecken liegen ganz auf der ebenen Flaeche.
## Was schon steht, bleibt auf seiner Hoehe. Neues richtet sich nach den Nachbarn.
func setze_plaetze(liste: Array) -> void:
	var da := {}
	var neu := false
	for e: Dictionary in liste:
		da[e.id] = true
		var p: Dictionary = plaetze.get(e.id, {})
		if p.is_empty() or p.m != Vector2(e.x, e.z) or p.r != float(e.r):
			plaetze.erase(e.id)
			plaetze[e.id] = _neuer_platz(e)
			neu = true
	for id: String in plaetze.keys():
		if not da.has(id):
			plaetze.erase(id)
			neu = true
	if neu:
		_ebne()


func _neuer_platz(e: Dictionary) -> Dictionary:
	var m := Vector2(e.x, e.z)
	var r: float = e.r
	var y := 0.0
	var n := 0
	var g := Vector2.ZERO
	var quadrat := 0.0
	for ring: Array in [[0.0, 1], [0.45, 6], [0.9, 12]]:
		for k: int in ring[1]:
			var q := Vector2.from_angle(TAU * k / float(ring[1])) * r * float(ring[0])
			var h := _hoch(_roh, m.x + q.x, m.y + q.y)
			if h < SPIEGEL + 0.1 and n > 0:
				continue
			y += h
			g += q * h
			quadrat += q.length_squared() * 0.5
			n += 1
	y = maxf(y / n, SPIEGEL + UFER)
	g = (g / maxf(quadrat, 0.01)).limit_length(0.1) if e.stadt else Vector2.ZERO
	## Zu grosse Spruenge zu den Nachbarn vermeiden, die Neuen geben nach.
	var eng := INF
	var gleich := 0.0
	for id: String in plaetze:
		var p: Dictionary = plaetze[id]
		var luft := m.distance_to(p.m) - r - float(p.r)
		if luft < eng:
			eng = luft
			gleich = p.y
		if luft < 14.0:
			luft = maxf(0.4, luft)
			y = clampf(y, float(p.y) - luft * STEIL * 0.7, float(p.y) + luft * STEIL * 0.7)
	## Wand an Wand liegen beide gleich hoch.
	if eng < 5.0:
		y = gleich
	y = maxf(y, SPIEGEL + UFER)
	## Ein Kai liegt dicht ueber dem Wasser.
	if e.has("kai"):
		y = minf(y, SPIEGEL + UFER + 0.35)
	return {m = m, r = r, y = y, g = g, nur_ab = e.get("nur_ab", false), kai = e.get("kai", {}), platte = e.get("platte", Rect2())}


## Hoehe des Bauplatzes an dieser Stelle. In der Mitte ist auch eine Siedlung ganz eben.
static func _platz_y(p: Dictionary, d: Vector2) -> float:
	var g: Vector2 = p.g
	if g == Vector2.ZERO:
		return p.y
	var l := d.length()
	return float(p.y) + g.dot(d) * maxf(0.0, l - 2.6) / maxf(l, 0.01)


## Fertige Hoehe eines Orts, NAN ohne eigenen Platz
func platz_hoehe(id: String) -> float:
	return plaetze[id].y if plaetze.has(id) else NAN


func _ebne() -> void:
	_eben = _roh.duplicate()
	_fest.fill(0)
	_grube.fill(0)
	var tief := PackedFloat32Array()
	var hoch := PackedFloat32Array()
	tief.resize(_roh.size())
	hoch.resize(_roh.size())
	tief.fill(-1e6)
	hoch.fill(1e6)
	var kern: Dictionary = {}
	var platten: Dictionary = {}
	for id: String in plaetze:
		var p: Dictionary = plaetze[id]
		var m: Vector2 = p.m
		var r: float = p.r
		var weit := r + 20.0
		for j in range(maxi(0, floori((m.y - weit - z0) / SCHRITT)), mini(nz - 1, ceili((m.y + weit - z0) / SCHRITT)) + 1):
			for i in range(maxi(0, floori((m.x - weit - x0) / SCHRITT)), mini(nx - 1, ceili((m.x + weit - x0) / SCHRITT)) + 1):
				var k := j * nx + i
				var d := Vector2(_px[k], _pz[k]) - m
				var l := d.length()
				if l > weit:
					continue
				var a := l - r
				if (p.platte as Rect2).has_area():
					var ecke: Rect2 = p.platte
					a = minf(a, Vector2(maxf(0.0, absf(d.x - ecke.get_center().x) - ecke.size.x * 0.5), maxf(0.0, absf(d.y - ecke.get_center().y) - ecke.size.y * 0.5)).length() - PLATTE_RAND)
				var y := _platz_y(p, d if l < r else d * (r / l))
				if a <= 0.0:
					if not (p.kai as Dictionary).is_empty():
						## Vor dem Kai ist Wasser, unter ihm fester Boden.
						var q := _am_kai(p.kai, d)
						if q.y > float(p.kai.kante) - 1.0 or absf(q.x) > float(p.kai.halb) + 0.6 and _roh[k] < y - 0.4:
							continue
					elif p.nur_ab and _roh[k] < y - 0.4:
						continue
					elif _roh[k] < SPIEGEL - 0.1 and _fluss[k] < 6.0 and a > 1.3 - PLATTE_RAND:
						## Der Fluss neben der Platte bleibt, wie er ist. Zum Wasser hin steht der Sockel.
						continue
					## Beruehren sich zwei Plaetze, zaehlt der, der naeher ist.
					## Eine Bodenplatte braucht es ebener als ein Dorfrand.
					var tiefe := pow(0.1 - a, 3.0) * (20.0 if (p.platte as Rect2).has_area() else 1.0)
					var alt: Vector2 = kern.get(k, Vector2.ZERO)
					kern[k] = Vector2(alt.x + y * tiefe, alt.y + tiefe)
					## Zwischen zwei Platten zaehlt der tiefere Boden, sonst ragt er durch die untere. Die obere hat dort ihren Sockel.
					if (p.platte as Rect2).has_area():
						if platten.has(k):
							platten[k] = Vector2(minf(platten[k].x, y), 2.0)
						else:
							platten[k] = Vector2(y, 1.0)
				else:
					var spiel := STEIL * a * a / (a + 1.6)
					## Wasser wird neben dem Platz nicht zugeschuettet.
					if _roh[k] > SPIEGEL - 0.1 or a < 0.8 and not p.nur_ab and _fluss[k] >= 6.0:
						tief[k] = maxf(tief[k], y - spiel)
					hoch[k] = minf(hoch[k], y + spiel)
	for k in _roh.size():
		if tief[k] > -1e5 or hoch[k] < 1e5:
			_eben[k] = (tief[k] + hoch[k]) * 0.5 if tief[k] > hoch[k] else clampf(_roh[k], tief[k], hoch[k])
	for k: int in kern:
		_eben[k] = kern[k].x / kern[k].y
		if platten.has(k) and platten[k].y > 1.5:
			_eben[k] = minf(_eben[k], platten[k].x)
		_fest[k] = 1
	for id: String in plaetze:
		if not (plaetze[id].kai as Dictionary).is_empty():
			_baggere(plaetze[id], kern)
	for q: Vector2 in _trocken:
		for k in _im_kreis(q, 7.0):
			_eben[k] = maxf(_eben[k], SPIEGEL + 0.5 - STEIL * maxf(0.0, Vector2(_px[k], _pz[k]).distance_to(q) - 2.6))
	for q: Dictionary in _im_meer:
		for k in _im_kreis(Vector2(q.x, q.z), float(q.r) + 6.0):
			if not _fest[k]:
				var luft := maxf(0.0, Vector2(_px[k] - q.x, _pz[k] - q.z).length() - float(q.r) - 1.4)
				_eben[k] = minf(_eben[k], SPIEGEL - 1.2 + STEIL * luft)
	_grabe()
	for d: Dictionary in _daemme:
		_staue(d)
	_offen = true


## x laengs des Kais, y in Richtung Meer
static func _am_kai(kai: Dictionary, d: Vector2) -> Vector2:
	var n := Vector2(sin(kai.w), cos(kai.w))
	return Vector2(d.dot(Vector2(n.y, -n.x)), d.dot(n))


## Vor der Kaikante ist es tief genug fuer ein Schiff.
func _baggere(p: Dictionary, kern: Dictionary) -> void:
	const LANG := 9.0
	const TIEF := SPIEGEL - 1.5
	for k in _im_kreis(p.m, 24.0):
		var q := _am_kai(p.kai, Vector2(_px[k], _pz[k]) - p.m)
		var vor := q.y - (float(p.kai.kante) - 1.0)
		var weg := Vector2(maxf(0.0, absf(q.x) - float(p.kai.halb) - 2.0), maxf(0.0, maxf(-vor, vor - LANG))).length()
		if weg <= 0.0:
			_eben[k] = minf(_eben[k], TIEF)
			_fest[k] = 1
		elif not kern.has(k):
			_eben[k] = minf(_eben[k], TIEF + STEIL * 1.1 * weg)


## Staumauern und Gruben, die der Boden braucht, und Plattformen im Meer: Unter ihnen bleibt Wasser, auch dicht am Ufer.
func setze_wasserbau(daemme: Array, gruben: Array, meer: Array, trocken: Array) -> void:
	if daemme == _daemme and gruben == _gruben and meer == _im_meer and trocken == _trocken:
		return
	_daemme = daemme
	_gruben = gruben
	_im_meer = meer
	_trocken = trocken
	_ebne()


## Die Zellen eines Tagebaus liegen alle gleich tief, ihr Rand schliesst mit dem Boden ab.
func _grabe() -> void:
	for g: Dictionary in _gruben:
		var m := Vector2(g.x, g.z)
		for k in _im_kreis(m, 7.0):
			if _fest[k]:
				continue
			var d := Vector2(_px[k], _pz[k]).distance_to(m)
			var luft := maxf(0.0, d - 3.1)
			var hoch := float(g.y)
			if luft <= 0.0:
				_eben[k] = hoch
				_grube[k] = 1
			elif not _grube[k]:
				_eben[k] = clampf(_eben[k], hoch - 0.9 * luft, hoch + 1.3 * luft)


## Halbe Breite des Wassers, halbe Breite der Mauer, Stauhoehe, Laenge des Oberwassers. Aus modelle/README.md
const DAMM := [[2.45, 3.68, 1.04, 2.91], [2.69, 4.63, 1.43, 4.18], [2.93, 5.85, 1.82, 5.33]]


## Beide Ufer reichen bis an die Mauer, dahinter weitet sich der Fluss zum See.
func _staue(d: Dictionary) -> void:
	var e: Array = DAMM[d.stufe]
	var m := Vector2(d.x, d.z)
	var u := Vector2(sin(d.w), cos(d.w))
	var see := 15.0 + 4.0 * float(d.stufe)
	for k in _im_kreis(m, see + 8.0):
		if _fest[k]:
			continue
		var q := Vector2(_px[k], _pz[k]) - m
		var ab := q.dot(u)
		var quer := absf(q.dot(Vector2(u.y, -u.x)))
		if ab > -float(e[3]) - 0.6 and ab < 3.6:
			if quer < e[1] + 9.0:
				var ufer := SPIEGEL + float(e[2]) * 0.85
				var soll := lerpf(SPIEGEL - 0.75, ufer, smoothstep(float(e[0]) - 0.2, float(e[1]) - 0.7, quer))
				var luft := maxf(0.0, quer - float(e[1]) - 0.6)
				_eben[k] = clampf(_eben[k], soll - 0.25 * luft, soll + STEIL * luft)
		elif ab <= 0.0:
			var weg := clampf((q.length() - float(e[3])) / see, 0.0, 1.0)
			var halb := float(e[0]) + 0.6 + (3.2 + 0.9 * float(d.stufe)) * sin(PI * weg)
			var f := _fluss[k]
			if weg < 1.0 and f < halb + 8.0:
				_eben[k] = minf(_eben[k], SPIEGEL - 0.85 + 0.55 * smoothstep(halb - 2.0, halb, f) + STEIL * 1.15 * maxf(0.0, f - halb))


func _im_kreis(m: Vector2, r: float) -> PackedInt32Array:
	var aus := PackedInt32Array()
	for j in range(maxi(0, floori((m.y - r - z0) / SCHRITT)), mini(nz - 1, ceili((m.y + r - z0) / SCHRITT)) + 1):
		for i in range(maxi(0, floori((m.x - r - x0) / SCHRITT)), mini(nx - 1, ceili((m.x + r - x0) / SCHRITT)) + 1):
			var k := j * nx + i
			if Vector2(_px[k], _pz[k]).distance_squared_to(m) < r * r:
				aus.append(k)
	return aus


## Wohin der Fluss hier laeuft, als Drehung: So dreht man +Z flussabwaerts. Die Karte nennt ihn von der Quelle an.
func flussrichtung(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var nah := INF
	var w := 0.0
	var fl: Array = Spiel.R.karte().fluss
	for i in fl.size() - 1:
		var a := Vector2(fl[i][0], fl[i][1])
		var b := Vector2(fl[i + 1][0], fl[i + 1][1])
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
		if d < nah:
			nah = d
			w = atan2(b.x - a.x, b.y - a.y)
	return w


## Strassen schneiden sich in den Hang. Jeder Weg ist eine Folge von Punkten mit Abstand von etwa 1.
func setze_strassen(wege: Array[PackedVector3Array]) -> void:
	_strassen = wege
	_offen = false
	var h := _eben.duplicate()
	var nah := {}
	for w in wege:
		for p in w:
			var ci := roundi((p.x - x0) / SCHRITT)
			var cj := roundi((p.z - z0) / SCHRITT)
			for j in range(maxi(0, cj - 3), mini(nz - 1, cj + 3) + 1):
				for i in range(maxi(0, ci - 3), mini(nx - 1, ci + 3) + 1):
					var k := j * nx + i
					var d := Vector2(_px[k] - p.x, _pz[k] - p.z).length()
					if d < 6.0 and (not nah.has(k) or d < nah[k].x):
						nah[k] = Vector2(d, p.y)
	for k: int in nah:
		if _fest[k] or _grube[k]:
			continue
		var a := maxf(0.0, nah[k].x - 2.0)
		## Eine Uferstrasse schuettet den Fluss nicht zu.
		var unten: float = h[k] if h[k] < SPIEGEL - 0.1 and _fluss[k] < 6.0 else nah[k].y - STEIL_WEG * a
		h[k] = clampf(h[k], unten, maxf(unten, nah[k].y + STEIL_WEG * a))
	_uebernimm(h)


## Hoehe mit Bauplaetzen, aber ohne Strassen
func ohne_strasse(x: float, z: float) -> float:
	return _hoch(_eben, x, z)


## Sind Bauplaetze neu, stimmt die Hoehe erst danach wieder.
func aktuell() -> void:
	if _offen:
		setze_strassen(_strassen)


func _uebernimm(h: PackedFloat32Array) -> void:
	var anders := false
	for k in h.size():
		if absf(h[k] - hoehen[k]) > 0.002:
			anders = true
			var i := k % nx
			var j := k / nx
			for q: Vector2i in [Vector2i(i, j), Vector2i(i - 1, j), Vector2i(i, j - 1), Vector2i(i - 1, j - 1)]:
				_schmutz[Vector2i(maxi(q.x, 0) / KACHEL, maxi(q.y, 0) / KACHEL)] = true
	if anders:
		hoehen = h
		nr += 1


## Zeichnet, was sich geaendert hat. Danach stimmen Boden, Ufer und Grenzen wieder.
func zeichne() -> void:
	aktuell()
	var erst := _tiefe == null
	if erst:
		for k: Vector2i in _kacheln:
			_schmutz[k] = true
	if _schmutz.is_empty():
		return
	for k: Vector2i in _schmutz:
		if _kacheln.has(k):
			_baue_kachel(k)
	_schmutz.clear()
	var bild := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, hoehen.to_byte_array())
	if erst:
		_tiefe = ImageTexture.create_from_image(bild)
		_wasser.set_shader_parameter("hoehen", _tiefe)
	else:
		_tiefe.update(bild)
	_baue_grenzen()


func _baue_kachel(k: Vector2i) -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for j in range(k.y * KACHEL, mini(nz - 1, (k.y + 1) * KACHEL)):
		for i in range(k.x * KACHEL, mini(nx - 1, (k.x + 1) * KACHEL)):
			var a := j * nx + i
			var b := a + nx
			var e := b + 1
			var g := a + 1
			var drei := [a, g, b, g, e, b] if (i + j) & 1 else [a, g, e, a, e, b]
			for t: int in [0, 3]:
				var u: int = drei[t]
				var v: int = drei[t + 1]
				var w: int = drei[t + 2]
				var pu := Vector3(_px[u], hoehen[u], _pz[u])
				var pv := Vector3(_px[v], hoehen[v], _pz[v])
				var pw := Vector3(_px[w], hoehen[w], _pz[w])
				var nn := (pw - pu).cross(pv - pu).normalized()
				var f := _farbe(u, v, w)
				p.append_array([pu, pv, pw])
				n.append_array([nn, nn, nn])
				c.append_array([f, f, f])
	var netz := ArrayMesh.new()
	var feld := []
	feld.resize(Mesh.ARRAY_MAX)
	feld[Mesh.ARRAY_VERTEX] = p
	feld[Mesh.ARRAY_NORMAL] = n
	feld[Mesh.ARRAY_COLOR] = c
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, feld)
	(_kacheln[k] as MeshInstance3D).mesh = netz


func _baue_wasser() -> void:
	var mat := _wasser
	mat.shader = preload("res://welt/shader/wasser.gdshader")
	mat.set_shader_parameter("rahmen", Vector4(x0 - SCHRITT * 0.5, z0 - SCHRITT * 0.5, nx * SCHRITT, nz * SCHRITT))
	mat.set_shader_parameter("spiegel", SPIEGEL)
	var e := PlaneMesh.new()
	e.size = Vector2(3000, 3000)
	var m := MeshInstance3D.new()
	m.mesh = e
	m.position.y = SPIEGEL
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# ---------- Was mir gehoert ----------
func _baue_karte() -> void:
	var f := Spiel.felder()
	var k := Spiel.R.karte()
	var r: float = k.R
	var lang := maxf(nx, nz) * SCHRITT
	RenderingServer.global_shader_parameter_set("eigen_rahmen", Vector4(x0, z0, lang, lang))
	_zellen.resize(KARTE_N * KARTE_N * 2)
	_misch.resize(KARTE_N * KARTE_N)
	_weg.resize(KARTE_N * KARTE_N)
	var c0: int = int(f[k.start].c)
	var r0: int = int(f[k.start].r)
	var breit := sqrt(3.0) * r
	var mitten: Array[Vector2] = []
	var wer: Array[int] = []
	for rr in range(-3, 14):
		for cc in range(-4, 14):
			var i := -1
			for q in _namen.size():
				if int(f[_namen[q]].c) == cc and int(f[_namen[q]].r) == rr:
					i = q
			mitten.append(Vector2(breit * (cc - c0 + ((rr & 1) - (r0 & 1)) * 0.5), r * 1.5 * (rr - r0)))
			wer.append(i)
	for j in KARTE_N:
		for i in KARTE_N:
			var p := Vector2(x0 + (i + 0.5) / KARTE_N * lang, z0 + (j + 0.5) / KARTE_N * lang)
			var a := -1
			var b := -1
			var da := INF
			var db := INF
			var df := INF
			for q in mitten.size():
				var e := p.distance_to(mitten[q])
				if wer[q] >= 0:
					df = minf(df, e)
				if e < da:
					db = da
					b = a
					da = e
					a = q
				elif e < db:
					db = e
					b = q
			var o := j * KARTE_N + i
			_zellen[o * 2] = wer[a]
			_zellen[o * 2 + 1] = wer[b]
			_misch[o] = smoothstep(0.0, 5.5, (db - da) * 0.5)
			_weg[o] = int(255.0 * smoothstep(r * 0.98, r * 1.62, df))
	_klar.resize(KARTE_N * KARTE_N)
	_klar_wer.resize(KARTE_N * KARTE_N)
	for h: Dictionary in k.orte:
		if h.k != "hafen":
			continue
		for j in KARTE_N:
			for i in KARTE_N:
				var p := Vector2(x0 + (i + 0.5) / KARTE_N * lang, z0 + (j + 0.5) / KARTE_N * lang)
				var o := j * KARTE_N + i
				var s := 1.0 - smoothstep(13.0, 25.0, p.distance_to(Vector2(h.x, h.z)))
				if s > _klar[o]:
					_klar[o] = s
					_klar_wer[o] = _namen.find(h.f)
					_weg[o] = int(_weg[o] * (1.0 - s))
	_zeichne_karte()


func _zeichne_karte() -> void:
	var roh := PackedByteArray()
	roh.resize(KARTE_N * KARTE_N * 2)
	var wert := PackedFloat32Array()
	for i in _namen:
		wert.append(_anteil[i])
	wert.append(0.0)
	for o in KARTE_N * KARTE_N:
		var p := wert[_zellen[o * 2]]
		var q := wert[_zellen[o * 2 + 1]]
		var w := lerpf((p + q) * 0.5, p, _misch[o])
		if _klar[o] > 0.0:
			w = maxf(w, lerpf(w, wert[_klar_wer[o]], _klar[o]))
		roh[o * 2] = int(255.0 * w)
		roh[o * 2 + 1] = _weg[o]
	_bild = Image.create_from_data(KARTE_N, KARTE_N, false, Image.FORMAT_RG8, roh)
	if _textur == null:
		_textur = ImageTexture.create_from_image(_bild)
		RenderingServer.global_shader_parameter_set("eigen_karte", _textur)
	else:
		_textur.update(_bild)


## Sofort umschalten, zum Beispiel nach dem Laden.
func besitz_sofort() -> void:
	for i in _namen:
		_anteil[i] = 1.0 if Spiel.gehoert(i) else 0.0
	_zeichne_karte()


func _process(dt: float) -> void:
	if _namen.is_empty():
		return
	if _tiefe == null:
		zeichne()
	var neu := false
	for i in _namen:
		var ziel := 1.0 if Spiel.gehoert(i) else 0.0
		if _anteil[i] != ziel:
			_anteil[i] = move_toward(_anteil[i], ziel, dt * 0.6)
			neu = true
	if neu:
		_zeichne_karte()
	for i: String in grenzen:
		var g: Dictionary = grenzen[i]
		var z: float = _grenz_ziel.get(i, 0.0)
		if absf(g.w - z) > 0.002:
			g.w = lerpf(g.w, z, 1.0 - exp(-dt * 9.0))
			(g.m as MeshInstance3D).set_instance_shader_parameter("staerke", g.w)
			(g.m as MeshInstance3D).visible = g.w > 0.01


func zeige_grenze(feld: String, staerke: float) -> void:
	_grenz_ziel[feld] = staerke


## Ecken eines Feldes in der Ebene, fuer Grenzen und Netzplan.
func ecken(feld: String, anteil: float = 0.985) -> PackedVector2Array:
	var f: Dictionary = Spiel.felder()[feld]
	var r: float = float(Spiel.R.karte().R) * anteil
	var e := PackedVector2Array()
	for k in 6:
		var a := PI / 3.0 * k + PI / 6.0
		e.append(Vector2(f.x + cos(a) * r, f.z + sin(a) * r))
	return e


func _baue_grenzen() -> void:
	if _grenz_stoff.shader == null:
		_grenz_stoff.shader = preload("res://welt/shader/grenze.gdshader")
	for i in _namen:
		var aussen := ecken(i, 0.99)
		var innen := ecken(i, 0.965)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 6:
			for t in 24:
				var a := aussen[k].lerp(aussen[(k + 1) % 6], t / 24.0)
				var b := aussen[k].lerp(aussen[(k + 1) % 6], (t + 1) / 24.0)
				var c := innen[k].lerp(innen[(k + 1) % 6], t / 24.0)
				var e := innen[k].lerp(innen[(k + 1) % 6], (t + 1) / 24.0)
				for q: Array in [[a, -1.0], [b, -1.0], [e, 1.0], [a, -1.0], [e, 1.0], [c, 1.0]]:
					var p: Vector2 = q[0]
					st.set_uv(Vector2(q[1], 0))
					st.add_vertex(Vector3(p.x, boden(p.x, p.y) + 0.55, p.y))
		if grenzen.has(i):
			(grenzen[i].m as MeshInstance3D).mesh = st.commit()
			continue
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = _grenz_stoff
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		grenzen[i] = {m = m, w = 0.0}
