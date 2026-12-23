extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")


static func baue(b: B, art: String, variante: int) -> void:
	if art in ["kirche", "rathaus"]:
		var kirche: bool = art == "kirche"
		var w: float = 1.7 if kirche else 3.1
		b.quader(0, 0, 0.5, w, 1.8, 1.7, P.PUTZ)
		b.dach(0, 1.8, 0.5, w + 0.15, 0.88, 1.84, P.ZIEGEL, P.PUTZ)
		b.fenster(0, 0.83, 1.36, w * 0.72, 0.55)
		b.quader(0, 0, -0.75, 1.17, 3.8, 1.15, P.KALK)
		b.zylinder(0, 3.8, -0.75, 0.92, 0, 2.2 if kirche else 1, P.SCHIEFER, 4)
		return
	var i: int = art.get_slice("_", 1).to_int() - 1
	var hoch: bool = art.begins_with("hochhaus")
	var stockwerke: int = 1 + i % 2
	if art.begins_with("stadthaus"):
		stockwerke = 3 + i % 3
	elif hoch:
		stockwerke = 6 + i * 2
	var w: float = 1.34 + 0.18 * (i % 3)
	var h: float = 0.87 * stockwerke + 0.27
	var wand: Color = [P.KALK, P.PUTZ, P.SAND, P.BETON][(i + variante) % 4]
	var dach: Color = [P.ZIEGEL, P.ROTBRAUN, P.KLINKER, P.SCHIEFER][(i + variante) % 4]
	b.quader(0, 0, 0, w, h, 1.34, wand)
	if hoch:
		b.quader(0, h, 0, w + 0.08, 0.2, 1.42, P.SCHIEFER)
	else:
		b.dach(0, h, 0, w + 0.14, 0.67, 1.52, dach, wand)
	for j: int in stockwerke:
		for seite: int in [-1, 1]:
			b.fenster(seite * 0.32 * w, 0.48 + 0.87 * j, 0.68, w * 0.2, 0.37)
	b.quader(0, 0, 0.68, 0.32, 0.7, 0.05, P.HOLZ)
