extends RefCounted
## Musterstücke verwenden dieselben Isolatoren und Seilpunkte wie die Spielwelt.

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const Netzbau := preload("res://modelle/netzbau.gd")


static func muster(b: B, art: String, punkte: PackedVector3Array) -> void:
	var ebene: int = ["mast_20", "mast_110", "mast_380"].find(art)
	var abstand: float = [6.5, 11.0, 16.0][ebene]
	var hang: float = [0.5, 1.2, 1.9][ebene]
	var dicke: float = [0.066, 0.102, 0.145][ebene]
	var fuss: float = [0.556, 1.25, 1.753][ebene]
	var hoehe: float = fuss * 0.147
	var winkel: float = deg_to_rad(78)
	var entlang: Vector3 = Vector3.BACK.rotated(Vector3.UP, winkel)
	var mast := B.new()
	Netzbau.mast(mast, art, punkte)
	if ebene > 0:
		# Helle Isolatorglocken trennen bei 76 Pixeln die Traversen.
		for p: Vector3 in punkte:
			mast.zylinder(p.x, p.y + 0.121, 0, dicke * 1.916, dicke * 1.58, 0.136, P.KALK, 6)
			if p.x > 0:
				mast.quader(0, p.y + 0.551, 0, p.x * 2 + 0.422, 0.096, 0.239, P.SILBER)
	for seite: float in [-1, 1]:
		var ort: Vector3 = entlang * abstand * 0.5 * seite
		b.platte(ort.x, 0, ort.z, 2 * fuss, hoehe, 2 * fuss, 0.472 * fuss, P.STEIN)
		b.platte(ort.x, hoehe, ort.z, 1.94 * fuss, 0.092, 1.94 * fuss, 0.444 * fuss, P.BETON)
		b.einsetzen(mast, ort + Vector3.UP * (hoehe + 0.092), winkel)
	for i: int in punkte.size():
		var p: Vector3 = punkte[i]
		var oben: Vector3 = p.rotated(Vector3.UP, winkel) + Vector3.UP * (hoehe + 0.092) - entlang * abstand * 0.5
		var a: Vector3 = oben
		for j: int in range(1, 11):
			var t: float = j * 0.1
			var c: Vector3 = oben + entlang * abstand * t - Vector3.UP * 4 * hang * t * (1 - t)
			var richtung: Vector3 = (c - a).normalized()
			b.rohr(a - richtung * dicke * 0.11, c + richtung * dicke * 0.11, dicke, P.STAHL.lerp(P.SILBER, 0.368), 6, false)
			# Ein versetzter Stromimpuls pro Leiter wie in der Flussansicht.
			if j == 4 + i % 4:
				b.rohr(a, c, dicke * 1.66, P.GELB, 6)
			a = c
