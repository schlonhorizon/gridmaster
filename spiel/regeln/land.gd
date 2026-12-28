# Karte, 32-Bit-Zufall, Gelaende, Wind, Sonne und Bauraster.
# Rechnet durchgaengig mit 64-Bit-float (kein Vector2/Vector3).
class_name RegelnLand
extends RefCounted

const CP: float = 4.4
const CZ: float = 4.4 * sqrt(3.0) / 2.0

static var _karte: Dictionary = {}
static var _felder: Dictionary = {}
static var _feld_ids: Array[String] = []
static var _bei_cr: Dictionary = {}
static var _fluss: Array = []
static var _rand_meer_nord: int = 0
static var _rand_meer_west: int = 0
static var _rand_berg: int = 0
static var _radius: float = 32.0
static var _w3: float = 0.0
static var _dz: float = 0.0
static var _c0: int = 0
static var _r0: int = 0
static var _vorkommen_quellen: Array = []


static func lade_karte(id: String) -> void:
	var pfad: String = "res://daten/karten/%s.json" % id
	var text: String = FileAccess.get_file_as_string(pfad)
	assert(not text.is_empty(), "Karte nicht gefunden: " + pfad)
	var roh: Variant = JSON.parse_string(text)
	assert(roh is Dictionary, "Ungueltige Kartendatei: " + pfad)
	_karte = roh
	_felder = _karte["felder"]
	_feld_ids.clear()
	_bei_cr.clear()
	_radius = float(_karte["R"])
	_w3 = sqrt(3.0) * _radius
	_dz = _radius * 1.5
	var rand: Dictionary = _karte["rand"]
	_rand_meer_nord = int(rand["meerNordVorR"])
	_rand_meer_west = int(rand["meerWestVorR"])
	_rand_berg = int(rand["bergNachR"])
	_fluss = _karte["fluss"]
	var start_feld: Dictionary = _felder[_karte["start"]]
	_c0 = int(start_feld["c"])
	_r0 = int(start_feld["r"])
	for fid: String in _felder:
		_feld_ids.append(fid)
		var feld: Dictionary = _felder[fid]
		var fc: int = int(feld["c"])
		var fr: int = int(feld["r"])
		feld["c"] = fc
		feld["r"] = fr
		feld["x"] = _fx(fc, fr)
		feld["z"] = _fz(fr)
		_bei_cr["%d,%d" % [fc, fr]] = fid
	_lade_vorkommen(id)


static func _lade_vorkommen(id: String) -> void:
	_vorkommen_quellen = []
	var pfad: String = "res://regeln/vorkommen_%s.json" % id
	if not FileAccess.file_exists(pfad):
		return
	var txt: String = FileAccess.get_file_as_string(pfad)
	if txt.is_empty():
		return
	var json: JSON = JSON.new()
	if json.parse(txt) == OK and json.data is Dictionary:
		var q: Variant = (json.data as Dictionary).get("quellen", [])
		if q is Array:
			_vorkommen_quellen = q


static func vorkommen(x: float, z: float) -> Dictionary:
	var erg: Dictionary = {
		"braunkohle": 0.0,
		"steinkohle": 0.0,
		"gas": 0.0,
		"oel": 0.0,
		"waerme": 0.0,
	}
	for q: Dictionary in _vorkommen_quellen:
		var roh: String = String(q.get("rohstoff", ""))
		if not erg.has(roh):
			continue
		var d: float = hypot(x - float(q["x"]), z - float(q["z"]))
		var rad: float = float(q.get("r", 16.0))
		if d < rad and rad > 0.0:
			var t: float = 1.0 - d / rad
			var val: float = float(q.get("staerke", 1.0)) * t * t * (3.0 - 2.0 * t)
			if val > float(erg[roh]):
				erg[roh] = val
	for k: String in erg:
		erg[k] = runde_stellen(clamp64(float(erg[k]), 0.0, 1.0), 2)
	return erg


static func ist_kueste(x: float, z: float) -> bool:
	var y: float = hoehe(x, z)
	if y < -1.4:
		return false
	for a: int in range(8):
		var winkel: float = float(a) * 0.785
		if hoehe(x + cos(winkel) * 10.0, z + sin(winkel) * 10.0) < -1.5:
			return true
	return false


static func kohlehafen_platz(x: float, z: float, radius: float = 16.0) -> Dictionary:
	if ist_kueste(x, z):
		return {"ok": true, "x": x, "z": z, "winkel": 0.0}
	return {"ok": false, "x": x, "z": z, "winkel": 0.0}


static func karte() -> Dictionary:
	return _karte


static func karten_faktor() -> float:
	return _radius / 32.0


static func wasserstellen_karte() -> Array:
	var ws: Variant = _karte.get("wasserstellen", [])
	return ws if ws is Array else []


static func finde_wasserstelle(x: float, z: float, max_abstand: float = 4.5) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_abstand
	for ws_v: Variant in wasserstellen_karte():
		if not (ws_v is Dictionary):
			continue
		var ws: Dictionary = ws_v
		var d: float = hypot(float(ws["x"]) - x, float(ws["z"]) - z)
		if d <= best_d:
			best_d = d
			best = ws
	return best


static func feld_ids() -> Array[String]:
	return _feld_ids


static func to_i32(v: int) -> int:
	var u: int = v & 0xFFFFFFFF
	return u - 0x100000000 if u >= 0x80000000 else u


static func imul32(a: int, b: int) -> int:
	return to_i32(to_i32(a) * to_i32(b))


static func ushr32(v: int, schiebe: int) -> int:
	return (v & 0xFFFFFFFF) >> schiebe


static func zufall(s: Dictionary) -> float:
	var a: int = to_i32(int(s["rs"]) + 0x6D2B79F5)
	s["rs"] = a
	var t: int = imul32(to_i32(a ^ ushr32(a, 15)), to_i32(1 | a))
	t = to_i32(to_i32(t + imul32(to_i32(t ^ ushr32(t, 7)), to_i32(61 | t))) ^ t)
	var erg_u32: int = (t ^ ushr32(t, 14)) & 0xFFFFFFFF
	return float(erg_u32) / 4294967296.0


static func js_round(x: float) -> int:
	return int(floor(x + 0.5))


static func runde_stellen(x: float, stellen: int) -> float:
	return float(String.num(x, stellen))


static func clamp64(v: float, a: float, b: float) -> float:
	if v < a:
		return a
	if v > b:
		return b
	return v


static func ss(a: float, b: float, x: float) -> float:
	var t: float = clamp64((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func lerp64(a: float, b: float, t: float) -> float:
	return a + (b - a) * t


static func hypot(dx: float, dz: float) -> float:
	return sqrt(dx * dx + dz * dz)


static func hash_wert(x: float, y: float) -> float:
	var s: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return s - floor(s)


static func noise(x: float, y: float) -> float:
	var i: float = floor(x)
	var j: float = floor(y)
	var f: float = ss(0.0, 1.0, x - i)
	var q: float = ss(0.0, 1.0, y - j)
	return lerp64(
		lerp64(hash_wert(i, j), hash_wert(i + 1.0, j), f),
		lerp64(hash_wert(i, j + 1.0), hash_wert(i + 1.0, j + 1.0), f),
		q
	)


static func _fx(c: int, r: int) -> float:
	return _w3 * (float(c - _c0) + float((r & 1) - (_r0 & 1)) * 0.5)


static func _fz(r: int) -> float:
	return _dz * float(r - _r0)


static func naechste_felder(x: float, z: float) -> Array:
	var r0: int = js_round(z / _dz) + _r0
	var o: Array = []
	for r: int in range(r0 - 1, r0 + 2):
		var c: int = js_round(x / _w3 - float((r & 1) - (_r0 & 1)) * 0.5) + _c0
		for k: int in range(c - 1, c + 2):
			var fx_val: float = _fx(k, r)
			var fz_val: float = _fz(r)
			o.append({"c": k, "r": r, "d": hypot(fx_val - x, fz_val - z)})
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	return o


static func feld_bei(x: float, z: float) -> Variant:
	var r0: int = js_round(z / _dz) + _r0
	var best_d: float = 1e18
	var best_c: int = 0
	var best_r: int = 0
	for r: int in range(r0 - 1, r0 + 2):
		var fz_val: float = _fz(r)
		var dz: float = fz_val - z
		var c: int = js_round(x / _w3 - float((r & 1) - (_r0 & 1)) * 0.5) + _c0
		for k: int in range(c - 1, c + 2):
			var dx: float = _fx(k, r) - x
			var d: float = sqrt(dx * dx + dz * dz)
			if d < best_d:
				best_d = d
				best_c = k
				best_r = r
	var schluessel: String = "%d,%d" % [best_c, best_r]
	return _bei_cr[schluessel] if _bei_cr.has(schluessel) else null


static func feld_typ(c: int, r: int) -> String:
	var schluessel: String = "%d,%d" % [c, r]
	if _bei_cr.has(schluessel):
		return String(_felder[_bei_cr[schluessel]]["t"])
	if r < _rand_meer_nord or (c < 0 and r < _rand_meer_west):
		return "M"
	if r > _rand_berg:
		return "G"
	return "E"


static func nachbar(a: String, b: String) -> bool:
	var fa: Dictionary = _felder[a]
	var fb: Dictionary = _felder[b]
	return hypot(float(fa["x"]) - float(fb["x"]), float(fa["z"]) - float(fb["z"])) < _radius * 2.0


static func fluss_abstand(x: float, z: float) -> float:
	var b: float = 1e9
	var anzahl: int = _fluss.size()
	for i: int in range(anzahl - 1):
		var p0: Array = _fluss[i]
		var p1: Array = _fluss[i + 1]
		var ax: float = float(p0[0])
		var az: float = float(p0[1])
		var dx: float = float(p1[0]) - ax
		var dz: float = float(p1[1]) - az
		var t: float = clamp64(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
		var d: float = hypot(x - ax - dx * t, z - az - dz * t)
		if d < b:
			b = d
	return b + (noise(x / 9.0, z / 9.0) - 0.5) * 2.4


static func gelaende(x: float, z: float) -> Dictionary:
	var w: Dictionary = {"M": 0.0, "G": 0.0, "W": 0.0, "S": 0.0, "C": 0.0, "K": 0.0, "E": 0.0}
	var summe: float = 0.0
	var wx: float = x + (noise(x / 14.0 + 5.0, z / 14.0) - 0.5) * 16.0
	var wz: float = z + (noise(x / 14.0, z / 14.0 + 9.0) - 0.5) * 16.0
	var r0: int = js_round(wz / _dz) + _r0
	for r: int in range(r0 - 1, r0 + 2):
		var fz_val: float = _fz(r)
		var dz: float = fz_val - wz
		var c: int = js_round(wx / _w3 - float((r & 1) - (_r0 & 1)) * 0.5) + _c0
		for k: int in range(c - 1, c + 2):
			var dx: float = _fx(k, r) - wx
			var d2: float = dx * dx + dz * dz
			var gew: float = exp(-d2 / 330.0)
			var ft: String = feld_typ(k, r)
			w[ft] = float(w[ft]) + gew
			summe += gew
	for schluessel: String in w:
		w[schluessel] = float(w[schluessel]) / summe
	return w


static func hoehe(x: float, z: float) -> float:
	var w: Dictionary = gelaende(x, z)
	var land: float = 1.0 - float(w["M"])
	var y: float = (
		0.5
		+ float(w["W"]) * (1.5 + 7.0 * noise(x / 17.0, z / 17.0))
		+ float(w["G"]) * (5.0 + 24.0 * pow(noise(x / 19.0 + 3.0, z / 19.0), 1.6) + 5.0 * noise(x / 7.0, z / 7.0))
		+ float(w["C"]) * (-1.2 if noise(x / 8.0, z / 8.0) > 0.62 else 0.6)
		+ float(w["K"]) * 1.2 * noise(x / 20.0, z / 20.0)
	)
	var d: float = fluss_abstand(x, z)
	if d < 26.0:
		y = lerp64(minf(y, 0.6), y, ss(5.0, 24.0, d))
	if d < 4.2 and land > 0.4:
		y = lerp64(-2.2, y, ss(1.6, 4.2, d))
	return lerp64(-3.5, y, ss(0.36, 0.56, land))


static func hat_wasser(x: float, z: float) -> bool:
	if fluss_abstand(x, z) < 13.0:
		return true
	for a: int in range(8):
		var winkel: float = float(a) * 0.785
		if hoehe(x + cos(winkel) * 12.0, z + sin(winkel) * 12.0) < -1.5:
			return true
	return false


static func wind(x: float, z: float) -> float:
	var w: Dictionary = gelaende(x, z)
	return (
		float(w["M"]) * 1.5
		+ float(w["K"]) * 1.26
		+ float(w["W"]) * (0.86 + 0.32 * noise(x / 17.0, z / 17.0))
		+ float(w["G"]) * 1.0
		+ float(w["E"]) * 0.84
		+ float(w["C"]) * 0.84
		+ float(w["S"]) * 0.68
	)


static func sonne(x: float, z: float) -> float:
	var fb: Variant = feld_bei(x, z)
	var bonus: float = 0.14 if (fb is String and fb == "sonne") else 0.0
	return clamp64(1.0 + z / 520.0 + bonus, 0.8, 1.3)


static func einrasten(x: float, z: float) -> Array:
	var r: int = js_round(z / CZ)
	var o: float = float(r & 1) * 0.5
	var c: int = js_round(x / CP - o)
	return [runde_stellen((float(c) + o) * CP, 2), runde_stellen(float(r) * CZ, 2)]


static func abstand(a: Dictionary, b: Dictionary) -> float:
	return hypot(float(a["x"]) - float(b["x"]), float(a["z"]) - float(b["z"]))
