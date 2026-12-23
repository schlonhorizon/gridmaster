extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")


static func baue(b: B, art: String) -> void:
	var i: int = 0 if art == "busch" else art.get_slice("_", 1).to_int() - 1
	if art.begins_with("nadelbaum"):
		_nadelbaum(b, i)
	elif art.begins_with("laubbaum"):
		_laubbaum(b, i)
	elif art == "busch":
		busch(b, Vector3.ZERO, 1)
	elif i == 0:
		haufen(b, Vector3.ZERO, Vector3(1.13, 1.28, 1), P.GRANIT, 0.19)
		haufen(b, Vector3(0.8, 0, 0.52), Vector3(0.57, 0.64, 0.46), P.STEIN, 1.44)
		haufen(b, Vector3(-0.74, 0, 0.83), Vector3(0.43, 0.29, 0.32), P.SCHOTTER, 2.71)
	else:
		haufen(b, Vector3(-0.34, 0, 0), Vector3(0.83, 1.87, 0.92), P.STEIN, 2.15)
		haufen(b, Vector3(0.64, 0, -0.07), Vector3(0.83, 1.12, 0.7), P.GRANIT, 0.32)
		haufen(b, Vector3(0.22, 0, 0.58), Vector3(0.64, 0.52, 0.57), P.MOOS, 4.12)


static func _nadelbaum(b: B, i: int) -> void:
	var h: float = [3.96, 4.65, 4.17][i]
	var r: float = [1.04, 0.96, 1.17][i]
	var farbe: Color = [P.NADEL, P.TANNE, P.FICHTE][i]
	b.zylinder(0, 0, 0, 0.21, 0.123, h * 0.54, P.HOLZ, 5)
	for j: int in 3:
		var s: float = r * (1.0 - j * (0.21 if i == 2 else 0.17))
		var y: float = h * ([0.322, 0.248, 0.354][i] + 0.149 * j)
		var spitze := Vector3((i - 1) * 0.103, h if j == 2 else y + 0.257 * h, 0)
		var grund := Vector3(0, y + 0.06, 0)
		var kranz := PackedVector3Array()
		var innen := PackedVector3Array()
		for k: int in 6:
			var winkel: float = TAU * k / 6.0 + 0.421 * j + i
			var ausleger: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, winkel) * s
			kranz.append(grund + ausleger * (1.0 + 0.12 * sin(7 * k + j + i)) - Vector3.UP * (0.06 + 0.15 * (k % 2)))
			innen.append(grund.lerp(spitze, 0.36) + ausleger * 0.56)
		var zweige: Color = farbe.darkened(0.096 * (2 - j)).lerp(P.LAUB, j * 0.076)
		for k: int in 6:
			var n: int = (k + 1) % 6
			b.dreieck(grund, kranz[n], kranz[k], farbe.darkened(0.19))
			b.dreieck(kranz[k], kranz[n], innen[n], zweige)
			b.dreieck(kranz[k], innen[n], innen[k], zweige)
			b.dreieck(innen[k], innen[n], spitze, zweige)


static func _laubbaum(b: B, i: int) -> void:
	var stamm: Color = P.BIRKE if i == 2 else P.HOLZ
	b.zylinder(0, 0, 0, 0.225 if i == 1 else 0.16, 0.13, 2.16, stamm, 5)
	if i == 0:
		b.rohr(Vector3(0, 0.74, 0), Vector3(0.65, 1.83, 0.13), 0.101, P.HOLZ, 4, false)
		_krone(b, Vector3(-0.38, 2.17, 0), Vector3(1.05, 1.18, 1.06), P.LAUB, 0.64)
		_krone(b, Vector3(0.7, 1.97, 0.13), Vector3(0.79, 0.88, 0.88), P.MOOS, 1.25)
		_krone(b, Vector3(0.16, 2.92, 0.22), Vector3(0.97, 0.87, 0.92), P.LIND.lerp(P.LAUB, 0.42), 0.36)
	elif i == 1:
		for j: int in 3:
			var richtung := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 3)
			var mitte: Vector3 = richtung * 0.63 + Vector3.UP * (1.95 + 0.19 * j)
			_krone(b, mitte, Vector3(1.21, 0.97, 1.12), P.NADEL.lerp(P.LAUB, 0.49 + j * 0.16), j * 0.77)
		_krone(b, Vector3(-0.11, 2.92, 0), Vector3(1.2, 0.99, 1.03), P.LAUB, 0.14)
	else:
		b.rohr(Vector3(0, 1.05, 0), Vector3(-0.4, 2.1, 0), 0.082, P.BIRKE, 4, false)
		_krone(b, Vector3(-0.31, 2.22, 0), Vector3(0.83, 1.06, 0.92), P.LAUB, 1.23)
		_krone(b, Vector3(0.39, 2.93, 0), Vector3(0.83, 1.19, 0.79), P.LIND, 2.87)
		_krone(b, Vector3(-0.14, 3.7, -0.12), Vector3(0.75, 0.99, 0.71), P.LIND.lerp(P.LAUB, 0.25), 0.62)


# Zwei versetzte Fünfecke und zwei Pole ergeben 20 flache Facetten.
static func _krone(b: B, mitte: Vector3, groesse: Vector3, farbe: Color, winkel: float) -> void:
	var oben: Vector3 = mitte + Vector3.UP * groesse.y
	var unten: Vector3 = mitte - Vector3.UP * groesse.y
	var u := PackedVector3Array()
	var o := PackedVector3Array()
	for i: int in 5:
		var w: float = winkel + TAU * i / 5
		u.append(mitte + (Vector3.RIGHT.rotated(Vector3.UP, w) * 0.93 - Vector3.UP * 0.38) * groesse)
		o.append(mitte + (Vector3.RIGHT.rotated(Vector3.UP, w + PI / 5) * 0.89 + Vector3.UP * 0.45) * groesse)
	for i: int in 5:
		var j: int = (i + 1) % 5
		b.dreieck(unten, u[j], u[i], farbe.darkened(0.11))
		b.dreieck(u[i], u[j], o[i], farbe)
		b.dreieck(o[i], u[j], o[j], farbe)
		b.dreieck(o[i], o[j], oben, farbe.lightened(0.047))


static func busch(b: B, ort: Vector3, s: float) -> void:
	_krone(b, ort + Vector3(-0.37, 0.47, 0) * s, Vector3(0.67, 0.47, 0.74) * s, P.MOOS, 0.62)
	_krone(b, ort + Vector3(0.33, 0.55, -0.11) * s, Vector3(0.75, 0.55, 0.72) * s, P.LAUB, 1.11)
	_krone(b, ort + Vector3(0.01, 0.35, 0.46) * s, Vector3(0.55, 0.35, 0.46) * s, P.LIND, 2.41)


# Unregelmäßige, angeschrägte Steine und Schüttgut ohne Zufallszustand.
static func haufen(b: B, ort: Vector3, groesse: Vector3, farbe: Color, winkel: float) -> void:
	var unten := PackedVector3Array()
	var mitte := PackedVector3Array()
	var oben := PackedVector3Array()
	var spitze: Vector3 = ort + Vector3(-0.14, 1, 0.04) * groesse
	for i: int in 5:
		var richtung := Vector3.RIGHT.rotated(Vector3.UP, winkel + TAU * i / 5)
		var schwankung: float = sin(winkel * 3.0 + i * 5.3)
		unten.append(ort + richtung * (1 + 0.11 * schwankung) * groesse)
		mitte.append(ort + (richtung * 0.83 + Vector3.UP * (0.48 + 0.18 * schwankung)) * groesse)
		oben.append(ort + (richtung * (0.45 + 0.12 * schwankung) + Vector3.UP * (0.89 - 0.09 * schwankung)) * groesse)
	for i: int in 5:
		var n: int = (i + 1) % 5
		b.dreieck(ort, unten[n], unten[i], farbe)
		b.dreieck(unten[i], unten[n], mitte[n], farbe.darkened(0.1))
		b.dreieck(unten[i], mitte[n], mitte[i], farbe)
		b.dreieck(mitte[i], mitte[n], oben[i], farbe)
		b.dreieck(mitte[n], oben[n], oben[i], farbe)
		b.dreieck(oben[i], oben[n], spitze, farbe.lightened(0.06))
