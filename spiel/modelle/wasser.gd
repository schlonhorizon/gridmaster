extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")


static func baue(b: B) -> void:
	_wehr(b, 0)


static func laufwerk(b: B) -> void:
	_wehr(b, 1)


static func talsperre(b: B) -> void:
	_wehr(b, 2)


# X entlang der Krone, +Z zum Unterwasser, Ursprung auf dem Fluss.
static func _wehr(b: B, stufe: int) -> void:
	var n: int = 2 + stufe
	var rand: float = [3.68, 4.63, 5.85][stufe]
	var stau: float = 1.04 + stufe * 0.39
	var krone: float = stau + 0.42
	var links: float = 0.34 - n * 0.58
	var rechts: float = links + n * 1.16
	var breite: float = 2.45 + stufe * 0.24
	var tiefe: float = [2.91, 4.18, 5.33][stufe]
	# Oberwasser läuft flach in den Fluss aus. Seitliche Böschungen schließen
	# es bis zur Mauer ein, auch wenn am Ufer die Geländehöhe schwankt.
	for i: int in 6:
		var a: Vector3 = _profil(i / 6.0, breite, tiefe, stau)
		var c: Vector3 = _profil((i + 1) / 6.0, breite, tiefe, stau)
		var spiegel := Vector3(-1, 1, 1)
		b.flaeche(a * spiegel, a, c, c * spiegel, P.WASSER.lerp(P.BLAU, 0.19))
		for s: float in [-1, 1]:
			var u := Vector3(a.x * s, a.y, a.z)
			var v := Vector3(c.x * s, c.y, c.z)
			var fuss := Vector3(s * 0.79, -u.y, 0)
			var ende := Vector3(s * 0.79, -v.y, 0)
			var kante := Vector3(s * 0.26, 0.19, 0)
			if i in [1, 2, 3, 4]:
				b.zylinder(u.x + s * 0.24, maxf(0, u.y - 0.47), u.z, 0.46, 0.21, 0.72 + 0.11 * (i % 2), P.STEIN, 5)
			if s < 0:
				b.flaeche(u, v, v + kante, u + kante, P.STEIN)
				b.dreieck(u + kante, v + kante, v + ende, P.KIES)
				b.dreieck(u + kante, v + ende, u + fuss, P.KIES)
			else:
				b.flaeche(v, u, u + kante, v + kante, P.STEIN)
				b.dreieck(v + kante, u + kante, u + fuss, P.KIES)
				b.dreieck(v + kante, u + fuss, v + ende, P.KIES)
	for s: float in [-1, 1]:
		var start: float = -links if s < 0 else rechts
		var x: float = s * (start + rand) * 0.5
		b.quader(x, 0, 0, rand - start, krone, 1.26, P.BETON)
		b.quader(x, krone, 0, rand - start, 0.09, 1.32, P.STEIN)
		b.platte(s * (rand - 0.37), 0, 0, 0.74, krone + 0.21, 2.03, 0.16, P.STEIN)
	for i: int in n + 1:
		var x: float = links + i * 1.16
		var l: float = x - 0.12
		b.prisma([Vector3(l, 0, -0.65), Vector3(l, krone, -0.65),
				Vector3(l, krone, 0.64), Vector3(l, 0.28, 1.78), Vector3(l, 0, 1.78)],
				Vector3.RIGHT * 0.24, P.BETON)
		b.quader(x, krone, 0, 0.28, 0.09, 1.32, P.STEIN)
		if i < n:
			_auslauf(b, x + 0.58, stau, i)
	b.quader(0.34, krone + 0.09, -0.17, n * 1.16 + 0.55, 0.14, 0.67, P.ASPHALT)
	for z: float in [-0.46, 0.12]:
		b.gelaender(Vector3(links, krone + 0.23, z), Vector3(rechts, krone + 0.23, z), 0.27, n * 2, P.GELB, 0.046)
	for i: int in n:
		b.quader(links + i * 1.16 + 0.58, krone + 0.23, -0.17, 0.54, 0.18, 0.39, P.BLAU)
	_haus(b, (links - rand) * 0.5, krone, rand + links - 0.32, stufe)


static func _profil(t: float, breite: float, tiefe: float, stau: float) -> Vector3:
	return Vector3(breite + 0.32 * sin(PI * t) - 0.54 * t * t, lerpf(stau, 0.018, smoothstep(0.12, 1, t)), lerpf(-0.49, -tiefe, t))


static func _auslauf(b: B, x: float, h: float, i: int) -> void:
	b.quader(x, 0, -0.15, 0.95, h, 0.86, P.STEIN)
	b.quader(x, h - 0.11, 0.26, 0.94, 0.46, 0.14, P.STAHL)
	var weg: Array[Vector3] = [Vector3(x, h + 0.01, 0.28), Vector3(x, h - 0.05, 0.59),
			Vector3(x, h * 0.76, 0.89), Vector3(x, 0.18, 1.53), Vector3(x, 0.079, 1.92),
			Vector3(x, 0.017, 2.38 + 0.17 * (i % 2))]
	var d := Vector3.RIGHT * 0.47
	for j: int in range(1, weg.size()):
		var a: Vector3 = weg[j - 1]
		var c: Vector3 = weg[j]
		b.flaeche(a - d, c - d, c + d, a + d, P.WASSER.lerp(P.WEISS, [0, 0.04, 0.12, 0.28, 0.67, 0.24][j]))
	for j: int in 3:
		var lage := Vector3(0.24 * (j - 1), 0.016, 0.025)
		b.balken(weg[2].lerp(weg[3], 0.11 * ((i + j) % 3)) + lage, weg[3] + lage, 0.045, 0.025, P.WEISS)
		b.zylinder(x + lage.x, 0.07, 1.79 + 0.12 * ((j + i) % 3), 0.21, 0.12, 0.14, P.WEISS, 5)


static func _haus(b: B, x: float, h: float, w: float, stufe: int) -> void:
	var dach: float = h + 1.46 + stufe * 0.19
	b.platte(x, 0, 0, w + 0.19, h + 0.12, 2.7, 0.21, P.STEIN)
	b.quader(x, h + 0.12, 0, w, dach - h - 0.12, 2.3, P.PUTZ)
	b.fensterband(Vector3(x - w * 0.43, h + 0.41, 1.16), Vector3(x + w * 0.43, h + 0.41, 1.16), 0.76, 3 + stufe, 0.08)
	b.fensterband(Vector3(x + w * 0.43, h + 0.41, -1.16), Vector3(x - w * 0.43, h + 0.41, -1.16), 0.76, 3 + stufe, 0.08)
	for i: int in 2:
		var tor: float = x + w * (0.25 if i == 0 else -0.25)
		b.quader(tor, 0, 1.36, w * 0.32, h * 0.65, 0.05, P.ASPHALT)
		b.quader(tor, h * 0.65, 1.38, w * 0.38, 0.09, 0.16, P.BETON)
		for j: int in 3:
			b.quader(tor + (j - 1) * w * 0.08, 0, 1.4, 0.04, h * 0.65, 0.05, P.STAHL)
	b.quader(x, dach, 0, w + 0.19, 0.12, 2.49, P.ROTBRAUN)
	b.dach(x, dach + 0.12, 0, w + 0.18, 0.48, 2.48, P.ZIEGEL, P.SAND)
