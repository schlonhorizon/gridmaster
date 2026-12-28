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


static func flur(b: B, art: String) -> void:
	match art:
		"acker", "kornfeld":
			var boden: Color = P.ERDE.lerp(P.WIESE, 0.32) if art == "acker" else P.SAND.lerp(P.LIND, 0.48)
			b.platte(0, 0, 0, 7.46, 0.053, 5.38, 0.32, boden)
			for i: int in 11:
				var x: float = (i - 5) * 0.65
				var rand: float = 0.23 if art == "kornfeld" else 0.14
				var links := Vector3(x - rand, 0.053, 2.44)
				var mitte := Vector3(x, 0.136 if art == "acker" else 0.21, 2.44)
				var rechts := Vector3(x + rand, 0.053, 2.44)
				var lang := Vector3.FORWARD * 4.88
				b.flaeche(links, mitte, mitte + lang, links + lang, boden.darkened(0.081))
				b.flaeche(mitte, rechts, rechts + lang, mitte + lang, boden.lightened(0.046))
				b.dreieck(links, rechts, mitte, boden)
				b.dreieck(links + lang, mitte + lang, rechts + lang, boden)
		"hecke":
			for i: int in 7:
				var x: float = (i - 3) * 0.89
				var gruen: Color = P.NADEL.lerp(P.LAUB, 0.42 + sin(i * 3.78) * 0.14)
				haufen(b, Vector3(x * 0.94, 0, sin(i * 2.91) * 0.09), Vector3(0.69, 0.79 + 0.13 * cos(i * 4.0), 0.54), gruen, 0.8 * i)
		"einzelhof":
			b.platte(0, 0, 0, 4.97, 0.071, 3.93, 0.61, P.ERDE.lerp(P.LIND, 0.33))
			b.quader(-0.88, 0.07, -0.61, 2.32, 1.21, 1.62, P.PUTZ)
			b.dach(-0.88, 1.28, -0.61, 2.58, 0.85, 1.91, P.ROTBRAUN, P.SAND)
			b.fensterband(Vector3(-1.91, 0.66, 0.212), Vector3(0.14, 0.66, 0.212), 0.37, 3, 0.22)
			b.quader(-0.88, 0.07, 0.22, 0.52, 0.99, 0.08, P.HOLZ)
			b.quader(-1.58, 1.73, -0.87, 0.26, 0.64, 0.28, P.KLINKER)
			b.quader(1.33, 0.07, 0.01, 1.32, 1.43, 2.29, P.HOLZ)
			var dach := B.new()
			dach.dach(0, 0, 0, 2.51, 0.69, 1.53, P.SCHIEFER, P.BRETTER)
			b.einsetzen(dach, Vector3(1.33, 1.5, 0.01), PI * 0.5)
			b.quader(1.33, 0.07, 1.16, 1.08, 1.2, 0.09, P.BRETTER)
			for i: int in 2:
				b.rohr(Vector3(-1.97 + i * 0.69, 0.4, 0.87), Vector3(-1.97 + i * 0.69, 0.4, 1.48), 0.33, P.SAND, 8)
		"bootssteg":
			for i: int in 16:
				b.quader(0, 0.37, -2.72 + i * 0.36, 1.23 if i < 13 else 3.26, 0.137, 0.342, P.BRETTER.lerp(P.STEIN, 0.34 + 0.12 * (i % 3)))
			for s: float in [-1, 1]:
				b.quader(s * 0.47, 0.19, 0, 0.14, 0.18, 5.66, P.HOLZ)
				for z: float in [-2.46, 0, 2.46]:
					b.zylinder(s * (1.39 if z > 1 else 0.58), 0, z, 0.111, 0.12, 0.79, P.HOLZ, 6)


# Raster 2 × 2. Die Sichtseite liegt bei +Z, die Außenecke zusätzlich bei +X.
static func terrasse(b: B, art: String) -> void:
	var lagen: int = 3 if art.ends_with("_1") else 6
	var ecke: bool = "_ecke_" in art
	var ende: bool = "_ende_" in art
	for i: int in (4 if ende else 1):
		var w: float = 0.5 if ende else 2
		var x: float = -1 + w * (i + 0.5)
		var n: int = ceili(lagen * (4 - i) / 4.0)
		var h: float = n * 0.24
		b.quader(x, 0, -0.07, w, h - 0.08, 1.86, P.STEIN)
		var abzug: float = 0.235 if ecke else 0.0
		b.quader(x - abzug * 0.5, h - 0.08, -0.12, w - abzug, 0.08, 1.76, P.MOOS)
		_mauer(b, x, w, n, false)
		if ende and i > 0:
			busch(b, Vector3(x, h, 0.21 - 0.29 * (i % 2)), 0.25)
	if ecke:
		_mauer(b, -0.125, 1.75, lagen, true)


static func _mauer(b: B, mitte: float, w: float, lagen: int, quer: bool) -> void:
	for i: int in lagen:
		var decke: bool = i == lagen - 1
		var anzahl: int = ceili(w / 0.7)
		var kante: float = 0.86 + (0.011 if decke else 0.0)
		for j: int in anzahl:
			var a: float = w * j / anzahl
			var c: float = w * (j + 1) / anzahl
			if i % 2 == 1:
				a += 0.17 if j > 0 else 0.0
				c += 0.17 if j < anzahl - 1 else 0.0
			var p: float = mitte - w / 2 + (a + c) / 2
			var farbe: Color = P.BETON if decke else P.GRANIT.lerp(P.STEIN, 0.24 * ((i + j) % 4))
			var l: float = c - a - 0.012
			var t: float = 0.24 if decke else 0.21
			b.quader(kante if quer else p, i * 0.24, p if quer else kante,
					t if quer else l, 0.24, l if quer else t, farbe)


## Kleine Gruppen für MultiMesh. Graugrünes Laub und wenig Kontrast zum Land.
static func nordflur(b: B, art: String) -> void:
	var gras: Color = P.LAUB.lerp(P.KIES, 0.32)
	match art:
		"marschhof":
			b.platte(0, 0, 0, 5.79, 0.07, 3.91, 0.65, P.ERDE.lerp(gras, 0.5))
			b.quader(0, 0.07, -0.5, 4.52, 1.05, 2.13, P.KLINKER.lerp(P.STEIN, 0.48))
			b.walmdach(0, 1.12, -0.5, 4.96, 1.31, 2.58, 2.79, P.SCHIEFER.lerp(P.HOLZ, 0.28))
			b.quader(-1.04, 0.07, 0.59, 1.35, 1, 0.11, P.HOLZ)
			b.fensterband(Vector3(0.08, 0.45, 0.59), Vector3(2.07, 0.45, 0.59), 0.44, 3, 0.19)
			b.quader(1.13, 1.82, -0.47, 0.24, 0.87, 0.29, P.ROTBRAUN)
			b.quader(-1.04, 0.07, 1.26, 1.41, 0.017, 1.38, P.SCHOTTER)
			for i: int in 3:
				_krone(b, Vector3(0.52 + i * 0.67, 0.43, 1.45), Vector3(0.53, 0.42, 0.48), P.MOOS, i)
		"weide", "saatfeld":
			var weide: bool = art == "weide"
			var farbe: Color = gras if weide else P.SAND.lerp(P.MOOS, 0.4)
			b.platte(0, 0, 0, 7.3, 0.049, 5.3, 0.38, farbe)
			if weide:
				for i: int in 8:
					b.quader(-3.15 + i * 0.9, 0.049, -2.31, 0.091, 0.54, 0.09, P.HOLZ)
				b.quader(0, 0.39, -2.31, 6.32, 0.1, 0.071, P.BRETTER)
				var herde := B.new()
				nordflur(herde, "schafherde")
				b.einsetzen(herde, Vector3(0, 0.049, 0.23), 0, 0.84)
			else:
				for i: int in 5:
					b.quader(0, 0.049, -2 + i, 6.97, 0.024, 0.48, farbe.darkened(0.064))
				for p: Vector2 in [Vector2(-2, 1.07), Vector2(0.45, -1.32), Vector2(2.13, 0.7)]:
					b.rohr(Vector3(p.x, 0.45, p.y - 0.36), Vector3(p.x, 0.45, p.y + 0.36), 0.39, P.SAND, 8)
		"waldstueck":
			for i: int in 11:
				var p: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i) * sqrt(i) * 0.82
				var h: float = 1.97 + 0.36 * (i * 3 % 5)
				var farbe: Color = P.FICHTE.lerp(P.MOOS, (i % 4) * 0.22).lerp(P.STEIN, 0.18)
				b.zylinder(p.x, 0, p.z, 0.13, 0.09, 1.12, P.HOLZ, 4)
				if i % 3 == 0:
					_krone(b, p + Vector3.UP * 1.54, Vector3(1, 1.11, 0.93), farbe, i)
				else:
					b.zylinder(p.x, 0.46, p.z, 0.91, 0, h, farbe, 6)
					b.zylinder(p.x, 1.21, p.z, 0.72, 0, h - 0.3, farbe.lightened(0.046), 6)
		"feldweg":
			b.quader(0, 0, 0, 1.23, 0.042, 8, gras)
			for s: float in [-1, 1]:
				b.quader(0.32 * s, 0.042, 0, 0.35, 0.019, 8, P.KIES.lerp(P.ERDE, 0.43))
		"schaf":
			_schaf(b)
		"schafherde":
			var schaf := B.new()
			_schaf(schaf)
			var orte: Array[Vector2] = [Vector2(-2.04, 0.13), Vector2(-0.67, -1.16),
					Vector2(0, 0.56), Vector2(1.42, 1.21), Vector2(2.06, -0.87)]
			for i: int in orte.size():
				b.einsetzen(schaf, Vector3(orte[i].x, 0, orte[i].y), i * 1.38, 0.69 if i == 2 else 1.0)


static func _schaf(b: B) -> void:
	_krone(b, Vector3(0, 0.46, 0), Vector3(0.39, 0.37, 0.58), P.KALK, 0.43)
	b.quader(0, 0.39, 0.49, 0.34, 0.35, 0.32, P.EISEN)
	b.quader(0, 0.62, 0.43, 0.56, 0.086, 0.15, P.SCHIEFER)
	for x: float in [-0.16, 0.16]:
		for z: float in [-0.25, 0.25]:
			b.quader(x, 0, z, 0.091, 0.35, 0.099, P.SCHIEFER)
