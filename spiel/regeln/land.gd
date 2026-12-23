# Karte, Zufall, Gelaende, Wind, Sonne und Bauraster.
# Rechnet durchgaengig mit 64-Bit-float (kein Vector2/Vector3).
class_name RegelnLand
extends RefCounted

const CP: float = 4.4
const CZ: float = 4.4 * sqrt(3.0) / 2.0

static var _karte: Dictionary = {}
static var _felder: Dictionary = {}
static var _feld_ids: Array[String] = []
static var _bei_cr: Dictionary = {}
static var _w3: float = 0.0
static var _dz: float = 0.0
static var _c0: int = 0
static var _r0: int = 0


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
	var radius: float = float(_karte["R"])
	_w3 = sqrt(3.0) * radius
	_dz = radius * 1.5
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


static func karte() -> Dictionary:
	return _karte


static func feld_ids() -> Array[String]:
	return _feld_ids


static func _fx(c: int, r: int) -> float:
	return _w3 * (float(c - _c0) + float((r & 1) - (_r0 & 1)) * 0.5)


static func _fz(r: int) -> float:
	return _dz * float(r - _r0)


static func zufall(_s: Dictionary) -> float:
	return 0.0


static func feld_bei(_x: float, _z: float) -> Variant:
	return null


static func fluss_abstand(_x: float, _z: float) -> float:
	return 0.0


static func gelaende(_x: float, _z: float) -> Dictionary:
	return {"M": 0.0, "G": 0.0, "W": 0.0, "S": 0.0, "C": 0.0, "K": 0.0, "E": 0.0}


static func hoehe(_x: float, _z: float) -> float:
	return 0.0


static func wind(_x: float, _z: float) -> float:
	return 0.0


static func sonne(_x: float, _z: float) -> float:
	return 0.0


static func einrasten(_x: float, _z: float) -> Array:
	return [0.0, 0.0]


static func hat_wasser(_x: float, _z: float) -> bool:
	return false


static func nachbar(_a: String, _b: String) -> bool:
	return false


static func abstand(a: Dictionary, b: Dictionary) -> float:
	var dx: float = float(a["x"]) - float(b["x"])
	var dz: float = float(a["z"]) - float(b["z"])
	return sqrt(dx * dx + dz * dz)
