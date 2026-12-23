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
