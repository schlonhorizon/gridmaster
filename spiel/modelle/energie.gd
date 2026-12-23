extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const I := preload("res://modelle/industrie.gd")
const Bauplan := preload("res://modelle/bauplan.gd")


static func biogas(b: B, plan: Bauplan, mittel: bool) -> void:
	# Ein Biogashof mit aufgesetzten Membranspeichern und offenem Fahrsilo.
	var haus: float = -1.789 if mittel else -1.341
	var hinten: float = -1.359 if mittel else -0.653
	var vorne: float = 1.883 if mittel else 1.401
	b.fundament(7.218 if mittel else 5.674, 6.04 if mittel else 4.494, 0.857)
	if mittel:
		_fermenter(b, -1.669, hinten, 1.443, 2.384)
		_fermenter(b, 1.548, hinten, 1.41, 1.648)
		I.leitung(b, [Vector3(-0.533, 1.39, hinten), Vector3(0.471, 1.39, hinten)], 0.162, P.PETROL)
		I.leitung(b, [Vector3(-1.113, 1.372, -0.187), Vector3(-1.113, 1.372, 1.472)], 0.119, P.GELB)
	else:
		_fermenter(b, 1.058, hinten, 1.357, 1.521)
		I.leitung(b, [Vector3(-0.221, 1.307, hinten), Vector3(-1.506, 1.307, hinten),
				Vector3(-1.506, 1.307, vorne)], 0.113, P.GELB)
	var z: float = vorne - (0.453 if mittel else 0.361)
	var kamin: float = haus - (1.052 if mittel else 0.563)
	I.kamin(b, plan, kamin, z - 0.834, 3.775 if mittel else 3.181, 0.231, P.ASPHALT, P.SILBER)
	var w: float = 2.67 if mittel else 2.124
	b.quader(haus, 0.15, z, w, 1.423, 1.52, P.PUTZ)
	b.quader(haus, 0.15, z, w + 0.047, 0.197, 1.583, P.KLINKER)
	b.dach(haus, 1.573, z, w + 0.18, 0.687, 1.703, P.ZIEGEL, P.SAND)
	b.quader(haus, 2.217, z, w + 0.219, 0.093, 0.132, P.ROTBRAUN)
	I.tor(b, haus - w * 0.192, z + 0.797, w * 0.397, 1.144, P.PETROL)
	b.fensterband(Vector3(haus + w * 0.106, 0.755, z + 0.773),
			Vector3(haus + w * 0.429, 0.755, z + 0.773), 0.593, 2, 0.061)
	b.fensterband(Vector3(haus + w * 0.5 + 0.012, 0.718, z + 0.621),
			Vector3(haus + w * 0.5 + 0.012, 0.718, z - 0.668), 0.623, 3, 0.082)
	var silo: float = 1.711 if mittel else 1.112
	var t: float = 2.023 if mittel else 1.086
	var wiese: float = 2.481 if mittel else 1.952
	b.quader(silo, 0.15, vorne, wiese, 0.273, t, P.STEIN)
	for s: float in [-1, 1]:
		b.quader(silo + s * (wiese - 0.141) * 0.5, 0.15, vorne, 0.173, 0.861, t, P.BETON)
	b.quader(silo, 0.15, vorne - t * 0.47, wiese - 0.229, 0.808, 0.156, P.BETON)
	b.walmdach(silo, 0.423, vorne, wiese - 0.257, 0.552, t - 0.111, wiese * 0.516, P.MOOS)
	# Strohballen und Behälter hinter dem Motorenhaus.
	if mittel:
		for i: int in 3:
			var spur: float = silo + (i - 1) * 0.494
			b.balken(Vector3(spur, 0.981, vorne), Vector3(spur, 0.438, vorne + (t - 0.111) * 0.493),
					0.083, 0.061, P.LIND)
		for i: int in 2:
			b.zylinder(-0.012, 0.15, 0.627 + 0.861 * i, 0.341, 0.341, 0.771, P.BRETTER)
			for j: int in 2:
				b.zylinder(-0.012, 0.302 + 0.414 * j, 0.627 + 0.861 * i, 0.352, 0.352, 0.079, P.SAND)
	else:
		b.zylinder(-1.463, 0.15, -1.061, 0.858, 0.858, 0.741, P.SILBER, 12)
		b.zylinder(-1.463, 0.891, -1.061, 0.894, 0.857, 0.161, P.PETROL, 12)
		b.kuppel(-1.463, 1.052, -1.061, 0.839, 0.187, P.KESSEL, 12, 3)


static func _fermenter(b: B, x: float, z: float, r: float, h: float) -> void:
	b.zylinder(x, 0.15, z, r * 1.055, r * 1.055, 0.217, P.ASPHALT, 16)
	b.zylinder(x, 0.367, z, r, r, h - 0.367, P.BETON, 16)
	for y: float in [0.603, h - 0.127]:
		b.zylinder(x, y, z, r * 1.026, r * 1.026, 0.128, P.NADEL, 16)
	b.kuppel(x, h, z, r, r * 0.724, P.LAUB, 16, 5)
	b.zylinder(x, h + r * 0.705, z, r * 0.131, r * 0.109, 0.074, P.PETROL, 8)
	for s: float in [-1, 1]:
		b.quader(x + 0.181 * s, 0.15, z + r, 0.049, h - 0.019, 0.086, P.STAHL)
	for i: int in 6:
		b.quader(x, 0.328 + (h - 0.364) * i / 5, z + r + 0.031, 0.376, 0.047, 0.082, P.GELB)


static func erdwaerme(b: B, plan: Bauplan, gross: bool) -> void:
	# Die kalte Rückführung (blau) und der heiße Vorlauf enden in zwei Bohrköpfen.
	var breite: float = 9.935 if gross else 7.758
	var tiefe: float = 8.145 if gross else 6.27
	var x: float = -2.937 if gross else -2.226
	var hinten: float = -2.105 if gross else -1.68
	var vorn: float = 2.746 if gross else 2.077
	var h: float = 3.667 if gross else 2.713
	var w: float = 3.262 if gross else 2.687
	b.fundament(breite, tiefe, 1.073)
	b.quader(x, 0.15, -0.371, w, h, tiefe * 0.593, P.WEISS)
	b.quader(x, 0.15, -0.371, w + 0.187, 0.445, tiefe * 0.593 + 0.096, P.ASPHALT)
	b.quader(x, h + 0.15, -0.371, w + 0.158, 0.238, tiefe * 0.593 + 0.148, P.PETROL)
	b.quader(x, h + 0.388, -0.371, w - 0.178, 0.118, tiefe * 0.593 - 0.139, P.SILBER)
	var tor: float = tiefe * 0.2965 - 0.366
	I.tor(b, x, tor + 0.062, 1.378, 1.395, P.KESSEL)
	if gross:
		b.quader(x, h - 1.111, tor + 0.047, w + 0.048, 0.158, 0.167, P.PETROL)
		b.quader(x + 1.219, 1.182, tor + 0.06, 0.449, 0.702, 0.174, P.STAHL)
		b.quader(x + 1.219, 1.556, tor + 0.161, 0.272, 0.176, 0.04, P.GELB)
		b.gelaender(Vector3(4.427, 0.15, -2.803), Vector3(4.427, 0.15, 2.396), 0.618, 6, P.GELB)
	for s: float in [-1, 1]:
		b.quader(x + s * 0.621, 0.15, tor + 0.503, 0.11, 0.03, 0.924, P.KALK)
	b.fensterband(Vector3(x - w * 0.456, h - 0.831, tor + 0.011),
			Vector3(x + w * 0.456, h - 0.831, tor + 0.011), 0.644, 4, 0.093)
	for s: float in [-1, 1]:
		var rand: float = x + s * (w * 0.5 + 0.016)
		b.fensterband(Vector3(rand, h - 0.831, -0.371 + tiefe * 0.266 * s),
				Vector3(rand, h - 0.831, -0.371 - tiefe * 0.266 * s), 0.644, 6, 0.107)
		I.luefter(b, x, h + 0.506, -0.371 + s * tiefe * 0.135, 1.425 if gross else 1.233)
	# Flache Kühlerreihe oder zusätzliche Erdwärmetauscher.
	var n: int = 3 if gross else 1
	for j: int in n:
		var u: float = (0.014 + j * 1.757) if gross else 1.516
		var r: float = 0.793 if gross else 1.124
		var k: float = 3.217 if gross else 2.832
		b.zylinder(u, 0.15, hinten, r, r, 0.399, P.EISEN, 10)
		b.zylinder(u, 0.549, hinten, r * 0.881, r * 0.881, k - 0.549, P.SILBER, 10)
		b.zylinder(u, k * 0.677, hinten, r * 0.901, r * 0.901, 0.346, P.PETROL, 10)
		b.zylinder(u, k, hinten, r * 0.936, r * 0.673, 0.329, P.WEISS, 10)
		b.zylinder(u, k + 0.329, hinten, r * 0.424, r * 0.424, 0.368, P.STAHL, 10)
		b.zylinder(u, k + 0.697, hinten, r * 0.357, r * 0.357, 0.012, P.EISEN, 10)
		plan.rauch.append(Vector3(u, k + 0.723, hinten))
	var abstand: float = 2.329 if gross else 1.94
	for i: int in 2:
		var weg: float = 0.067 + i * abstand
		var kalt: bool = i == 1
		var farbe: Color = P.BLAU if kalt else P.ORANGE
		var y: float = 1.552 if kalt else 1.012
		var rueck: float = (0.689 - 1.113 * i) if gross else (0.576 - 0.917 * i)
		b.platte(weg, 0.15, vorn, 1.613, 0.19, 1.498, 0.296, P.STAHL)
		b.zylinder(weg, 0.34, vorn, 0.503, 0.367, 0.357, P.EISEN)
		b.zylinder(weg, 0.697, vorn, 0.28, 0.28, y - 0.441, farbe)
		b.zylinder(weg, y + 0.256, vorn, 0.439, 0.439, 0.159, P.SILBER)
		b.zylinder(weg, y + 0.415, vorn, 0.106, 0.106, 0.23, P.ASPHALT)
		b.zylinder(weg, y + 0.645, vorn, 0.293, 0.293, 0.091, farbe)
		var anzeige := Vector3(weg, y + 0.329, vorn + 0.41)
		b.rohr(anzeige + Vector3.FORWARD * 0.08, anzeige + Vector3.BACK * 0.082, 0.197, P.ASPHALT, 8)
		b.rohr(anzeige + Vector3.BACK * 0.082, anzeige + Vector3.BACK * 0.104, 0.143, P.KALK, 8)
		b.balken(anzeige + Vector3(0, -0.024, 0.117), anzeige + Vector3(0.066, 0.082, 0.117), 0.039, 0.041, P.EISEN)
		I.leitung(b, [Vector3(weg, y, vorn), Vector3(weg, y, rueck),
				Vector3(x + w * 0.436, y, rueck)], 0.209, farbe, 8)
		b.rohr(Vector3(weg, y, vorn - 0.744), Vector3(weg, y, vorn - 0.894), 0.259, P.STAHL, 8)
		var u: float = weg + (1.106 if gross or i == 0 else 0.874)
		b.quader(u, 0.15, vorn - 0.902, 0.49, 0.451, 0.549, P.BETON)
		I.leitung(b, [Vector3(u, 0.585, vorn - 0.902), Vector3(u, 2.152, vorn - 0.902),
				Vector3(u, 2.152, hinten)], 0.171, farbe, 8)
		b.rohr(Vector3(weg, y, vorn - 0.902), Vector3(u, y, vorn - 0.902), 0.135, P.STAHL, 8)
	if not gross:
		b.rohr(Vector3(2.932, 2.152, hinten), Vector3(1.516, 2.152, hinten), 0.171, P.BLAU, 8)
	else:
		b.rohr(Vector3(0, 1.751, hinten), Vector3(3.562, 1.751, hinten), 0.181, P.STAHL, 8)
