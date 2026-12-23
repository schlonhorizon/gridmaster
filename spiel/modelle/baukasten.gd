extends RefCounted
## Ein Baukasten sammelt die Flächen eines Meshes. Quader und Rundkörper
## beginnen mittig an der Unterkante. Die Vorderseite liegt in Richtung +Z.

const P := preload("res://modelle/palette.gd")

static var _material: StandardMaterial3D
var _punkte := PackedVector3Array()
var _normalen := PackedVector3Array()
var _farben := PackedColorArray()
var _indizes := PackedInt32Array()


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.88
	return _material


func netz() -> ArrayMesh:
	var daten: Array = []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = _punkte
	daten[Mesh.ARRAY_NORMAL] = _normalen
	daten[Mesh.ARRAY_COLOR] = _farben
	daten[Mesh.ARRAY_INDEX] = _indizes
	var ergebnis := ArrayMesh.new()
	ergebnis.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	ergebnis.surface_set_material(0, material())
	return ergebnis


# Die Aufrufer geben die Ecken mathematisch positiv an. Für Godot kehren
# wir die Reihenfolge der Indizes um. Jede Fläche hat eine eigene Normale.
func dreieck(a: Vector3, b: Vector3, c: Vector3, farbe: Color) -> void:
	var i: int = _punkte.size()
	var n: Vector3 = (b - a).cross(c - a).normalized()
	_punkte.append_array([a, b, c])
	_normalen.append_array([n, n, n])
	_farben.append_array([farbe, farbe, farbe])
	_indizes.append_array([i, i + 2, i + 1])


func flaeche(a: Vector3, b: Vector3, c: Vector3, d: Vector3, farbe: Color) -> void:
	var i: int = _punkte.size()
	var n: Vector3 = (b - a).cross(c - a).normalized()
	_punkte.append_array([a, b, c, d])
	_normalen.append_array([n, n, n, n])
	_farben.append_array([farbe, farbe, farbe, farbe])
	_indizes.append_array([i, i + 2, i + 1, i, i + 3, i + 2])


func quader(x: float, y: float, z: float, breite: float, hoehe: float, tiefe: float, farbe: Color) -> void:
	var a := Vector3(x - breite * 0.5, y, z + tiefe * 0.5)
	var b: Vector3 = a + Vector3.RIGHT * breite
	var c: Vector3 = b + Vector3.FORWARD * tiefe
	var d: Vector3 = a + Vector3.FORWARD * tiefe
	var h := Vector3.UP * hoehe
	flaeche(a, b, b + h, a + h, farbe)
	flaeche(b, c, c + h, b + h, farbe)
	flaeche(c, d, d + h, c + h, farbe)
	flaeche(d, a, a + h, d + h, farbe)
	flaeche(a + h, b + h, c + h, d + h, farbe)
	flaeche(d, c, b, a, farbe)


func dach(x: float, y: float, z: float, breite: float, hoehe: float, tiefe: float, farbe: Color, giebel: Color) -> void:
	var a := Vector3(x - breite * 0.5, y, z + tiefe * 0.5)
	var b: Vector3 = a + Vector3.RIGHT * breite
	var c: Vector3 = b + Vector3.FORWARD * tiefe
	var d: Vector3 = a + Vector3.FORWARD * tiefe
	var links := Vector3(a.x, y + hoehe, z)
	var rechts := Vector3(b.x, y + hoehe, z)
	flaeche(a, b, rechts, links, farbe)
	flaeche(c, d, links, rechts, farbe)
	dreieck(b, c, rechts, giebel)
	dreieck(d, a, links, giebel)
	flaeche(d, c, b, a, farbe)


func zylinder(x: float, y: float, z: float, unten: float, oben: float, hoehe: float, farbe: Color, ecken: int = 8) -> void:
	var a := Vector3(x, y, z)
	var b := Vector3(x, y + hoehe, z)
	rund(a, b, unten, oben, farbe, ecken, true)


func rohr(a: Vector3, b: Vector3, radius: float, farbe: Color, ecken: int = 6, deckel: bool = true) -> void:
	rund(a, b, radius, radius, farbe, ecken, deckel)


func rund(a: Vector3, b: Vector3, unten: float, oben: float, farbe: Color, ecken: int, deckel: bool, innen: bool = false) -> void:
	var achse: Vector3 = (b - a).normalized()
	var start: Vector3 = achse.cross(Vector3.BACK if absf(achse.z) < 0.9 else Vector3.UP).normalized()
	var alt: Vector3 = start
	for i: int in range(1, ecken + 1):
		var neu: Vector3 = start.rotated(achse, TAU * i / ecken)
		var u: Vector3 = a + alt * unten
		var v: Vector3 = a + neu * unten
		var w: Vector3 = b + neu * oben
		var t: Vector3 = b + alt * oben
		if oben == 0.0:
			dreieck(u, v, b, farbe)
		else:
			if innen:
				flaeche(t, w, v, u, farbe)
			else:
				flaeche(u, v, w, t, farbe)
			if deckel:
				dreieck(b, t, w, farbe)
		if deckel:
			dreieck(a, v, u, farbe)
		alt = neu


func kuehlturm(x: float, y: float, z: float, s: float) -> void:
	var basis := Vector3(x, y, z)
	var n: int = 14
	zylinder(x, y, z, 2.01 * s, 2.01 * s, 0.19 * s, P.ASPHALT, n)
	for i: int in n:
		var winkel: float = TAU * i / n
		var unten: Vector3 = basis + Vector3.RIGHT.rotated(Vector3.UP, winkel) * 1.86 * s + Vector3.UP * 0.16 * s
		var oben: Vector3 = basis + Vector3.UP * 0.78 * s
		for seite: int in [-1, 1]:
			var ende: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, winkel + seite * PI / n)
			rohr(unten, oben + ende * 1.82 * s, 0.09 * s, P.STEIN, 3, false)
	# Die Schalung folgt dem Profil vom breiten Sockel zur Taille.
	var profil := PackedVector2Array([
		Vector2(0.72, 1.9), Vector2(0.91, 1.9), Vector2(1.81, 1.53),
		Vector2(2.94, 1.28), Vector2(3.84, 1.21), Vector2(4.72, 1.25),
		Vector2(5.58, 1.44), Vector2(5.7, 1.49),
	])
	for i: int in range(1, profil.size()):
		var a: Vector2 = profil[i - 1] * s
		var b: Vector2 = profil[i] * s
		var farbe: Color = P.SCHOTTER if i in [1, 7] else P.BETON
		rund(basis + Vector3.UP * a.x, basis + Vector3.UP * b.x, a.y, b.y, farbe, n, false)
	# Innenwand, dunkle Tiefe und breite, nach oben gerichtete Laibung.
	var rand: Vector3 = basis + Vector3.UP * 5.7 * s
	var innen: Vector3 = basis + Vector3.UP * 3.84 * s
	rund(rand, innen, 1.33 * s, 1.06 * s, P.ASPHALT, n, false, true)
	for i: int in n:
		var links: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / n) * s
		var rechts: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / n) * s
		flaeche(rand + links * 1.49, rand + rechts * 1.49, rand + rechts * 1.33, rand + links * 1.33, P.KALK)
		dreieck(innen, innen + links * 1.06, innen + rechts * 1.06, P.EISEN)


func gittermast(hoehe: float, fuss: float, kopf: float) -> void:
	# Unter dem ersten Ausleger verjüngt sich der Schaft stärker.
	var knick: float = hoehe * 0.64
	for i: int in 4:
		var richtung := Vector3(1, 0, 1).rotated(Vector3.UP, PI * 0.5 * i)
		var a: Vector3 = richtung * fuss + Vector3.UP * 0.12
		var b: Vector3 = richtung * kopf * 1.7 + Vector3.UP * knick
		var c: Vector3 = richtung * kopf + Vector3.UP * hoehe
		quader(a.x, 0, a.z, 0.4, 0.23, 0.4, P.BETON)
		rohr(a, b, 0.115, P.ASPHALT, 4, false)
		rohr(b, c, 0.095, P.ASPHALT, 4, false)
		for j: int in 3:
			var u: Vector3 = a.lerp(b, j * 0.5)
			var v: Vector3 = a.lerp(b, (j + 1) * 0.5) if j < 2 else c
			rohr(u, v.rotated(Vector3.UP, PI * 0.5), 0.064, P.STAHL, 3, false)
			rohr(u.rotated(Vector3.UP, PI * 0.5), v, 0.064, P.STAHL, 3, false)


func balken(a: Vector3, b: Vector3, breite: float, hoehe: float, farbe: Color, deckel: bool = true) -> void:
	var achse: Vector3 = (b - a).normalized()
	var seite: Vector3 = achse.cross(Vector3.UP if absf(achse.y) < 0.99 else Vector3.BACK).normalized()
	var u: Vector3 = seite * breite * 0.5
	var v: Vector3 = achse.cross(seite) * hoehe * 0.5
	var ecken := PackedVector3Array([-u - v, u - v, u + v, -u + v])
	for i: int in 4:
		var s: Vector3 = ecken[i]
		var t: Vector3 = ecken[(i + 1) % 4]
		flaeche(a + s, a + t, b + t, b + s, farbe)
	if deckel:
		flaeche(a + ecken[3], a + ecken[2], a + ecken[1], a + ecken[0], farbe)
		flaeche(b + ecken[0], b + ecken[1], b + ecken[2], b + ecken[3], farbe)


# Konvexer Grundriss, von oben mathematisch positiv. Die ersten
# beiden Ecken der Vorderkante liegen also links und rechts bei +Z.
func prisma(umriss: PackedVector3Array, versatz: Vector3, farbe: Color) -> void:
	for i: int in umriss.size():
		var a: Vector3 = umriss[i]
		var b: Vector3 = umriss[(i + 1) % umriss.size()]
		flaeche(a, b, b + versatz, a + versatz, farbe)
		if i >= 1 and i < umriss.size() - 1:
			dreieck(umriss[0] + versatz, a + versatz, b + versatz, farbe)
			dreieck(umriss[0], b, a, farbe)


func platte(x: float, y: float, z: float, breite: float, hoehe: float, tiefe: float, ecke: float, farbe: Color) -> void:
	var l: float = x - breite * 0.5
	var r: float = x + breite * 0.5
	var v: float = z + tiefe * 0.5
	var h: float = z - tiefe * 0.5
	prisma([
		Vector3(l + ecke, y, v), Vector3(r - ecke, y, v), Vector3(r, y, v - ecke),
		Vector3(r, y, h + ecke), Vector3(r - ecke, y, h), Vector3(l + ecke, y, h),
		Vector3(l, y, h + ecke), Vector3(l, y, v - ecke),
	], Vector3.UP * hoehe, farbe)


func fundament(breite: float, tiefe: float, ecke: float = 0.4, farbe: Color = P.KIES) -> void:
	platte(0, 0, 0, breite, 0.1, tiefe, ecke, P.STAHL)
	platte(0, 0.1, 0, breite - 0.08, 0.05, tiefe - 0.08, ecke, farbe)


func fenster(x: float, y: float, z: float, breite: float, hoehe: float, farbe: Color = P.GLAS) -> void:
	var a := Vector3(x - breite * 0.5, y, z)
	var b: Vector3 = a + Vector3.RIGHT * breite
	flaeche(a, b, b + Vector3.UP * hoehe, a + Vector3.UP * hoehe, farbe)


func fensterband(a: Vector3, b: Vector3, hoehe: float, anzahl: int, spalt: float, farbe: Color = P.GLAS) -> void:
	var schritt: Vector3 = (b - a) / anzahl
	var rand: Vector3 = schritt.normalized() * spalt * 0.5
	var oben: Vector3 = Vector3.UP * hoehe
	for i: int in anzahl:
		var links: Vector3 = a + i * schritt + rand
		var rechts: Vector3 = a + (i + 1) * schritt - rand
		flaeche(links, rechts, rechts + oben, links + oben, farbe)


func walmdach(x: float, y: float, z: float, breite: float, hoehe: float, tiefe: float, first: float, farbe: Color) -> void:
	var a := Vector3(x - breite * 0.5, y, z + tiefe * 0.5)
	var b: Vector3 = a + Vector3.RIGHT * breite
	var c: Vector3 = b + Vector3.FORWARD * tiefe
	var d: Vector3 = a + Vector3.FORWARD * tiefe
	var l := Vector3(x - first * 0.5, y + hoehe, z)
	var r := Vector3(x + first * 0.5, y + hoehe, z)
	if first > 0.0:
		flaeche(a, b, r, l, farbe)
		flaeche(c, d, l, r, farbe)
	else:
		dreieck(a, b, l, farbe)
		dreieck(c, d, l, farbe)
	dreieck(b, c, r, farbe)
	dreieck(d, a, l, farbe)
	flaeche(d, c, b, a, farbe)


# Wiederverwendbare Teile wie ein Frachter am Kai werden direkt in die
# Fläche des Bauwerks übernommen. So entstehen keine weiteren Zeichenaufrufe.
func einsetzen(teil: RefCounted, ort: Vector3, winkel: float = 0.0, s: float = 1.0) -> void:
	var start: int = _punkte.size()
	var drehung := Basis(Vector3.UP, winkel)
	for punkt: Vector3 in teil._punkte:
		_punkte.append(ort + drehung * punkt * s)
	for normale: Vector3 in teil._normalen:
		_normalen.append(drehung * normale)
	_farben.append_array(teil._farben)
	for index: int in teil._indizes:
		_indizes.append(start + index)


func kuppel(x: float, y: float, z: float, radius: float, hoehe: float, farbe: Color, ecken: int, ringe: int) -> void:
	var basis := Vector3(x, y, z)
	var unten: Vector3 = basis
	var r: float = radius
	for i: int in range(1, ringe + 1):
		var winkel: float = PI * 0.5 * i / ringe
		var oben: Vector3 = basis + Vector3.UP * hoehe * sin(winkel)
		var neu: float = 0.0 if i == ringe else radius * cos(winkel)
		rund(unten, oben, r, neu, farbe, ecken, false)
		unten = oben
		r = neu


func gelaender(a: Vector3, b: Vector3, hoehe: float, felder: int, farbe: Color, dicke: float = 0.08) -> void:
	var h: Vector3 = Vector3.UP * hoehe
	for i: int in range(felder + 1):
		var ort: Vector3 = a.lerp(b, float(i) / felder)
		quader(ort.x, ort.y, ort.z, dicke, hoehe, dicke, P.ASPHALT)
	balken(a + h, b + h, dicke, dicke, farbe)
