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
		b.zylinder(0, 0.52, 0, 0.14, 0.1, 2.45, P.HOLZ, 6)
		b.quader(0, 2.5, 0, 1.86, 0.17, 0.18, P.HOLZ)
		for p: Vector3 in punkte:
			b.zylinder(p.x, p.y - 0.24, 0, 0.105, 0.08, 0.24, P.PETROL, 6)
			b.zylinder(p.x, p.y - 0.12, 0, 0.145, 0.145, 0.065, P.KALK, 6)
			if p.x != 0:
				b.balken(Vector3(0, 2.03, 0), Vector3(p.x, 2.6, 0), 0.09, 0.08, P.EISEN)
	else:
		var gross: bool = art == "mast_380"
		var hoehe: float = punkte[-1].y + 0.56
		b.gittermast(hoehe, 1.12 if gross else 0.74, 0.2 if gross else 0.16)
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
		b.quader(x, y + 0.35, z, 0.2, h - y - 0.35, 0.22, P.STAHL)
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


static func station(b: B, plan: Bauplan, art: String) -> void:
	if art == "sp":
		b.fundament(3.35, 2.66, 0.38)
		_portal(b, -0.75, 2.52, 1.12, 0.15, false)
		b.quader(0, 0.15, 0.29, 1.68, 1.16, 1.03, P.KESSEL)
		b.quader(0, 1.31, 0.29, 1.82, 0.15, 1.18, P.PETROL)
		b.quader(0, 0.51, 0.81, 0.4, 0.4, 0.06, P.GELB)
		for j: int in [-1, 0, 1]:
			b.zylinder(j * 0.55, 1.46, 0.29, 0.13, 0.095, 0.48, P.ROTBRAUN, 6)
			b.rohr(Vector3(j * 0.55, 1.94, 0.29), Vector3(j * 0.55, 2.52, -0.75), 0.055, P.EISEN)
		return
	var grenze: bool = art == "grenz"
	var gross: bool = art == "uw3"
	var s: float = 1.04 if gross else (0.96 if grenze else 0.75)
	var anzahl: int = 1 if grenze else 2
	var h: float = 6.35 if gross else (5.6 if grenze else 4.12)
	b.fundament(8.45 * s, 6.38 * s, 0.65 * s)
	_portal(b, -2.29 * s, h, 3.42 * s, 0.15, gross)
	if gross:
		_portal(b, -1.05, 4.46, 3.56, 0.15, true)
	for i: int in anzahl:
		var x: float = (i - 0.5 * (anzahl - 1)) * 3.93 * s
		_trafo(b, x, 0.86 * s, s)
		for j: int in [-1, 0, 1]:
			var u: float = x + j * 0.94 * s
			var ziel: float = 4.46 if gross else (h - 1.67 if grenze else h)
			var z: float = -1.05 if gross else -2.29 * s
			b.zylinder(u, ziel - 0.62, z, 0.132, 0.11, 0.53, P.PETROL, 6)
			b.rohr(Vector3(u, 0.15 + 3.15 * s, 1.14 * s), Vector3(u, ziel - 0.62, z), 0.048, P.EISEN, 4, false)
			if gross:
				b.rohr(Vector3(u, ziel, z), Vector3(u, h - 0.1, -2.29 * s), 0.058, P.ASPHALT, 4, false)
	# Wartungsweg und ein kurzes Geländer lassen die Zufahrt frei.
	b.quader(0, 0.15, 2.52 * s, 6.97 * s, 0.035, 0.46 * s, P.BETON)
	for seite: int in [-1, 1]:
		for i: int in 4:
			b.quader(seite * 3.88 * s, 0.15, (i - 1.5) * 1.58 * s, 0.09, 0.76 * s, 0.09, P.ASPHALT)
		b.quader(seite * 3.88 * s, 0.15 + 0.65 * s, 0, 0.1, 0.11, 4.82 * s, P.STAHL)
	if grenze:
		_grenze(b, plan, h)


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
