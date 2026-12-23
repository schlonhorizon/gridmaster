extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const Bauplan := preload("res://modelle/bauplan.gd")


static func mast(b: B, art: String, punkte: PackedVector3Array) -> void:
	if art.begins_with("portal"):
		_portal(b, 0, punkte[0].y, absf(punkte[0].x) + 0.28)
	elif art == "mast_20":
		b.zylinder(0, 0, 0, 0.13, 0.09, 3.2, P.HOLZ, 6)
		b.quader(0, 2.73, 0, 1.8, 0.17, 0.18, P.HOLZ)
	else:
		var gross: bool = art == "mast_380"
		b.gittermast(11.6 if gross else 7.2, 1.12 if gross else 0.7, 0.22)
		for p: Vector3 in punkte:
			if p.x > 0.0:
				b.quader(0, p.y - 0.16, 0, 2.0 * p.x + 0.3, 0.16, 0.19, P.STAHL)


static func _portal(b: B, z: float, h: float, halbe: float) -> void:
	for seite: int in [-1, 1]:
		b.quader(seite * halbe, 0, z, 0.2, h, 0.2, P.STAHL)
	b.quader(0, h - 0.19, z, halbe * 2.0 + 0.25, 0.19, 0.2, P.STAHL)


static func station(b: B, plan: Bauplan, art: String) -> void:
	var s: float = {"sp": 0.38, "uw": 0.75, "uw3": 1.04, "grenz": 0.94}[art]
	b.quader(0, 0, 0, 8 * s, 0.14, 6 * s, P.KIES)
	_portal(b, -1.8 * s, 5.4 * s, 3.1 * s)
	var anzahl: int = 1 if art in ["sp", "grenz"] else 2
	for i: int in anzahl:
		var x: float = (i - 0.5 * (anzahl - 1)) * 3.6 * s
		b.quader(x, 0.14, 0.6 * s, 2.9 * s, 2.1 * s, 2.1 * s, P.KESSEL)
		b.quader(x, 0.25, 1.8 * s, 3.1 * s, 1.45 * s, 0.4 * s, P.PETROL)
		for j: int in [-1, 0, 1]:
			b.zylinder(x + j * s, 0.14 + 2.1 * s, 0.6 * s, 0.21 * s, 0.14 * s, s, P.ROTBRAUN, 6)
	if art == "uw3":
		_portal(b, -0.75, 4.3, 3.1)
	if art == "grenz":
		b.quader(0, 2.9, -1.8, 3.5, 1.3, 0.3, P.BLAU)
		var leuchte := B.new()
		leuchte.quader(0, 0, 0, 2.8, 0.25, 0.12, P.LAMPE)
		plan.teil("Licht1", leuchte.netz(), Vector3(0, 3.4, -1.62))


static func markierung(b: B, art: String) -> void:
	if art == "fahne":
		b.zylinder(0, 0, 0, 0.15, 0.1, 5.4, P.EISEN)
		b.quader(1.1, 3.6, 0, 2.3, 1.6, 0.12, P.ROT)
	else:
		b.quader(0, 0, 0, 3.3, 0.15, 2.9, P.ERDE)
		b.quader(-0.8, 0.15, -0.6, 0.3, 5.2, 0.3, P.GELB)
		b.quader(0.35, 5.35, -0.6, 4.0, 0.32, 0.32, P.GELB)
		b.quader(1.95, 3.75, -0.6, 0.07, 1.6, 0.07, P.EISEN)
		b.quader(0.8, 0.15, 0.7, 1, 0.7, 0.9, P.ROT)
