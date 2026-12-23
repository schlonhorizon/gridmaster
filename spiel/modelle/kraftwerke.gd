extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Kernkraft := preload("res://modelle/kernkraft.gd")
const Wasser := preload("res://modelle/wasser.gd")
const Kohle := preload("res://modelle/kohle.gd")
const Gaskraft := preload("res://modelle/gaskraft.gd")
const Windpark := preload("res://modelle/windpark.gd")


static func baue(b: B, plan: Bauplan, art: String) -> void:
	match art:
		"wind_m", "wind_g", "off_g":
			Windpark.ausbau(b, plan, art)
		"wind":
			Windpark.land(b, plan)
		"off":
			Windpark.meer(b, plan)
		"solar_m", "solar_g":
			_grosses_solarfeld(b, art == "solar_g")
		"solar":
			_solarpark(b)
		"wasser_m":
			Wasser.laufwerk(b)
		"wasser_g":
			Wasser.talsperre(b)
		"wasser":
			Wasser.baue(b)
		"bat":
			_speicher(b, plan)
		"alt":
			Gaskraft.dorf(b, plan)
		"gas_m", "gas_g":
			Gaskraft.ausbau(b, plan, art == "gas_g")
		"gas":
			Gaskraft.modern(b, plan)
		"kohle", "braun":
			Kohle.baue(b, plan, art == "braun")
		"atom":
			Kernkraft.baue(b, plan)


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


static func _grosses_solarfeld(b: B, gross: bool) -> void:
	# Zwei lange Bänke mit Wartungsgasse bzw. ein gestaffeltes Feld
	# mit Betriebsgebäude, Transformator und eigener Zufahrt.
	if not gross:
		for seite: int in [-1, 1]:
			for i: int in 2:
				var x: float = (1.491 + i * 1.86) * seite
				for j: int in 4:
					_modultisch(b, Vector3(x, 0.961, (j - 1.5) * 1.732), i + j, true)
		b.quader(0, 0, 0.02, 0.907, 0.087, 6.381, P.STAHL)
		b.platte(0, 0, 3.843, 3.139, 0.15, 1.557, 0.232, P.BETON)
		for j: int in [-1, 1]:
			b.quader(j * 1.367, 0.15, 4.295, 0.086, 0.508, 0.086, P.GELB)
			var x: float = j * 0.686
			b.quader(x, 0.15, 3.765, 1.136, 1.189, 0.932, P.KALK)
			b.quader(x, 1.339, 3.765, 1.212, 0.125, 1.034, P.BLAU)
			b.quader(x, 0.366, 4.243, 0.757, 0.702, 0.089, P.EISEN)
			for i: int in 3:
				b.quader(x, 0.485 + i * 0.198, 4.298, 0.628, 0.066, 0.036, P.SILBER)
		return
	var anzahl: Array[int] = [3, 5, 6, 6, 5]
	for j: int in anzahl.size():
		var z: float = (j - 2.5) * 1.893
		for i: int in anzahl[j]:
			var x: float = (i - (anzahl[j] - 1) * 0.5) * 1.952
			_modultisch(b, Vector3(x, 1.18 - j * 0.061, z), i - j, true)
	b.quader(0, 0, 3.665, 8.127, 0.098, 0.285, P.BETON)
	b.platte(0, 0, 4.823, 6.344, 0.152, 2.26, 0.317, P.KIES)
	b.quader(-0.823, 0.152, 4.671, 3.299, 1.728, 1.427, P.KALK)
	b.dach(-0.823, 1.88, 4.671, 3.543, 0.576, 1.633, P.BLAU, P.BETON)
	b.quader(-1.779, 0.152, 5.419, 0.886, 1.27, 0.09, P.STAHL)
	b.quader(-1.779, 1.422, 5.479, 1.041, 0.132, 0.309, P.BETON)
	for j: int in 5:
		b.quader(-1.037 + j * 0.355, 0.382, 5.416, 0.174, 1.219, 0.066, P.ASPHALT)
	b.quader(1.862, 0.152, 4.617, 1.499, 1.397, 1.366, P.KESSEL)
	b.quader(1.862, 1.549, 4.617, 1.629, 0.119, 1.473, P.PETROL)
	for i: int in 3:
		b.zylinder(1.401 + i * 0.461, 1.668, 4.563, 0.162, 0.103, 0.548, P.KLINKER, 6)
	b.gelaender(Vector3(0.967, 0.152, 5.578), Vector3(2.84, 0.152, 5.578), 0.651, 3, P.GELB)


static func _modultisch(b: B, mitte: Vector3, index: int, serie: bool = false) -> void:
	var neigung: float = 0.31 if serie else 0.4
	var laengs := Vector3.FORWARD.rotated(Vector3.RIGHT, neigung)
	var hoch := Vector3.UP.rotated(Vector3.RIGHT, neigung)
	b.balken(mitte - laengs * 0.651, mitte + laengs * 0.651, 1.78, 0.09, P.STAHL)
	for i: int in ([0] if serie else [-1, 1]):
		var punkt: Vector3 = mitte + Vector3.RIGHT * i * 0.51
		b.quader(punkt.x, 0, punkt.z, 0.25, 0.17, 0.38, P.BETON)
		b.quader(punkt.x, 0.17, punkt.z, 0.178 if serie else 0.117, punkt.y - 0.18 if serie else 0.75, 0.113, P.ASPHALT)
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
