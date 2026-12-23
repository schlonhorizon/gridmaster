extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Kraftwerke := preload("res://modelle/kraftwerke.gd")
const ARTEN := ["saege", "kuehl", "fabrik", "hafen", "flug", "rz", "stahl", "chemie"]


static func baue(b: B, plan: Bauplan, art: String, variante: int) -> void:
	var akzent: Color = [P.BLAU, P.PETROL, P.KLINKER, P.SCHIEFER][variante]
	match art:
		"saege":
			b.quader(0, 0, 0, 6, 0.15, 5, P.ERDE)
			_halle(b, -0.8, -0.8, 3.6, 1.8, 2.4, P.BRETTER, akzent)
			for i: int in 3:
				var ort := Vector3(0, 0.45 + 0.52 * int(i == 2), 1.17 + (i % 2) * 0.63 + 0.31 * int(i == 2))
				b.rohr(ort - Vector3.RIGHT, ort + Vector3.RIGHT * 2.4, 0.3, P.HOLZ, 7)
		"kuehl":
			b.quader(0, 0, 0, 6, 0.15, 5, P.KIES)
			_halle(b, 0, 0, 4.6, 2.2, 3.4, P.WEISS, akzent)
			for x: int in [-1, 1]:
				b.quader(x, 2.57, -0.4, 1, 0.62, 1, P.STAHL)
		"fabrik":
			b.quader(0, 0, 0, 7.6, 0.15, 6.2, P.KIES)
			_halle(b, -0.6, 0, 5.2, 2.4, 3.5, P.SAND, akzent)
			for z: float in [-1.23, 0, 1.23]:
				b.dach(-0.6, 2.77, z, 5.3, 0.76, 1.22, P.ROTBRAUN, P.SAND)
			Kraftwerke.kamin(b, plan, 2.9, -1.3, 5, 0.43)
		"hafen":
			b.quader(0, 0, 0, 12, 0.15, 10, P.KIES)
			for i: int in 16:
				var farbe: Color = [P.ROT, akzent, P.GELB, P.NADEL][(i + int(i / 4.0)) % 4]
				b.quader(-1.3 + (i % 4) * 1.93, 0.15, -3.4 + floorf(i / 4.0) * 1.3, 1.72, 0.84, 0.83, farbe)
			for z: int in [-2, 2]:
				for x: int in [-5, -3]:
					b.quader(x, 0.15, z, 0.4, 5.4, 0.4, P.ORANGE)
				b.quader(-4.2, 5.55, z, 6.4, 0.42, 0.52, P.ORANGE)
			_halle(b, 2, 3, 5.7, 1.9, 2.45, P.WEISS, akzent)
		"flug":
			b.quader(0, 0, -2.8, 17.8, 0.16, 2.8, P.ASPHALT)
			for i: int in range(-3, 4):
				b.quader(i * 2.5, 0.16, -2.8, 1.24, 0.04, 0.19, P.WEISS)
			b.quader(0, 0, 1.9, 15, 0.15, 6.6, P.KIES)
			_halle(b, -1, 3.4, 9.6, 2, 2.6, P.WEISS, akzent)
			b.zylinder(6, 0.15, 3.4, 0.63, 0.44, 4.6, P.WEISS)
			b.zylinder(6, 4.75, 3.4, 0.78, 1.08, 1, P.BLAU)
		"rz":
			b.quader(0, 0, 0, 9, 0.15, 7.6, P.KIES)
			for z: float in [-1.7, 1.7]:
				_halle(b, 0, z, 7.4, 2.6, 2.6, P.EISEN, akzent)
				for i: int in 4:
					b.quader(-2.7 + i * 1.8, 2.97, z, 1.1, 0.65, 1.25, P.SILBER)
		"stahl":
			b.quader(0, 0, 0, 13.6, 0.15, 11, P.KIES)
			_halle(b, -2, -2.4, 7.8, 3.7, 4.4, P.SILBER, akzent)
			_halle(b, 4.2, -2, 4, 5.4, 4, P.STAHL, P.SCHIEFER)
			for i: int in 2:
				Kraftwerke.kamin(b, plan, -5 + i * 1.84, 1.8, 10 - i, 0.71)
				b.zylinder(0.5 + 3.3 * i, 0.15, 3, 1.4, 1.4, 2.8, P.ROT if i == 0 else P.GELB, 12)
		"chemie":
			b.quader(0, 0, 0, 15.3, 0.15, 12.6, P.KIES)
			for x: float in [-5, -1.6]:
				for z: float in [-3, 0.6]:
					b.zylinder(x, 0.15, z, 1.42, 1.42, 2.6, P.KALK, 14)
			for i: int in 3:
				b.zylinder(2.4 + i * 1.6, 0.15, -2.6, 0.62, 0.54, 7 - i, P.SILBER, 10)
			plan.rauch.append(Vector3(2.4, 7.15, -2.6))
			b.quader(3.2, 3.4, -2.05, 6.1, 0.35, 0.35, P.GELB)
			_halle(b, 4, 3.3, 4.6, 2.4, 3, P.BETON, akzent)


static func _halle(b: B, x: float, z: float, w: float, h: float, t: float, wand: Color, dach: Color) -> void:
	b.quader(x, 0.15, z, w, h, t, wand)
	b.quader(x, 0.15 + h, z, w + 0.16, 0.22, t + 0.16, dach)
	b.fenster(x, h * 0.55, z + t * 0.5 + 0.015, w * 0.8, h * 0.25)
