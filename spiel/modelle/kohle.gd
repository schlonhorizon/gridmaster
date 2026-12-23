extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")
const Landschaft := preload("res://modelle/landschaft.gd")


static func baue(b: B, plan: Bauplan, braun: bool) -> void:
	var x: float = -2.61 if braun else -2.23
	var z: float = -1.29 if braun else -0.83
	var h: float = 5.12 if braun else 4.26
	var w: float = 4.21 if braun else 3.28
	var t: float = 4.15 if braun else 3.18
	var wand: Color = P.ERDE if braun else P.STAHL
	var band: Color = P.ROTBRAUN if braun else P.SCHIEFER
	if braun:
		b.fundament(10.8, 9.2, 1.1, P.ERDE.lerp(P.BETON, 0.41))
		I.kamin(b, plan, 0.46, -3.27, 10.37, 0.6)
		I.leitung(b, [Vector3(-0.74, 3.59, -3.27), Vector3(0.46, 3.59, -3.27)], 0.42, P.ASPHALT)
		I.kuehlturm(b, plan, 3.07, -2.13, 1.03)
		I.kuehlturm(b, plan, 3.07, 2.13, 1.03)
	else:
		b.fundament(9.2, 7.3, 0.93)
		I.kamin(b, plan, 0.05, -2.56, 9.14, 0.51)
		I.leitung(b, [Vector3(-1.22, 3.06, -2.16), Vector3(0.05, 3.06, -2.16),
				Vector3(0.05, 3.06, -2.56)], 0.34, P.EISEN)
		I.kuehlturm(b, plan, 2.39, -0.57, 1.025)
	var vorn: float = z + t * 0.5
	var rechts: float = x + w * 0.5
	b.quader(x, 0.15, z, w, h, t, wand)
	b.quader(x, 0.15, z, w + 0.12, 0.59, t + 0.13, band)
	b.quader(x, h + 0.15, z, w + 0.37, 0.33, t + 0.34, band)
	b.quader(x, h + 0.48, z, w - 0.24, 0.105, t - 0.24, P.SILBER)
	for i: int in 2:
		var y: float = h - 0.78 - i * 1.79
		b.fensterband(Vector3(x - w * 0.46, y, vorn + 0.015), Vector3(rechts - 0.16, y, vorn + 0.015), 0.54, 6, 0.113)
		b.fensterband(Vector3(rechts + 0.015, y, vorn - 0.16), Vector3(rechts + 0.015, y, z - t * 0.42), 0.54, 5, 0.105)
		b.quader(x, y - 0.17, vorn + 0.031, w + 0.09, 0.13, 0.136, band)
	for i: int in 3:
		b.quader(x + (i - 1) * w * 0.42, 0.15, vorn + 0.043, 0.107, h, 0.16, P.SILBER)
	I.tor(b, x - 0.21 * w, vorn + 0.092, w * 0.29, 1.16, band)
	b.quader(-1.59, h - 1.83, vorn + 0.131, 1.13, 1, 0.29, P.EISEN)
	b.quader(-1.59, h - 0.83, vorn + 0.173, 1.29, 0.12, 0.48, P.SILBER)
	if braun:
		b.quader(x, h + 0.585, z, 3.19, 0.7, 1.76, P.SAND)
		b.dach(x, h + 1.285, z, 3.42, 0.56, 1.97, P.ROTBRAUN, P.SAND)
		b.fensterband(Vector3(x - 1.42, h + 0.8, z + 0.89), Vector3(x + 1.42, h + 0.8, z + 0.89), 0.35, 4, 0.16)
	else:
		for i: int in [-1, 1]:
			I.luefter(b, x + 0.72 * i, h + 0.585, z, 1.09)
	_lager(b, braun, h, vorn)


static func _lager(b: B, braun: bool, h: float, vorn: float) -> void:
	var z: float = 2.81 if braun else 2.31
	var seitlich: float = -3.41 if braun else -2.84
	var kohle: Color = P.BRAUNKOHLE if braun else P.KOHLE
	b.platte(-1.91 if braun else -1.43, 0.15, z, 5.76 if braun else 5.28, 0.12, 2.57 if braun else 2.29, 0.28, P.ASPHALT)
	for i: int in 3:
		var x: float = seitlich + i * (1.33 if braun else 1.17)
		var ort := Vector3(x, 0.27, z + (0.096 if i == 1 else -0.02))
		var groesse := Vector3(1.02, 1.16 - i * 0.15, 0.87)
		Landschaft.haufen(b, ort, groesse, kohle, 1.4 + i * 0.85)
		Landschaft.haufen(b, ort + Vector3(0.35, 0, 0.49), Vector3(0.73, 0.51, 0.5), kohle, 0.35 + i * 0.9)
	# Das Förderband sitzt auf einer schrägen Blechrinne.
	var anfang := Vector3(0.41, 0.94, z + 0.24)
	var ende := Vector3(-1.59, h - 1.24, vorn - 0.07)
	var quer: Vector3 = (ende - anfang).cross(Vector3.UP).normalized()
	b.quader(anfang.x, 0.27, anfang.z, 0.91, 0.69, 0.79, P.STAHL)
	b.balken(anfang, ende, 0.87, 0.29, P.ASPHALT)
	for i: int in [-1, 1]:
		var rand: Vector3 = quer * 0.37 * i + Vector3.UP * 0.16
		b.balken(anfang + rand, ende + rand, 0.107, 0.19, P.GELB)
	for i: int in range(1, 6):
		var mitte: Vector3 = anfang.lerp(ende, i / 6.0) + Vector3.UP * 0.21
		b.balken(mitte - quer * 0.28, mitte + quer * 0.28, 0.19, 0.149, kohle)


static func ausbau(b: B, plan: Bauplan, braun: bool) -> void:
	var farbe: Color = P.ERDE if braun else P.STAHL
	var rahmen: Color = P.ROTBRAUN if braun else P.SCHIEFER
	if braun:
		b.fundament(13.836, 11.297, 1.777, P.ERDE.lerp(P.BETON, 0.41))
		I.kuehlturm(b, plan, 4.231, -2.569, 1.127)
		I.kuehlturm(b, plan, 4.231, 2.343, 1.127)
		I.kuehlturm(b, plan, 0.312, -3.363, 0.899)
		I.leitung(b, [Vector3(0.312, 0.843, -2.35), Vector3(0.312, 0.843, 0.146),
				Vector3(4.231, 0.843, 0.146)], 0.239, P.STAHL)
		b.rohr(Vector3(4.231, 0.843, -1.6), Vector3(4.231, 0.843, 1.5), 0.257, P.ASPHALT)
	else:
		b.fundament(12.14, 10.11, 1.56)
		I.kuehlturm(b, plan, 3.019, 1.271, 1.382)
		# Hohes Filterhaus und drei Abscheider hinter dem Kühlturm.
		b.quader(3.873, 0.15, -3.115, 2.657, 3.041, 2.296, P.SILBER)
		b.fensterband(Vector3(5.215, 2.013, -2.117), Vector3(5.215, 2.013, -4.119), 0.664, 3, 0.132)
		b.quader(3.873, 3.191, -3.115, 2.806, 0.26, 2.407, rahmen)
		for j: int in 3:
			var mitte: float = 3.115 + j * 0.792
			b.zylinder(mitte, 3.451, -3.106, 0.317, 0.317, 1.224, P.STAHL)
			b.zylinder(mitte, 4.675, -3.106, 0.341, 0.232, 0.169, P.BETON)
	var x: float = -3.478 if braun else -2.632
	var kamin_z: float = -4.229 if braun else -3.626
	var h: float = 6.312 if braun else 5.283
	var w: float = 5.32 if braun else 4.768
	for i: int in 2:
		var k: float = x + (i - 0.5) * 2.446 if braun else -1.285 + 2.49 * i
		I.kamin(b, plan, k, kamin_z, 11.82 if braun else 10.464, 0.657)
		b.rohr(Vector3(k, 3.009, kamin_z), Vector3(minf(k, x + w * 0.427), 3.009, -0.951), 0.413, P.ASPHALT)
	# Die Kessel stehen versetzt, der höhere liegt an der Außenseite.
	for i: int in 2:
		var u: float = x + (i - 0.5) * w * 0.5
		var v: float = h - i * 0.99
		var z: float = -0.332 + i * 0.24
		var t: float = 3.616
		var vorn: float = z + t * 0.5
		b.quader(u, 0.15, z, w * 0.489, v, t, farbe)
		b.quader(u, v + 0.15, z, w * 0.497, 0.325, t + 0.192, rahmen)
		b.quader(u, v + 0.475, z, w * 0.463, 0.113, t - 0.228, P.BETON)
		if braun:
			b.quader(u, v + 0.588, z, 1.813, 0.694, 2.441, P.SAND)
			b.dach(u, v + 1.282, z, 2.029, 0.529, 2.728, P.ROTBRAUN, P.SAND)
			b.fensterband(Vector3(u - 0.813, v + 0.703, z + 1.231), Vector3(u + 0.813, v + 0.703, z + 1.231), 0.433, 3, 0.098)
		else:
			I.luefter(b, u, v + 0.588, z, 1.779)
		for j: int in 2:
			var y: float = v - 0.749 - j * 1.329
			b.fensterband(Vector3(u - w * 0.22, y, vorn + 0.015), Vector3(u + w * 0.22, y, vorn + 0.015), 0.591, 4, 0.116)
			b.fensterband(Vector3(u + w * 0.22, y, z - t * 0.5 - 0.015), Vector3(u - w * 0.22, y, z - t * 0.5 - 0.015), 0.591, 4, 0.116)
			if i == 1:
				var a: float = u + w * 0.245 + 0.012
				b.fensterband(Vector3(a, y, vorn - 0.16), Vector3(a, y, z - 1.621), 0.591, 5, 0.15)
			b.quader(u, y - 0.209, vorn + 0.022, w * 0.48, 0.145, 0.165, rahmen)
		for s: float in [-1, 1]:
			b.quader(u + s * w * 0.232, 0.15, vorn + 0.052, 0.119, v, 0.154, P.SILBER)
	I.tor(b, x - w * 0.241, 1.507, 1.342, 1.519, rahmen)
	_foerderung(b, braun, x + w * 0.258, h - 2.043)


static func _foerderung(b: B, braun: bool, ziel_x: float, h: float) -> void:
	var z: float = 3.678 if braun else 3.289
	var farbe: Color = P.BRAUNKOHLE if braun else P.KOHLE
	var start := Vector3(1.329 if braun else 0.079, 0.991, z + 0.291)
	var ende := Vector3(ziel_x, h, 1.825)
	var quer: Vector3 = (ende - start).cross(Vector3.UP).normalized()
	var links: float = -5.878 if braun else -4.911
	var breite: float = start.x - links + 0.64
	b.platte(links + breite * 0.5, 0.15, z, breite, 0.142, 2.826, 0.58, P.ASPHALT)
	b.quader(ende.x, h - 0.412, 1.841, 1.362, 0.986, 0.418, P.EISEN)
	b.quader(ende.x, h + 0.574, 1.841, 1.544, 0.144, 0.657, P.SILBER)
	b.quader(start.x, 0.292, start.z, 1.194, 0.7, 0.871, P.STAHL)
	b.balken(start, ende, 0.942, 0.298, P.ASPHALT)
	for s: float in [-1, 1]:
		var rand: Vector3 = quer * 0.414 * s + Vector3.UP * 0.174
		b.balken(start + rand, ende + rand, 0.105, 0.199, P.GELB)
	for i: int in range(1, 8):
		var ort: Vector3 = start.lerp(ende, i / 8.0) + Vector3.UP * 0.276
		b.balken(ort - quer * 0.294, ort + quer * 0.294, 0.19, 0.126, farbe)
	var anzahl: int = 5 if braun else 3
	for i: int in anzahl:
		var x: float = links + 1.131 + i * (1.263 if braun else 1.255)
		var mitte := Vector3(x, 0.292, z + 0.191 * (i % 2))
		Landschaft.haufen(b, mitte, Vector3(1.083, 1.425 - i * 0.126, 1.085), farbe, 0.59 + i)
		Landschaft.haufen(b, mitte + Vector3(0.223, 0, 0.528), Vector3(0.78, 0.738, 0.625), farbe, 0.32 + i * 0.446)
