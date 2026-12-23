extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")


static func dorf(b: B, plan: Bauplan) -> void:
	b.fundament(6.6, 5.32, 0.56)
	b.quader(-0.99, 0.15, -0.23, 3.66, 2.4, 3.13, P.KLINKER)
	b.quader(-0.99, 0.15, -0.23, 3.78, 0.31, 3.24, P.ROTBRAUN)
	b.quader(-0.99, 2.43, -0.23, 3.86, 0.16, 3.31, P.SAND)
	b.dach(-0.99, 2.59, -0.23, 4.07, 0.87, 3.56, P.SCHIEFER, P.KLINKER)
	b.quader(-0.99, 3.41, -0.23, 4.08, 0.14, 0.18, P.EISEN)
	# Schmale Oberlichter auf der vorderen Dachfläche.
	for j: int in 3:
		var x: float = -2.0 + j * 1.01
		var a := Vector3(x, 2.957, 0.89)
		var c := Vector3(x, 3.246, 0.3)
		b.balken(a, c, 0.87, 0.068, P.STAHL)
		var links := Vector3(-0.37, 0.045, 0)
		var rechts := Vector3(0.37, 0.045, 0)
		var u: Vector3 = a.lerp(c, 0.1)
		var v: Vector3 = a.lerp(c, 0.9)
		b.flaeche(u + links, u + rechts, v + rechts, v + links, P.FENSTER)
	# Hohe, gemauerte Fenster und kräftige Pfeiler am alten Maschinenhaus.
	for i: int in 4:
		var x: float = -2.37 + i * 0.92
		b.quader(x, 0.73, 1.352, 0.65, 1.32, 0.072, P.SAND)
		b.fenster(x, 0.81, 1.399, 0.5, 1.15)
		b.quader(x, 1.62, 1.403, 0.56, 0.072, 0.035, P.ROTBRAUN)
		b.quader(x, 0.68, 1.37, 0.73, 0.1, 0.19, P.BETON)
		b.quader(x - 0.41, 0.32, 1.345, 0.12, 2.11, 0.17, P.ROTBRAUN)
	b.fensterband(Vector3(0.853, 1.07, 1.05), Vector3(0.853, 1.07, -1.51), 0.84, 3, 0.18)
	# Der alte Schornstein hat einen Klinkersockel und eine helle Krone.
	I.kamin(b, plan, 1.89, -1.03, 5.56, 0.48, P.SAND)
	b.zylinder(1.89, 0.15, -1.03, 0.71, 0.55, 1.94, P.ROTBRAUN, 12)
	for i: int in 3:
		b.zylinder(1.89, 0.43 + 0.58 * i, -1.03, 0.735 - i * 0.05, 0.735 - i * 0.05, 0.085, P.KLINKER, 12)
	b.quader(1.69, 0.15, 0.99, 1.67, 1.32, 1.57, P.PUTZ)
	b.quader(1.69, 1.47, 0.99, 1.8, 0.21, 1.72, P.ROTBRAUN)
	I.tor(b, 1.69, 1.78, 0.87, 0.94, P.PETROL)
	I.leitung(b, [Vector3(0.72, 2.25, -0.51), Vector3(1.89, 2.25, -0.51),
			Vector3(1.89, 2.25, -1.03)], 0.18, P.STAHL, 8)
	b.quader(-0.91, 0.15, 1.98, 3.86, 0.05, 0.72, P.BETON)
	for i: int in 3:
		b.zylinder(-2.39 + 0.4 * i, 0.2, 1.95, 0.174, 0.174, 0.48, P.PETROL if i == 1 else P.ASPHALT)
		b.zylinder(-2.39 + 0.4 * i, 0.39, 1.95, 0.179, 0.179, 0.08, P.SAND)


static func modern(b: B, plan: Bauplan) -> void:
	b.fundament(7.16, 5.91, 0.72)
	# Zweigeschossige Halle mit aufgesetzten Ansaugkästen.
	b.quader(-1.26, 0.15, -0.26, 3.64, 2.75, 3.88, P.BETON)
	b.quader(-1.26, 0.15, -0.26, 3.72, 0.29, 3.97, P.ASPHALT)
	b.quader(-1.26, 2.75, -0.26, 3.78, 0.21, 4.05, P.BLAU)
	b.quader(-1.26, 2.96, -0.26, 3.51, 0.08, 3.79, P.SILBER)
	b.fensterband(Vector3(-2.93, 1.91, 1.7), Vector3(0.4, 1.91, 1.7), 0.58, 5, 0.089)
	b.fensterband(Vector3(0.58, 1.91, 1.48), Vector3(0.58, 1.91, 0.29), 0.58, 2, 0.089)
	b.fensterband(Vector3(0.58, 1.91, -0.29), Vector3(0.58, 1.91, -2.02), 0.58, 3, 0.089)
	b.quader(0.59, 2.23, 0, 0.17, 0.52, 0.45, P.EISEN)
	I.tor(b, -1.95, 1.73, 1.25, 1.22)
	b.quader(-0.34, 0.15, 1.71, 0.6, 1.28, 0.12, P.BLAU)
	b.fenster(-0.34, 0.89, 1.78, 0.43, 0.35)
	for i: int in 2:
		I.luefter(b, -1.26, 3.04, -1.13 + i * 1.73, 1.43)
	# Das Abgasrohr ist vom Brennstoffkreis farblich getrennt.
	I.kamin(b, plan, 2.06, -1.54, 6.42, 0.56, P.SILBER)
	I.leitung(b, [Vector3(0.44, 1.42, -1.54), Vector3(2.06, 1.42, -1.54),
			Vector3(2.06, 2.69, -1.54)], 0.48, P.STAHL, 10)
	I.tank(b, 2.01, 0.15, 1.19, 1.04, 1.94, P.BLAU)
	I.leitung(b, [Vector3(2.01, 2.04, 1.19), Vector3(2.01, 2.47, 1.19),
			Vector3(2.01, 2.47, 0.01), Vector3(0.52, 2.47, 0.01)], 0.102, P.GELB, 8)
	for i: int in 3:
		b.quader(-2.53 + 0.55 * i, 0.15, 2.29, 0.12, 0.03, 0.85, P.KALK)


static func ausbau(b: B, plan: Bauplan, gross: bool) -> void:
	# Zwei Gasturbinen in einer Halle bzw. drei Kessel mit Dampfsammelleitung.
	var n: int = 3 if gross else 2
	var links: float = -1.087 if gross else 0.12
	var z: float = -2.943 if gross else -2.272
	var abstand: float = 2.518 if gross else 2.732
	b.fundament(10.591 if gross else 8.688, 8.428 if gross else 7.07, 1.046)
	for i: int in n:
		var x: float = links + i * abstand
		I.kamin(b, plan, x, z, 8.316 if gross else 6.868, 0.577, P.SILBER)
		var h: float = 3.592 if gross else 2.678
		b.quader(x, 0.15, z + 2.569, 2.208, h, 2.81, P.STAHL)
		b.quader(x, h + 0.15, z + 2.569, 2.314, 0.168, 2.943, P.BLAU)
		b.quader(x, h + 0.318, z + 2.569, 2.069, 0.09, 2.688, P.SILBER)
		I.leitung(b, [Vector3(x, h - 0.56, z + 1.206), Vector3(x, h - 0.56, z),
				Vector3(x, h + 0.393, z)], 0.414, P.ASPHALT, 10)
		b.zylinder(x, h - 1.029, z, 0.649, 0.649, 0.947, P.STAHL, 12)
		b.zylinder(x, h - 0.108, z, 0.684, 0.684, 0.159, P.ASPHALT, 12)
		I.luefter(b, x, h + 0.408, z + 2.426, 1.536)
		b.quader(x, 0.375, z + 4.01, 1.78, h * 0.73, 0.131, P.EISEN)
		for j: int in 5:
			b.quader(x, 0.572 + j * h * 0.125, z + 4.085, 1.603, 0.132, 0.113, P.SILBER)
	var mitte: float = -3.48 if gross else -2.482
	var hoehe: float = 4.938 if gross else 3.633
	var vorn: float = 2.384 if gross else 2.593
	var tiefe: float = 5.332 if gross else 4.093
	var ort: float = vorn - tiefe * 0.5
	b.quader(mitte, 0.15, ort, 2.449, hoehe - 0.15, tiefe, P.BETON)
	b.quader(mitte, 0.15, ort, 2.528, 0.415, tiefe + 0.11, P.ASPHALT)
	b.quader(mitte, hoehe - 1.347, ort, 2.517, 1.28, tiefe + 0.071, P.WEISS)
	b.quader(mitte, hoehe - 0.137, ort, 2.664, 0.278, tiefe + 0.22, P.BLAU)
	b.quader(mitte, hoehe + 0.141, ort, 2.379, 0.083, tiefe - 0.071, P.SILBER)
	b.fensterband(Vector3(mitte - 1.183, hoehe - 1.18, vorn + 0.05),
			Vector3(mitte + 1.183, hoehe - 1.18, vorn + 0.05), 0.829, 4, 0.117)
	for s: float in [-1, 1]:
		var rand: float = mitte + s * 1.271
		var d: float = (tiefe * 0.5 - 0.132) * s
		b.fensterband(Vector3(rand, hoehe - 1.18, ort + d), Vector3(rand, hoehe - 1.18, ort - d), 0.829, 7, 0.106)
	I.tor(b, mitte, vorn + 0.039, 1.477, 1.608, P.BLAU)
	for s: float in [-1, 1]:
		b.quader(mitte + s * 0.69, 0.15, vorn + 0.407, 0.109, 0.026, 0.769, P.KALK)
	if gross:
		for x: float in [1.209, 3.46]:
			I.tank(b, x, 0.15, 2.698, 1.033, 2.484, P.BLAU)
			I.leitung(b, [Vector3(x, 2.594, 2.698), Vector3(x, 3.274, 2.698),
					Vector3(x, 3.274, 1.064)], 0.115, P.GELB)
		b.quader(-1.159, 0.15, 2.572, 1.893, 1.55, 2.214, P.BLAU)
		b.quader(-1.159, 1.7, 2.572, 2.015, 0.162, 2.317, P.SILBER)
		b.quader(-1.159, 1.862, 2.572, 1.762, 0.064, 2.053, P.BETON)
		b.quader(-1.159, 0.617, 3.712, 1.813, 0.084, 0.18, P.SILBER)
		b.fensterband(Vector3(-2, 0.723, 3.698), Vector3(-0.334, 0.723, 3.698), 0.704, 3, 0.109)
		for j: int in 2:
			I.luefter(b, mitte, hoehe + 0.224, -1.512 + 2.42 * j, 1.624)
	else:
		I.tank(b, -2.365, 0.15, -2.487, 0.85, 2.329, P.BLAU)
		b.quader(mitte, hoehe + 0.224, ort, 1.537, 0.535, 2.682, P.BLAU)
		b.quader(mitte, hoehe + 0.759, ort, 1.63, 0.115, 2.798, P.SILBER)
		b.fensterband(Vector3(mitte + 0.779, hoehe + 0.279, ort + 1.21),
				Vector3(mitte + 0.779, hoehe + 0.279, ort - 1.21), 0.385, 4, 0.096)
		I.leitung(b, [Vector3(-2.365, 2.468, -2.487), Vector3(-2.365, 2.938, -2.487),
				Vector3(-2.365, 2.938, -1.459)], 0.116, P.GELB)
		# Gasdruckregelstrecke vor den Ansaugöffnungen.
		b.quader(1.278, 0.15, 2.583, 4.815, 0.21, 0.875, P.ASPHALT)
		for x: float in [-0.619, 1.338, 3.173]:
			b.quader(x, 0.36, 2.583, 0.232, 0.612, 0.571, P.STAHL)
		for k: float in [2.4, 2.773]:
			b.rohr(Vector3(-1.309, 1.067, k), Vector3(3.507, 1.067, k), 0.136, P.GELB)
			for x: float in [0.434, 2.245]:
				b.rohr(Vector3(x, 1.067, k), Vector3(x + 0.36, 1.067, k), 0.198, P.PETROL)
				b.zylinder(x + 0.18, 1.223, k, 0.062, 0.062, 0.25, P.EISEN)
				b.zylinder(x + 0.18, 1.473, k, 0.154, 0.154, 0.058, P.ROT)
