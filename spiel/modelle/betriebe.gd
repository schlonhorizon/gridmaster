extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const ARTEN := ["molkerei", "baeckerei", "tischlerei", "papier", "moebel", "fahrrad"]


static func baue(b: B, art: String, akzent: Color) -> void:
	var gross: bool = art in ["papier", "moebel", "fahrrad"]
	b.fundament(7.84 if gross else 6.34, 6.72 if gross else 5.36, 0.55)
	match art:
		"molkerei":
			_halle(b, -0.97, 3.46, 2.12, P.WEISS, akzent)
			b.platte(-0.97, 2.12, -0.63, 3.69, 0.19, 3.33, 0.22, P.BLAU)
			for i: int in 2:
				var z: float = -1.32 + i * 1.89
				b.zylinder(1.86, 0.15, z, 0.86, 0.86, 3.18, P.WEISS, 12)
				b.zylinder(1.86, 2.53, z, 0.875, 0.875, 0.36, P.BLAU, 12)
				b.kuppel(1.86, 3.33, z, 0.86, 0.34, P.SILBER, 12, 3)
				b.zylinder(1.86, 3.66, z, 0.19, 0.19, 0.13, P.BLAU)
				b.rohr(Vector3(0.74, 0.89, z), Vector3(1.2, 0.89, z), 0.15, P.STAHL)
		"baeckerei":
			_halle(b, -0.51, 4.27, 1.97, P.KLINKER, akzent)
			b.dach(-0.51, 1.97, -0.63, 4.54, 1.19, 3.42, P.ZIEGEL, P.PUTZ)
			for i: int in 2:
				var z: float = -1.47 + i * 1.43
				b.zylinder(2.23, 0.15, z, 0.59, 0.42, 3.71, P.ROTBRAUN)
				b.zylinder(2.23, 3.86, z, 0.53, 0.53, 0.28, P.SAND)
				b.zylinder(2.23, 4.14, z, 0.31, 0.31, 0.02, P.KOHLE)
			for i: int in 9:
				b.quader(-2.51 + i * 0.5, 1.22, 1.34, 0.5, 0.13, 0.97, P.KALK if i % 2 else P.ORANGE)
		"tischlerei":
			_halle(b, -0.84, 3.72, 1.87, P.BRETTER, akzent)
			for i: int in 3:
				b.dach(-0.84, 1.87, -1.73 + i * 1.1, 3.95, 0.56, 1.1, P.PETROL, P.FENSTER)
				b.quader(-0.84, 2.4, -1.73 + i * 1.1, 3.98, 0.08, 0.11, P.SILBER)
			# Späneabscheider mit Absaugrohr.
			b.zylinder(2, 0.15, -1, 0.49, 0.49, 1.04, P.HOLZ)
			b.zylinder(2, 1.19, -1, 0.31, 0.83, 1.35, P.SILBER)
			b.zylinder(2, 2.54, -1, 0.83, 0.83, 0.94, P.GELB)
			b.zylinder(2, 3.48, -1, 0.83, 0.22, 0.32, P.STAHL)
			b.rohr(Vector3(2, 3, -1), Vector3(0.42, 3, -1), 0.18, P.STAHL)
			b.zylinder(0.42, 1.97, -1, 0.18, 0.18, 1.03, P.STAHL)
			for i: int in 6:
				b.quader(2, 0.15 + i * 0.15, 1.18, 1.5, 0.14, 1.8, P.SAND if i % 2 else P.HOLZ)
		"papier":
			_halle(b, -1.03, 4.71, 2.96, P.KLINKER, akzent, 1.41)
			b.quader(-1.03, 2.96, -0.63, 4.95, 0.23, 3.4, P.STAHL)
			for i: int in 3:
				b.quader(-1.03, 3.19, -1.64 + i, 4.53, 0.32, 0.48, P.FENSTER)
				var x: float = -2.92 + i * 1.27
				_rolle(b, x, 0.77, 2.13)
				if i < 2:
					_rolle(b, x + 0.635, 1.84, 2.13)
			for z: float in [-1.66, 0.46]:
				b.zylinder(2.57, 0.15, z, 0.92, 0.92, 3.93, P.SILBER, 12)
				b.zylinder(2.57, 4.08, z, 0.96, 0.46, 0.42, P.PETROL, 12)
		"moebel":
			_halle(b, 0, 6.82, 2.15, P.SAND, akzent)
			b.quader(0, 2.15, -0.63, 7.12, 0.24, 3.51, P.ROTBRAUN)
			# Großer Ausstellungsstuhl auf dem Dach.
			for x: float in [-0.86, 0.86]:
				for z: float in [-1.38, 0.24]:
					b.quader(x, 2.39, z, 0.28, 3.75 if z < 0 else 1.55, 0.28, P.HOLZ)
			b.quader(0, 3.94, -0.57, 2.32, 0.38, 2.13, P.BRETTER)
			b.quader(0, 5.01, -1.38, 2.05, 1.13, 0.33, P.BRETTER)
			for i: int in 3:
				b.quader(2.19, 0.15 + 0.39 * i, 2.05, 2.2, 0.38, 1.43, P.BRETTER if i % 2 else P.PUTZ)
		"fahrrad":
			_halle(b, 0, 6.73, 2.45, P.WEISS, akzent)
			b.platte(0, 2.45, -0.63, 7.12, 0.26, 3.53, 0.27, P.PETROL)
			for x: float in [-1.61, 1.61]:
				b.quader(x, 2.71, 0, 0.68, 0.16, 0.4, P.STAHL)
				for i: int in 16:
					var a: Vector2 = Vector2.RIGHT.rotated(i * TAU / 16) * 1.08
					if i % 4 == 0:
						b.rohr(Vector3(x, 3.79, 0), Vector3(x + a.x, 3.79 + a.y, 0), 0.042, P.SILBER, 4)
					var c: Vector2 = Vector2.RIGHT.rotated((i + 1) * TAU / 16) * 1.08
					b.rohr(Vector3(x + a.x, 3.79 + a.y, 0), Vector3(x + c.x, 3.79 + c.y, 0), 0.14, P.EISEN)
			var hinten := Vector3(-1.61, 3.79, 0)
			b.rohr(hinten, Vector3(-0.89, 5.28, 0), 0.135, P.GELB)
			var punkt: Vector3 = hinten
			for ziel: Vector3 in [Vector3(-0.35, 3.79, 0), Vector3(-0.89, 5.28, 0), hinten,
					Vector3(-0.89, 5.28, 0), Vector3(1, 5.28, 0), Vector3(-0.35, 3.79, 0)]:
				b.rohr(punkt, ziel, 0.135, P.GELB)
				punkt = ziel
			b.rohr(Vector3(1.61, 3.79, 0), Vector3(0.77, 5.91, 0), 0.15, P.GELB)
			b.quader(1.09, 5.84, 0, 0.87, 0.19, 0.26, P.EISEN)
			b.quader(-0.89, 5.28, 0, 0.91, 0.21, 0.38, P.EISEN)


static func _rolle(b: B, x: float, y: float, z: float) -> void:
	b.rohr(Vector3(x, y, z - 0.83), Vector3(x, y, z + 0.83), 0.62, P.KALK, 12)
	b.rohr(Vector3(x, y, z + 0.83), Vector3(x, y, z + 0.86), 0.22, P.HOLZ, 8)


static func _halle(b: B, x: float, breite: float, h: float, wand: Color, akzent: Color, tor: float = 0.0) -> void:
	b.quader(x, 0.15, -0.63, breite, h - 0.15, 3.14, wand)
	b.fensterband(Vector3(x - breite * 0.46, h - 0.63, 0.954), Vector3(x + breite * 0.46, h - 0.63, 0.954), 0.46, 6, 0.09)
	b.quader(x + tor, 0.15, 0.962, 1.42, h - 0.86, 0.096, akzent)
	for s: float in [-1, 1]:
		b.quader(x + s * breite * 0.5, h - 0.63, -0.63, 0.04, 0.46, 2.71, P.GLAS)
		b.quader(x + tor + s * 0.86, 0.15, 1.15, 0.11, 0.65, 0.11, P.GELB)
