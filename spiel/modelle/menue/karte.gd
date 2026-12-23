extends SceneTree
## Farbige Reliefkarte mit gleicher Skalierung beider Achsen und Nordrichtung oben.
const P := preload("res://modelle/palette.gd")


func _init() -> void:
	Regeln.lade_karte("buchtal")
	var daten: Dictionary = Regeln.karte()
	var felder: Dictionary = daten.felder
	var bild := Image.create(840, 352, false, Image.FORMAT_RGB8)
	var zeile := PackedFloat32Array()
	zeile.resize(840)
	for j: int in 352:
		var links: float = 0
		for i: int in 840:
			var x: float = (i - 420) * 0.49 + 16
			var z: float = (j - 176) * 0.49
			var h: float = Regeln.hoehe(x, z)
			var steigung: float = (h - links) + (h - zeile[i])
			links = h
			zeile[i] = h
			var farbe: Color
			if h < -0.5:
				farbe = P.WASSER.lerp(P.BLAU, clampf(-h * 0.196, 0, 1))
			elif h < 0:
				farbe = P.SAND.lerp(P.PUTZ, 0.44)
			elif Regeln.fluss_abstand(x, z) < 1.87:
				farbe = P.WASSER.lerp(P.BLAU, 0.46)
			else:
				farbe = P.LIND.lerp(P.NADEL, clampf(h / 5.2, 0, 1))
				if h > 5.2:
					farbe = P.NADEL.lerp(P.SAND, clampf((h - 5.2) / 6, 0, 1))
				if h > 11.2:
					farbe = P.SAND.lerp(P.KALK, clampf((h - 11.2) / 4, 0, 1))
				if i > 0 and j > 0:
					farbe = farbe.lightened(clampf(steigung, 0, 0.24)).darkened(clampf(-steigung, 0, 0.32))
			var rand: float = INF
			var punkt: float = INF
			var start: bool = false
			for id: String in felder:
				var feld: Dictionary = felder[id]
				var delta := Vector2(x - feld.x, z - feld.z).abs()
				var d: float = maxf(delta.x, delta.x * 0.5 + delta.y * sqrt(0.75))
				rand = minf(rand, d - float(daten.R) * sqrt(0.75))
				if delta.length() < punkt:
					punkt = delta.length()
					start = id == daten.start
			if rand > 0:
				farbe = farbe.lerp(P.SCHIEFER, 0.52)
			if absf(rand) < 0.66:
				farbe = farbe.lerp(P.WEISS, 0.86)
			if punkt < (5.6 if start else 3.8):
				farbe = P.SCHIEFER
				if punkt < (4.1 if start else 2.4):
					farbe = P.GELB if start else P.WEISS
			bild.set_pixel(i, j, farbe)
	quit(bild.save_png("res://modelle/menue/karte_buchtal.png"))
