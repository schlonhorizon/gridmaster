extends RefCounted
## Wiederkehrende Bauteile der Kraftwerke und Gewerbehöfe.

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const Bauplan := preload("res://modelle/bauplan.gd")


static func kamin(b: B, plan: Bauplan, x: float, z: float, h: float, r: float, wand: Color = P.BETON, streifen: Color = P.ROT) -> void:
	var basis := Vector3(x, 0.15, z)
	var oben := Vector3(x, h, z)
	b.zylinder(x, 0.15, z, 1.28 * r, 1.18 * r, 0.84, P.ASPHALT, 12)
	b.rund(basis + Vector3.UP * 0.84, oben, r, r * 0.72, wand, 12, false)
	for i: int in 2:
		var y: float = h * (0.73 + i * 0.148)
		var radius: float = r * (0.84 - 0.04 * i)
		b.rund(Vector3(x, y, z), Vector3(x, y + h * 0.078, z), radius, radius - r * 0.022, streifen, 12, false)
	b.zylinder(x, h - 0.11, z, 0.79 * r, 0.79 * r, 0.12, P.ASPHALT, 12)
	b.zylinder(x, h + 0.01, z, 0.626 * r, 0.626 * r, 0.014, P.KOHLE, 12)
	plan.rauch.append(Vector3(x, h + 0.032, z))


static func leitung(b: B, weg: PackedVector3Array, radius: float, farbe: Color, ecken: int = 6) -> void:
	for i: int in range(1, weg.size()):
		var richtung: Vector3 = (weg[i] - weg[i - 1]).normalized()
		var anfang: Vector3 = weg[i - 1] - richtung * radius * 0.45
		var ende: Vector3 = weg[i] + richtung * radius * 0.45
		b.rohr(anfang, ende, radius, farbe, ecken)


static func tor(b: B, x: float, z: float, w: float, h: float, farbe: Color = P.STAHL, y: float = 0.15) -> void:
	b.quader(x, y, z, w + 0.15, h + 0.09, 0.095, P.EISEN)
	b.quader(x, y, z + 0.05, w, h, 0.068, farbe)
	for i: int in range(1, 5):
		b.quader(x, y + i * h * 0.19, z + 0.091, w, 0.026, 0.026, P.SILBER)
	b.quader(x, y + h + 0.088, z + 0.075, w + 0.26, 0.079, 0.31, P.BETON)


static func luefter(b: B, x: float, y: float, z: float, s: float) -> void:
	b.quader(x, y, z, s, 0.44 * s, s, P.SILBER)
	b.quader(x, y + 0.42 * s, z, 1.04 * s, 0.06 * s, 1.04 * s, P.BETON)
	b.zylinder(x, y + 0.48 * s, z, 0.42 * s, 0.42 * s, 0.05 * s, P.EISEN, 10)
	var mitte := Vector3(x, y + 0.55 * s, z)
	for i: int in 3:
		var ende: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, PI * i / 3.0) * s * 0.35
		b.balken(mitte - ende, mitte + ende, s * 0.08, s * 0.043, P.STAHL)


static func tank(b: B, x: float, y: float, z: float, r: float, h: float, band: Color, n: int = 12) -> void:
	b.zylinder(x, y, z, r * 1.06, r * 1.06, h * 0.12, P.ASPHALT, n)
	b.zylinder(x, y + 0.12 * h, z, r, r, 0.78 * h, P.WEISS, n)
	b.rund(Vector3(x, y + 0.57 * h, z), Vector3(x, y + 0.69 * h, z), 1.012 * r, 1.012 * r, band, n, false)
	b.zylinder(x, y + 0.9 * h, z, 1.03 * r, 0.72 * r, h * 0.1, P.BETON, n)
	b.zylinder(x + r * 0.31, y + h, z, 0.21 * r, 0.21 * r, 0.055 * h, P.STAHL, 8)


static func kuehlturm(b: B, plan: Bauplan, x: float, z: float, s: float) -> void:
	b.kuehlturm(x, 0.15, z, s)
	plan.rauch.append(Vector3(x, 0.15 + 5.7 * s, z))
