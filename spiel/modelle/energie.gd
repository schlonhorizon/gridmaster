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
