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
		_turm(b, plan, 3.07, -2.13, 1.03)
		_turm(b, plan, 3.07, 2.13, 1.03)
	else:
		b.fundament(9.2, 7.3, 0.93)
		I.kamin(b, plan, 0.05, -2.56, 9.14, 0.51)
		I.leitung(b, [Vector3(-1.22, 3.06, -2.16), Vector3(0.05, 3.06, -2.16),
				Vector3(0.05, 3.06, -2.56)], 0.34, P.EISEN)
		_turm(b, plan, 2.39, -0.57, 1.025)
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


static func _turm(b: B, plan: Bauplan, x: float, z: float, s: float) -> void:
	b.kuehlturm(x, 0.15, z, s)
	plan.rauch.append(Vector3(x, 0.15 + 5.7 * s, z))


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
