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


static func doppelblock(b: B, plan: Bauplan) -> void:
	b.fundament(16.93, 13.41, 1.856)
	var reaktor := B.new()
	_reaktorgebaeude(reaktor)
	for x: float in [-5.927, -1.242]:
		# Der bestehende Vorbau bleibt auf der Zufahrtsseite.
		b.einsetzen(reaktor, Vector3(x + 2.89 * 0.816, 0.15 * (1.0 - 0.816), 0.317), 0, 0.816)
		b.quader(x, 0.15, -1.761, 2.569, 1.652, 2.502, P.BETON)
		b.quader(x, 1.802, -1.761, 2.684, 0.249, 2.634, P.BLAU)
	# Die gemeinsame Turbinenhalle schließt hinter beiden Reaktorblöcken an.
	b.quader(-3.48, 0.15, -4.125, 8.263, 3.47, 3.01, P.SILBER)
	b.quader(-3.48, 3.62, -4.125, 8.44, 0.326, 3.245, P.BLAU)
	b.quader(-3.48, 3.946, -4.125, 8.117, 0.115, 2.913, P.BETON)
	b.fensterband(Vector3(-7.363, 2.517, -2.607), Vector3(0.422, 2.517, -2.607), 0.774, 12, 0.155)
	b.fensterband(Vector3(0.422, 2.517, -5.649), Vector3(-7.363, 2.517, -5.649), 0.774, 12, 0.155)
	b.fensterband(Vector3(0.668, 2.517, -2.851), Vector3(0.668, 2.517, -5.531), 0.774, 4, 0.155)
	for i: int in 4:
		I.luefter(b, -6.448 + i * 1.975, 4.061, -4.043, 1.63)
	# Vier offene Kühlschalen und die Rücklaufleitungen zwischen den Reihen.
	for x: float in [2.83, 6.444]:
		for z: float in [-2.434, 2.274]:
			I.kuehlturm(b, plan, x, z, 0.891)
	for y: float in [0.576, 1.146]:
		I.leitung(b, [Vector3(0.44, y, -4.671), Vector3(1.379, y, -4.671),
				Vector3(1.379, y, -0.084), Vector3(6.444, y, -0.084)], 0.211, P.STAHL)
		for x: float in [2.83, 6.444]:
			b.rohr(Vector3(x, y, -1.623), Vector3(x, y, 1.476), 0.211, P.BLAU)
	for x: float in [1.379, 4.579, 6.444]:
		b.quader(x, 0.15, -0.084, 0.463, 1.159, 0.639, P.EISEN)
	# Beide Tore münden in dieselbe gesicherte Betriebsstraße.
	b.platte(-0.997, 0.15, 5.388, 11.761, 0.086, 1.382, 0.276, P.ASPHALT)
	b.quader(4.041, 0.15, 6.263, 1.683, 0.085, 0.815, P.ASPHALT)
	for i: int in 10:
		b.quader(-6.195 + i * 1.052, 0.236, 5.388, 0.597, 0.019, 0.089, P.KALK)
	for x: float in [-5.519, -0.834]:
		b.quader(x, 0.15, 4.267, 1.753, 0.081, 1.171, P.ASPHALT)
		for s: float in [-1, 1]:
			b.quader(x + 0.753 * s, 0.231, 4.224, 0.136, 0.537, 0.136, P.GELB)
	b.quader(2.342, 0.15, 4.692, 1.634, 1.318, 1.095, P.BETON)
	b.quader(2.342, 1.468, 4.692, 1.769, 0.196, 1.209, P.BLAU)
	b.fensterband(Vector3(1.619, 0.74, 5.257), Vector3(3.045, 0.74, 5.257), 0.588, 3, 0.071)
	b.fensterband(Vector3(3.175, 0.743, 5.106), Vector3(3.175, 0.743, 4.215), 0.586, 2, 0.071)
	b.quader(3.221, 0.236, 5.863, 0.176, 0.812, 0.242, P.ROT)
	b.quader(4.072, 1.048, 5.863, 1.916, 0.115, 0.101, P.WEISS)
	for i: int in 4:
		b.quader(3.372 + i * 0.448, 1.042, 5.863, 0.223, 0.13, 0.113, P.ROT)
	for s: float in [-1, 1]:
		var rand: float = 8.272 * s
		b.gelaender(Vector3(rand, 0.15, -4.533), Vector3(rand, 0.15, 4.539), 0.676, 10, P.STAHL)
		b.gelaender(Vector3(rand, 0.15, 4.539), Vector3(6.414 * s, 0.15, 6.397), 0.676, 3, P.STAHL)
	b.gelaender(Vector3(-6.414, 0.15, 6.397), Vector3(3.179, 0.15, 6.397), 0.676, 12, P.STAHL)
	b.gelaender(Vector3(4.922, 0.15, 6.397), Vector3(6.414, 0.15, 6.397), 0.676, 2, P.STAHL)
	for i: int in 4:
		Landschaft.busch(b, Vector3(5.329 + 0.617 * i, 0.15, 5.252 - 0.277 * i), 0.509)
		Landschaft.busch(b, Vector3(-3.762 + 0.427 * i, 0.15, 4.052), 0.41)
