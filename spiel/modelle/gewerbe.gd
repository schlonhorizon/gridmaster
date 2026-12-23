extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")
const Verkehr := preload("res://modelle/verkehr.gd")
const Hafen := preload("res://modelle/hafen.gd")
const Stahlwerk := preload("res://modelle/stahlwerk.gd")
const ARTEN := ["saege", "kuehl", "fabrik", "hafen", "flug", "rz", "stahl", "chemie"]


static func baue(b: B, plan: Bauplan, art: String, variante: int) -> void:
	var akzent: Color = [P.BLAU, P.PETROL, P.KLINKER, P.SCHIEFER][variante]
	match art:
		"saege":
			_saege(b, akzent)
		"kuehl":
			_kuehl(b, akzent)
		"fabrik":
			_fabrik(b, plan, akzent)
		"hafen":
			Hafen.baue(b, variante)
		"flug":
			b.quader(0, 0, -2.8, 17.8, 0.16, 2.8, P.ASPHALT)
			for i: int in range(-3, 4):
				b.quader(i * 2.5, 0.16, -2.8, 1.24, 0.04, 0.19, P.WEISS)
			b.quader(0, 0, 1.9, 15, 0.15, 6.6, P.KIES)
			_halle(b, -1, 3.4, 9.6, 2, 2.6, P.WEISS, akzent)
			b.zylinder(6, 0.15, 3.4, 0.63, 0.44, 4.6, P.WEISS)
			b.zylinder(6, 4.75, 3.4, 0.78, 1.08, 1, P.BLAU)
		"rz":
			_rechenzentrum(b, plan, akzent)
		"stahl":
			Stahlwerk.baue(b, plan, akzent)
		"chemie":
			b.quader(0, 0, 0, 15.3, 0.15, 12.6, P.KIES)
			for x: float in [-5, -1.6]:
				for z: float in [-3, 0.6]:
					b.zylinder(x, 0.15, z, 1.42, 1.42, 2.6, P.KALK, 14)
			for i: int in 3:
				b.zylinder(2.4 + i * 1.6, 0.15, -2.6, 0.62, 0.54, 7 - i, P.SILBER, 10)
			plan.rauch.append(Vector3(2.4, 7.15, -2.6))
			b.quader(3.2, 3.4, -2.05, 6.1, 0.35, 0.35, P.GELB)
			_halle(b, 4, 3.3, 4.6, 2.4, 3, P.BETON, akzent)


static func _halle(b: B, x: float, z: float, w: float, h: float, t: float, wand: Color, dach: Color) -> void:
	b.quader(x, 0.15, z, w, h, t, wand)
	b.quader(x, 0.15 + h, z, w + 0.16, 0.22, t + 0.16, dach)
	b.fenster(x, h * 0.55, z + t * 0.5 + 0.015, w * 0.8, h * 0.25)


static func _saege(b: B, akzent: Color) -> void:
	b.fundament(6.34, 5.36, 0.55, P.ERDE)
	b.quader(-1.09, 0.15, -0.81, 3.43, 1.77, 2.46, P.BRETTER)
	for i: int in 8:
		b.quader(-2.61 + i * 0.43, 0.15, 0.43, 0.094, 1.77, 0.08, P.HOLZ)
	b.dach(-1.09, 1.92, -0.81, 3.79, 0.87, 2.82, P.ROTBRAUN, P.SAND)
	b.quader(-1.09, 2.76, -0.81, 3.84, 0.12, 0.19, P.HOLZ)
	b.fensterband(Vector3(-2.76, 1.29, 0.482), Vector3(0.52, 1.29, 0.482), 0.41, 5, 0.127)
	b.quader(-1.11, 0.15, 0.48, 1.49, 1.01, 0.081, P.EISEN)
	b.quader(-1.11, 1.12, 0.61, 1.72, 0.097, 0.52, akzent)
	# Stapel gesägter Bretter mit zwei dunklen Transportbändern.
	for i: int in 5:
		b.quader(-1.44, 0.15 + i * 0.148, 1.78, 2.61, 0.143, 0.92, P.BRETTER if i % 2 == 0 else P.SAND)
	for x: float in [-2.26, -0.62]:
		b.quader(x, 0.15, 1.78, 0.108, 0.757, 0.945, P.ASPHALT)
	# Holzstämme mit heller Stirnfläche.
	for reihe: int in 3:
		for i: int in 4 - reihe:
			var x: float = 0.81 + i * 0.59 + reihe * 0.295
			var y: float = 0.45 + reihe * 0.499
			var z: float = 2.14 + 0.117 * ((i + reihe) % 2)
			b.rohr(Vector3(x, y, -0.34), Vector3(x, y, z), 0.3, P.HOLZ, 8)
			b.rohr(Vector3(x, y, z), Vector3(x, y, z + 0.018), 0.23, P.SAND, 8)
	# Spänesilo und Absaugrohr.
	b.zylinder(1.86, 0.15, -1.49, 0.81, 0.81, 0.25, P.ASPHALT)
	b.zylinder(1.86, 0.4, -1.49, 0.52, 0.758, 0.69, P.STAHL, 10)
	b.zylinder(1.86, 1.09, -1.49, 0.758, 0.758, 1.56, P.SILBER, 10)
	b.zylinder(1.86, 2.65, -1.49, 0.81, 0.19, 0.51, akzent, 10)
	I.leitung(b, [Vector3(0.46, 1.67, -1.49), Vector3(0.88, 1.67, -1.49),
			Vector3(0.88, 2.34, -1.49), Vector3(1.31, 2.34, -1.49)], 0.138, P.ASPHALT)


static func _kuehl(b: B, akzent: Color) -> void:
	b.fundament(6.29, 5.39, 0.53)
	b.platte(0, 0.15, -0.65, 5.12, 2.32, 3.18, 0.15, P.WEISS)
	b.platte(0, 2.47, -0.65, 5.29, 0.21, 3.31, 0.18, P.BLAU)
	b.platte(0, 2.68, -0.65, 5.04, 0.104, 3.07, 0.16, P.SILBER)
	b.platte(0, 0.15, -0.65, 5.16, 0.39, 3.22, 0.15, P.BLAU)
	b.fensterband(Vector3(-2.29, 1.85, 0.958), Vector3(2.29, 1.85, 0.958), 0.39, 7, 0.087)
	for x: float in [-1.22, 1.22]:
		I.luefter(b, x, 2.784, -0.72, 1.72)
		I.tor(b, x, 0.976, 1.34, 1.31, akzent)
	b.quader(0, 1.655, 1.065, 4.68, 0.124, 0.55, P.BLAU)
	var wagen := B.new()
	Verkehr.lieferwagen(wagen, akzent)
	b.einsetzen(wagen, Vector3(1.21, 0.15, 1.799), 0, 0.666)
	for x: float in [-2.02, -0.42]:
		b.quader(x, 0.15, 1.77, 0.073, 0.028, 1.25, P.KALK)
	# Eiskristall als Reliefform an der Stirnwand.
	var mitte := Vector3(2.607, 1.46, -0.65)
	for i: int in 6:
		var richtung := Vector3.UP.rotated(Vector3.RIGHT, TAU * i / 6)
		b.balken(mitte, mitte + richtung * 0.82, 0.093, 0.095, P.BLAU)
		for seite: int in [-1, 1]:
			b.rohr(mitte + richtung * 0.46, mitte + richtung * 0.46
					+ richtung.rotated(Vector3.RIGHT, seite * 0.85) * 0.31, 0.044, P.BLAU, 4)


static func _fabrik(b: B, plan: Bauplan, akzent: Color) -> void:
	b.fundament(8.27, 6.42, 0.73)
	b.quader(-0.74, 0.15, -0.49, 5.47, 2.51, 4.24, P.SAND)
	b.quader(-0.74, 0.15, -0.49, 5.61, 0.45, 4.34, P.KLINKER)
	# Die steilen Glasflächen der Shed-Dächer zeigen nach +Z.
	for i: int in 3:
		var z: float = 1.63 - i * 1.41
		var links := Vector3(-3.59, 2.66, z)
		var d := Vector3.RIGHT * 5.72
		var oben := Vector3(0, 0.792, -0.07)
		var hinten := Vector3.FORWARD * 1.435
		b.flaeche(links, links + d, links + d + oben, links + oben, P.STAHL)
		b.flaeche(links + oben, links + d + oben, links + d + hinten, links + hinten, P.ROTBRAUN)
		b.dreieck(links, links + oben, links + hinten, P.KLINKER)
		b.dreieck(links + d, links + d + hinten, links + d + oben, P.KLINKER)
		for j: int in 6:
			var a: Vector3 = links + Vector3.RIGHT * (0.117 + j * 0.94) + oben * 0.13 + Vector3.BACK * 0.013
			var c: Vector3 = a + Vector3.RIGHT * 0.799
			b.flaeche(a, c, c + oben * 0.726, a + oben * 0.726, P.FENSTER)
	b.fensterband(Vector3(-3.32, 1.94, 1.645), Vector3(1.82, 1.94, 1.645), 0.43, 7, 0.183)
	b.fensterband(Vector3(2.017, 1.66, 1.5), Vector3(2.017, 1.66, -2.45), 0.62, 5, 0.18)
	for i: int in 3:
		if i == 1:
			b.quader(-0.74, 0.15, 1.693, 1.14, 1.38, 0.142, P.EISEN)
			b.quader(-0.74, 1.53, 1.766, 1.3, 0.089, 0.31, P.BETON)
			b.quader(-0.74, 0.182, 2.141, 0.84, 0.097, 0.736, P.HOLZ)
			b.quader(-0.74, 0.279, 2.141, 0.746, 0.639, 0.681, P.BRETTER)
			b.quader(-0.74, 0.279, 2.141, 0.092, 0.65, 0.69, P.SAND)
		else:
			I.tor(b, -2.57 + i * 1.83, 1.69, 1.033, 1.29, akzent)
		b.quader(-2.57 + i * 1.83, 0.15, 2.49, 1.17, 0.032, 1.08, P.BETON)
	I.kamin(b, plan, 3.02, -1.52, 5.94, 0.51, P.KLINKER, P.KALK)
	I.leitung(b, [Vector3(1.96, 1.29, -1.52), Vector3(3.02, 1.29, -1.52)], 0.27, P.ASPHALT)
	b.quader(2.95, 0.15, 1.14, 1.42, 1.32, 2.47, P.PUTZ)
	b.quader(2.95, 1.47, 1.14, 1.53, 0.14, 2.59, akzent)
	b.fenster(2.95, 0.76, 2.39, 1.13, 0.51)


static func _rechenzentrum(b: B, plan: Bauplan, akzent: Color) -> void:
	b.fundament(9.78, 7.79, 0.94)
	var streifen := B.new()
	for z: float in [-1.81, 1.69]:
		b.platte(0, 0.15, z, 7.89, 2.68, 2.72, 0.18, P.EISEN)
		b.platte(0, 2.83, z, 8.08, 0.21, 2.89, 0.2, akzent)
		b.platte(0, 3.04, z, 7.89, 0.102, 2.73, 0.18, P.STAHL)
		for i: int in 4:
			I.luefter(b, -2.91 + 1.94 * i, 3.142, z, 1.45)
		for i: int in 6:
			b.quader(-3.62 + i * 1.43, 0.15, z, 0.15, 2.64, 2.79, P.SCHIEFER)
		streifen.quader(0, 2.15, z + 1.41, 7.43, 0.14, 0.085, P.MINT)
		b.fensterband(Vector3(-3.41, 1.52, z + 1.387), Vector3(3.41, 1.52, z + 1.387), 0.31, 10, 0.126, P.FENSTER)
		for i: int in 6:
			b.quader(3.956, 0.64, z - 0.96 + i * 0.376, 0.054, 1.57, 0.139, P.STAHL)
	b.quader(0, 0.15, -0.06, 3.19, 1.72, 1.18, P.SILBER)
	b.quader(0, 1.87, -0.06, 3.29, 0.17, 1.23, akzent)
	b.quader(-0.07, 0.15, 3.17, 1.32, 1.32, 0.26, P.SILBER)
	b.quader(-0.07, 1.47, 3.23, 1.65, 0.137, 0.43, akzent)
	b.fensterband(Vector3(-0.64, 0.19, 3.312), Vector3(0.52, 0.19, 3.312), 1.12, 2, 0.077)
	plan.teil("Licht1", streifen.netz(), Vector3.ZERO)
