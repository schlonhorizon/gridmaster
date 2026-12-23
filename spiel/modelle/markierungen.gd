extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")


static func fahne(b: B) -> void:
	b.zylinder(0, 0, 0, 0.49, 0.418, 0.193, P.ASPHALT)
	b.zylinder(0, 0.193, 0, 0.296, 0.244, 0.461, P.SILBER)
	b.zylinder(0, 0.654, 0, 0.142, 0.092, 4.64, P.EISEN)
	b.zylinder(0, 5.294, 0, 0.161, 0.161, 0.113, P.GELB)
	b.zylinder(0, 5.407, 0, 0.161, 0.069, 0.119, P.GELB)
	# Die Unterkante beschreibt eine Welle. Die beiden Stoffseiten und
	# der durchgefärbte Blitz bleiben von jeder Kameraseite lesbar.
	var saum := PackedVector3Array([
		Vector3(0.048, 3.484, 0), Vector3(0.416, 3.469, 0.171),
		Vector3(0.58, 3.386, 0.2), Vector3(1.716, 3.286, -0.084),
		Vector3(1.904, 3.302, -0.092), Vector3(2.166, 3.377, 0.079),
	])
	var hoehe := Vector3.UP * 1.779
	for i: int in saum.size() - 1:
		var a: Vector3 = saum[i] + Vector3.FORWARD * 0.026
		var c: Vector3 = saum[i + 1] + Vector3.FORWARD * 0.026
		b.prisma([a, c, c + hoehe, a + hoehe], Vector3.BACK * 0.052, P.ROT)
	var blitz := PackedVector3Array([
		Vector3(0.666, 4.206, 0), Vector3(1.126, 4.917, 0), Vector3(1.59, 4.917, 0),
		Vector3(1.27, 4.45, 0), Vector3(1.667, 4.45, 0), Vector3(0.798, 3.501, 0),
		Vector3(1.06, 4.206, 0),
	])
	for i: int in blitz.size():
		blitz[i].z = saum[2].z - (blitz[i].x - saum[2].x) * 0.25 - 0.036
	b.prisma([blitz[0], blitz[6], blitz[3], blitz[2], blitz[1]], Vector3.BACK * 0.072, P.KALK)
	b.prisma([blitz[6], blitz[5], blitz[4], blitz[3]], Vector3.BACK * 0.072, P.KALK)


static func baustelle(b: B) -> void:
	b.fundament(3.43, 2.91, 0.35, P.ERDE)
	_kran(b)
	b.quader(0.671, 0.15, -0.271, 1.719, 0.121, 1.802, P.BETON)
	for x: float in [0.01, 1.312]:
		for z: float in [0.44, -0.97]:
			b.quader(x, 0.271, z, 0.197, 1.412, 0.197, P.SILBER)
	b.quader(0.66, 0.271, -0.97, 1.146, 1.136, 0.171, P.KLINKER)
	b.quader(1.31, 0.271, -0.27, 0.163, 0.513, 1.246, P.KLINKER)
	b.quader(1.31, 0.784, -0.599, 0.163, 0.239, 0.585, P.ZIEGEL)
	b.quader(1.31, 1.023, -0.698, 0.163, 0.231, 0.381, P.KLINKER)
	for i: int in 4:
		b.quader(-0.96, 0.15 + i * 0.118, 0.437, 1.019, 0.109, 0.584, P.BRETTER if i % 2 == 0 else P.SAND)
	_schranke(b)


static func _schranke(b: B) -> void:
	for x: float in [-1.122, -0.062]:
		b.quader(x, 0.15, 1.147, 0.231, 0.111, 0.43, P.EISEN)
		b.quader(x, 0.261, 1.147, 0.086, 0.589, 0.086, P.ASPHALT)
	b.quader(-0.592, 0.478, 1.231, 1.521, 0.249, 0.089, P.KALK)
	for i: int in 4:
		var a := Vector3(-1.331 + i * 0.376, 0.471, 1.18)
		var d := Vector3(0.142, 0.263, 0)
		var u := Vector3.RIGHT * 0.173
		b.prisma([a, a + u, a + u + d, a + d], Vector3.BACK * 0.103, P.ROT)


static func _kran(b: B) -> void:
	var x: float = -0.85
	var z: float = -0.572
	b.quader(x, 0.15, z, 0.973, 0.237, 0.968, P.ASPHALT)
	b.quader(x, 0.387, z, 0.764, 0.226, 0.756, P.BETON)
	# Die Diagonalen wechseln in jedem Feld ihre Richtung.
	for i: int in 4:
		var ecke := Vector3(0.181, 0, 0.181).rotated(Vector3.UP, i * PI * 0.5)
		var a: Vector3 = ecke + Vector3(x, 0.613, z)
		var c: Vector3 = ecke.rotated(Vector3.UP, PI * 0.5) + Vector3(x, 0.613, z)
		b.quader(a.x, a.y, a.z, 0.094, 3.984, 0.094, P.GELB)
		for j: int in 8:
			var u: Vector3 = a if j % 2 == 0 else c
			var v: Vector3 = c if j % 2 == 0 else a
			b.rohr(u + Vector3.UP * j * 0.498, v + Vector3.UP * (j + 1) * 0.498, 0.044, P.ORANGE, 4, false)
	b.zylinder(x, 4.597, z, 0.379, 0.379, 0.187, P.EISEN)
	b.quader(x, 4.784, z, 0.659, 0.419, 0.644, P.GELB)
	b.quader(x, 4.861, z + 0.198, 0.675, 0.256, 0.393, P.GLAS)
	b.quader(0.018, 5.203, z, 3.918, 0.143, 0.36, P.GELB)
	b.quader(0.018, 5.594, z, 3.918, 0.091, 0.136, P.GELB)
	for i: int in 10:
		var y: float = 5.279 if i % 2 == 0 else 5.638
		b.rohr(Vector3(-1.921 + i * 0.385, y, z), Vector3(-1.536 + i * 0.385, 10.917 - y, z), 0.052, P.ORANGE, 4, false)
	b.quader(-1.623, 4.718, z, 0.568, 0.485, 0.582, P.ASPHALT)
	b.quader(-1.623, 4.838, z, 0.581, 0.102, 0.592, P.KALK)
	var spitze := Vector3(x, 6.354, z)
	for i: int in [-1, 1]:
		b.balken(Vector3(x + i * 0.294, 5.641, z), spitze, 0.105, 0.143, P.GELB)
	b.zylinder(x, 6.307, z, 0.107, 0.079, 0.132, P.ORANGE)
	b.rohr(Vector3(-1.839, 5.623, z), spitze, 0.027, P.EISEN, 4, false)
	b.rohr(spitze, Vector3(1.579, 5.623, z), 0.027, P.EISEN, 4, false)
	# Laufkatze und vormontierter Stahlträger an zwei Anschlagseilen.
	var haken := Vector3(1.042, 3.642, z)
	b.quader(haken.x, 5.008, z, 0.38, 0.195, 0.408, P.ORANGE)
	for i: int in [-1, 1]:
		b.rohr(Vector3(haken.x + i * 0.111, 5.01, z), haken, 0.023, P.EISEN, 4, false)
		b.rohr(haken, Vector3(haken.x + i * 0.398, 3.183, z), 0.024, P.EISEN, 4, false)
	b.quader(haken.x, 3.579, z, 0.192, 0.206, 0.174, P.ROT)
	b.quader(haken.x, 2.935, z, 1.447, 0.224, 0.081, P.SCHIEFER)
	for y: float in [2.876, 3.159]:
		b.quader(haken.x, y, z, 1.447, 0.059, 0.286, P.STAHL)
