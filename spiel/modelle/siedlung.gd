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
