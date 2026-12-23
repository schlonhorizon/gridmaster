extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")


static func punkte(art: String) -> PackedVector3Array:
	var halbe: float = 6.0 if art.ends_with("_bruecke") else 4.0
	var aus := PackedVector3Array([Vector3(0, 0.18, -halbe)])
	if not art.ends_with("_ende") and not art.ends_with("_kurve"):
		aus.append(Vector3(0, 0.18, halbe))
	if art.ends_with("_kurve") or art.ends_with("_abzweig") or art.ends_with("_kreuzung") or art == "bahnuebergang":
		aus.append(Vector3(4, 0.18, 0))
	if art.ends_with("_kreuzung") or art == "bahnuebergang":
		aus.append(Vector3(-4, 0.18, 0))
	return aus


static func baue(b: B, art: String) -> void:
	var gleis: bool = art.begins_with("gleis") or art == "bahnuebergang"
	var form: String = art.get_slice("_", 1)
	var laenge: float = 6 if form == "bruecke" else 4
	if form != "kurve":
		_gerade(b, gleis, -laenge, 0.92 if form == "ende" else laenge, form in ["abzweig", "kreuzung"])
	if form == "kurve" or (form == "abzweig" and gleis):
		_kurve(b, gleis, form == "abzweig")
	if form == "kreuzung" or art == "bahnuebergang" or (form == "abzweig" and not gleis):
		var seite := B.new()
		if art == "bahnuebergang":
			_gerade(seite, false, -4, -0.91, true)
			_gerade(seite, false, 0.91, 4, true)
			b.quader(0, 0.113, 0, 0.77, 0.061, 1.94, P.BRETTER)
			for s: float in [-1, 1]:
				b.quader(s * 0.72, 0.113, 0, 0.48, 0.061, 1.94, P.BRETTER)
				var p := Vector3(s * 1.52, 1.23, s * 1.21)
				b.quader(p.x, 0, p.z, 0.11, 1.29, 0.11, P.EISEN)
				for d: float in [-1, 1]:
					var v := Vector3(0, 0.29, d * 0.29)
					b.balken(p - v, p + v, 0.104, 0.13, P.KALK if d > 0 else P.KLINKER)
		elif gleis:
			_gerade(seite, true, -4, 4, true, 0.005)
		else:
			_gerade(seite, false, 1.03, 4, true)
			if form == "kreuzung":
				_gerade(seite, false, -4, -1.03, true)
		b.einsetzen(seite, Vector3.ZERO, PI * 0.5)
	if form == "ende":
		b.quader(0, 0.18, 0.69, 1.64, 0.17, 0.19, P.BETON)
		for s: float in [-1, 1]:
			b.quader(s * 0.49, 0.35, 0.69, 0.18, 0.49, 0.16, P.EISEN)
		b.quader(0, 0.84, 0.69, 1.42, 0.16, 0.16, P.ROTBRAUN)
	if form == "bruecke":
		_bruecke(b)


static func _gerade(b: B, gleis: bool, a: float, c: float, offen: bool, y: float = 0.0) -> void:
	var z: float = (a + c) * 0.5
	if gleis:
		b.quader(0, y, z, 1.83, 0.076, c - a, P.SCHOTTER)
		for i: int in roundi((c - a) * 2):
			b.quader(0, 0.076 + y, a + 0.25 + 0.5 * i, 1.52, 0.042, 0.17, P.HOLZ)
		for s: float in [-1, 1]:
			b.quader(0.5 * s, 0.118 + y, z, 0.117, 0.062, c - a, P.STAHL)
	else:
		b.quader(0, 0, z, 2.06, 0.18, c - a, P.ASPHALT)
		for i: int in range(-6, 6):
			var t: float = i + 0.5
			if t >= a + 0.22 and t <= c - 0.22 and (not offen or absf(t) > 1.1):
				b.quader(0, 0.18, t, 0.073, 0.009, 0.43, P.BETON)


static func _kurve(b: B, gleis: bool, weiche: bool) -> void:
	var mitte := Vector3(4, 0, -4)
	var y: float = 0.007 if weiche else 0.0
	var r: float = 0.915 if gleis else 1.03
	for i: int in 12:
		var a: Vector3 = Vector3.LEFT.rotated(Vector3.UP, i * PI / 24)
		var c: Vector3 = Vector3.LEFT.rotated(Vector3.UP, (i + 1) * PI / 24)
		var p := mitte + Vector3.UP * y
		b.prisma([p + a * (4 + r), p + c * (4 + r), p + c * (4 - r), p + a * (4 - r)],
				Vector3.UP * (0.076 if gleis else 0.18), P.SCHOTTER if gleis else P.ASPHALT)
		if gleis:
			var v: Vector3 = (a + c).normalized()
			var f := p + Vector3.UP * 0.097
			b.balken(f + v * 3.24, f + v * 4.76, 0.17, 0.042, P.HOLZ)
			for d: float in [3.5, 4.5]:
				var u := p + Vector3.UP * 0.149
				b.balken(u + a * d, u + c * d, 0.117, 0.062, P.STAHL)
		elif i % 2:
			var u := p + Vector3.UP * 0.185
			b.balken(u + a * 4, u + c * 4, 0.073, 0.009, P.BETON)


static func _bruecke(b: B) -> void:
	for s: float in [-1, 1]:
		var x: float = s * 1.12
		b.quader(x, 0, 0, 0.23, 0.31, 12, P.BETON)
		for i: int in 8:
			var a: float = -6 + 1.5 * i
			var h: float = 0.31 + 1.74 * sin(PI * i / 8)
			var k: float = 0.31 + 1.74 * sin(PI * (i + 1) / 8)
			b.balken(Vector3(x, h, a), Vector3(x, k, a + 1.5), 0.19, 0.21, P.SCHIEFER)
			if i > 0:
				b.quader(x, 0.31, a, 0.084, h - 0.31, 0.084, P.STAHL)
