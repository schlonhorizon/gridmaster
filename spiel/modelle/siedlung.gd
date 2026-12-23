extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")


const WAENDE := [P.PUTZ, P.KALK, P.SAND, P.BETON, P.KLINKER, P.KALK]
const DAECHER := [P.ZIEGEL, P.ROTBRAUN, P.KLINKER, P.SCHIEFER, P.ROTBRAUN, P.ZIEGEL]


static func baue(b: B, art: String, variante: int) -> void:
	if art == "kirche":
		_kirche(b)
		return
	if art == "rathaus":
		_rathaus(b)
		return
	var i: int = art.get_slice("_", 1).to_int() - 1
	var wand: Color = WAENDE[(i + variante) % WAENDE.size()]
	var dach: Color = DAECHER[(i + variante) % DAECHER.size()]
	if art.begins_with("dorfhaus_"):
		_dorfhaus(b, i, variante)
		return
	if art.begins_with("haus_"):
		_landhaus(b, i, wand, dach)
	elif art.begins_with("stadthaus"):
		_stadthaus(b, i, wand, dach)
	else:
		_hochhaus(b, i, variante)


# Pro Seite eine Reihe eigenständiger Glasflächen. Die Rückseite bekommt
# auch bei dichtem Stand Fenster, da die Welt jedes Haus frei drehen kann.
static func _geschoss(b: B, w: float, t: float, y: float, h: float, n: int, spalt: float = 0.19) -> void:
	var a := Vector3(-w * 0.5 - 0.009, y, t * 0.5 + 0.009)
	var c := Vector3(-a.x, y, -a.z)
	var rechts := Vector3(c.x, y, a.z)
	var links := Vector3(a.x, y, c.z)
	b.fensterband(a, rechts, h, n, spalt)
	b.fensterband(rechts, c, h, 2 if n > 1 else 1, spalt)
	b.fensterband(c, links, h, n, spalt)
	b.fensterband(links, a, h, 2 if n > 1 else 1, spalt)


static func _landhaus(b: B, i: int, wand: Color, dach: Color) -> void:
	var w: float = [1.49, 1.64, 1.46, 1.52, 1.71, 1.29][i]
	var t: float = [1.15, 1.18, 1.3, 1.18, 1.12, 1.41][i]
	var h: float = [1.07, 1.65, 1.23, 1.8, 1.08, 1.61][i]
	var seite: float = 1.0 if i % 2 == 0 else -1.0
	b.quader(0, 0, 0, w + 0.055, 0.16, t + 0.055, P.STEIN)
	b.quader(0, 0.16, 0, w, h - 0.16, t, wand)
	_geschoss(b, w, t, 0.42, 0.36, 2, 0.395)
	b.quader(0, 0, t * 0.5 + 0.033, 0.281, 0.68, 0.095, P.PETROL if i % 2 == 0 else P.HOLZ)
	b.quader(0, 0, t * 0.5 + 0.119, 0.41, 0.074, 0.2, P.BETON)
	if h > 1.5:
		_geschoss(b, w, t, 1.047, 0.34, 2 if i == 3 else 3, 0.212)
		if i == 3:
			b.quader(0, 0.88, 0, w + 0.04, 0.11, t + 0.04, P.HOLZ)
			b.quader(0, 0.88, 0.715, 1.42, 0.09, 0.31, P.HOLZ)
			b.quader(0, 0.97, 0.85, 1.42, 0.2, 0.07, P.BRETTER)
	if i in [1, 2]:
		b.walmdach(0, h, 0, w + 0.2, 0.63, t + 0.18, 0.73 if i == 1 else 0.0, dach)
	elif i == 5:
		_giebel_vorn(b, 0, h, 0, w + 0.16, 0.81, t + 0.14, dach, wand)
		b.fenster(0, h + 0.12, t * 0.5 + 0.08, 0.28, 0.26)
	else:
		b.dach(0, h, 0, w + 0.21, 0.64 if i != 4 else 0.47, t + 0.22, dach, wand)
		if i == 4:
			_giebel_vorn(b, 0, h, 0.47, 0.69, 0.43, 0.54, dach, P.PUTZ)
			b.fenster(0, h + 0.052, 0.75, 0.21, 0.16)
	if i != 2:
		b.quader(seite * 0.39, h, -0.21, 0.21, 0.76, 0.22, P.ROTBRAUN)
		b.quader(seite * 0.39, h + 0.76, -0.21, 0.25, 0.07, 0.27, P.KALK)
	if i in [0, 2, 4]:
		for j: int in [-1, 1]:
			b.quader(w * 0.25 * j, 0.335, t * 0.5 + 0.045, 0.48, 0.073, 0.126, P.HOLZ)
			var a := Vector3((w * 0.5 - 0.19) * j, 0.41, t * 0.5 + 0.016)
			b.flaeche(a - Vector3.RIGHT * 0.061, a + Vector3.RIGHT * 0.061,
					a + Vector3(0.061, 0.39, 0), a + Vector3(-0.061, 0.39, 0), P.PETROL)
	if i == 2:
		b.quader(0, 0.76, 0.739, 0.54, 0.1, 0.34, P.ROTBRAUN)
		b.quader(0, 1.78, 0, 0.154, 0.2, 0.154, P.SCHIEFER)


static func _giebel_vorn(b: B, x: float, y: float, z: float, w: float, h: float, t: float, dach: Color, wand: Color) -> void:
	var a := Vector3(x - w * 0.5, y, z + t * 0.5)
	var c := Vector3(x + w * 0.5, y, z + t * 0.5)
	var spitze := Vector3(x, y + h, z + t * 0.5)
	var rueck := Vector3.FORWARD * t
	b.dreieck(a, c, spitze, wand)
	b.dreieck(c + rueck, a + rueck, spitze + rueck, wand)
	b.flaeche(c, c + rueck, spitze + rueck, spitze, dach)
	b.flaeche(a + rueck, a, spitze, spitze + rueck, dach)
	b.flaeche(a, a + rueck, c + rueck, c, dach)


static func _stadthaus(b: B, i: int, wand: Color, dach: Color) -> void:
	var stock: int = [3, 4, 4, 5][i]
	var w: float = [1.62, 1.74, 1.49, 1.68][i]
	var t: float = 1.31
	var h: float = 0.94 + (stock - 1) * 0.71
	b.quader(0, 0, 0, w + 0.056, 0.94, t + 0.072, P.SAND if i % 2 == 0 else P.ASPHALT)
	b.quader(0, 0.94, 0, w, h - 0.94, t, wand)
	b.fenster(-0.233, 0.19, 0.703, 0.78, 0.54)
	b.quader(0.448, 0, 0.707, 0.31, 0.75, 0.074, P.PETROL)
	b.quader(0, 0.788, 0.747, w, 0.085, 0.28, dach)
	for etage: int in range(1, stock):
		_geschoss(b, w, t, 1.073 + (etage - 1) * 0.71, 0.39, 3 if i < 2 else 2, 0.21)
	if i == 0:
		b.dach(0, h, 0, w + 0.13, 0.75, t + 0.13, dach, wand)
		b.quader(-0.47, h, -0.19, 0.26, 0.89, 0.32, P.ROTBRAUN)
	elif i == 1:
		b.walmdach(0, h, 0, w + 0.13, 0.72, t + 0.14, 0.84, dach)
		b.quader(0, h - 0.13, 0, w + 0.068, 0.13, t + 0.068, P.KALK)
	elif i == 2:
		b.quader(0, h, 0, w + 0.12, 0.196, t + 0.12, P.SCHIEFER)
		for j: int in 3:
			b.quader(-0.33, 1.0 + j * 0.71, 0.762, 0.74, 0.141, 0.24, P.KALK)
	else:
		b.quader(0, h, 0, w + 0.1, 0.11, t + 0.11, P.BETON)
		b.quader(0, h + 0.11, -0.12, 1.19, 0.46, 0.86, dach)
		b.fenster(0, h + 0.2, 0.322, 1.05, 0.26)


static func _hochhaus(b: B, i: int, variante: int) -> void:
	var stock: int = [7, 9, 12][i]
	var wand: Color = [P.BETON, P.SILBER, P.SAND, P.KALK][(i + variante) % 4]
	var w: float = 1.67 - i * 0.09
	var t: float = 1.33
	var h: float = stock * 0.72
	b.quader(0, 0, 0, w, h, t, wand)
	for j: int in stock:
		_geschoss(b, w, t, 0.218 + j * 0.72, 0.41 if i == 0 else 0.49, 1, 0.17 if i != 1 else 0.36)
	b.quader(0, h, 0, w + 0.12, 0.17, t + 0.12, P.SCHIEFER)
	if i == 0:
		for seite: int in [-1, 1]:
			b.quader(seite * 0.5, 0, t * 0.5 + 0.027, 0.12, h, 0.09, P.BETON)
		b.quader(0.23, h + 0.17, 0, 0.91, 0.34, 0.77, P.STAHL)
	elif i == 1:
		b.quader(0, h + 0.17, 0, 1.33, 0.54, 1.05, P.KALK)
		b.walmdach(0, h + 0.71, 0, 1.5, 0.55, 1.19, 0.36, P.PETROL)
		b.quader(0, 0, t * 0.5 + 0.042, 0.23, h, 0.15, P.PETROL)
	else:
		b.quader(0, h + 0.17, 0, 1.1, 0.63, 1, P.SILBER)
		b.quader(0, h + 0.8, 0, 0.48, 0.52, 0.44, P.ASPHALT)
		b.zylinder(0, h + 1.32, 0, 0.096, 0, 0.85, P.ROT, 3)


static func _uhr(b: B, y: float, z: float, r: float) -> void:
	var mitte := Vector3(0, y, z)
	b.rohr(mitte, mitte + Vector3.BACK * 0.06, r, P.HOLZ, 12)
	b.rohr(mitte + Vector3.BACK * 0.06, mitte + Vector3.BACK * 0.083, r * 0.83, P.KALK, 12)
	mitte.z += 0.09
	b.balken(mitte, mitte + Vector3(-0.31, 0.47, 0) * r, 0.04, 0.047, P.EISEN)
	b.balken(mitte, mitte + Vector3(0.63, 0.26, 0) * r, 0.04, 0.048, P.EISEN)


static func _kirche(b: B) -> void:
	b.quader(0, 0, -0.42, 1.56, 1.84, 2.03, P.PUTZ)
	b.quader(0, 0, -0.42, 1.64, 0.22, 2.14, P.STEIN)
	_giebel_vorn(b, 0, 1.84, -0.42, 1.76, 1.19, 2.22, P.ZIEGEL, P.PUTZ)
	for seite: int in [-1, 1]:
		var x: float = seite * 0.792
		b.fensterband(Vector3(x, 0.57, -0.42 + seite * 0.95),
				Vector3(x, 0.57, -0.42 - seite * 0.95), 0.94, 3, 0.34)
		for i: int in 4:
			b.quader(x, 0.14, -1.35 + i * 0.62, 0.158, 1.42, 0.134, P.SAND)
	b.quader(0, 0, 0.95, 1.06, 3.78, 1.04, P.KALK)
	b.quader(0, 0, 1.49, 0.722, 0.86, 0.075, P.SAND)
	b.quader(0, 0, 1.539, 0.561, 0.86, 0.074, P.HOLZ)
	b.rohr(Vector3(0, 0.86, 1.47), Vector3(0, 0.86, 1.55), 0.36, P.SAND, 12)
	b.rohr(Vector3(0, 0.86, 1.55), Vector3(0, 0.86, 1.576), 0.28, P.HOLZ, 12)
	b.quader(0, 0, 1.58, 0.026, 1.12, 0.028, P.ROTBRAUN)
	b.quader(0, 0, 1.589, 0.83, 0.116, 0.227, P.BETON)
	b.quader(0, 2.49, 0.95, 1.17, 0.12, 1.13, P.STEIN)
	_uhr(b, 2.04, 1.47, 0.33)
	b.fensterband(Vector3(-0.41, 2.82, 1.48), Vector3(0.41, 2.82, 1.48), 0.66, 2, 0.14)
	for seite: int in [-1, 1]:
		b.fensterband(Vector3(seite * 0.54, 2.82, 0.95 + seite * 0.41),
				Vector3(seite * 0.54, 2.82, 0.95 - seite * 0.41), 0.66, 2, 0.14)
	b.quader(0, 3.78, 0.95, 1.24, 0.11, 1.2, P.SCHIEFER)
	b.walmdach(0, 3.89, 0.95, 1.24, 1.93, 1.2, 0, P.SCHIEFER)
	b.quader(0, 5.7, 0.95, 0.083, 0.66, 0.083, P.GELB)
	b.quader(0, 6.09, 0.95, 0.44, 0.09, 0.09, P.GELB)


static func _rathaus(b: B) -> void:
	b.quader(0, 0, 0, 3.1, 0.36, 1.86, P.STEIN)
	b.quader(0, 0.36, 0, 3.04, 2.37, 1.8, P.SAND)
	b.quader(0, 1.52, 0, 3.14, 0.11, 1.87, P.KALK)
	for y: float in [0.61, 1.86]:
		_geschoss(b, 3.04, 1.8, y, 0.62, 5, 0.273)
	b.quader(0, 0.33, 0.94, 0.65, 1.05, 0.111, P.HOLZ)
	b.quader(0, 0, 1.17, 1.51, 0.16, 0.5, P.BETON)
	b.quader(0, 0.16, 1.04, 1.42, 0.17, 0.35, P.KALK)
	for x: float in [-0.62, -0.39, 0.39, 0.62]:
		b.quader(x, 0.33, 1.134, 0.105, 1.18, 0.107, P.KALK)
	b.quader(0, 1.51, 1.05, 1.55, 0.17, 0.59, P.KALK)
	b.quader(0, 1.68, 1.3, 1.55, 0.13, 0.079, P.PETROL)
	b.walmdach(0, 2.73, 0, 3.28, 0.8, 2, 2.05, P.ROTBRAUN)
	b.quader(0, 2.71, 0, 0.93, 1.62, 0.91, P.KALK)
	_uhr(b, 3.92, 0.45, 0.34)
	b.walmdach(0, 4.33, 0, 1.14, 0.84, 1.12, 0, P.PETROL)
	b.quader(0, 5.12, 0, 0.056, 0.66, 0.056, P.ASPHALT)
	b.quader(0.21, 5.46, 0, 0.44, 0.28, 0.051, P.ROT)


static func _dorfhaus(b: B, i: int, variante: int) -> void:
	var putz: Color = [P.KALK, P.PUTZ, P.SAND, P.BETON][(variante + i) % 4]
	var dach: Color = [P.ZIEGEL, P.ROTBRAUN, P.KLINKER, P.SCHIEFER][(variante + i) % 4]
	match i:
		0:
			_fachwerk(b, putz, dach)
		1:
			_scheune(b, dach)
		2:
			_kate(b, putz, dach)
		3:
			_hof(b, putz, dach)


# Flache, aufgesetzte Streben lassen Details an der Fassade zu,
# ohne die Zahl der Dreiecke eines häufigen Wohnhauses zu überschreiten.
static func _strebe(b: B, a: Vector3, c: Vector3, breite: float, farbe: Color) -> void:
	var rand: Vector3 = (c - a).normalized().cross(Vector3.BACK) * breite * 0.5
	b.flaeche(a + rand, c + rand, c - rand, a - rand, farbe)


static func _fachwerk(b: B, putz: Color, dach: Color) -> void:
	b.quader(0, 0, 0, 1.409, 0.141, 1.293, P.STEIN)
	b.quader(0, 0.141, 0, 1.363, 1.529, 1.248, putz)
	_giebel_vorn(b, 0, 1.67, 0, 1.593, 0.841, 1.423, dach, putz)
	_geschoss(b, 1.363, 1.248, 0.364, 0.283, 2, 0.417)
	_geschoss(b, 1.363, 1.248, 1.051, 0.351, 2, 0.417)
	b.quader(0, 0, 0.653, 0.302, 0.69, 0.082, P.PETROL)
	for x: float in [-0.633, -0.162, 0.162, 0.633]:
		b.fenster(x, 0.142, 0.642, 0.079, 1.528, P.HOLZ)
	for y: float in [0.755, 1.581]:
		b.quader(0, y, 0, 1.413, 0.089, 1.313, P.HOLZ)
	for j: int in [-1, 1]:
		_strebe(b, Vector3(0, 1.716, 0.724), Vector3(0.397 * j, 2.048, 0.724), 0.079, P.HOLZ)
		_strebe(b, Vector3(-0.15 * j, 0.838, 0.649), Vector3(0.15 * j, 1.586, 0.649), 0.061, P.HOLZ)
	b.fenster(0, 1.679, 0.721, 0.108, 0.794, P.HOLZ)
	b.fenster(0, 0.683, 0.706, 0.406, 0.073, P.HOLZ)
	b.quader(-0.41, 1.871, -0.239, 0.159, 0.527, 0.201, P.ROTBRAUN)


static func _scheune(b: B, dach: Color) -> void:
	b.quader(0, 0, 0, 1.311, 0.231, 1.728, P.STEIN)
	b.quader(0, 0.231, 0, 1.251, 1.152, 1.673, P.KLINKER)
	_giebel_vorn(b, 0, 1.383, 0, 1.459, 0.795, 1.878, dach, P.BRETTER)
	for j: int in [-1, 1]:
		b.quader(j * 0.225, 0, 0.882, 0.433, 1.021, 0.101, P.HOLZ)
		_strebe(b, Vector3(j * 0.416, 0.084, 0.944), Vector3(j * 0.039, 0.947, 0.944), 0.068, P.SAND)
		b.fensterband(Vector3(j * 0.637, 0.651, j * 0.794), Vector3(j * 0.637, 0.651, -j * 0.794),
				0.357, 3, 0.202)
	b.quader(0, 1.021, 0.889, 1.111, 0.1, 0.171, P.EISEN)
	b.fensterband(Vector3(0.536, 0.676, -0.849), Vector3(-0.536, 0.676, -0.849), 0.331, 2, 0.172)
	b.fenster(0, 1.412, 0.952, 0.338, 0.351)
	b.quader(0, 1.321, 0.938, 0.56, 0.083, 0.221, P.BRETTER)
	b.quader(0, 2.123, 0, 0.116, 0.098, 1.892, P.HOLZ)


static func _kate(b: B, putz: Color, dach: Color) -> void:
	b.quader(0, 0, 0, 1.75, 0.937, 1.222, putz)
	_geschoss(b, 1.75, 1.222, 0.287, 0.339, 2, 0.493)
	b.walmdach(0, 0.937, 0, 1.934, 0.968, 1.484, 1.029, P.HOLZ)
	b.quader(0, 0, 0.65, 0.306, 0.721, 0.114, P.PETROL)
	_giebel_vorn(b, 0, 0.937, 0.507, 0.791, 0.539, 0.507, dach, putz)
	b.fenster(0, 0.989, 0.773, 0.211, 0.203)
	for j: int in [-1, 1]:
		b.quader(j * 0.591, 1.326, -0.115, 0.183, 0.788, 0.188, P.KLINKER)
		b.quader(j * 0.426, 0.222, 0.694, 0.471, 0.082, 0.167, P.HOLZ)
		b.quader(j * 0.426, 0.304, 0.697, 0.419, 0.068, 0.158, P.LAUB)


static func _hof(b: B, putz: Color, dach: Color) -> void:
	b.quader(-0.341, 0, 0, 0.981, 1.383, 1.299, putz)
	_giebel_vorn(b, -0.341, 1.383, 0, 1.133, 0.672, 1.512, dach, putz)
	b.fenster(-0.341, 1.468, 0.767, 0.237, 0.249)
	b.quader(-0.448, 0, 0.689, 0.286, 0.736, 0.097, P.HOLZ)
	b.fensterband(Vector3(-0.806, 0.901, 0.66), Vector3(0.104, 0.901, 0.66), 0.316, 2, 0.144)
	b.fensterband(Vector3(-0.842, 0.731, -0.548), Vector3(-0.842, 0.731, 0.548), 0.358, 2, 0.238)
	b.fensterband(Vector3(0.104, 0.901, -0.66), Vector3(-0.806, 0.901, -0.66), 0.316, 2, 0.144)
	b.quader(0.471, 0, -0.234, 0.669, 0.913, 0.834, P.BRETTER)
	b.dach(0.502, 0.913, -0.234, 0.769, 0.385, 1.018, P.ROTBRAUN, P.BRETTER)
	b.quader(0.479, 0, 0.211, 0.449, 0.726, 0.088, P.HOLZ)
	b.fensterband(Vector3(0.817, 0.37, 0.114), Vector3(0.817, 0.37, -0.556), 0.283, 1, 0.161)
	b.quader(-0.565, 1.647, -0.231, 0.163, 0.532, 0.17, P.ROTBRAUN)
	b.quader(0.111, 0, 0.748, 0.471, 0.279, 0.274, P.MOOS)
	b.quader(0.53, 0, 0.612, 0.29, 0.061, 0.292, P.STEIN)
	b.quader(-0.442, 0.748, 0.747, 0.541, 0.074, 0.304, P.HOLZ)


# Die Reihenfolge ist zugleich die Baureihenfolge. Der Kirchplatz bleibt frei.
const PLAETZE := [
	Vector2(-2.87, 0), Vector2(2.87, 0), Vector2(-1.06, -3.03),
	Vector2(2.92, 2.35), Vector2(-2.92, 2.35), Vector2(1.06, -3.03),
	Vector2(-2.99, -2.29), Vector2(-1.04, 3.23), Vector2(2.99, -2.29),
	Vector2(1.04, 3.23),
]


static func dorf(b: B, stufe: int) -> void:
	var kirche := B.new()
	_kirche(kirche)
	b.einsetzen(kirche, Vector3.ZERO, 0, 0.79)
	b.platte(0, 0, 0, 3.46, 0.061, 3.89, 0.65, P.KIES)
	for i: int in stufe + 2:
		var ort: Vector2 = PLAETZE[i]
		var haus := B.new()
		var form: int = [2, 0, 1, 3, 0, 2, 0, 2, 1, 3][i]
		_dorfhaus(haus, form, i % 3)
		var winkel: float = [0.12, -0.21, 0.04, -0.37, 0.25, -0.09, 0.27, 0.1, -0.24, -0.13][i]
		b.einsetzen(haus, Vector3(ort.x, 0, ort.y), winkel, 0.86)
		var rand: Vector2 = ort.normalized() * 1.53
		b.balken(Vector3(rand.x, 0.039, rand.y), Vector3(ort.x, 0.039, ort.y), 0.48, 0.036, P.KIES)


# Die Straße bleibt durchgängig. Am Ufer liegt die Mühle an der Seite +Z.
static func zeile(b: B, stufe: int, ufer: bool) -> void:
	const STRASSE := [
		Vector2(-1.69, -1.34), Vector2(0, 1.36), Vector2(1.69, -1.34),
		Vector2(-1.69, 1.36), Vector2(1.69, 1.36), Vector2(-3.39, -1.34),
		Vector2(3.39, 1.36), Vector2(-3.39, 1.36), Vector2(3.39, -1.34)]
	const UFER := [
		Vector2(-1.96, 1.04), Vector2(1.98, 1.04), Vector2(0, -1.39),
		Vector2(-3.52, 0.21), Vector2(3.52, 0.21), Vector2(-1.79, -1.71),
		Vector2(1.79, -1.71), Vector2(0, -3.32), Vector2(-3.38, -1.89)]
	if ufer:
		_muehle(b)
		for s: float in [-1, 1]:
			b.balken(Vector3(0, 0.04, -0.08), Vector3(3.94 * s, 0.04, -1.05), 0.43, 0.065, P.KIES)
			b.balken(Vector3(1.81 * s, 0.12, 2.71), Vector3(3.64 * s, 0.12, 1.52), 0.21, 0.24, P.STEIN)
			for j: int in 3:
				b.zylinder(s * (1.81 + 0.91 * j), 0, 2.71 - 0.59 * j, 0.14, 0.13, 0.41, P.HOLZ, 6)
		b.quader(0, 0, 2.71, 3.72, 0.24, 0.21, P.STEIN)
	else:
		b.quader(0, 0, 0, 9.18, 0.059, 0.82, P.KIES)
		b.quader(0, 0.059, 0, 9.18, 0.012, 0.57, P.STEIN)
		b.zylinder(0, 0, -1.39, 0.69, 0.52, 2.57, P.KLINKER)
		b.zylinder(0, 2.57, -1.39, 0.52, 0.94, 0.53, P.BETON)
		b.zylinder(0, 3.1, -1.39, 0.94, 0.94, 1.15, P.KESSEL, 12)
		b.zylinder(0, 4.25, -1.39, 1.01, 0.14, 0.73, P.SCHIEFER, 12)
		b.zylinder(0, 3.32, -1.39, 0.96, 0.96, 0.13, P.PUTZ, 12)
		b.quader(0, 0, -0.79, 0.4, 0.78, 0.22, P.HOLZ)
	for i: int in stufe + 1:
		var ort: Vector2 = UFER[i] if ufer else STRASSE[i]
		var haus := B.new()
		_dorfhaus(haus, [0, 2, 1, 3, 0, 2, 1, 2, 0][i], i % 4)
		var drehung: float = -ort.x * 0.09 if ufer else (PI if ort.y > 0 else 0.0)
		b.einsetzen(haus, Vector3(ort.x, 0, ort.y), drehung, 0.77 if ufer else 0.84)


static func _muehle(b: B) -> void:
	b.quader(0, 0, 1.06, 2.22, 2.23, 1.68, P.PUTZ)
	b.dach(0, 2.23, 1.06, 2.47, 0.92, 1.94, P.ROTBRAUN, P.BRETTER)
	for s: float in [-1, 1]:
		b.quader(s, 0, 1.92, 0.12, 2.23, 0.09, P.HOLZ)
		b.fenster(0.58 * s, 1.64, 1.92, 0.35, 0.38)
	var achse := Vector3(0, 1.12, 2.21)
	b.rohr(achse - Vector3.BACK * 0.43, achse + Vector3.BACK * 0.34, 0.18, P.EISEN)
	for i: int in 12:
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, i * TAU / 12)
		var c: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, (i + 1) * TAU / 12)
		b.balken(achse + a * 0.86, achse + c * 0.86, 0.4, 0.14, P.HOLZ)
		b.rohr(achse + a - Vector3.BACK * 0.28, achse + a + Vector3.BACK * 0.28, 0.078, P.BRETTER, 4)
		if i % 2 == 0:
			b.rohr(achse, achse + a * 0.92, 0.069, P.HOLZ, 4)
