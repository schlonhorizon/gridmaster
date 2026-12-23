extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")


static func baue(b: B) -> void:
	# Maschinenhaus steht am linken Ufer. Unterwasser und Auslauf nach +Z.
	b.platte(-2.27, 0, 0.02, 2.46, 0.36, 3.91, 0.47, P.STEIN)
	b.quader(-2.29, 0.36, 0.02, 1.94, 2.37, 3.29, P.PUTZ)
	b.quader(-2.29, 0.36, 0.02, 2.04, 0.38, 3.39, P.STAHL)
	b.quader(-2.29, 2.73, 0.02, 2.14, 0.139, 3.58, P.ROTBRAUN)
	b.dach(-2.29, 2.869, 0.02, 2.19, 0.76, 3.63, P.ZIEGEL, P.SAND)
	b.quader(-2.29, 3.58, 0.02, 2.22, 0.105, 0.16, P.ROTBRAUN)
	b.fensterband(Vector3(-3.12, 1.36, 1.681), Vector3(-1.48, 1.36, 1.681), 0.93, 3, 0.097)
	b.fensterband(Vector3(-3.27, 1.24, -1.51), Vector3(-3.27, 1.24, 1.52), 1.07, 4, 0.151)
	b.fensterband(Vector3(-1.305, 1.24, 1.52), Vector3(-1.305, 1.24, -1.51), 1.07, 4, 0.151)
	b.quader(-2.29, 1.22, 1.71, 1.81, 0.115, 0.17, P.STEIN)
	b.quader(-2.29, 2.02, 1.685, 1.67, 0.066, 0.051, P.BETON)
	b.quader(0.97, 0, -0.56, 4.21, 2.02, 2.15, P.STEIN)
	b.quader(0.97, 2.02, -0.65, 4.12, 0.23, 1.97, P.WASSER)
	b.platte(0.85, 0, 1.27, 4.8, 0.138, 2.97, 0.7, P.WASSER)
	for i: int in 4:
		var x: float = -1.11 + 1.39 * i
		var links: float = x - 0.175
		b.prisma([Vector3(links, 0, -1.67), Vector3(links, 2.81, -1.67),
				Vector3(links, 2.81, 0.79), Vector3(links, 0.33, 2.06),
				Vector3(links, 0, 2.06)], Vector3.RIGHT * 0.35, P.BETON)
		b.quader(x, 2.81, -0.38, 0.41, 0.16, 2.64, P.STEIN)
		b.quader(x, 0.14, 1.791, 0.394, 0.29, 0.6, P.STEIN)
		if i < 3:
			_schuetz(b, x + 0.695, i)
	# Bedienbrücke mit Handläufen und drei Winden.
	b.quader(0.975, 2.97, -0.53, 4.74, 0.16, 1.05, P.ASPHALT)
	for z: float in [-0.96, -0.1]:
		for i: int in 7:
			b.quader(-1.11 + 0.695 * i, 3.13, z, 0.063, 0.4, 0.062, P.EISEN)
		b.quader(0.975, 3.53, z, 4.47, 0.076, 0.071, P.GELB)
	for i: int in 3:
		var x: float = -0.415 + 1.39 * i
		b.quader(x, 3.13, -0.53, 0.84, 0.12, 0.63, P.EISEN)
		b.rohr(Vector3(x - 0.32, 3.41, -0.53), Vector3(x + 0.32, 3.41, -0.53), 0.21, P.BLAU, 8)


static func _schuetz(b: B, x: float, i: int) -> void:
	b.quader(x, 1.83, 0.487, 1.14, 0.95, 0.19, P.STAHL)
	for j: int in 3:
		b.quader(x, 2.18 + j * 0.19, 0.594, 1.13, 0.086, 0.085, P.ASPHALT)
	var verlauf := PackedVector3Array([
		Vector3(x, 2.09, 0.37), Vector3(x, 1.97, 0.84), Vector3(x, 1.63, 1.12),
		Vector3(x, 0.49, 1.56), Vector3(x, 0.215, 1.97), Vector3(x, 0.145, 2.33),
	])
	for j: int in range(1, verlauf.size()):
		var a: Vector3 = verlauf[j - 1]
		var c: Vector3 = verlauf[j]
		var d := Vector3.RIGHT * 0.545
		var farbe: Color = P.WASSER.lerp(P.WEISS, [0.0, 0.09, 0.11, 0.16, 0.52, 0.21][j])
		b.flaeche(c - d, c + d, a + d, a - d, farbe)
	for j: int in 3:
		var offset := Vector3((j - 1) * 0.26, 0.0, 0.012)
		var a: Vector3 = verlauf[2].lerp(verlauf[3], 0.057 + 0.14 * ((i + j) % 3)) + offset
		var c: Vector3 = verlauf[2].lerp(verlauf[3], 0.71 + 0.08 * j) + offset
		b.balken(a, c, 0.043, 0.017, P.WASSER.lerp(P.WEISS, 0.65))
	for j: int in 4:
		var u: float = x - 0.389 + j * 0.258
		var z: float = 1.87 + 0.15 * ((j + i) % 3)
		b.zylinder(u, 0.136, z, 0.213, 0.106, 0.14 + 0.053 * ((i + j) % 2), P.WEISS, 5)
