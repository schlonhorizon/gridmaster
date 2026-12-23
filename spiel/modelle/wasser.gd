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


static func laufwerk(b: B) -> void:
	# Zwei Maschinenhallen und ein Rechenkran über vier Wehrfeldern.
	b.platte(-2.87, 0, 0, 3.09, 0.43, 4.93, 0.55, P.STEIN)
	b.quader(-2.87, 0.43, 0, 2.64, 2.84, 4.25, P.PUTZ)
	for z: float in [-1.12, 1.12]:
		b.dach(-2.87, 3.27, z, 2.81, 0.68, 2.24, P.ZIEGEL, P.SAND)
		b.quader(-2.87, 3.87, z, 2.86, 0.12, 0.18, P.ROTBRAUN)
	b.fensterband(Vector3(-4.06, 1.29, 2.136), Vector3(-1.68, 1.29, 2.136), 1.56, 4, 0.149)
	b.fensterband(Vector3(-1.54, 1.29, 2), Vector3(-1.54, 1.29, -2), 1.56, 6, 0.15)
	b.fensterband(Vector3(-4.2, 1.29, -2), Vector3(-4.2, 1.29, 2), 1.56, 6, 0.15)
	b.fensterband(Vector3(-1.68, 1.29, -2.136), Vector3(-4.06, 1.29, -2.136), 1.56, 4, 0.149)
	b.quader(-2.87, 1.11, 2.174, 2.69, 0.18, 0.17, P.KLINKER)
	b.quader(-2.87, 2.54, 2.147, 2.52, 0.072, 0.055, P.SILBER)
	b.platte(1.36, 0, -0.91, 5.86, 2.025, 2.81, 0.19, P.STEIN)
	b.quader(1.28, 0.428, -2.316, 5.412, 0.174, 0.07, P.ASPHALT)
	b.quader(1.28, 1.605, -2.318, 5.412, 0.188, 0.09, P.BETON)
	b.platte(1.36, 2.025, -1.02, 5.74, 0.189, 2.86, 0.24, P.WASSER)
	b.platte(1.25, 0, 1.56, 6.09, 0.139, 3.29, 0.7, P.WASSER)
	for i: int in 5:
		var x: float = -1.42 + i * 1.39
		var d: float = x - 0.16
		b.prisma([Vector3(d, 0, -2.22), Vector3(d, 2.89, -2.22),
				Vector3(d, 2.89, 0.74), Vector3(d, 0.52, 2), Vector3(d, 0, 2.38)],
				Vector3.RIGHT * 0.32, P.BETON)
		b.quader(x, 2.89, -0.69, 0.383, 0.157, 3.04, P.STEIN)
		b.quader(x, 0.14, 2.002, 0.406, 0.225, 0.59, P.STEIN)
		if i < 4:
			_schuetz(b, x + 0.695, i)
	b.quader(1.36, 3.047, -0.4, 6.008, 0.17, 1.4, P.ASPHALT)
	b.gelaender(Vector3(-1.51, 3.217, -1), Vector3(4.23, 3.217, -1), 0.42, 8, P.SILBER)
	for x: float in [-1.25, 3.96]:
		b.quader(x, 3.217, -0.4, 0.57, 0.18, 1.29, P.EISEN)
		for s: float in [-1, 1]:
			b.balken(Vector3(x, 3.397, -0.4 + s * 0.51), Vector3(x, 4.98, -0.4), 0.18, 0.19, P.ORANGE)
	b.quader(1.36, 4.885, -0.4, 5.95, 0.386, 0.48, P.GELB)
	b.quader(0.82, 5.271, -0.4, 1.31, 0.391, 0.89, P.ORANGE)
	b.quader(0.82, 5.662, -0.4, 1.398, 0.138, 0.94, P.ASPHALT)
	b.quader(0.82, 4.22, -0.024, 0.78, 0.95, 0.52, P.ORANGE)
	b.fenster(0.82, 4.45, 0.245, 0.6, 0.52)


static func talsperre(b: B) -> void:
	# Bogenstaumauer. Jedes Segment trägt ein Stück Kronenstraße.
	b.platte(0, 0, -2.372, 11.102, 1.069, 5.623, 2.417, P.GRANIT)
	b.platte(0, 1.069, -2.372, 10.924, 0.525, 5.428, 2.395, P.STEIN)
	b.platte(0, 1.594, -2.372, 10.837, 1.914, 5.212, 2.278, P.GRANIT)
	b.platte(0, 3.508, -2.372, 10.77, 0.209, 5.146, 2.341, P.STEIN)
	b.platte(0, 3.717, -2.372, 10.69, 0.214, 5.097, 2.289, P.WASSER)
	for i: int in 6:
		b.quader(-3.8 + 1.462 * i, 3.93, -3.76 + 0.56 * (i % 3), 0.51 + 0.2 * (i % 2), 0.017, 0.078, P.WASSER.lerp(P.WEISS, 0.4))
	for i: int in range(-5, 5):
		var x: float = i * 1.121
		var c: float = x + 1.121
		var z: float = 0.075 * x * x - 0.313
		var w: float = 0.075 * c * c - 0.313
		var a := Vector3(x, 0, z)
		var d := Vector3(c, 0, w)
		var oben := Vector3.UP * 4.326
		var unten := Vector3.BACK * 0.72
		var hinten := Vector3.FORWARD * 1.518
		b.flaeche(a + unten, d + unten, d + oben, a + oben, P.BETON if i % 2 == 0 else P.KIES)
		b.flaeche(d + hinten, a + hinten, a + hinten + oben, d + hinten + oben, P.STEIN)
		if i == -5:
			b.flaeche(a + hinten, a + unten, a + oben, a + hinten + oben, P.STEIN)
		if i == 4:
			b.flaeche(d + unten, d + hinten, d + hinten + oben, d + oben, P.STEIN)
		var l: Vector3 = a + oben + Vector3.BACK * 0.09
		var r: Vector3 = d + oben + Vector3.BACK * 0.09
		b.prisma([l, r, r + hinten * 1.12, l + hinten * 1.12], Vector3.UP * 0.241, P.STAHL)
		for k: float in [0.05, 1.057]:
			var p: Vector3 = hinten * k + Vector3.UP * 0.413
			b.balken(l + p, r + p, 0.116, 0.35, P.KALK)
	# Die zwei äußeren Pfeiler tragen die Schieberhäuser.
	for s: float in [-1, 1]:
		var x: float = s * 4.831
		b.platte(x, 0, 0.591, 1.81, 5.48, 2.596, 0.307, P.BETON)
		b.quader(x, 5.48, 0.591, 1.668, 0.916, 1.995, P.PUTZ)
		b.fensterband(Vector3(x - 0.79, 5.681, 1.598), Vector3(x + 0.79, 5.681, 1.598), 0.543, 3, 0.09)
		b.fensterband(Vector3(x + 0.849, 5.681, 1.53), Vector3(x + 0.849, 5.681, -0.32), 0.543, 3, 0.09)
		b.fensterband(Vector3(x + 0.79, 5.681, -0.417), Vector3(x - 0.79, 5.681, -0.417), 0.543, 3, 0.09)
		b.walmdach(x, 6.396, 0.591, 1.936, 0.511, 2.18, 0.0, P.ZIEGEL)
		b.quader(x, 5.308, 0.591, 2.018, 0.172, 2.644, P.ASPHALT)
		b.quader(x * 0.848, 0.329, 1.861, 0.298, 4.532, 0.265, P.STEIN)
	# Maschinenhaus, zwei Druckrohre, Auslauf und Gischt am Fuß der Mauer.
	b.platte(0, 0, 2.384, 5.486, 0.195, 5.204, 0.882, P.WASSER)
	b.platte(-3.428, 0, 2.945, 2.841, 0.415, 2.766, 0.471, P.STEIN)
	b.quader(-3.428, 0.415, 2.945, 2.578, 1.736, 2.413, P.PUTZ)
	b.fensterband(Vector3(-4.597, 0.779, 4.16), Vector3(-2.256, 0.779, 4.16), 1.142, 4, 0.13)
	b.dach(-3.428, 2.151, 2.945, 2.867, 0.65, 2.631, P.ZIEGEL, P.SAND)
	b.platte(3.462, 0, 3.362, 2.79, 0.61, 2.226, 0.396, P.STEIN)
	for x: float in [2.529, 3.47]:
		var a := Vector3(x, 3.497, 0.081)
		var c := Vector3(x, 0.754, 3.261)
		b.rohr(a, c, 0.383, P.PETROL, 10)
		for j: int in 3:
			var u: float = 0.34 + 0.267 * j
			b.rohr(a.lerp(c, u), a.lerp(c, u + 0.039), 0.436, P.SILBER, 10)
		b.zylinder(x, 0.61, 3.267, 0.434, 0.434, 0.488, P.KESSEL)
	for i: int in range(-1, 2):
		var x: float = i * 1.317
		b.quader(x, 2.878, -0.037, 1.256, 1.305, 0.581, P.EISEN)
		var weg := PackedVector3Array([
			Vector3(x, 3.858, 0.22), Vector3(x, 3.81, 0.774), Vector3(x, 3.411, 1.215),
			Vector3(x, 0.741, 2.482), Vector3(x, 0.342, 2.954), Vector3(x, 0.196, 4.141),
		])
		for j: int in range(1, weg.size()):
			var l: Vector3 = weg[j - 1]
			var r: Vector3 = weg[j]
			var d: Vector3 = Vector3.RIGHT * 0.567
			b.flaeche(r - d, r + d, l + d, l - d, P.WASSER.lerp(P.WEISS, j * 0.074))
			var tiefe := Vector3.DOWN * 0.19
			b.flaeche(l + d, r + d, r + d + tiefe, l + d + tiefe, P.WASSER)
			b.flaeche(r - d, l - d, l - d + tiefe, r - d + tiefe, P.WASSER)
		for j: int in 4:
			var rand := Vector3(0.269 * (j - 1.5), 0, 0.023)
			var start: float = 0.067 + 0.11 * ((i + j + 1) % 4)
			b.balken(weg[2].lerp(weg[3], start) + rand, weg[2].lerp(weg[3], start + 0.515) + rand,
					0.056, 0.024, P.WASSER.lerp(P.WEISS, 0.65))
			var z: float = 2.972 + 0.167 * ((i + j + 1) % 3)
			b.zylinder(x + rand.x, 0.193, z, 0.34, 0.21, 0.204 + 0.089 * (j % 2), P.WEISS, 6)
	for i: int in 4:
		var x: float = (i - 1.5) * 1.317 - 0.094
		b.prisma([Vector3(x, 0.195, -0.094), Vector3(x, 4.259, -0.094),
				Vector3(x, 4.259, 1.143), Vector3(x, 0.567, 2.873),
				Vector3(x, 0.195, 3.584)], Vector3.RIGHT * 0.188, P.BETON)
