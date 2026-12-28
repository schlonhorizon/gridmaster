extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const ARTEN := ["molkerei", "baeckerei", "tischlerei", "papier", "moebel", "fahrrad"]


static func baue(b: B, art: String, akzent: Color, zweite: bool = false) -> void:
	var gross: bool = art in ["papier", "moebel", "fahrrad"]
	b.fundament(7.84 if gross else 6.34, 6.72 if gross else 5.36, 0.55)
	if zweite and art != "tischlerei":
		_zweite(b, art, akzent)
		return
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
			_stuhl(b)
			for i: int in 3:
				b.quader(2.19, 0.15 + 0.39 * i, 2.05, 2.2, 0.38, 1.43, P.BRETTER if i % 2 else P.PUTZ)
		"fahrrad":
			_halle(b, 0, 6.73, 2.45, P.WEISS, akzent)
			b.platte(0, 2.45, -0.63, 7.12, 0.26, 3.53, 0.27, P.PETROL)
			_rad(b)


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


static func _stuhl(b: B) -> void:
	for x: float in [-0.86, 0.86]:
		for z: float in [-1.38, 0.24]:
			b.quader(x, 2.39, z, 0.28, 3.75 if z < 0 else 1.55, 0.28, P.HOLZ)
	b.quader(0, 3.94, -0.57, 2.32, 0.38, 2.13, P.BRETTER)
	b.quader(0, 5.01, -1.38, 2.05, 1.13, 0.33, P.BRETTER)


static func _rad(b: B) -> void:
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


static func _zweite(b: B, art: String, akzent: Color) -> void:
	match art:
		"molkerei":
			_halle(b, 1.16, 3.32, 2.45, P.WEISS, akzent)
			b.dach(1.16, 2.45, -0.63, 3.56, 0.73, 3.42, P.BLAU, P.PUTZ)
			for i: int in 3:
				var z: float = -1.57 + 1.36 * i
				var h: float = 3.65 - i * 0.47
				b.zylinder(-1.73, 0.15, z, 0.64, 0.64, h, P.WEISS, 10)
				b.zylinder(-1.73, h - 0.41, z, 0.655, 0.655, 0.32, P.BLAU, 10)
				b.kuppel(-1.73, h + 0.15, z, 0.64, 0.32, P.SILBER, 10, 3)
				b.rohr(Vector3(-1.73, 1, z), Vector3(-0.38, 1, z), 0.1, P.STAHL)
		"baeckerei":
			_halle(b, 0.46, 4.65, 1.91, P.SAND, akzent)
			for i: int in 2:
				b.dach(0.46, 1.91, -1.47 + i * 1.68, 4.84, 0.82, 1.68, P.ZIEGEL, P.KLINKER)
			b.quader(-2.39, 0.15, -1.36, 0.83, 4.34, 0.89, P.KLINKER)
			b.quader(-2.39, 4.49, -1.36, 1.01, 0.23, 1.07, P.KALK)
			b.quader(-2.39, 4.72, -1.36, 0.62, 0.03, 0.71, P.KOHLE)
			for i: int in 11:
				b.quader(-1.64 + i * 0.42, 1.29, 1.49, 0.42, 0.16, 1.22, P.KALK if i % 2 else P.ORANGE)
			for x: float in [-1.62, 2.54]:
				b.quader(x, 0.15, 2, 0.11, 1.14, 0.11, P.HOLZ)
		"papier":
			_halle(b, 1.06, 4.86, 2.46, P.PUTZ, akzent, 1.31)
			for i: int in 4:
				b.dach(1.06, 2.46, -1.92 + i * 0.86, 5.12, 0.57, 0.86, P.PETROL, P.FENSTER)
			b.zylinder(-2.53, 0.15, -1.21, 0.95, 0.95, 4.69, P.SILBER, 12)
			b.zylinder(-2.53, 4.84, -1.21, 0.99, 0.42, 0.58, P.PETROL, 12)
			b.rohr(Vector3(-2.53, 3.71, -1.21), Vector3(0, 3.71, -1.21), 0.19, P.STAHL)
			b.zylinder(0, 2.5, -1.21, 0.19, 0.19, 1.37, P.STAHL)
			for i: int in 4:
				_rolle(b, -2.94 + i * 1.27, 0.77, 2.06)
			_rolle(b, -2.305, 1.85, 2.06)
		"moebel", "fahrrad":
			var holz: bool = art == "moebel"
			var wand: Color = P.BRETTER if holz else P.KLINKER
			var dach: Color = P.ROTBRAUN if holz else P.PETROL
			_halle(b, 1.52, 3.8, 3.23, wand, akzent)
			b.dach(1.52, 3.23, -0.63, 4.03, 0.91, 3.43, dach, P.PUTZ)
			b.quader(-1.97, 0.15, 0, 3.07, 1.66, 4.28, P.PUTZ)
			b.fensterband(Vector3(-3.39, 0.44, 2.16), Vector3(-0.56, 0.44, 2.16), 1.07, 4, 0.09)
			b.quader(-1.97, 1.81, 0, 3.28, 0.19, 4.48, dach)
			var zeichen := B.new()
			if holz:
				_stuhl(zeichen)
				b.einsetzen(zeichen, Vector3(-1.97, 2 - 2.39 * 0.77, 0.4), 0, 0.77)
				for i: int in 5:
					b.quader(2.84, 0.15 + i * 0.17, 2.08, 1.41, 0.16, 1.51, P.SAND if i % 2 else P.HOLZ)
			else:
				_rad(zeichen)
				b.einsetzen(zeichen, Vector3(-1.97, 2 - 2.71 * 0.56, 1.41), 0, 0.56)
				for i: int in 4:
					b.quader(1.52, 3.43 + i * 0.14, 0.93 - i * 0.27, 3.58, 0.08, 0.29, P.MODUL)
