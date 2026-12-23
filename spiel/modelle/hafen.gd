extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const I := preload("res://modelle/industrie.gd")
const Verkehr := preload("res://modelle/verkehr.gd")


static func baue(b: B, variante: int) -> void:
	b.platte(0, 0, -1.41, 12.68, 0.46, 7.46, 0.84, P.ASPHALT)
	b.platte(0, 0.46, -1.41, 12.55, 0.08, 7.35, 0.83, P.KIES)
	b.platte(0, 0, 3.52, 12.48, 0.105, 3.46, 0.96, P.WASSER)
	b.quader(0, 0.46, 2.22, 11.07, 0.15, 0.18, P.BETON)
	for i: int in 8:
		b.quader(-5.18 + i * 1.48, 0.135, 2.34, 0.24, 0.46, 0.2, P.EISEN)
	for x: float in [-5.19, -1.32, 2.24, 4.84]:
		b.zylinder(x, 0.54, 2.05, 0.12, 0.12, 0.24, P.ASPHALT, 6)
		b.zylinder(x, 0.78, 2.05, 0.174, 0.174, 0.095, P.GELB, 6)
	for z: float in [-0.52, 1.66]:
		b.quader(-0.52, 0.54, z, 10.6, 0.086, 0.15, P.STAHL)
	var schiff := B.new()
	Verkehr.frachter(schiff)
	b.einsetzen(schiff, Vector3(-0.29, 0.105, 3.62), PI * 0.5)
	for i: int in 9:
		var x: float = -4.85 + 1.16 * i
		var z: float = 4.917 - 0.12 * (i % 3)
		var farbe: Color = P.WASSER.lerp(P.WEISS, 0.23 + 0.18 * (i % 2))
		b.quader(x, 0.105, z, 0.49 + 0.14 * (i % 3), 0.018, 0.068, farbe)
	for i: int in 2:
		b.quader(4.31 + i * 0.41, 0.105, 3.53 + i * 0.27, 0.89, 0.018, 0.073, P.SILBER)
	var farben: Array[Color] = [P.ROT, P.BLAU, P.GELB, P.PETROL, P.KALK, P.KLINKER]
	for i: int in 8:
		var x: float = -4.74 + (i % 4) * 1.97
		var z: float = -4.12 + floorf(i / 4.0) * 1.26
		var farbe: Color = farben[(i + variante) % farben.size()]
		_container(b, x, 0.54, z, farbe)
		if i in [0, 1, 3, 5]:
			_container(b, x, 1.36, z, farben[(i + variante + 2) % farben.size()])
	_kran(b, -3.98, 4.93, 1.02, false)
	_kran(b, 0.48, 5.42, 3.59, true)
	# Lagerhalle, Kontrollstand und freie Fahrgasse vor den Toren.
	b.quader(4.21, 0.54, -3.19, 3.31, 1.97, 2.78, P.PUTZ)
	b.dach(4.21, 2.51, -3.19, 3.57, 0.66, 3.04, P.BLAU, P.PUTZ)
	for x: float in [3.47, 4.95]:
		I.tor(b, x, -1.76, 1.04, 1.21, P.STAHL, 0.54)
	b.fensterband(Vector3(2.72, 2.15, -1.783), Vector3(5.72, 2.15, -1.783), 0.25, 4, 0.11)
	b.fensterband(Vector3(5.88, 2.15, -1.95), Vector3(5.88, 2.15, -4.45), 0.25, 3, 0.11)
	for i: int in 4:
		b.quader(2.73 + i * 0.74, 0.54, -1.12, 0.1, 0.02, 0.73, P.KALK)
	b.quader(5.34, 0.54, 0.54, 1.16, 1.14, 1.55, P.KALK)
	b.quader(5.34, 1.68, 0.54, 1.33, 0.19, 1.72, P.ROT)
	b.fenster(5.34, 1.03, 1.33, 0.93, 0.47)
	b.fensterband(Vector3(5.93, 1.03, 1.17), Vector3(5.93, 1.03, -0.07), 0.47, 2, 0.08)


static func _container(b: B, x: float, y: float, z: float, farbe: Color) -> void:
	b.quader(x, y, z, 1.84, 0.82, 0.91, farbe)
	b.quader(x, y + 0.72, z, 1.86, 0.086, 0.94, farbe.lightened(0.14))
	for i: int in 5:
		var a := Vector3(x - 0.68 + i * 0.32, y + 0.11, z + 0.467)
		b.flaeche(a, a + Vector3.RIGHT * 0.08, a + Vector3(0.08, 0.51, 0),
				a + Vector3.UP * 0.51, farbe.darkened(0.19))


static func _kran(b: B, x: float, h: float, wagen: float, beladen: bool) -> void:
	# Zwei geneigte Beinpaare tragen die Schiene über der Kaimauer.
	for seite: int in [-1, 1]:
		var fuss: float = x + seite * 1.12
		var mitte: float = x + seite * 0.47
		for z: float in [-0.52, 1.66]:
			b.quader(fuss, 0.62, z, 0.84, 0.26, 0.41, P.EISEN)
			b.balken(Vector3(fuss, 0.87, z), Vector3(mitte, h, z), 0.31, 0.33, P.ORANGE)
		b.quader(mitte, h - 0.26, 0.57, 0.31, 0.25, 2.65, P.ROT)
		b.quader(mitte, h, 1.14, 0.24, 0.31, 8.07, P.ORANGE)
		var spitze := Vector3(mitte, h + 2.56, 1.29)
		b.balken(Vector3(mitte, h + 0.12, -0.52), spitze, 0.18, 0.24, P.ROT)
		b.balken(Vector3(mitte, h + 0.12, 1.66), spitze, 0.18, 0.24, P.ROT)
		for z: float in [-2.7, 4.96]:
			b.rohr(spitze, Vector3(mitte, h + 0.28, z), 0.053, P.EISEN, 4, false)
	b.quader(x, h + 2.47, 1.29, 1.21, 0.21, 0.3, P.ORANGE)
	b.quader(x, h - 0.41, -2.25, 1.56, 1.02, 1.27, P.ROT)
	b.quader(x, h + 0.61, -2.25, 1.62, 0.12, 1.34, P.KALK)
	b.quader(x, h - 0.87, 1.84, 0.78, 0.87, 0.81, P.KALK)
	b.fenster(x, h - 0.66, 2.258, 0.63, 0.48)
	b.quader(x, h - 0.17, wagen, 1.46, 0.26, 0.71, P.GELB)
	var y: float = 3.11 if beladen else 2.68
	for seite: int in [-1, 1]:
		b.quader(x + seite * 0.52, y, wagen, 0.048, h - y, 0.048, P.EISEN)
	b.quader(x, y - 0.09, wagen, 1.57, 0.16, 0.63, P.GELB)
	if beladen:
		_container(b, x, y - 0.91, wagen, P.PETROL)
