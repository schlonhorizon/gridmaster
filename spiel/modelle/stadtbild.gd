extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const S := preload("res://modelle/siedlung.gd")
const ARTEN := ["kstadt", "stadt", "gstadt"]
const RADIEN := [7.5, 11.0, 15.0]


static func baue(b: B, art: String) -> void:
	var typ: int = ARTEN.find(art.get_slice("_", 0))
	var stufe: int = art.get_slice("_", 1).to_int()
	var r: float = RADIEN[typ]
	var d: float = [2.83, 3.04, 3.63][typ]
	b.platte(0, 0, 0, d * 1.19, 0.073, d * 1.19, 0.54, P.KIES)
	var laenge: float = r * (0.85 + 0.18 * stufe)
	for seite: float in [-1, 1]:
		b.quader(0, 0, seite * d * 0.5, laenge, 0.052, d * 0.145, P.STEIN)
		b.quader(seite * d * 0.5, 0, 0, d * 0.145, 0.048, laenge, P.STEIN)
	for seite: float in [-1, 1]:
		for ende: float in [-1, 1]:
			var x: float = seite * d * 0.36
			var z: float = ende * laenge * 0.46
			b.zylinder(x, 0, z, 0.073, 0.062, 0.47, P.HOLZ, 4)
			b.zylinder(x, 0.37, z, 0.32, 0.13, 0.81, P.NADEL, 5)
	match typ:
		0:
			S.baue(b, "rathaus", 0)
		1:
			_konzerthaus(b)
		2:
			_fernsehturm(b)
	var plaetze: Array[Vector2i] = []
	for z: int in range(-4, 5):
		for x: int in range(-4, 5):
			var ort := Vector2(x, z) * d
			if ort.length() > r - d * 0.57 or ort == Vector2.ZERO:
				continue
			plaetze.append(Vector2i(x, z))
	plaetze.sort_custom(func(a: Vector2i, c: Vector2i) -> bool:
		return _rang(a) < _rang(c))
	var beginn: int = [5, 9, 14][typ]
	var zahl: int = beginn + roundi((plaetze.size() - beginn) * (stufe - 1) / 3.0)
	for i: int in zahl:
		var q: Vector2i = plaetze[i]
		var ort := Vector2(q) * d
		var nr: int = posmod(q.x * 13 + q.y * 7 + q.x * q.y * 3, 17)
		var haus := B.new()
		var h: float = (1.51 + typ * 1.47) * (1.48 - ort.length() / r) + (nr % 4) * 0.48
		if q.y > 0 and q.x == 0:
			h *= 0.58
		_block(haus, nr, h, d * 0.61, typ)
		b.einsetzen(haus, Vector3(ort.x, 0, ort.y), PI * 0.5 if absi(q.x) > absi(q.y) else 0)


static func _rang(q: Vector2i) -> int:
	return q.length_squared() * 100 + posmod(q.x * 31 + q.y * 11, 97)


static func _block(b: B, nr: int, h: float, w: float, typ: int) -> void:
	var wand: Color = [P.KALK, P.SAND, P.BETON, P.PUTZ, P.KLINKER, P.SILBER][nr % 6]
	b.quader(0, 0, 0, w, h, w * 0.77, wand)
	var n: int = 2 if h > 2.3 else 1
	for i: int in n:
		var y: float = h * (i + 0.53) / n
		b.fensterband(Vector3(-w * 0.39, y, w * 0.39), Vector3(w * 0.39, y, w * 0.39), h * 0.24 / n, 3, 0.11)
		b.fensterband(Vector3(w * 0.39, y, -w * 0.39), Vector3(-w * 0.39, y, -w * 0.39), h * 0.24 / n, 3, 0.11)
	if nr % 3 == 0:
		b.quader(0, 0, w * 0.39, w * 0.24, 0.71, 0.06, P.HOLZ)
	for seite: float in [-1, 1]:
		var rand: float = w * 0.504 * seite
		b.fensterband(Vector3(rand, h * 0.47, 0.22 * w * seite), Vector3(rand, h * 0.47, -0.22 * w * seite), 0.49, 2, 0.08)
	if typ == 0 or (typ == 1 and nr % 2 == 0):
		b.dach(0, h, 0, w * 1.09, 0.65, w * 0.88, S.DAECHER[nr % 6], wand)
	else:
		b.quader(0, h, 0, w * 1.04, 0.19, w * 0.83, P.SCHIEFER)
		if nr % 2:
			b.quader(0, h + 0.19, 0, w * 0.52, 0.39, w * 0.46, P.STAHL)


static func _konzerthaus(b: B) -> void:
	b.platte(0, 0.073, 0, 4.34, 0.45, 3.89, 0.57, P.STEIN)
	b.zylinder(0, 0.52, 0, 1.79, 1.79, 2.72, P.KALK, 12)
	b.zylinder(0, 3.24, 0, 1.93, 1.93, 0.27, P.SAND, 12)
	b.kuppel(0, 3.51, 0, 1.92, 2.01, P.PETROL, 12, 4)
	b.zylinder(0, 5.51, 0, 0.43, 0.43, 0.58, P.PUTZ)
	b.zylinder(0, 6.09, 0, 0.54, 0.03, 0.65, P.PETROL)
	b.quader(0, 0.52, 1.78, 2.38, 1.96, 0.18, P.GLAS)
	for i: int in 5:
		b.zylinder(0.65 * (i - 2), 0.52, 1.96, 0.129, 0.113, 1.99, P.KALK, 6)
	b.dach(0, 2.51, 1.57, 3.18, 0.69, 1.43, P.ROTBRAUN, P.PUTZ)


static func _fernsehturm(b: B) -> void:
	b.zylinder(0, 0, 0, 2.17, 1.33, 1.42, P.SCHIEFER)
	b.zylinder(0, 1.42, 0, 0.93, 0.41, 7.69, P.BETON)
	b.zylinder(0, 9.11, 0, 0.64, 2.21, 1.11, P.STAHL, 12)
	b.zylinder(0, 10.22, 0, 2.21, 2.21, 0.95, P.GLAS, 12)
	b.zylinder(0, 11.17, 0, 2.34, 0.53, 0.96, P.KALK, 12)
	for i: int in 5:
		b.zylinder(0, 12.13 + i * 0.73, 0, 0.27 - i * 0.03, 0.24 - i * 0.03, 0.73, P.KLINKER if i % 2 else P.KALK)
