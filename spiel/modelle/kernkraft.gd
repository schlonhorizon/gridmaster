extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")
const Landschaft := preload("res://modelle/landschaft.gd")


static func baue(b: B, plan: Bauplan) -> void:
	b.fundament(13.45, 11.16, 1.43)
	_reaktorgebaeude(b)
	_maschinenhalle(b)
	I.kuehlturm(b, plan, 3.71, -2.77, 1.31)
	I.kuehlturm(b, plan, 3.14, 2.64, 1.234)
	_zufahrt(b)
	# Die Leitungen verbinden beide Turmsockel mit der Maschinenhalle.
	for i: int in 2:
		var y: float = 0.52 + i * 0.47
		I.leitung(b, [Vector3(-1.43, y, -2.25), Vector3(0.39, y, -2.25),
				Vector3(0.39, y, 2.41), Vector3(2.42, y, 2.41)], 0.172, P.STAHL, 8)
		I.leitung(b, [Vector3(0.39, y, -2.25), Vector3(2.42, y, -2.25)], 0.172, P.BLAU, 8)
	for z: float in [-1.57, 0, 1.57]:
		b.quader(0.39, 0.15, z, 0.47, 0.94, 0.16, P.EISEN)


static func _reaktorgebaeude(b: B) -> void:
	var x: float = -2.89
	var z: float = 1.24
	b.zylinder(x, 0.15, z, 2.67, 2.67, 0.46, P.STAHL, 20)
	b.zylinder(x, 0.61, z, 2.49, 2.49, 3.21, P.WEISS, 20)
	b.zylinder(x, 2.82, z, 2.51, 2.51, 0.42, P.BLAU, 20)
	b.zylinder(x, 3.47, z, 2.57, 2.57, 0.14, P.SILBER, 20)
	b.kuppel(x, 3.82, z, 2.49, 2.42, P.WEISS, 20, 7)
	b.zylinder(x, 6.199, z, 0.39, 0.39, 0.11, P.SILBER, 12)
	# Ein niedriger Vorbau lässt die Kuppel auch aus der Nähe frei.
	b.platte(-2.39, 0.15, 3.63, 2.42, 1.58, 1.31, 0.18, P.BETON)
	b.platte(-2.39, 1.73, 3.63, 2.56, 0.19, 1.4, 0.22, P.BLAU)
	I.tor(b, -2.39, 4.29, 1.26, 1.16)
	b.fensterband(Vector3(-1.164, 0.87, 4.06), Vector3(-1.164, 0.87, 3.31), 0.41, 2, 0.12)


static func _maschinenhalle(b: B) -> void:
	b.quader(-2.83, 0.15, -3.32, 6.23, 3.31, 3.24, P.SILBER)
	b.quader(-2.83, 0.15, -3.32, 6.36, 0.49, 3.35, P.ASPHALT)
	b.quader(-2.83, 3.46, -3.32, 6.51, 0.26, 3.45, P.BLAU)
	b.quader(-2.83, 3.72, -3.32, 6.16, 0.11, 3.17, P.BETON)
	b.fensterband(Vector3(-5.84, 2.49, -1.683), Vector3(0.14, 2.49, -1.683), 0.62, 8, 0.114)
	b.fensterband(Vector3(0.298, 2.49, -1.93), Vector3(0.298, 2.49, -4.73), 0.62, 4, 0.112)
	b.fensterband(Vector3(0.16, 2.49, -4.951), Vector3(-5.84, 2.49, -4.951), 0.62, 8, 0.114)
	for i: int in 4:
		I.luefter(b, -5.05 + i * 1.47, 3.83, -3.8, 1.12)
		b.quader(-5.05 + i * 1.47, 3.83, -2.5, 1.17, 0.14, 0.61, P.STAHL)
		b.quader(-5.05 + i * 1.47, 3.97, -2.5, 1.02, 0.054, 0.53, P.FENSTER)
	for i: int in 5:
		b.quader(-5.73 + i * 1.43, 0.15, -1.69, 0.17, 3.32, 0.15, P.BETON)


static func _zufahrt(b: B) -> void:
	# Schmale Zufahrt am vorderen Rand mit Schranke und Pförtnerhaus.
	b.platte(-1.83, 0.15, 4.91, 6.06, 0.038, 1.08, 0.12, P.ASPHALT)
	b.quader(0.61, 0.15, 5.27, 1.18, 0.046, 0.54, P.ASPHALT)
	for i: int in 6:
		b.quader(-4.29 + i * 0.84, 0.188, 4.91, 0.41, 0.027, 0.082, P.KALK)
	for i: int in 3:
		Landschaft.busch(b, Vector3(-5.84 + i * 0.677, 0.15, 3.2 + i * 0.37), 0.39)
	for i: int in 2:
		b.quader(0.29 + i * 0.62, 0.196, 5.39, 0.5, 0.024, 0.073, P.KALK)
	b.quader(0.111, 0.15, 3.99, 1.42, 1.29, 1.23, P.KALK)
	b.quader(0.111, 1.44, 3.99, 1.62, 0.17, 1.47, P.BLAU)
	b.fenster(0.111, 0.69, 4.623, 1.19, 0.52)
	b.quader(0.111, 0.15, 4.61, 1.48, 0.23, 0.12, P.STAHL)
	b.quader(0.111, 0.69, 4.63, 0.08, 0.52, 0.064, P.BETON)
	b.fensterband(Vector3(0.84, 0.69, 4.49), Vector3(0.84, 0.69, 3.48), 0.52, 2, 0.07)
	b.quader(-0.74, 0.15, 4.35, 0.21, 0.74, 0.27, P.ROT)
	b.quader(-0.74, 0.89, 4.86, 0.105, 0.107, 1.32, P.WEISS)
	for i: int in 3:
		b.quader(-0.74, 0.88, 4.469 + 0.41 * i, 0.128, 0.13, 0.2, P.ROT)
	for seite: int in [-1, 1]:
		var x: float = seite * 6.45
		b.gelaender(Vector3(x, 0.15, -3.85), Vector3(x, 0.15, 3.85), 0.68, 8, P.STAHL)
		b.gelaender(Vector3(x, 0.15, 3.85), Vector3(seite * 5, 0.15, 5.29), 0.68, 2, P.STAHL)
	b.gelaender(Vector3(1.82, 0.15, 5.29), Vector3(5, 0.15, 5.29), 0.68, 4, P.STAHL)
