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


static func _rotor(s: float) -> Mesh:
	var b := B.new()
	var achse: Vector3 = Vector3.BACK * s
	b.rohr(achse * -0.29, achse * 0.13, 0.29 * s, P.SILBER, 10)
	b.rund(achse * 0.13, achse * 0.36, 0.29 * s, 0.18 * s, P.WEISS, 10, true)
	b.rund(achse * 0.36, achse * 0.43, 0.18 * s, 0.07 * s, P.WEISS, 10, true)
	for i: int in 3:
		var winkel: float = i * TAU / 3.0
		var richtung: Vector3 = Vector3.UP.rotated(Vector3.BACK, winkel) * s
		var quer: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, winkel) * s
		b.rohr(richtung * 0.21, richtung * 0.53, 0.14 * s, P.WEISS, 7)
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
