extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Wasser := preload("res://modelle/wasser.gd")
const Kohle := preload("res://modelle/kohle.gd")
const Gaskraft := preload("res://modelle/gaskraft.gd")
const Windpark := preload("res://modelle/windpark.gd")


static func baue(b: B, plan: Bauplan, art: String) -> void:
	match art:
		"wind":
			Windpark.land(b, plan)
		"off":
			_wind(b, plan, true)
		"solar":
			_solarpark(b)
		"wasser":
			Wasser.baue(b)
		"bat":
			_speicher(b, plan)
		"alt":
			Gaskraft.dorf(b, plan)
		"gas":
			Gaskraft.modern(b, plan)
		"kohle", "braun":
			Kohle.baue(b, plan, art == "braun")
		"atom":
			b.quader(0, 0, 0, 12.1, 0.15, 10.1, P.KIES)
			b.zylinder(-2.6, 0.15, 1.45, 2.3, 2.3, 3.4, P.WEISS, 18)
			b.zylinder(-2.6, 3.55, 1.45, 2.3, 1.7, 1.5, P.KALK, 18)
			b.zylinder(-2.6, 5.05, 1.45, 1.7, 0.6, 0.6, P.KALK, 18)
			b.quader(-2.2, 0.15, -2.6, 5.3, 2.7, 2.7, P.SILBER)
			b.fenster(-2.2, 1.6, -1.24, 4.6, 0.55)
			for z: float in [-2.5, 2.5]:
				turm(b, plan, 3.05, z, 1.21)


static func kamin(b: B, plan: Bauplan, x: float, z: float, h: float, r: float) -> void:
	b.zylinder(x, 0, z, r, r * 0.75, h, P.BETON, 10)
	b.zylinder(x, h * 0.82, z, r * 0.82, r * 0.81, h * 0.1, P.ROT, 10)
	plan.rauch.append(Vector3(x, h, z))


static func turm(b: B, plan: Bauplan, x: float, z: float, s: float) -> void:
	b.kuehlturm(x, 0.15, z, s)
	plan.rauch.append(Vector3(x, 0.17 + 5.7 * s, z))


static func _wind(b: B, plan: Bauplan, meer: bool) -> void:
	var s: float = 1.48 if meer else 1.0
	var rotor := B.new()
	for i: int in 3:
		var richtung := Vector3.UP.rotated(Vector3.BACK, i * TAU / 3)
		rotor.rohr(Vector3.ZERO, richtung * 2.58 * s, 0.17 * s, P.WEISS, 4)
	rotor.rohr(Vector3.FORWARD * 0.2 * s, Vector3.BACK * 0.34 * s, 0.3 * s, P.BETON)
	var netz: Mesh = rotor.netz()
	var plaetze := PackedVector2Array([Vector2(-0.8, 1.21), Vector2(0.8, -2)])
	if meer:
		plaetze = PackedVector2Array([Vector2(-3.2, 1.4), Vector2(0, -4.4), Vector2(3.2, 1.4)])
	for i: int in plaetze.size():
		var ort: Vector2 = plaetze[i]
		var h: float = 7.6 * s
		b.zylinder(ort.x, 0, ort.y, 0.33 * s, 0.16 * s, h, P.WEISS)
		if meer:
			b.zylinder(ort.x, 0, ort.y, 0.78, 0.78, 1.24, P.GELB)
		b.quader(ort.x, h - 0.32 * s, ort.y, 0.64 * s, 0.64 * s, 1.15 * s, P.SILBER)
		plan.teil("Rotor%d" % (i + 1), netz, Vector3(ort.x, h, ort.y + 0.7 * s), i * 0.84 + 0.25)


static func _solarpark(b: B) -> void:
	for j: int in [-1, 0, 1]:
		for i: int in [-1, 0, 1]:
			if i == 1 and j == 1:
				continue
			_modultisch(b, Vector3(i * 1.92, 0.96, j * 2.11), i + j)
	# Kabelkanal quer durch den Park und Abzweig am Wechselrichter.
	b.quader(0, 0, 0, 4.26, 0.09, 0.25, P.BETON)
	b.quader(1.92, 0, 0.75, 0.25, 0.11, 1.75, P.BETON)
	# Die vordere Ecke bleibt als Zufahrt zur Wechselrichterstation frei.
	b.platte(1.91, 0, 2.08, 1.78, 0.13, 1.73, 0.19, P.KIES)
	b.quader(1.92, 0.13, 1.8, 1.22, 1.08, 0.86, P.KALK)
	b.quader(1.92, 0.13, 1.8, 1.29, 0.14, 0.94, P.ASPHALT)
	b.quader(1.92, 1.21, 1.8, 1.34, 0.13, 0.98, P.BLAU)
	b.quader(1.66, 0.27, 2.245, 0.41, 0.79, 0.046, P.STAHL)
	b.quader(1.66, 0.79, 2.271, 0.15, 0.14, 0.018, P.GELB)
	for i: int in 4:
		b.quader(2.2, 0.58 + i * 0.116, 2.25, 0.35, 0.058, 0.07, P.ASPHALT)
	for i: int in [-1, 1]:
		b.quader(1.91 + i * 0.64, 0.13, 2.55, 0.105, 0.47, 0.105, P.GELB)
		b.quader(1.91 + i * 0.64, 0.48, 2.55, 0.112, 0.06, 0.112, P.EISEN)


static func _modultisch(b: B, mitte: Vector3, index: int) -> void:
	var laengs := Vector3.FORWARD.rotated(Vector3.RIGHT, 0.4)
	var hoch := Vector3.UP.rotated(Vector3.RIGHT, 0.4)
	b.balken(mitte - laengs * 0.651, mitte + laengs * 0.651, 1.78, 0.09, P.STAHL)
	for i: int in [-1, 1]:
		var punkt: Vector3 = mitte + Vector3.RIGHT * i * 0.51
		b.quader(punkt.x, 0, punkt.z, 0.25, 0.17, 0.38, P.BETON)
		b.quader(punkt.x, 0.17, punkt.z, 0.117, 0.75, 0.113, P.ASPHALT)
		b.balken(punkt - Vector3.UP * 0.66, punkt + laengs * 0.51, 0.065, 0.07, P.STAHL)
		b.balken(punkt - Vector3.UP * 0.54, punkt - laengs * 0.59, 0.065, 0.07, P.STAHL)
	for i: int in 4:
		for j: int in 2:
			var mitte_zelle: Vector3 = mitte + hoch * 0.053 + laengs * (j - 0.5) * 0.623
			mitte_zelle.x += (i - 1.5) * 0.431
			var farbe: Color = P.MODUL.lerp(P.BLAU, 0.057 * posmod(i + j + index, 4))
			var u := Vector3.RIGHT * 0.207
			var v: Vector3 = laengs * 0.303
			b.flaeche(mitte_zelle - u - v, mitte_zelle + u - v, mitte_zelle + u + v, mitte_zelle - u + v, farbe)


static func _speicher(b: B, plan: Bauplan) -> void:
	b.fundament(5.62, 4.52, 0.56)
	# Die dunklen Rahmen bleiben sichtbar, auch wenn ein Segment aus ist.
	var lampe := B.new()
	lampe.quader(0, 0.97, 1.53, 0.86, 0.49, 0.055, P.MINT)
	lampe.quader(0, 2.101, -0.22, 0.82, 0.05, 1.85, P.MINT)
	var anzeige: Mesh = lampe.netz()
	b.quader(0, 0.15, -1.924, 4.25, 0.23, 0.25, P.ASPHALT)
	for i: int in 4:
		var pfosten: float = (i - 1.5) * 1.632
		b.quader(pfosten, 0.15, 1.755, 0.085, 0.42, 0.085, P.GELB)
		b.quader(pfosten, 0.47, 1.755, 0.096, 0.053, 0.096, P.ASPHALT)
	for i: int in 3:
		var x: float = (i - 1) * 1.722
		b.quader(x, 0.15, -0.15, 1.54, 0.19, 3.34, P.ASPHALT)
		b.platte(x, 0.34, -0.15, 1.48, 1.42, 3.2, 0.109, P.WEISS)
		b.platte(x, 1.76, -0.15, 1.546, 0.23, 3.29, 0.147, P.PETROL)
		b.quader(x, 1.99, -0.22, 1.071, 0.114, 2.12, P.EISEN)
		b.quader(x, 1.99, -1.351, 0.46, 0.095, 0.19, P.EISEN)
		b.quader(x, 0.85, 1.45, 1.077, 0.738, 0.118, P.EISEN)
		for j: int in 3:
			b.quader(x, 0.449 + j * 0.12, 1.468, 0.96, 0.066, 0.085, P.STAHL)
		for j: int in 7:
			b.quader(x, 0.41, -1.36 + j * 0.4, 1.534, 1.19, 0.12, P.SILBER)
		# Ein eingeprägter Blitz bleibt beim Abschalten im dunklen Feld.
		var blitz := Vector3(x, 2.158, -0.22)
		var a: Vector3 = blitz + Vector3(0.13, 0, -0.66)
		var c: Vector3 = blitz + Vector3(-0.25, 0, 0.07)
		var d: Vector3 = blitz + Vector3(-0.069, 0, 0.07)
		var e: Vector3 = blitz + Vector3(-0.13, 0, 0.66)
		var f: Vector3 = blitz + Vector3(0.25, 0, -0.07)
		var g: Vector3 = blitz + Vector3(0.069, 0, -0.07)
		b.dreieck(a, c, g, P.PETROL)
		b.flaeche(c, d, f, g, P.PETROL)
		b.dreieck(d, e, f, P.PETROL)
		plan.teil("Ladung%d" % (i + 1), anzeige, Vector3(x, 0, 0))
