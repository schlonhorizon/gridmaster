extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")


static func land(b: B, plan: Bauplan) -> void:
	var rotor: Mesh = _rotor(1.0)
	var plaetze := PackedVector2Array([Vector2(-0.88, 1.03), Vector2(0.88, -2.13)])
	for i: int in plaetze.size():
		var ort: Vector2 = plaetze[i]
		var x: float = ort.x
		var z: float = ort.y
		b.zylinder(x, 0, z, 0.94, 0.82, 0.14, P.KIES, 10)
		b.zylinder(x, 0.14, z, 0.63, 0.5, 0.19, P.BETON, 10)
		b.zylinder(x, 0.33, z, 0.4, 0.35, 0.86, P.PETROL, 10)
		b.zylinder(x, 1.19, z, 0.35, 0.32, 0.65, P.KESSEL, 10)
		b.quader(x, 0.33, z + 0.38, 0.26, 0.68, 0.11, P.SCHIEFER)
		b.quader(x, 0.77, z + 0.44, 0.105, 0.105, 0.025, P.GELB)
		b.quader(x, 0.14, z + 0.61, 0.43, 0.17, 0.33, P.ASPHALT)
		b.quader(x, 0.04, z + 0.89, 0.5, 0.12, 0.27, P.BETON)
		_turbine(b, plan, rotor, i, ort, 8.15, 1.84, 1.0, [0.23, 0.86][i])
	# Ein Schotterweg verbindet die beiden Fundamente mit dem Schalthaus.
	b.balken(Vector3(-0.86, 0.041, 1.03), Vector3(0.88, 0.041, -2.13), 0.67, 0.082, P.KIES)
	b.balken(Vector3(-0.9, 0.034, 1.6), Vector3(1.67, 0.034, 1.37), 0.61, 0.068, P.KIES)
	b.balken(Vector3(0.25, 0.036, -0.93), Vector3(0.95, 0.036, -1.12), 0.52, 0.072, P.KIES)
	b.platte(1.66, 0, 0.92, 1.74, 0.12, 1.6, 0.2, P.BETON)
	b.quader(1.66, 0.12, 0.68, 1.33, 0.82, 0.9, P.KALK)
	b.quader(1.66, 0.94, 0.68, 1.47, 0.13, 1.04, P.PETROL)
	b.quader(1.96, 0.12, 1.14, 0.38, 0.66, 0.055, P.EISEN)
	for i: int in 3:
		b.quader(1.4, 0.43 + 0.12 * i, 1.15, 0.43, 0.055, 0.06, P.STAHL)
	for i: int in 4:
		b.zylinder(1.42 + i * 0.48, 0, -0.11, 0.31, 0.17, 0.33 - i * 0.04, P.LAUB if i % 2 == 0 else P.NADEL, 6)


static func meer(b: B, plan: Bauplan) -> void:
	var s: float = 1.38
	var rotor: Mesh = _rotor(s)
	# Die zwei vorderen Kreise teilen sich eine Ebene und haben auch bei
	# gegenüberstehenden Blattspitzen noch über eine halbe Einheit Abstand.
	var plaetze := PackedVector2Array([Vector2(-3.86, 1.34), Vector2(-3.04, -4.85), Vector2(3.86, 1.34)])
	for i: int in plaetze.size():
		var ort: Vector2 = plaetze[i]
		var x: float = ort.x
		var z: float = ort.y
		b.zylinder(x, 0, z, 0.81, 0.74, 1.59, P.GELB, 10)
		b.zylinder(x, 0, z, 0.85, 0.84, 0.26, P.EISEN, 10)
		b.zylinder(x, 1.59, z, 1.089, 1.089, 0.18, P.ASPHALT, 10)
		b.zylinder(x, 1.77, z, 0.61, 0.49, 0.67, P.GELB, 10)
		b.quader(x, 1.77, z + 0.56, 0.34, 0.61, 0.11, P.EISEN)
		for j: int in [-1, 1]:
			b.quader(x + j * 0.21, 0.07, z + 0.879, 0.074, 1.67, 0.081, P.EISEN)
		for j: int in 5:
			b.quader(x, 0.22 + 0.27 * j, z + 0.879, 0.44, 0.064, 0.069, P.STAHL)
		for j: int in range(1, 7):
			var a: Vector3 = Vector3.BACK.rotated(Vector3.UP, j * PI * 0.25)
			var c: Vector3 = Vector3.BACK.rotated(Vector3.UP, (j + 1) * PI * 0.25)
			var oben := Vector3(x, 2.21, z)
			b.quader(x + a.x, 1.77, z + a.z, 0.06, 0.45, 0.06, P.GELB)
			b.rohr(oben + a, oben + c, 0.057, P.GELB, 3, false)
		b.quader(x - 0.707, 1.77, z + 0.707, 0.06, 0.45, 0.06, P.GELB)
		_turbine(b, plan, rotor, i, ort, 11.84, 2.44, s, [0.26, 0.92, 0.68][i])


static func ausbau(b: B, plan: Bauplan, art: String) -> void:
	var see: bool = art == "off_g"
	var s: float = 1.32 if see else (0.933 if art == "wind_m" else 1.015)
	var rotor: Mesh = _rotor(s, true)
	var plaetze: PackedVector2Array
	# Rotoren in derselben Ebene haben auch bei horizontalen Blättern Platz.
	if see:
		plaetze = [Vector2(-5.93, -3.1), Vector2(0, -6.79), Vector2(5.93, -3.1),
				Vector2(-3.93, 2.67), Vector2(3.93, 2.67)]
		_plattform(b)
	elif art == "wind_m":
		plaetze = [Vector2(-2.482, 0.514), Vector2(-1.84, -2.98), Vector2(2.482, 0.514)]
		_schalthof(b, 3.12, false)
	else:
		plaetze = [Vector2(-3.911, -1.617), Vector2(0, -4.13), Vector2(3.911, -1.617),
				Vector2(-2.714, 2.47), Vector2(2.714, 2.47)]
		_schalthof(b, 4.12, true)
	for i: int in plaetze.size():
		var ort: Vector2 = plaetze[i]
		var x: float = ort.x
		var z: float = ort.y
		var h: float = 11.96 if see else (8.78 if art == "wind_m" else 9.83)
		h += 0.47 if i == 1 else 0.0
		if see:
			b.zylinder(x, 0, z, 0.79, 0.71, 1.62, P.GELB, 8)
			b.zylinder(x, 1.62, z, 1.109, 1.109, 0.193, P.EISEN, 8)
			b.zylinder(x, 1.813, z, 0.73, 0.54, 0.619, P.GELB, 8)
			b.quader(x, 1.813, z + 0.653, 0.337, 0.539, 0.12, P.ASPHALT)
			for j: int in [-1, 1]:
				b.quader(x + j * 0.215, 0.081, z + 0.802, 0.065, 1.661, 0.083, P.EISEN)
			for j: int in 4:
				b.quader(x, 0.237 + 0.327 * j, z + 0.802, 0.428, 0.075, 0.067, P.STAHL)
		else:
			var mitte: Vector3 = Vector3(0, 0.032, 2.59 if art == "wind_m" else 3.49)
			var fuss := Vector3(x, 0.032, z)
			var hoehe: float = 0.064 + i * 0.006
			mitte.y = hoehe * 0.5
			fuss.y = hoehe * 0.5
			b.balken(mitte, fuss, 0.486, hoehe, P.KIES)
			b.zylinder(x, 0, z, 0.862, 0.785, 0.149, P.KIES, 8)
			b.zylinder(x, 0.149, z, 0.554, 0.489, 0.249, P.BETON, 8)
			b.zylinder(x, 0.398, z, 0.431, 0.34, 1.256, P.PETROL, 8)
			b.quader(x, 0.398, z + 0.389, 0.259, 0.729, 0.087, P.EISEN)
			b.quader(x, 0.857, z + 0.437, 0.116, 0.118, 0.02, P.GELB)
		var y: float = 2.432 if see else 1.654
		b.rund(Vector3(x, y, z), Vector3(x, h, z), 0.327 * s, 0.176 * s, P.WEISS, 8, false)
		b.zylinder(x, h - 1.45 * s, z, 0.22 * s, 0.212 * s, 0.246 * s, P.ROT, 8)
		if not see and art == "wind_g":
			b.zylinder(x, h - 1.906 * s, z, 0.235 * s, 0.226 * s, 0.203 * s, P.ROT, 8)
		b.platte(x, h - 0.306 * s, z - 0.107 * s, 0.709 * s, 0.612 * s, 1.414 * s, 0.115 * s, P.WEISS)
		b.quader(x, h - 0.264 * s, z - 0.544 * s, 0.725 * s, 0.19 * s, 0.267 * s, P.ROT)
		b.quader(x, h + 0.306 * s, z - 0.215 * s, 0.517 * s, 0.093 * s, 0.937 * s, P.SILBER)
		var winkel: float = [0.19, 0.92, 0.74, 1.39, 0.24][i]
		plan.teil("Rotor%d" % (i + 1), rotor, Vector3(x, h, z + 0.79 * s), winkel)


static func _schalthof(b: B, z: float, gross: bool) -> void:
	var x: float = -0.622 if gross else 0.0
	b.platte(0, 0, z, 4.01 if gross else 2.85, 0.143, 1.83, 0.247, P.BETON)
	b.quader(x, 0.143, z, 1.931, 1.319, 1.176, P.KALK)
	if gross:
		b.dach(x, 1.462, z, 2.15, 0.512, 1.38, P.PETROL, P.KALK)
		b.quader(1.238, 0.143, z, 1.153, 0.904, 1.228, P.KESSEL)
		b.quader(1.238, 1.047, z, 1.217, 0.123, 1.279, P.PETROL)
		for j: int in 3:
			b.zylinder(0.887 + j * 0.352, 1.17, z, 0.125, 0.091, 0.452, P.KLINKER, 5)
	else:
		b.quader(x, 1.462, z, 2.139, 0.204, 1.389, P.BLAU)
	b.quader(x + 0.408, 0.143, z + 0.61, 0.576, 0.969, 0.079, P.ASPHALT)
	for i: int in 3:
		b.quader(x - 0.384, 0.736 + 0.15 * i, z + 0.599, 0.633, 0.081, 0.049, P.STAHL)


static func _plattform(b: B, z: float = 5.784) -> void:
	for x: float in [-1.537, 1.537]:
		for t: float in [z - 1.133, z + 1.133]:
			b.zylinder(x, 0, t, 0.267, 0.267, 1.872, P.GELB, 6)
	b.platte(0, 1.872, z, 4.244, 0.316, 3.386, 0.35, P.EISEN)
	b.platte(0, 2.188, z, 4.287, 0.142, 3.411, 0.37, P.GELB)
	b.quader(0, 2.33, z, 3.272, 1.46, 2.205, P.KALK)
	b.quader(0, 3.79, z, 3.431, 0.224, 2.346, P.BLAU)
	b.quader(0, 3.047, z + 1.118, 2.83, 0.449, 0.047, P.MODUL)
	b.quader(-0.541, 4.014, z, 1.495, 0.543, 1.484, P.SILBER)
	b.quader(1.086, 4.014, z, 0.117, 1.244, 0.119, P.ROT)


static func _turbine(b: B, plan: Bauplan, rotor: Mesh, i: int, ort: Vector2, h: float, y: float, s: float, winkel: float) -> void:
	var x: float = ort.x
	var z: float = ort.y
	b.zylinder(x, y, z, 0.32 * s, 0.16 * s, h - y, P.WEISS, 10)
	b.zylinder(x, h - 1.36 * s, z, 0.21 * s, 0.202 * s, 0.22 * s, P.ROT, 10)
	b.zylinder(x, h - 0.52 * s, z, 0.26 * s, 0.28 * s, 0.28 * s, P.STAHL, 10)
	b.platte(x, h - 0.29 * s, z - 0.12 * s, 0.66 * s, 0.56 * s, 1.46 * s, 0.13 * s, P.WEISS)
	b.platte(x, h + 0.27 * s, z - 0.15 * s, 0.56 * s, 0.06 * s, 1.18 * s, 0.12 * s, P.SILBER)
	b.quader(x, h - 0.23 * s, z - 0.57 * s, 0.68 * s, 0.13 * s, 0.31 * s, P.ROT)
	for j: int in 3:
		b.quader(x, h + 0.045 * s, z - (0.51 - j * 0.12) * s, 0.675 * s, 0.15 * s, 0.065 * s, P.STAHL)
	b.zylinder(x, h + 0.33 * s, z - 0.53 * s, 0.08 * s, 0.067 * s, 0.14 * s, P.ROT)
	plan.teil("Rotor%d" % (i + 1), rotor, Vector3(x, h, z + 0.78 * s), winkel)


static func _rotor(s: float, serie: bool = false) -> Mesh:
	var b := B.new()
	var achse: Vector3 = Vector3.BACK * s
	var ecken: int = 7 if serie else 10
	b.rohr(achse * -0.29, achse * 0.13, 0.29 * s, P.SILBER, ecken, not serie)
	b.rund(achse * 0.13, achse * 0.36, 0.29 * s, 0.18 * s, P.WEISS, ecken, not serie)
	b.rund(achse * 0.36, achse * 0.43, 0.18 * s, 0.07 * s, P.WEISS, ecken, true)
	for i: int in 3:
		var winkel: float = i * TAU / 3.0
		var richtung: Vector3 = Vector3.UP.rotated(Vector3.BACK, winkel) * s
		var quer: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, winkel) * s
		b.rohr(richtung * 0.21, richtung * 0.53, 0.14 * s, P.WEISS, 5 if serie else 7, not serie)
		# Abstand, Breite, Versatz zur Hinterkante, Verwindung in Grad.
		var profile: Array[Vector4] = [
			Vector4(0.42, 0.23, 0, 32), Vector4(0.79, 0.46, 0.075, 19),
			Vector4(1.96, 0.29, 0.028, 8), Vector4(2.2, 0.245, 0.012, 5),
			Vector4(2.42, 0.19, -0.01, 3), Vector4(2.57, 0.085, -0.033, 0),
		]
		var alt := PackedVector3Array()
		for j: int in profile.size():
			var p: Vector4 = profile[j]
			var mitte: Vector3 = richtung * p.x + quer * p.z
			var fluegel: Vector3 = quer.rotated(richtung.normalized(), deg_to_rad(p.w)) * p.y
			var dicke: Vector3 = achse * p.y
			var neu := PackedVector3Array([mitte - fluegel * 0.5, mitte - dicke * 0.19,
				mitte + fluegel * 0.5, mitte + dicke * 0.06])
			if j > 0:
				var farbe: Color = P.ROT if j == 3 or j == 5 else P.WEISS
				for k: int in 4:
					var f: int = (k + 1) % 4
					b.dreieck(alt[k], neu[k], neu[f], farbe)
					b.dreieck(alt[k], neu[f], alt[f], farbe)
			alt = neu
		b.flaeche(alt[3], alt[2], alt[1], alt[0], P.ROT)
	return b.netz()


static func zelle(b: B, plan: Bauplan, art: String) -> void:
	if art in ["seeplattform", "parkanschluss"]:
		var hof := B.new()
		if art == "seeplattform":
			_plattform(hof, 0)
			for i: int in 3:
				hof.zylinder(-1.04 + i * 0.48, 4.557, 0, 0.14, 0.1, 0.52, P.KLINKER, 6)
			b.einsetzen(hof, Vector3.ZERO, 0, 0.88)
		else:
			_schalthof(b, 0, true)
		return
	var see: bool = art.begins_with("seerad")
	var s: float = 0.80 if art.ends_with("_g") else (0.72 if see or art.ends_with("_m") else 0.62)
	if see:
		b.zylinder(0, 0, 0, 0.53, 0.43, 1.27, P.GELB)
		b.zylinder(0, 1.27, 0, 0.76, 0.76, 0.14, P.EISEN)
		b.zylinder(0, 1.41, 0, 0.36, 0.3, 0.39, P.GELB)
		for x: float in [-0.14, 0.14]:
			b.quader(x, 0.08, 0.56, 0.05, 1.2, 0.06, P.EISEN)
		for i: int in 5:
			b.quader(0, 0.15 + i * 0.24, 0.56, 0.29, 0.04, 0.05, P.SILBER)
	else:
		b.quader(0, 0, 1.34, 0.43, 0.08, 1.62, P.KIES)
		b.zylinder(0, 0, 0, 0.75, 0.63, 0.13, P.KIES)
		b.zylinder(0, 0.13, 0, 0.48, 0.39, 0.16, P.BETON)
		b.zylinder(0, 0.29, 0, 0.32, 0.25, 0.76, P.PETROL)
		b.quader(0, 0.29, 0.29, 0.19, 0.52, 0.09, P.EISEN)
	var y: float = 1.8 if see else 1.05
	var ringe: int = 2 if art.ends_with("_g") else (1 if art.ends_with("_m") else 0)
	for i: int in ringe:
		b.zylinder(0, y + (4.52 - i * 0.63) * s, 0, 0.26 * s, 0.255 * s, 0.29 * s, P.ROT)
	_turbine(b, plan, _rotor(s, true), 0, Vector2.ZERO, y + 6.7 * s, y, s, 0.38)


# Spitze nach ±Z. Die Knicke der Sechseckkante liegen genau auf Reihengrenzen.
static func solar(b: B, art: String, boden: Callable) -> void:
	var stufe: int = art.right(1).to_int()
	var anzahl: int = stufe + 1
	var schritt: float = 1.25 / anzahl
	for i: int in 4 * anzahl:
		var z: float = i * schritt - 2.5
		var hinten: float = minf(1.25, 2.5 - absf(z)) * sqrt(3.0)
		var vorn: float = minf(1.25, 2.5 - absf(z + schritt)) * sqrt(3.0)
		var spalten: int = ceili(maxf(hinten, vorn) * 2)
		for j: int in spalten:
			var a: float = 2.0 * j / spalten - 1
			var c: float = 2.0 * (j + 1) / spalten - 1
			var x: float = (a + c) * (hinten + vorn) * 0.25
			var mitte: float = z + schritt * 0.5
			var y: float = boden.call(x, mitte) if boden.is_valid() else 0.0
			b.quader(x, y, mitte, 0.065, 0.29, 0.07, P.STAHL)
			var ecken := PackedVector3Array()
			for t: float in [0.035, 0.94]:
				var r: float = lerpf(hinten, vorn, t)
				for u: float in [a, c]:
					var p := Vector3(r * u, 0.32 + (0.5 - t) * schritt * 0.36, z + schritt * t)
					if boden.is_valid():
						p.y += float(boden.call(p.x, p.z))
					ecken.append(p)
			var glas: Color = P.MODUL.lerp(P.BLAU, 0.38 + 0.12 * ((i + j) % 2 + 3 - stufe))
			b.dreieck(ecken[0], ecken[2], ecken[3], glas)
			b.dreieck(ecken[0], ecken[3], ecken[1], glas)
			var versatz := Vector3.UP * 0.006
			b.flaeche(ecken[0] + versatz, ecken[0].lerp(ecken[2], 0.08) + versatz,
					ecken[1].lerp(ecken[3], 0.08) + versatz, ecken[1] + versatz, P.SILBER)
			b.flaeche(ecken[2], ecken[2] + Vector3.DOWN * 0.035, ecken[3] + Vector3.DOWN * 0.035, ecken[3], P.STAHL)
