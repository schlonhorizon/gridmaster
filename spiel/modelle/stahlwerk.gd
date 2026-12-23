extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")


static func baue(b: B, plan: Bauplan, akzent: Color) -> void:
	b.fundament(14.4, 11.45, 0.96, P.STEIN)
	_walzhalle(b, akzent)
	_hochofen(b)
	for i: int in 2:
		var x: float = -5.66 + i * 1.94
		I.kamin(b, plan, x, 1.78, 9.84 - 1.42 * i, 0.65, P.KLINKER, P.SAND)
		I.leitung(b, [Vector3(x, 2.34, 0.2), Vector3(x, 2.34, 1.78)], 0.42, P.ASPHALT, 8)
		b.zylinder(x, 1.05, 1.78, 0.72, 0.71, 0.23, P.SILBER, 12)
	# Die Pfannen laufen auf zwei quer vor dem Hochofen verlegten Schienen.
	for z: float in [2.83, 4.12]:
		b.quader(0.13, 0.15, z, 12.77, 0.125, 0.14, P.EISEN)
		for x: float in [-6.19, 6.38]:
			b.quader(x, 0.15, z, 0.21, 0.37, 0.28, P.GELB)
	for i: int in 8:
		b.quader(-5.71 + i * 1.64, 0.15, 3.47, 0.19, 0.064, 1.84, P.HOLZ)
	var eisen := B.new()
	for i: int in 2:
		var x: float = 1.07 + 3.14 * i
		var farbe: Color = P.ROTBRAUN if i == 0 else P.STAHL
		b.quader(x, 0.275, 3.47, 2.82, 0.28, 2.23, P.ASPHALT)
		b.zylinder(x, 0.555, 3.47, 0.78, 1.17, 1.82, farbe, 12)
		b.zylinder(x, 2.29, 3.47, 1.22, 1.22, 0.21, P.EISEN, 12)
		for seite: int in [-1, 1]:
			b.quader(x + seite * 1.09, 0.555, 3.47, 0.31, 1.21, 0.35, P.GELB)
			b.rohr(Vector3(x + seite * 0.91, 1.67, 3.47), Vector3(x + seite * 1.39, 1.67, 3.47), 0.19, P.ASPHALT)
		eisen.zylinder(x, 2.5, 3.47, 1.025, 1.025, 0.025, P.ORANGE if i == 0 else P.KLINKER, 12)
		eisen.zylinder(x - 0.11, 2.525, 3.42, 0.81, 0.81, 0.015, P.GELB if i == 0 else P.ORANGE, 9)
	plan.teil("Licht1", eisen.netz(), Vector3.ZERO)


static func _walzhalle(b: B, akzent: Color) -> void:
	b.quader(-3.33, 0.15, -2.31, 6.42, 3.58, 5.26, P.SILBER)
	b.quader(-3.33, 0.15, -2.31, 6.53, 0.58, 5.33, P.ASPHALT)
	b.quader(-3.33, 3.73, -2.31, 6.72, 0.32, 5.51, akzent)
	for i: int in 2:
		var z: float = -3.64 + i * 2.58
		b.quader(-3.33, 4.05, z, 5.49, 0.52, 1.32, P.STAHL)
		b.dach(-3.33, 4.57, z, 5.69, 0.42, 1.61, P.SCHIEFER, P.STAHL)
		b.fensterband(Vector3(-5.97, 4.16, z + 0.67), Vector3(-0.74, 4.16, z + 0.67), 0.28, 7, 0.082)
	b.fensterband(Vector3(-6.31, 2.68, 0.34), Vector3(-0.33, 2.68, 0.34), 0.61, 8, 0.091)
	b.fensterband(Vector3(-0.092, 2.68, 0), Vector3(-0.092, 2.68, -4.59), 0.61, 6, 0.09)
	I.tor(b, -1.51, 0.373, 1.54, 1.74, akzent)
	# Schrägaufzug zur Gicht und geschlossener Rücklauf.
	b.balken(Vector3(-0.74, 4.19, -2.22), Vector3(1.69, 6.86, -2.22), 0.87, 0.48, P.SCHIEFER)
	b.balken(Vector3(-0.74, 4.33, -1.82), Vector3(1.69, 7, -1.82), 0.09, 0.19, P.GELB)


static func _hochofen(b: B) -> void:
	var x: float = 1.96
	var z: float = -1.15
	b.zylinder(x, 0.15, z, 1.46, 1.46, 1.38, P.EISEN, 12)
	b.zylinder(x, 1.53, z, 1.39, 1.88, 1.74, P.KLINKER, 12)
	b.zylinder(x, 3.27, z, 1.88, 1.04, 3.21, P.ROTBRAUN, 12)
	b.zylinder(x, 6.48, z, 1.04, 1.04, 0.83, P.STAHL, 12)
	b.zylinder(x, 7.31, z, 1.04, 0.51, 0.43, P.EISEN, 12)
	for i: int in 3:
		var y: float = 1.53 + 1.74 * i
		var r: float = [1.71, 2.05, 1.65][i]
		b.zylinder(x, y, z, r, r, 0.19, P.ASPHALT, 12)
		b.zylinder(x, y + 0.19, z, r, r, 0.09, P.GELB, 12)
	for i: int in 6:
		var ort := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6) * 1.84
		b.quader(x + ort.x, 0.15, z + ort.z, 0.21, 3.16, 0.23, P.EISEN)
	# Winderhitzer und Heißwindleitung.
	for i: int in 3:
		var v: float = -3.91 + 1.81 * i
		b.zylinder(5.41, 0.15, v, 0.77, 0.77, 4.19, P.STAHL, 10)
		b.zylinder(5.41, 4.34, v, 0.77, 0.38, 0.55, P.SILBER, 10)
		b.zylinder(5.41, 0.15, v, 0.84, 0.84, 0.52, P.ASPHALT, 10)
		b.zylinder(5.41, 3.61, v, 0.814, 0.814, 0.24, P.ROTBRAUN, 10)
		b.zylinder(5.41, 4.89, v, 0.21, 0.21, 0.41, P.EISEN, 8)
	I.leitung(b, [Vector3(5.41, 5.3, -3.91), Vector3(5.41, 5.3, -0.29),
			Vector3(3.83, 5.3, -0.29), Vector3(3.83, 7.03, -0.29),
			Vector3(2.16, 7.03, -0.29)], 0.27, P.SILBER, 8)
	for punkt: Vector3 in [Vector3(5.41, 5.3, -0.29), Vector3(3.83, 5.3, -0.29), Vector3(3.83, 7.03, -0.29)]:
		b.quader(punkt.x, punkt.y - 0.31, punkt.z, 0.62, 0.62, 0.62, P.STAHL)
	b.quader(x, 0.15, 0.304, 0.81, 0.91, 0.24, P.ASPHALT)
	b.quader(x, 0.15, 0.435, 0.55, 0.58, 0.095, P.ORANGE)
