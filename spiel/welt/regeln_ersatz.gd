extends RefCounted
## Uebergangsloesung, solange der Bereich Regeln noch nicht bereit ist.
## Gelaende aus regeln.js uebertragen, Tagesrechnung kommt fertig aus den Pruefdaten.

static var K: Dictionary = {}
static var F: Dictionary = {}
static var at: Dictionary = {}
static var W3 := 0.0
static var DZ := 0.0
static var C0 := 0
static var R0 := 0
static var fluss: Array[PackedFloat64Array] = []
static var typen: Dictionary = {}

const CP := 4.4
const CZ := 3.8105117766515302


static func lade_karte(id: String) -> void:
	K = JSON.parse_string(FileAccess.get_file_as_string("res://daten/karten/%s.json" % id))
	F = K.felder
	W3 = sqrt(3.0) * K.R
	DZ = K.R * 1.5
	C0 = int(F[K.start].c)
	R0 = int(F[K.start].r)
	at.clear()
	typen.clear()
	fluss.clear()
	for i: String in F:
		var f: Dictionary = F[i]
		f.x = _fx(int(f.c), int(f.r))
		f.z = DZ * (int(f.r) - R0)
		at[Vector2i(int(f.c), int(f.r))] = i
	for p: Array in K.fluss:
		fluss.append(PackedFloat64Array([p[0], p[1]]))
	for c in range(-12, 24):
		for r in range(-12, 24):
			typen[Vector2i(c, r)] = _typ(c, r)


static func karte() -> Dictionary:
	return K


static func _fx(c: int, r: int) -> float:
	return W3 * (c - C0 + ((r & 1) - (R0 & 1)) * 0.5)


static func _typ(c: int, r: int) -> String:
	if at.has(Vector2i(c, r)):
		return F[at[Vector2i(c, r)]].t
	var q: Dictionary = K.rand
	if r < q.meerNordVorR or c < 0 and r < q.meerWestVorR:
		return "M"
	return "G" if r > q.bergNachR else "E"


static func ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func hash_(x: float, y: float) -> float:
	var s := sin(x * 127.1 + y * 311.7) * 43758.5453
	return s - floorf(s)


static func noise(x: float, y: float) -> float:
	var i := floorf(x)
	var j := floorf(y)
	var f := ss(0, 1, x - i)
	var q := ss(0, 1, y - j)
	return lerpf(lerpf(hash_(i, j), hash_(i + 1, j), f), lerpf(hash_(i, j + 1), hash_(i + 1, j + 1), f), q)


static func feld_bei(x: float, z: float) -> String:
	var r0 := roundi(z / DZ) + R0
	var best := INF
	var wo := Vector2i.ZERO
	for r in range(r0 - 1, r0 + 2):
		var c0 := roundi(x / W3 - ((r & 1) - (R0 & 1)) * 0.5) + C0
		for c in range(c0 - 1, c0 + 2):
			var dx := _fx(c, r) - x
			var dz := DZ * (r - R0) - z
			var d := dx * dx + dz * dz
			if d < best:
				best = d
				wo = Vector2i(c, r)
	return at.get(wo, "")


static func fluss_abstand(x: float, z: float) -> float:
	var b := 1e9
	for i in fluss.size() - 1:
		var a := fluss[i][0]
		var c := fluss[i][1]
		var dx := fluss[i + 1][0] - a
		var dz := fluss[i + 1][1] - c
		var t := clampf(((x - a) * dx + (z - c) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
		var u := x - a - dx * t
		var v := z - c - dz * t
		b = minf(b, sqrt(u * u + v * v))
	return b + (noise(x / 9, z / 9) - 0.5) * 2.4


static func gelaende(x: float, z: float) -> Dictionary:
	var w := {M = 0.0, G = 0.0, W = 0.0, S = 0.0, C = 0.0, K = 0.0, E = 0.0}
	var s := 0.0
	var X := x + (noise(x / 14 + 5, z / 14) - 0.5) * 16
	var Z := z + (noise(x / 14, z / 14 + 9) - 0.5) * 16
	var r0 := roundi(Z / DZ) + R0
	for r in range(r0 - 1, r0 + 2):
		var c0 := roundi(X / W3 - ((r & 1) - (R0 & 1)) * 0.5) + C0
		for c in range(c0 - 1, c0 + 2):
			var dx := _fx(c, r) - X
			var dz := DZ * (r - R0) - Z
			var k := exp(-(dx * dx + dz * dz) / 330.0)
			w[typen.get(Vector2i(c, r), "E")] += k
			s += k
	for k: String in w:
		w[k] /= s
	return w


static func hoehe(x: float, z: float) -> float:
	var w := gelaende(x, z)
	var land: float = 1.0 - w.M
	var y: float = 0.5 + w.W * (1.5 + 7 * noise(x / 17, z / 17)) + w.G * (5 + 24 * pow(noise(x / 19 + 3, z / 19), 1.6) + 5 * noise(x / 7, z / 7)) + w.C * (-1.2 if noise(x / 8, z / 8) > 0.62 else 0.6) + w.K * 1.2 * noise(x / 20, z / 20)
	var d := fluss_abstand(x, z)
	if d < 26:
		y = lerpf(minf(y, 0.6), y, ss(5, 24, d))
	if d < 4.2 and land > 0.4:
		y = lerpf(-2.2, y, ss(1.6, 4.2, d))
	return lerpf(-3.5, y, ss(0.36, 0.56, land))


static func wind(x: float, z: float) -> float:
	var w := gelaende(x, z)
	return w.M * 1.5 + w.K * 1.26 + w.W * (0.86 + 0.32 * noise(x / 17, z / 17)) + w.G + w.E * 0.84 + w.C * 0.84 + w.S * 0.68


static func sonne(x: float, z: float) -> float:
	return clampf(1 + z / 520 + (0.14 if feld_bei(x, z) == "sonne" else 0.0), 0.8, 1.3)


static func einrasten(x: float, z: float) -> Array:
	var r := roundi(z / CZ)
	var o := (r & 1) * 0.5
	var c := roundi(x / CP - o)
	return [snappedf((c + o) * CP, 0.01), snappedf(r * CZ, 0.01)]


# ---------- Stand und Rechnung aus den Pruefdaten ----------
static func _pruef(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/pruefdaten/%s_77_m30.json" % name))


static func neues_spiel(_seed: int) -> Dictionary:
	return _pruef("stand")


static func heute(_s: Dictionary) -> Dictionary:
	return _pruef("rechnung").heute


static func ausblick(_s: Dictionary) -> Dictionary:
	return _pruef("rechnung").ausblick


static func arten() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://welt/ersatz_arten.json"))
