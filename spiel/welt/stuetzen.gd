class_name Stuetzen
extends RefCounted
## Woran Seile haengen: Masten fuer eine oder zwei Leitungen, Anschlussmasten an Gebaeuden, Felder in Umspannwerken.
## Liefert spiel/modelle/ ein Teil selbst, gilt das. Sonst stehen hier einfache Uebergangsmodelle.

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const KV := ["mv", "hv", "ehv"]
## Seilpunkte der Uebergangsmasten. Bei Doppelmasten zuerst System 1, dann System 2, wie abgesprochen.
const SITZE := {
	mast_doppel_mv = [Vector3(-1.35, 2.8, 0), Vector3(-0.9, 3.55, 0), Vector3(-0.45, 2.8, 0), Vector3(0.45, 2.8, 0), Vector3(0.9, 3.55, 0), Vector3(1.35, 2.8, 0)],
	mast_doppel_hv = [Vector3(-2.5, 5.3, 0), Vector3(-1.2, 5.3, 0), Vector3(-2.0, 7.0, 0), Vector3(-0.95, 7.0, 0), Vector3(1.2, 5.3, 0), Vector3(2.5, 5.3, 0), Vector3(0.95, 7.0, 0), Vector3(2.0, 7.0, 0)],
	mast_doppel_ehv = [Vector3(-3.6, 8, 0), Vector3(-1.9, 8, 0), Vector3(-3.0, 9.8, 0), Vector3(-1.6, 9.8, 0), Vector3(-2.4, 11.3, 0), Vector3(-1.2, 11.3, 0),
		Vector3(1.9, 8, 0), Vector3(3.6, 8, 0), Vector3(1.6, 9.8, 0), Vector3(3.0, 9.8, 0), Vector3(1.2, 11.3, 0), Vector3(2.4, 11.3, 0)],
	mast_misch = [Vector3(-1.6, 5.4, 0), Vector3(1.6, 5.4, 0), Vector3(-1, 7, 0), Vector3(1, 7, 0), Vector3(-1.35, 3.1, 0), Vector3(-0.75, 3.1, 0), Vector3(1.15, 3.1, 0)],
}
## Am Anschlussmast kommen Seile aus jeder Richtung an: quer zur Leitung und hoch, unten links, unten rechts, oben links, oben rechts
const ANSCHLUSS := [
	[Vector2(-0.42, 2.7), Vector2(0, 3.05), Vector2(0.42, 2.7)],
	[Vector2(-0.62, 4.35), Vector2(0.62, 4.35), Vector2(-0.4, 5.05), Vector2(0.4, 5.05)],
	[Vector2(-1.2, 6.0), Vector2(1.2, 6.0), Vector2(-0.95, 6.9), Vector2(0.95, 6.9), Vector2(-0.6, 7.8), Vector2(0.6, 7.8)],
]
## Umspannwerke: je Seite [Ebene, Richtung in z, Abstand z, Hoehe, Plaetze quer, halbe Breite der Seile]
const WERKE := {
	sp = [[0, -1, 0.75, 2.6, [-0.78, 0.0, 0.78], 0.24], [0, 1, 1.08, 2.45, [-0.78, 0.0, 0.78], 0.24]],
	uw = [[1, -1, 1.72, 4.2, [-1.92, -0.64, 0.64, 1.92], 0.45], [0, 1, 2.12, 2.65, [-2.1, -0.7, 0.7, 2.1], 0.4]],
	uw3 = [[2, -1, 2.38, 6.45, [-2.7, -0.9, 0.9, 2.7], 0.68], [1, 1, 2.95, 4.35, [-2.85, -0.95, 0.95, 2.85], 0.6]],
	grenz = [[1, -1, 2.2, 5.7, [-2.1, -0.7, 0.7, 2.1], 0.45], [2, -1, 2.2, 5.7, [-1.6, 1.6], 0.7], [0, -1, 2.2, 5.7, [-2.1, -0.7, 0.7, 2.1], 0.35]],
}
## Portale an der Unterspannungsseite, die den Werken von Codex noch fehlen: Hoehe, halbe Breite
const VORFELD := {sp = [2.25, 1.15], uw = [2.45, 2.62], uw3 = [4.1, 3.6]}

static var _netze: Dictionary = {}
static var _kann: Dictionary = {}
static var _felder: Dictionary = {}


static var _mass := 0.0


## Masten sollen etwa 30 % kleiner sein. Bis die Modelle das selbst sind, werden sie hier verkleinert.
static func mass() -> float:
	if _mass == 0.0:
		_mass = 0.7 if Modelle.netz("mast_110").get_aabb().size.y > 6.6 else 1.0
	return _mass


static func modelle() -> GDScript:
	return load("res://modelle/modelle.gd")


## Hat spiel/modelle/ diese Funktion schon?
static func kann(name_: String) -> bool:
	if _kann.is_empty():
		for m: Dictionary in modelle().get_script_method_list():
			_kann[m.name] = true
	return _kann.has(name_)


# ---------- Masten ----------
## Welcher Mast diese Spannungen zusammen traegt, die hoechste zuerst. Leer, wenn es keinen gibt.
static func mast(ebenen: Array) -> String:
	if ebenen.size() == 1:
		return "mast_" + Leitungen.EBENE[ebenen[0]]
	if ebenen.size() == 2:
		if ebenen[0] == ebenen[1]:
			return "mast_doppel_" + KV[ebenen[0]]
		if ebenen.max() == 1:
			return "mast_misch"
	return ""


static func sitze(art: String) -> PackedVector3Array:
	var aus := PackedVector3Array()
	for q: Vector3 in Modelle.SEILPUNKTE.get(art, SITZE.get(art, [])):
		aus.append(q)
	return aus


## Die Seilpunkte einer Leitung an einem Mast. links gilt in Blickrichtung des Masts.
static func sitze_fuer(art: String, v: int, links: bool) -> PackedVector3Array:
	var alle := sitze(art)
	if art == "mast_misch":
		## Oben 110 kV, unten 20 kV
		var liste := Array(alle)
		liste.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
		return PackedVector3Array(liste.slice(0, 4) if v == 1 else liste.slice(4))
	if not art.begins_with("mast_doppel") and not art.ends_with("_2"):
		return alle
	var halb := alle.size() >> 1
	var eins := alle.slice(0, halb)
	var summe := 0.0
	for q in eins:
		summe += q.x
	return eins if (summe < 0.0) == links else alle.slice(halb)


## Bringt Seilpunkte in die feste Reihenfolge links nach rechts, unten nach oben, gesehen in Laufrichtung u.
## So verdreht sich zwischen zwei Masten kein Seil.
static func ordne(punkte: PackedVector3Array, u: Vector2) -> PackedVector3Array:
	var n := Vector2(-u.y, u.x)
	var quer := func(a: Vector3, b: Vector3) -> bool: return a.x * n.x + a.z * n.y < b.x * n.x + b.z * n.y
	var liste := Array(punkte)
	if liste.size() == 3:
		liste.sort_custom(quer)
		return PackedVector3Array(liste)
	liste.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var aus := PackedVector3Array()
	for i in range(0, liste.size(), 2):
		var paar := liste.slice(i, i + 2)
		paar.sort_custom(quer)
		for q: Vector3 in paar:
			aus.append(q)
	return aus


## Wie ordne, fuer Seile, die alle gleich hoch an einem Balken haengen: aussen die unteren, innen die oberen.
static func ordne_balken(punkte: PackedVector3Array, u: Vector2) -> PackedVector3Array:
	var n := Vector2(-u.y, u.x)
	var liste := Array(punkte)
	liste.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x * n.x + a.z * n.y < b.x * n.x + b.z * n.y)
	if liste.size() == 3:
		return PackedVector3Array(liste)
	var aus := PackedVector3Array()
	for i in liste.size() >> 1:
		aus.append(liste[i])
		aus.append(liste[liste.size() - 1 - i])
	return aus


# ---------- Anschluss eines Bauwerks ----------
static func ist_werk(k: String) -> bool:
	return WERKE.has(k)


## Felder eines Umspannwerks ohne Drehung: [{v, ort, richtung, seile}]
static func felder(k: String) -> Array:
	if _felder.has(k):
		return _felder[k]
	var aus: Array = []
	if kann("felder"):
		for f: Dictionary in modelle().call("felder", k):
			var e: Dictionary = f.duplicate()
			if int(e.v) > 2:
				e.v = {20: 0, 110: 1, 380: 2}[int(e.v)]
			aus.append(e)
	if aus.is_empty():
		for s: Array in WERKE.get(k, []):
			var n: int = [3, 4, 6][s[0]]
			for x: float in s[4]:
				var seile := PackedVector3Array()
				for i in n:
					seile.append(Vector3(x + lerpf(-s[5], s[5], i / (n - 1.0)), s[3], s[1] * s[2]))
				aus.append({v = s[0], ort = Vector3(x, 0, s[1] * s[2]), richtung = Vector2(0, s[1]), seile = seile})
	_felder[k] = aus
	return aus


## Seilpunkte am Anschlussmast bei p fuer eine Leitung, die in Richtung u laeuft
static func anschluss_punkte(p: Vector3, u: Vector2, v: int) -> PackedVector3Array:
	var n := Vector2(-u.y, u.x)
	var aus := PackedVector3Array()
	var art: String = "anschluss_" + KV[v]
	var liste: Array = Array(ANSCHLUSS[v])
	if Modelle.SEILPUNKTE.has(art):
		liste = Array(Modelle.SEILPUNKTE[art]).map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.y))
	for q: Vector2 in liste:
		aus.append(p + Vector3(n.x * q.x, q.y, n.y * q.x) * mass())
	return aus if not Modelle.SEILPUNKTE.has(art) else ordne(aus, u)


# ---------- Modelle ----------
static func netz(art: String) -> Mesh:
	if art in Modelle.arten():
		return Modelle.netz(art)
	if not _netze.has(art):
		var b := B.new()
		if art.begins_with("anschluss_"):
			_anschluss(b, KV.find(art.trim_prefix("anschluss_")))
		elif art.begins_with("abzweig_"):
			_anschluss(b, KV.find(art.trim_prefix("abzweig_")), false)
		elif art.begins_with("vorfeld_"):
			_vorfeld(b, art.trim_prefix("vorfeld_"))
		else:
			_doppelmast(b, art)
		_netze[art] = b.netz()
	return _netze[art]


## Umspannwerke bekommen vorn ein Portal fuer die niedrigere Spannung, bis Codex Felder liefert.
static func ergaenze(m: Node3D, k: String) -> void:
	if not VORFELD.has(k) or kann("felder"):
		return
	var g := MeshInstance3D.new()
	g.name = "Vorfeld"
	g.mesh = netz("vorfeld_" + k)
	m.add_child(g)


static func _vorfeld(b: B, k: String) -> void:
	var h: float = VORFELD[k][0]
	var w: float = VORFELD[k][1]
	var s: Array = WERKE[k][1]
	var z: float = s[2]
	for seite: int in [-1, 1]:
		b.quader(seite * w, 0.15, z, 0.36, 0.2, 0.36, P.BETON)
		b.quader(seite * w, 0.35, z, 0.17, h - 0.35, 0.19, P.STAHL)
	b.quader(0, h - 0.09, z, w * 2.0 + 0.24, 0.18, 0.2, P.STAHL)
	for x: float in s[4]:
		for i in 3:
			var q: float = x + (i - 1) * float(s[5])
			b.zylinder(q, h + 0.05, z, 0.09, 0.07, float(s[3]) - h - 0.05, P.KALK, 6)


static func _anschluss(b: B, v: int, haus: bool = true) -> void:
	var h: float = [2.62, 4.75, 7.5][v]
	b.quader(0, -0.3, 0, 0.62 + v * 0.2, 0.55, 0.62 + v * 0.2, P.BETON)
	b.zylinder(0, 0.25, 0, 0.15 + v * 0.07, 0.11 + v * 0.05, h - 0.25, P.STAHL, 8)
	var ringe: Array = [[0.42, 2.45]]
	if v == 1:
		ringe = [[0.62, 4.1], [0.4, 4.8]] + ([[0.42, 2.45]] if haus else [])
	elif v == 2:
		ringe = [[1.2, 5.75], [0.95, 6.65], [0.6, 7.55]]
	for r: Array in ringe:
		b.zylinder(0, r[1] - 0.03, 0, r[0] + 0.05, r[0] + 0.05, 0.07, P.STAHL, 12)
		for i in 6:
			var u := Vector2.from_angle(TAU * i / 6.0) * float(r[0])
			b.zylinder(u.x, r[1] + 0.05, u.y, 0.085, 0.065, 0.2, P.KALK, 6)
	b.zylinder(0, h, 0, 0.09, 0.07, 0.4, P.KALK, 6)
	if not haus:
		return
	## Trafohaeuschen daneben, von dort geht das Kabel ins Gebaeude (Richtung -Z).
	var g := 0.8 + v * 0.35
	b.quader(0.62 + g * 0.5, -0.3, -0.1, g + 0.2, 0.4, g * 0.9 + 0.2, P.BETON)
	b.quader(0.62 + g * 0.5, 0.1, -0.1, g, g * 1.05, g * 0.9, P.KESSEL)
	b.quader(0.62 + g * 0.5, 0.1 + g * 1.05, -0.1, g + 0.14, 0.1, g * 0.9 + 0.14, P.PETROL)
	b.quader(0.62 + g * 0.5, 0.1 + g * 0.45, g * 0.45 - 0.1, g * 0.3, g * 0.3, 0.05, P.GELB)
	b.balken(Vector3(0, 1.0, 0), Vector3(0.7, 0.75, -0.1), 0.1, 0.1, P.EISEN)
	b.quader(0.62 + g * 0.5, 0.02, -0.75, 0.3, 0.2, 1.3, P.BETON)


static func _doppelmast(b: B, art: String) -> void:
	var punkte := sitze(art)
	if art == "mast_doppel_mv":
		b.zylinder(0, -0.2, 0, 0.26, 0.22, 0.75, P.BETON, 6)
		b.zylinder(0, 0.5, 0, 0.17, 0.12, 3.15, P.HOLZ, 6)
		b.quader(0, 2.4, 0, 3.0, 0.17, 0.19, P.HOLZ)
		b.quader(0, 3.15, 0, 2.05, 0.16, 0.18, P.HOLZ)
		for seite: int in [-1, 1]:
			b.balken(Vector3(0, 1.8, 0), Vector3(seite * 1.1, 2.45, 0), 0.1, 0.09, P.EISEN)
		for p in punkte:
			b.zylinder(p.x, p.y - 0.24, 0, 0.105, 0.08, 0.24, P.PETROL, 6)
			b.zylinder(p.x, p.y - 0.12, 0, 0.145, 0.145, 0.065, P.KALK, 6)
		return
	var hoechst := 0.0
	for p in punkte:
		hoechst = maxf(hoechst, p.y)
	var gross := art == "mast_doppel_ehv"
	b.gittermast(hoechst + 0.56, 1.25 if gross else 0.84, 0.22 if gross else 0.17)
	var arme: Dictionary = {}
	for p in punkte:
		arme[p.y] = maxf(arme.get(p.y, 0.0), absf(p.x))
		b.rohr(p, p + Vector3.UP * 0.39, 0.145, P.PETROL, 4, false)
	for y: float in arme:
		b.quader(0, y + 0.38, 0, 2.0 * arme[y] + 0.42, 0.18, 0.23, P.STAHL)
		for seite: int in [-1, 1]:
			b.rohr(Vector3(0, y - 0.31, 0), Vector3(seite * arme[y] * 0.85, y + 0.42, 0), 0.092, P.ASPHALT, 3, false)
