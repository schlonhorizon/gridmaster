extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")


static func baue(b: B, plan: Bauplan, akzent: Color) -> void:
	b.fundament(16.42, 12.95, 1.59)
	b.platte(-3.92, 0.15, -2.32, 7.07, 0.111, 6.64, 0.62, P.STAHL)
	for x: float in [-5.64, -2.18]:
		for z: float in [-3.96, -0.69]:
			I.tank(b, x, 0.261, z, 1.34, 2.71, akzent, 10)
		I.leitung(b, [Vector3(x, 2.89, -3.96), Vector3(x, 3.4, -3.96),
				Vector3(x, 3.4, -0.69), Vector3(x, 2.89, -0.69)], 0.119, P.GELB, 5)
	_kugeltank(b, -4.13, 3.74, 1.79)
	for i: int in 3:
		_kolonne(b, 1.91 + 2.14 * i, -3.46, 8.53 - i * 1.19, i)
	plan.rauch.append(Vector3(1.91, 8.54, -3.46))
	_werkstatt(b, akzent)
	_rohrbruecke(b)


static func _kugeltank(b: B, x: float, z: float, r: float) -> void:
	var mitte := Vector3(x, 2.43, z)
	for i: int in 6:
		var richtung := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0)
		var fuss: Vector3 = mitte + richtung * (r - 0.23)
		b.quader(fuss.x, 0.15, fuss.z, 0.24, 2.28, 0.24, P.ASPHALT)
	b.kuppel(x, mitte.y, z, r, r, P.WEISS, 12, 4)
	for i: int in 4:
		var a: float = i * PI / 8
		var c: float = (i + 1) * PI / 8
		b.rund(mitte - Vector3.UP * sin(c) * r, mitte - Vector3.UP * sin(a) * r,
			maxf(0.012, cos(c) * r), cos(a) * r, P.BETON, 12, false)
	b.zylinder(x, 2.34, z, r + 0.03, r + 0.03, 0.19, P.PETROL, 12)
	b.zylinder(x, mitte.y + r - 0.09, z, 0.33, 0.33, 0.23, P.STAHL, 8)


static func _kolonne(b: B, x: float, z: float, h: float, i: int) -> void:
	b.zylinder(x, 0.15, z, 0.92, 0.77, 0.91, P.ASPHALT, 8)
	b.zylinder(x, 1.06, z, 0.66, 0.66, h - 1.83, P.SILBER, 8)
	b.kuppel(x, h - 0.77, z, 0.66, 0.47, P.STAHL, 8, 3)
	b.zylinder(x, h - 0.36, z, 0.21, 0.21, 0.36, P.EISEN, 8)
	for j: int in 3:
		var y: float = h - 1.08 - j * (1.87 - i * 0.24)
		b.zylinder(x, y, z, 0.861, 0.861, 0.13, P.STAHL, 8)
		b.rund(Vector3(x, y + 0.13, z), Vector3(x, y + 0.23, z), 0.872, 0.872, P.GELB, 8, false)
	b.quader(x - 0.31, 0.15, z + 0.62, 0.092, h - 1.13, 0.103, P.ASPHALT)
	I.leitung(b, [Vector3(x, h - 1.51, z + 0.55), Vector3(x, h - 1.51, z + 1.31),
			Vector3(x, 2.76, z + 1.31), Vector3(x, 2.76, -0.48)], 0.128, P.BLAU, 5)


static func _rohrbruecke(b: B) -> void:
	for x: float in [-0.41, 1.94, 4.17, 6.17]:
		b.quader(x, 0.15, -0.21, 0.22, 2.29, 0.26, P.ASPHALT)
		b.quader(x, 2.44, -0.21, 0.29, 0.18, 1.28, P.STAHL)
	I.leitung(b, [Vector3(-2.39, 2.75, -0.48), Vector3(6.32, 2.75, -0.48)], 0.143, P.BLAU)
	I.leitung(b, [Vector3(-3.54, 2.81, 3.56), Vector3(-0.355, 2.81, 3.56),
			Vector3(-0.355, 2.81, 0.12), Vector3(4.58, 2.81, 0.12),
			Vector3(4.58, 2.81, 2.31)], 0.179, P.GELB, 6)


static func _werkstatt(b: B, akzent: Color) -> void:
	b.quader(3.82, 0.15, 3.84, 5.29, 2.53, 3.27, P.KALK)
	b.quader(3.82, 2.68, 3.84, 5.52, 0.27, 3.51, akzent)
	b.quader(3.82, 2.95, 3.84, 5.23, 0.088, 3.22, P.BETON)
	b.fensterband(Vector3(1.43, 1.88, 5.49), Vector3(6.17, 1.88, 5.49), 0.47, 7, 0.098)
	b.fensterband(Vector3(6.48, 1.88, 5.33), Vector3(6.48, 1.88, 2.35), 0.47, 5, 0.11)
	b.gelaender(Vector3(-6.19, 0.15, 5.94), Vector3(-2.31, 0.15, 5.94), 0.64, 4, P.GELB)
	for x: float in [2.67, 4.93]:
		I.tor(b, x, 5.48, 1.36, 1.23, P.STAHL)
		I.luefter(b, x, 3.038, 3.84, 1.36)
