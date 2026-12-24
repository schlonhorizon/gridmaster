extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const Bauplan := preload("res://modelle/bauplan.gd")


static func mast(b: B, art: String, punkte: PackedVector3Array) -> void:
	if art.begins_with("portal"):
		var h: float = punkte[0].y
		var schmal: bool = art == "portal_20"
		var mitte: float = h - (0.33 if schmal else 0.48)
		_portal(b, 0, mitte, absf(punkte[0].x) + 0.37, 0, art == "portal_380")
		for punkt: Vector3 in punkte:
			b.rohr(Vector3(punkt.x, mitte, 0), punkt, 0.109, P.PETROL, 5, false)
			b.quader(punkt.x, h - 0.08, 0, 0.23, 0.12, 0.22, P.KALK)
	elif art == "mast_20":
		b.zylinder(0, 0, 0, 0.21, 0.18, 0.52, P.BETON, 6)
		b.zylinder(0, 0.52, 0, 0.12, 0.09, 2.45, P.HOLZ, 6)
		b.quader(0, 2.5, 0, 1.86, 0.17, 0.18, P.HOLZ)
		for p: Vector3 in punkte:
			b.zylinder(p.x, p.y - 0.24, 0, 0.105, 0.08, 0.24, P.PETROL, 6)
			b.zylinder(p.x, p.y - 0.12, 0, 0.145, 0.145, 0.065, P.KALK, 6)
			if p.x != 0:
				b.balken(Vector3(0, 2.03, 0), Vector3(p.x, 2.6, 0), 0.09, 0.08, P.EISEN)
	else:
		var gross: bool = art == "mast_380"
		var hoehe: float = punkte[-1].y + 0.56
		b.gittermast(hoehe, 0.98 if gross else 0.64, 0.2 if gross else 0.16)
		for p: Vector3 in punkte:
			if p.x > 0.0:
				b.quader(0, p.y + 0.38, 0, 2.0 * p.x + 0.42, 0.18, 0.23, P.STAHL)
			# Unterkante des Hängeisolators ist genau der Seilpunkt.
			b.rohr(p, p + Vector3.UP * 0.39, 0.145, P.PETROL, 4, false)
			b.dreieck(p + Vector3(-0.15, 0, 0), p + Vector3(0, 0, -0.15), p + Vector3(0.15, 0, 0), P.PETROL)
			b.dreieck(p + Vector3(-0.15, 0, 0), p + Vector3(0.15, 0, 0), p + Vector3(0, 0, 0.15), P.PETROL)
			b.rohr(Vector3(0, p.y - 0.31, 0), Vector3(p.x * 0.85, p.y + 0.42, 0), 0.092, P.ASPHALT, 3, false)


static func _portal(b: B, z: float, h: float, halbe: float, y: float, fachwerk: bool) -> void:
	for seite: int in [-1, 1]:
		var x: float = seite * halbe
		b.quader(x, y, z, 0.42, 0.35, 0.46, P.BETON)
		b.quader(x, y + 0.35, z, 0.17, h - y - 0.35, 0.18, P.STAHL)
		b.balken(Vector3(x, h - 0.67, z), Vector3(x * 0.64, h, z), 0.12, 0.105, P.ASPHALT)
		if fachwerk:
			b.quader(x, y + 0.2, z - 0.27, 0.12, h - y - 0.2, 0.12, P.ASPHALT)
	b.quader(0, h - 0.1, z, halbe * 2.0 + 0.32, 0.2, 0.26, P.STAHL)
	if fachwerk:
		b.quader(0, h - 0.62, z, halbe * 2.0 + 0.32, 0.12, 0.15, P.ASPHALT)
		for i: int in 10:
			var x: float = -halbe + i * halbe * 0.2
			var unten: float = h - 0.56
			var a := Vector3(x, h if i % 2 == 0 else unten, z)
			var c := Vector3(x + halbe * 0.2, unten if i % 2 == 0 else h, z)
			b.rohr(a, c, 0.06, P.SILBER, 3, false)


static func _trafo(b: B, x: float, z: float, s: float) -> void:
	var y: float = 0.15
	b.quader(x, y, z, 3.2 * s, 0.24 * s, 2.45 * s, P.ASPHALT)
	b.quader(x, y + 0.24 * s, z, 2.75 * s, 1.85 * s, 1.91 * s, P.KESSEL)
	b.quader(x, y + 2.09 * s, z, 2.93 * s, 0.16 * s, 2.09 * s, P.PETROL)
	# Die dunklen Kühlrippen zeichnen auch bei kleinem Maßstab ein Band.
	for i: int in 8:
		b.quader(x + (i - 3.5) * 0.36 * s, y + 0.38 * s, z + 1.02 * s, 0.23 * s, 1.35 * s, 0.55 * s, P.PETROL)
	b.rohr(Vector3(x - 1.24 * s, y + 2.42 * s, z - 0.69 * s),
			Vector3(x + 1.24 * s, y + 2.42 * s, z - 0.69 * s), 0.24 * s, P.SILBER, 8)
	for i: int in [-1, 0, 1]:
		var u: float = x + i * 0.94 * s
		var v: float = z + 0.28 * s
		var h: float = y + 2.25 * s
		b.zylinder(u, h, v, 0.21 * s, 0.135 * s, 0.8 * s, P.ROTBRAUN, 6)
		for ring: int in 2:
			b.zylinder(u, h + (0.14 + 0.34 * ring) * s, v, 0.245 * s, 0.2 * s, 0.105 * s, P.KLINKER, 6)
		b.quader(u, h + 0.8 * s, v, 0.23 * s, 0.16 * s, 0.23 * s, P.SILBER)


static func felder(art: String) -> Array[Dictionary]:
	var aus: Array[Dictionary] = []
	if art not in ["sp", "uw", "uw3"]:
		return aus
	var klein: bool = art == "sp"
	var gross: bool = art == "uw3"
	var x: float = 1.24 if klein else (3.413 if gross else 2.441)
	var schritt: float = 0.739 if klein else (1.759 if gross else 1.267)
	for s: float in [-1, 1]:
		var v: int = 0 if klein else int(gross) + int(s < 0)
		var h: float = [2.043, 3.42, 4.93][v]
		for i: int in 4:
			var ort := Vector3(x * s, 0, (i - 1.5) * schritt)
			var p := ort + Vector3.UP * h
			var d := Vector3.BACK * schritt * 0.287
			aus.append({v = v, ort = ort, richtung = Vector2(s, 0),
					seile = PackedVector3Array([p - d, p, p + d])})
	return aus


static func station(b: B, plan: Bauplan, art: String) -> void:
	if art == "grenz":
		b.fundament(8.112, 6.125, 0.624)
		_portal(b, -2.198, 5.6, 3.283, 0.15, false)
		_trafo(b, 0, 0.826, 0.96)
		_grenze(b, plan, 5.6)
		return
	var klein: bool = art == "sp"
	var gross: bool = art == "uw3"
	var n: int = 2 if gross else 1
	var s: float = 0.444 if klein else (1.057 if gross else 0.933)
	b.fundament(3.342 if klein else (8.42 if gross else 6.087),
			3.132 if klein else (7.482 if gross else 5.325), 0.347 if klein else 0.834)
	for j: int in n:
		_trafo(b, 0, (j - (n - 1) * 0.5) * 3.377, s)
	var liste: Array[Dictionary] = felder(art)
	for j: int in 2:
		var feld: Dictionary = liste[j * 4]
		var start: Vector3 = feld.ort
		var schritt: float = absf(start.z) / 1.5
		var hoehe: float = feld.seile[0].y - 0.473
		var seite: float = signf(start.x)
		var innen: float = start.x - seite * 0.218
		var farbe: Color = [P.KESSEL, P.BLAU, P.ORANGE][feld.v]
		b.quader(innen, hoehe - 0.143, 0, 0.164, 0.191, schritt * 3.92, farbe)
		for i: int in 5:
			var z: float = (i - 2) * schritt * 0.943
			b.quader(innen, 0.15, z, 0.151, hoehe - 0.177, 0.13, P.STAHL)
			b.quader(innen, 0.15, z, 0.292, 0.244, 0.253, P.SCHIEFER)
		for i: int in 4:
			var f: Dictionary = liste[4 * j + i]
			b.quader(start.x, hoehe, f.ort.z, 0.537, 0.131, schritt * 0.866, P.EISEN)
			for p: Vector3 in f.seile:
				var r: float = schritt * 0.101
				b.rohr(p - Vector3.UP * 0.37, p, r * 0.724, P.ROTBRAUN, 5, false)
				b.zylinder(p.x, p.y - 0.111, p.z, r, r, 0.111, P.KALK, 5)
			var ziel := Vector3(seite * 0.934 * s, 2.932 * s, (floori(i * 0.5) - 0.5) * 3.377 + 0.28 * s if gross else 0.28 * s)
			var a := Vector3(innen, hoehe, f.ort.z)
			b.rohr(a, ziel, 0.046, P.SCHIEFER, 4, false)


static func _grenze(b: B, plan: Bauplan, h: float) -> void:
	b.quader(0, h - 1.6, -1.94, 4.23, 1.53, 0.24, P.BLAU)
	b.quader(0, h - 1.77, -2.2, 6.72, 0.2, 0.35, P.STAHL)
	for seite: int in [-1, 1]:
		var x: float = seite * 2.59
		b.quader(x, 0.15, 0.63, 1.04, 1.58, 1.61, P.BETON)
		b.quader(x, 1.73, 0.63, 1.15, 0.15, 1.7, P.BLAU)
		b.fenster(x, 1.04, 1.45, 0.71, 0.35)
	var leuchte := B.new()
	for i: int in [-1, 1]:
		var y: float = i * 0.3
		leuchte.quader(0, y - 0.09, 0, 2.94, 0.18, 0.11, P.KALK)
		for j: int in [-1, 1]:
			leuchte.balken(Vector3(1.52 * i, y, 0), Vector3(1.06 * i, y + j * 0.24, 0), 0.12, 0.17, P.KALK)
	plan.teil("Licht1", leuchte.netz(), Vector3(0, h - 0.83, -1.79))


static func anschluss(b: B, punkte: PackedVector3Array) -> void:
	var h: float = punkte[0].y
	var r: float = absf(punkte[0].x)
	b.fundament(1.47, 1.33, 0.19)
	b.quader(0, 0.03, -0.97, 0.53, 0.126, 1.356, P.STAHL)
	b.quader(0, 0.156, -1.02, 0.254, 0.092, 1.224, P.GELB)
	b.quader(0, 0.15, 0, 1.237, 0.943, 1.141, P.KESSEL)
	b.quader(0, 1.093, 0, 1.329, 0.158, 1.232, P.PETROL)
	for i: int in 5:
		b.quader((i - 2) * 0.211, 0.312, 0.599, 0.117, 0.612, 0.136, P.PETROL)
	b.quader(0, 0.489, 0.686, 0.356, 0.313, 0.063, P.GELB)
	b.zylinder(0, 1.251, 0, r * 0.348, 0.153, h - 1.639, P.STAHL)
	for p: Vector3 in punkte:
		var kopf: Vector3 = p - Vector3.UP * 0.438
		b.balken(Vector3(0, h - 0.438, 0), kopf, 0.221, 0.178, P.EISEN)
		if h > 3:
			b.balken(Vector3(0, h - 1.21, 0), kopf, 0.107, 0.106, P.STAHL)
		b.rohr(kopf, p, 0.113, P.ROTBRAUN)
		for y: float in [0.09, 0.26]:
			b.zylinder(p.x, h - y, p.z, 0.16, 0.145, 0.071, P.KALK)
		b.rohr(Vector3(0, 1.206, 0), Vector3(p.x * 0.62, 1.353, p.z), 0.053, P.GELB)
		b.rohr(Vector3(p.x * 0.62, 1.353, p.z), kopf, 0.043, P.GELB)


static func gemeinsam(b: B, art: String, punkte: PackedVector3Array) -> void:
	var klein: bool = art.ends_with("_mv")
	var zweig: bool = art.contains("abzweig")
	var hoch: bool = art.ends_with("_ehv")
	var h: float = punkte[2].y + 0.673
	if klein:
		b.zylinder(0, 0, 0, 0.325, 0.253, 0.513, P.BETON)
		b.zylinder(0, 0.513, 0, 0.192, 0.119, h - 0.513, P.HOLZ)
	else:
		b.gittermast(h, 0.96 if hoch else 0.65, 0.176)
	var farbe: Color = P.HOLZ if klein else P.STAHL
	for i: int in punkte.size():
		var p: Vector3 = punkte[i]
		var oben := p + Vector3.UP * 0.414
		var mitte := Vector3(0, oben.y, 0)
		b.rohr(mitte, oben, 0.132, farbe, 3, false)
		b.rohr(mitte - Vector3.UP * 0.611, oben, 0.063, P.SCHIEFER, 3, false)
		var farbe_isolator: Color = P.PETROL
		if art.begins_with("mast_doppel"):
			farbe_isolator = P.GELB if i < 3 else P.KALK
		b.rohr(p, oben, 0.146, farbe_isolator, 4, false)
		b.dreieck(p, p + Vector3(0.113, 0, -0.084), p + Vector3(-0.113, 0, -0.084), P.KALK)
		if i == 2:
			b.quader(0, oben.y + 0.086, 0, 0.409, 0.176, 0.416, P.GELB if zweig or art == "mast_misch" else P.BLAU)


static func kabelende(b: B, punkte: PackedVector3Array) -> void:
	mast(b, "mast_20", punkte)
	b.platte(0, 0, 0.39, 1.48, 0.15, 1.22, 0.16, P.BETON)
	b.quader(0, 0.15, 0.55, 1.18, 0.87, 0.67, P.PETROL)
	b.quader(0, 1.02, 0.55, 1.24, 0.1, 0.74, P.SILBER)
	b.quader(0, 0.48, 0.89, 0.34, 0.27, 0.03, P.GELB)
	for p: Vector3 in punkte:
		var ende := Vector3(p.x * 0.47, 1.12, 0.55)
		var knick := Vector3(ende.x, 2.19, 0.42)
		b.rohr(p, knick, 0.053, P.EISEN, 4, false)
		b.rohr(knick, ende, 0.062, P.EISEN, 4, false)
		b.zylinder(ende.x, ende.y, ende.z, 0.13, 0.08, 0.31, P.KLINKER, 5)
