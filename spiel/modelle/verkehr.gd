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
