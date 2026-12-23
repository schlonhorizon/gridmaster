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


static func baustelle(b: B, stufe: int) -> void:
	b.fundament(3.43, 2.91, 0.35, P.ERDE)
	if stufe == 1:
		_aushub(b)
	else:
		b.quader(0.671, 0.15, -0.271, 1.719, 0.121, 1.802, P.BETON)
		if stufe == 2:
			_rohbau(b)
		else:
			_ausbau(b)
	_schranke(b)


static func _aushub(b: B) -> void:
	# Die dunkle Grube liegt über Y = 0, damit sie auch auf flachem Boden sichtbar bleibt.
	b.quader(0.671, 0.15, -0.271, 1.719, 0.024, 1.802, P.BRAUNKOHLE)
	for x: float in [-0.124, 1.465]:
		b.quader(x, 0.174, -0.271, 0.13, 0.143, 1.8, P.BRETTER)
	for z: float in [-1.104, 0.562]:
		b.quader(0.671, 0.174, z, 1.467, 0.143, 0.132, P.BRETTER)
	for x: float in [0.019, 1.318]:
		for z: float in [-0.944, 0.425]:
			b.quader(x, 0.169, z, 0.087, 0.407, 0.087, P.HOLZ)
			b.quader(x, 0.576, z, 0.093, 0.133, 0.093, P.ROT)
	# Kettenbagger mit Gegengewicht, verglaster Kabine und Hydraulik.
	for z: float in [-0.554, 0.207]:
		b.platte(-0.88, 0.15, z, 1.398, 0.303, 0.293, 0.108, P.KOHLE)
		for j: int in 4:
			var x: float = -1.353 + 0.315 * j
			b.rohr(Vector3(x, 0.297, z - 0.155), Vector3(x, 0.297, z + 0.155), 0.108, P.ASPHALT, 6)
	b.zylinder(-0.87, 0.426, -0.173, 0.396, 0.396, 0.182, P.ASPHALT)
	b.platte(-0.932, 0.608, -0.173, 1.202, 0.281, 1.012, 0.136, P.GELB)
	b.platte(-1.223, 0.889, -0.173, 0.604, 0.317, 0.984, 0.115, P.ORANGE)
	for i: int in 3:
		b.quader(-1.374 + 0.134 * i, 1.206, -0.163, 0.058, 0.038, 0.507, P.EISEN)
	b.quader(-0.633, 0.889, 0.082, 0.579, 0.599, 0.511, P.EISEN)
	b.quader(-0.596, 0.997, 0.082, 0.532, 0.442, 0.539, P.GLAS)
	b.quader(-0.621, 1.488, 0.082, 0.676, 0.094, 0.598, P.GELB)
	b.quader(-0.789, 0.989, 0.354, 0.048, 0.472, 0.044, P.EISEN)
	b.zylinder(-0.821, 1.582, 0.113, 0.068, 0.051, 0.111, P.ORANGE)
	var fuss := Vector3(-0.542, 0.886, -0.374)
	var gelenk := Vector3(0.409, 2.023, -0.374)
	var ende := Vector3(0.899, 0.88, -0.374)
	b.balken(fuss, gelenk, 0.207, 0.202, P.GELB)
	b.balken(gelenk, ende, 0.183, 0.168, P.GELB)
	for p: Vector3 in [fuss, gelenk, ende]:
		b.rohr(p + Vector3.FORWARD * 0.119, p + Vector3.BACK * 0.119, 0.135, P.ORANGE, 8)
	b.rohr(fuss + Vector3(-0.037, 0.367, 0), gelenk + Vector3(-0.141, -0.056, 0), 0.047, P.EISEN)
	b.rohr(gelenk + Vector3(0, -0.197, 0.142), ende + Vector3(-0.091, 0.01, 0.142), 0.044, P.SILBER)
	# Offene Schaufel mit zwei Wangen und drei Zähnen.
	for z: float in [-0.603, -0.216]:
		b.prisma([
			Vector3(0.36, 0.433, z), Vector3(0.975, 0.433, z),
			Vector3(1.11, 0.727, z), Vector3(0.866, 0.945, z),
		], Vector3.BACK * 0.052, P.EISEN)
	b.quader(0.664, 0.433, -0.383, 0.621, 0.068, 0.405, P.EISEN)
	b.balken(Vector3(0.955, 0.465, -0.383), Vector3(1.056, 0.726, -0.383), 0.401, 0.094, P.EISEN)
	b.balken(Vector3(1.056, 0.726, -0.383), Vector3(0.855, 0.908, -0.383), 0.401, 0.094, P.EISEN)
	for z: float in [-0.545, -0.383, -0.221]:
		b.quader(0.319, 0.445, z, 0.141, 0.051, 0.078, P.STAHL)


static func _rohbau(b: B) -> void:
	_kran(b)
	for x: float in [0.01, 1.312]:
		for z: float in [0.44, -0.97]:
			b.quader(x, 0.271, z, 0.197, 1.412, 0.197, P.SILBER)
	b.quader(0.66, 0.271, -0.97, 1.146, 1.136, 0.171, P.KLINKER)
	b.quader(1.31, 0.271, -0.27, 0.163, 0.513, 1.246, P.KLINKER)
	b.quader(1.31, 0.784, -0.599, 0.163, 0.239, 0.585, P.ZIEGEL)
	b.quader(1.31, 1.023, -0.698, 0.163, 0.231, 0.381, P.KLINKER)
	for i: int in 4:
		b.quader(-0.96, 0.15 + i * 0.118, 0.437, 1.019, 0.109, 0.584, P.BRETTER if i % 2 == 0 else P.SAND)


static func _ausbau(b: B) -> void:
	# Die Pfeiler und die Bodenplatte des Rohbaus bleiben an ihrem Platz.
	b.quader(0.66, 0.271, -0.267, 1.469, 1.395, 1.544, P.KLINKER)
	for x: float in [0.01, 1.312]:
		for z: float in [0.44, -0.97]:
			b.quader(x, 0.271, z, 0.197, 1.412, 0.197, P.SILBER)
	b.quader(0.66, 1.666, -0.267, 1.617, 0.141, 1.683, P.ASPHALT)
	b.quader(0.66, 0.271, 0.524, 0.818, 0.918, 0.082, P.EISEN)
	for i: int in 4:
		b.quader(0.66, 0.466 + i * 0.181, 0.577, 0.694, 0.039, 0.039, P.STAHL)
	b.fensterband(Vector3(0.146, 1.28, 0.524), Vector3(1.184, 1.28, 0.524), 0.257, 3, 0.059)
	b.fensterband(Vector3(1.412, 0.993, 0.301), Vector3(1.412, 0.993, -0.845), 0.451, 3, 0.074)
	b.fensterband(Vector3(1.164, 0.993, -1.05), Vector3(0.147, 0.993, -1.05), 0.451, 3, 0.074)
	# Die letzten Dachplatten liegen auf dem Gerüst bereit.
	for i: int in 3:
		b.quader(1.22 - i * 0.354, 1.807, -0.267, 0.339, 0.097, 1.571, P.PETROL)
		b.quader(-0.756, 1.791 + 0.103 * i, -0.295, 0.339, 0.097, 1.571, P.PETROL)
	for x: float in [-0.999, -0.303]:
		for z: float in [-1.183, 0.598]:
			b.quader(x, 0.15, z, 0.147, 0.107, 0.148, P.EISEN)
			b.quader(x, 0.257, z, 0.079, 2.162, 0.079, P.GELB)
		for y: float in [2.043, 2.369]:
			if x < -0.5:
				b.quader(x, y, -0.292, 0.072, 0.077, 1.81, P.GELB)
			else:
				for z: float in [-0.978, 0.393]:
					b.quader(x, y, z, 0.072, 0.077, 0.426, P.GELB)
	b.quader(-0.199, 1.708, -0.292, 0.304, 0.085, 0.76, P.BRETTER)
	for y: float in [0.95, 1.69]:
		b.quader(-0.651, y, -0.292, 0.698, 0.101, 1.78, P.BRETTER)
	for i: int in 2:
		b.balken(Vector3(-0.999, 0.226 + i * 0.749, 0.598),
				Vector3(-0.999, 0.976 + i * 0.749, -1.183), 0.068, 0.085, P.STAHL)
	for i: int in 7:
		b.quader(-0.651, 0.341 + i * 0.252, 0.613, 0.684, 0.055, 0.061, P.GELB)
	# Zwei Kabelrollen vor dem Tor.
	for x: float in [0.439, 0.981]:
		b.zylinder(x, 0.15, 1.004, 0.255, 0.255, 0.077, P.BRETTER)
		b.zylinder(x, 0.227, 1.004, 0.193, 0.193, 0.303, P.EISEN)
		b.zylinder(x, 0.53, 1.004, 0.255, 0.255, 0.067, P.BRETTER)
		b.zylinder(x, 0.597, 1.004, 0.082, 0.082, 0.016, P.HOLZ)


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


static func umbau(b: B, see: bool) -> void:
	# Teleskopkran mit angeschlagener Schaltzelle. Das alte Werk bleibt sichtbar.
	var y: float = 0.51 if see else 0.15
	if see:
		b.platte(0, 0, 0, 3.726, 0.367, 2.507, 0.387, P.PETROL)
		b.platte(0, 0.367, 0, 3.821, 0.143, 2.611, 0.403, P.GELB)
		for s: float in [-1, 1]:
			b.gelaender(Vector3(-1.419, y, s * 1.174), Vector3(1.419, y, s * 1.174), 0.442, 5, P.KALK)
			for i: int in [-1, 0, 1]:
				b.zylinder(1.267 * i, 0.104, 1.225 * s, 0.123, 0.123, 0.374, P.EISEN)
	else:
		b.platte(0, 0, 0, 3.719, y, 2.589, 0.391, P.KIES)
		_schranke(b)
		for s: float in [-1, 1]:
			for z: float in [-0.847, 0.869]:
				b.quader(0.908 + s * 0.654, y, z, 0.268, 0.15, 0.266, P.ASPHALT)
				b.quader(0.908 + s * 0.654, y + 0.15, z, 0.153, 0.261, 0.151, P.GELB)
				b.balken(Vector3(0.908, y + 0.386, 0), Vector3(0.908 + s * 0.654, y + 0.386, z), 0.16, 0.151, P.EISEN)
	b.quader(0.908, y, -0.084, 1.072, 0.624, 1.349, P.ASPHALT)
	b.zylinder(0.908, y + 0.624, -0.084, 0.546, 0.506, 0.198, P.STAHL, 10)
	b.quader(0.908, y + 0.822, -0.084, 1.296, 0.304, 1.163, P.GELB)
	b.quader(1.408, y + 1.126, -0.147, 0.343, 0.615, 1.008, P.EISEN)
	b.quader(1.409, y + 1.302, -0.147, 0.352, 0.128, 1.033, P.GELB)
	b.quader(0.688, y + 1.126, 0.396, 0.813, 0.767, 0.542, P.ORANGE)
	b.quader(0.688, y + 1.344, 0.422, 0.832, 0.452, 0.532, P.GLAS)
	b.quader(0.852, y + 1.344, 0.696, 0.048, 0.452, 0.042, P.EISEN)
	b.quader(0.688, y + 1.893, 0.396, 0.893, 0.122, 0.628, P.GELB)
	var gelenk := Vector3(1.003, y + 1.148, -0.271)
	var spitze := Vector3(-1.063, y + 5.436, -0.271)
	b.balken(gelenk, gelenk.lerp(spitze, 0.614), 0.476, 0.487, P.GELB)
	b.balken(gelenk.lerp(spitze, 0.599), gelenk.lerp(spitze, 0.68), 0.508, 0.539, P.ORANGE)
	b.balken(gelenk.lerp(spitze, 0.676), spitze, 0.343, 0.361, P.GELB)
	b.rohr(Vector3(0.341, y + 1.07, -0.271), gelenk.lerp(spitze, 0.437), 0.089, P.SILBER)
	b.balken(gelenk.lerp(spitze, 0.854), gelenk.lerp(spitze, 0.923), 0.384, 0.389, P.KALK)
	b.balken(gelenk.lerp(spitze, 0.926), spitze, 0.384, 0.389, P.ORANGE)
	b.rohr(spitze + Vector3.BACK * 0.282, spitze + Vector3.BACK * 0.334, 0.127, P.SILBER, 8)
	b.rohr(spitze + Vector3.FORWARD * 0.282, spitze + Vector3.BACK * 0.282, 0.241, P.EISEN, 8)
	var haken := Vector3(-1.228, y + 3.125, -0.271)
	for s: float in [-1, 1]:
		b.rohr(spitze + Vector3(-0.174, 0, s * 0.149), haken, 0.031, P.EISEN, 4)
		b.rohr(haken, haken + Vector3(s * 0.439, -0.537, 0), 0.033, P.ASPHALT, 4)
	b.quader(haken.x, haken.y - 0.122, haken.z, 0.224, 0.247, 0.196, P.ROT)
	b.quader(haken.x, y + 1.797, haken.z, 1.051, 0.723, 0.789, P.KESSEL)
	b.quader(haken.x, y + 2.52, haken.z, 1.116, 0.094, 0.87, P.PETROL)
	for i: int in 4:
		b.quader(-1.541 + 0.218 * i, y + 1.895, 0.154, 0.11, 0.512, 0.117, P.SILBER)
	b.quader(-0.704, y + 2.295, -0.271, 0.081, 0.125, 0.674, P.GELB)
	b.quader(-1.169, y, -0.286, 1.226, 0.286, 1.277, P.BETON)
	for i: int in 3:
		b.quader(-1.533 + 0.332 * i, y + 0.286, -0.266, 0.134, 0.548, 1.101, P.STAHL)


static func bauplatz(b: B) -> void:
	# Holzpflöcke und Fluchtschnur lassen die eigentliche Fläche offen.
	for i: int in 4:
		var p := Vector3(1.326, 0, 1.321).rotated(Vector3.UP, i * PI * 0.5)
		var q: Vector3 = p.rotated(Vector3.UP, PI * 0.5)
		b.quader(p.x, 0, p.z, 0.164, 0.945, 0.161, P.BRETTER)
		b.quader(p.x, 0.713, p.z, 0.177, 0.142, 0.171, P.KALK)
		var mitte: Vector3 = (p + q) * 0.5 + Vector3.UP * 0.367
		b.rohr(p + Vector3.UP * 0.624, mitte, 0.042, P.GELB, 4)
		b.rohr(mitte, q + Vector3.UP * 0.624, 0.042, P.GELB, 4)
	for s: float in [-1, 1]:
		b.quader(s * 0.71, 0, -0.162, 0.176, 2.71, 0.187, P.HOLZ)
	b.quader(0, 1.178, 0, 2.136, 1.622, 0.19, P.PETROL)
	b.quader(0, 2.741, 0, 2.294, 0.163, 0.279, P.GELB)
	for s: float in [-1, 1]:
		var z: float = 0.117 * s
		b.quader(0, 1.563, z, 0.957, 0.586, 0.065, P.KALK)
		for seite: float in [-1, 1]:
			b.balken(Vector3(seite * 0.714, 2.028, z), Vector3(0, 2.547, z), 0.074, 0.167, P.KALK)
		b.quader(0, 1.553, z * 1.381, 0.263, 0.428, 0.063, P.PETROL)


static func notstrom(b: B) -> void:
	b.quader(0, 0, 0, 3.26, 0.19, 1.52, P.EISEN)
	b.quader(0, 0.19, 0, 3.12, 1.37, 1.41, P.GELB)
	b.quader(0, 1.56, 0, 3.19, 0.1, 1.48, P.SCHIEFER)
	for s: float in [-1, 1]:
		b.quader(-0.74, 0.39, s * 0.715, 1.23, 0.98, 0.048, P.KOHLE)
		for i: int in 5:
			b.quader(-0.74, 0.5 + 0.18 * i, s * 0.747, 1.12, 0.057, 0.06, P.STAHL)
		b.quader(0.61, 0.27, s * 0.714, 1.06, 1.19, 0.044, P.ORANGE)
		b.quader(0.61, 0.89, s * 0.742, 0.69, 0.39, 0.04, P.EISEN)
		b.quader(0.47, 0.96, s * 0.771, 0.24, 0.23, 0.04, P.MINT)
		for x: float in [-1.46, 1.46]:
			b.quader(x, 0.19, s * 0.71, 0.12, 1.37, 0.1, P.KALK)
	b.zylinder(-1.19, 1.66, -0.29, 0.17, 0.17, 0.89, P.KOHLE)
	b.zylinder(-1.19, 2.55, -0.29, 0.26, 0.08, 0.14, P.STAHL)
	b.zylinder(-0.34, 1.66, 0, 0.56, 0.56, 0.09, P.EISEN, 12)
	for i: int in 3:
		var v: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3)
		b.balken(Vector3.UP * 1.77 + Vector3.LEFT * 0.34, Vector3.UP * 1.77 + Vector3.LEFT * 0.34 + v * 0.49, 0.14, 0.056, P.SILBER)
	b.zylinder(-0.34, 1.76, 0, 0.14, 0.14, 0.11, P.STAHL)
	b.balken(Vector3(1.17, 1.71, -0.55), Vector3(0.63, 1.71, 0.04), 0.19, 0.07, P.GELB)
	b.quader(0.9, 1.68, 0, 0.65, 0.07, 0.16, P.GELB)
	b.balken(Vector3(1.17, 1.71, -0.04), Vector3(0.63, 1.71, 0.55), 0.19, 0.07, P.GELB)
