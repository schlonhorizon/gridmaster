extends RefCounted
## Bewegliche Vorbilder entlang +Z. Die statischen Varianten in den
## Gewerbehöfen setzen dieselbe Geometrie in anderer Größe und Lage ein.

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")


static func frachter(b: B) -> void:
	# Wasserlinie und Oberdeck mit einem zugespitzten Bug.
	var rand := PackedVector3Array([
		Vector3(0, 0, 4.12), Vector3(0.78, 0, 3.38), Vector3(1.02, 0, 2.67),
		Vector3(1.02, 0, -3.27), Vector3(0.67, 0, -3.97), Vector3(-0.67, 0, -3.97),
		Vector3(-1.02, 0, -3.27), Vector3(-1.02, 0, 2.67), Vector3(-0.78, 0, 3.38),
	])
	b.prisma(rand, Vector3.UP * 0.23, P.ROTBRAUN)
	for i: int in rand.size():
		rand[i].y = 0.23
	b.prisma(rand, Vector3.UP * 0.51, P.EISEN)
	for i: int in rand.size():
		rand[i].y = 0.74
	b.prisma(rand, Vector3.UP * 0.089, P.BETON)
	b.quader(0, 0.829, -2.72, 1.64, 0.78, 1.28, P.KALK)
	b.quader(0, 1.609, -2.59, 1.93, 0.54, 1.2, P.WEISS)
	b.quader(0, 2.149, -2.59, 1.99, 0.12, 1.29, P.BLAU)
	b.fensterband(Vector3(-0.87, 1.73, -1.974), Vector3(0.87, 1.73, -1.974), 0.31, 4, 0.056)
	for i: int in [-1, 1]:
		b.fensterband(Vector3(0.974 * i, 1.73, -2.59 + i * 0.56),
				Vector3(0.974 * i, 1.73, -2.59 - i * 0.56), 0.31, 2, 0.074)
	b.quader(0, 2.26, -2.62, 0.071, 0.72, 0.071, P.ASPHALT)
	b.quader(0, 2.59, -2.62, 0.7, 0.072, 0.09, P.KALK)
	b.quader(0, 0.829, -3.48, 0.65, 1.28, 0.4, P.ROT)
	b.quader(0, 2.109, -3.48, 0.65, 0.21, 0.4, P.EISEN)
	for i: int in 6:
		var farbe: Color = [P.KLINKER, P.GELB, P.BLAU, P.PETROL, P.ROT, P.BLAU][i]
		var x: float = -0.438 + (i % 2) * 0.876
		var z: float = -1.19 + floorf(i / 2.0) * 1.59
		b.quader(x, 0.829, z, 0.81, 0.74, 1.49, farbe)
		for j: int in 3:
			b.quader(x, 1.569, z - 0.4 + j * 0.4, 0.72, 0.027, 0.056, farbe.lightened(0.13))
	b.zylinder(0, 0.83, 3.23, 0.22, 0.18, 0.28, P.STAHL)


static func lieferwagen(b: B, farbe: Color = P.BLAU) -> void:
	b.quader(0, 0.145, 0, 0.82, 0.22, 1.94, P.ASPHALT)
	b.platte(0, 0.365, -0.317, 0.9, 0.88, 1.39, 0.074, P.WEISS)
	b.quader(0, 0.86, -0.317, 0.922, 0.14, 1.31, farbe)
	b.quader(0, 0.365, 0.716, 0.833, 0.33, 0.69, farbe)
	b.quader(0, 0.695, 0.629, 0.76, 0.38, 0.519, P.EISEN)
	b.quader(0, 1.075, 0.61, 0.84, 0.092, 0.654, farbe)
	b.fenster(0, 0.75, 0.897, 0.663, 0.27)
	for i: int in [-1, 1]:
		b.quader(i * 0.267, 0.4, 1.067, 0.16, 0.153, 0.028, P.LAMPE)
		b.fensterband(Vector3(i * 0.387, 0.75, 0.629 + i * 0.24), Vector3(i * 0.387, 0.75, 0.629 - i * 0.24), 0.27, 1, 0.06)
		for z: float in [-0.66, 0.7]:
			b.rohr(Vector3(0.37 * i, 0.201, z), Vector3(0.49 * i, 0.201, z), 0.201, P.KOHLE, 8)


static func flugzeug(b: B) -> void:
	# Die Nase zeigt nach +Z. Hauptfahrwerk und Bugrad berühren Y = 0.
	var mitte := Vector3(0, 0.717, 0)
	b.rund(mitte + Vector3.FORWARD * 2.43, mitte + Vector3.FORWARD * 1.33, 0.117, 0.38, P.WEISS, 10, true)
	b.rohr(mitte + Vector3.FORWARD * 1.33, mitte + Vector3.BACK * 1.59, 0.38, P.WEISS, 10, false)
	b.rund(mitte + Vector3.BACK * 1.59, mitte + Vector3.BACK * 1.88, 0.38, 0.335, P.MODUL, 10, false)
	b.rund(mitte + Vector3.BACK * 1.88, mitte + Vector3.BACK * 2.29, 0.335, 0.135, P.WEISS, 10, true)
	b.rund(mitte + Vector3.BACK * 2.29, mitte + Vector3.BACK * 2.38, 0.135, 0, P.WEISS, 10, false)
	b.prisma([
		Vector3(-0.066, 0.76, -2.31), Vector3(-0.066, 1.67, -2.57),
		Vector3(-0.066, 1.67, -2.21), Vector3(-0.066, 0.76, -1.32),
	], Vector3.RIGHT * 0.132, P.BLAU)
	for i: int in [-1, 1]:
		var fluegel := PackedVector3Array([
			Vector3(0.17 * i, 0.59, 0.84), Vector3(2.45 * i, 0.74, -0.51),
			Vector3(2.47 * i, 0.74, -0.9), Vector3(0.17 * i, 0.59, -0.34),
		])
		var leitwerk := PackedVector3Array([
			Vector3(0, 0.73, -1.57), Vector3(1.02 * i, 0.73, -2.09),
			Vector3(1.06 * i, 0.73, -2.37), Vector3(0, 0.73, -2.14),
		])
		if i == -1:
			fluegel.reverse()
			leitwerk.reverse()
		b.prisma(fluegel, Vector3.UP * 0.1, P.WEISS)
		b.prisma(leitwerk, Vector3.UP * 0.086, P.BLAU)
		b.balken(Vector3(2.42 * i, 0.78, -0.69), Vector3(2.51 * i, 1, -0.78), 0.085, 0.334, P.BLAU)
		var turbinensitz := Vector3(i * 1.035, 0.443, 0)
		b.rohr(turbinensitz, turbinensitz + Vector3.BACK * 0.669, 0.228, P.BLAU, 8)
		b.rohr(turbinensitz + Vector3.BACK * 0.669, turbinensitz + Vector3.BACK * 0.695, 0.169, P.KOHLE, 8)
		b.fensterband(Vector3(i * 0.369, 0.754, i * 1.202), Vector3(i * 0.369, 0.754, -i * 1.202),
				0.127, 8, 0.112, P.GLAS)
		b.quader(i * 0.56, 0.15, -0.25, 0.078, 0.49, 0.082, P.EISEN)
		b.rohr(Vector3(i * 0.46, 0.155, -0.25), Vector3(i * 0.66, 0.155, -0.25), 0.155, P.KOHLE, 8)
	b.quader(0, 0.133, 1.42, 0.07, 0.33, 0.07, P.EISEN)
	b.rohr(Vector3(-0.084, 0.133, 1.42), Vector3(0.084, 0.133, 1.42), 0.133, P.KOHLE, 8)
