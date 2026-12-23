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


## Die ursprüngliche Mastposition ist der Fuß. Der Mast fällt in Richtung
## der lokalen -Z-Achse, also längs der Leitung. Zum Umkehren um Y drehen.
static func schaden(b: B, art: String) -> void:
	if art == "seil_liegt":
		_gerissen(b)
		return
	if art == "mast_liegt_mv":
		_holzbruch(b)
		return
	var gross: bool = art == "mast_liegt_ehv"
	var s: float = 1.0 if gross else 0.714
	var fuss: float = 1.12 if gross else 0.74
	var knick := Vector3(-0.15, 1.349, -3.916) * s
	var ende := Vector3(1.158, 0.394, -10.756) * s
	var streben: Array[PackedVector3Array] = []
	for i: int in 4:
		var ecke := Vector3(1, 0, 1).rotated(Vector3.UP, PI * 0.5 * i)
		var a: Vector3 = ecke * fuss + Vector3.UP * 0.25
		var d := Vector3(ecke.x, ecke.z, 0)
		b.platte(a.x, 0, a.z, 0.642 * s, 0.382, 0.592 * s, 0.11, P.BETON)
		var soll: Vector3 = a + Vector3(-0.284, 1.811 + ecke.x * 0.257, -1.924) * s
		var punkte := PackedVector3Array([a, soll, knick + d * 0.726 * s,
			knick.lerp(ende, 0.52) + d * 0.363 * s, ende + d * 0.238 * s])
		streben.append(punkte)
		for j: int in range(1, punkte.size()):
			var f: Color = P.SILBER if d.y > 0 else P.STAHL
			b.balken(punkte[j - 1], punkte[j], 0.22 * s, 0.219 * s, f)
		# Aufgerissene Stahlprofile am Knick.
		b.balken(soll, soll + Vector3(0.25 * ecke.x, 0.582, -0.22) * s, 0.213 * s, 0.197 * s, P.ORANGE)
	for i: int in 4:
		var k: int = (i + 1) % 4
		for j: int in 4:
			b.rohr(streben[i][j], streben[k][j + 1], 0.092 * s, P.EISEN, 4, false)
			if j != 1:
				b.rohr(streben[k][j], streben[i][j + 1], 0.085 * s, P.ASPHALT, 4, false)
	# Die Traversen liegen verdreht im Boden. Die äußeren Isolatoren
	# tragen noch ein Stück des abgerissenen Seils.
	var masse: Array[float] = [2.782, 2.127, 1.363]
	if not gross:
		masse = [2.41, 1.721]
	for i: int in masse.size():
		var faktor: float = 0.934 - (masse.size() - i - 1) * 0.237
		var p: Vector3 = knick.lerp(ende, faktor)
		var quer := Vector3(1, 0, 0.184 + i * 0.071).normalized()
		for seite: float in [-1, 1]:
			var q: Vector3 = p + quer * seite * masse[i] * s
			q.y = (0.295 + 0.211 * posmod(i + int(seite), 3)) * s
			b.balken(p, q, 0.296 * s, 0.216 * s, P.STAHL)
			b.balken(p + Vector3.BACK * 0.684 * s, p.lerp(q, 0.831), 0.124 * s, 0.124 * s, P.EISEN)
			b.rohr(q, q + Vector3.BACK * 0.448 * s, 0.164 * s, P.PETROL, 6)
			b.rohr(q + Vector3.BACK * 0.328 * s, q + Vector3.BACK * 0.466 * s, 0.227 * s, P.WEISS, 6)
			var r: Vector3 = q + Vector3(seite * 0.586 * s, 0.135 * s - q.y, 1.369 * s)
			var ende_seil: Vector3 = r + Vector3(-0.463 * seite, 0, 1.309) * s
			_kabel(b, [q + Vector3.BACK * 0.398 * s, r, ende_seil], 0.093 * s)
	_warnbake(b, 0, fuss + 0.318, 1.753 * s)


static func _holzbruch(b: B) -> void:
	b.zylinder(0, 0, 0, 0.339, 0.274, 0.31, P.BETON)
	b.zylinder(0, 0.31, 0, 0.159, 0.153, 0.427, P.HOLZ)
	for i: int in 3:
		var richtung := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3)
		b.rund(Vector3.UP * 0.707 + richtung * 0.081, Vector3.UP * (0.956 + 0.106 * i) + richtung * 0.193,
				0.084, 0.008, P.BRETTER, 5, true)
	var fuss := Vector3(-0.094, 0.544, -0.205)
	var spitze := Vector3(0.309, 0.174, -2.937)
	b.rohr(fuss, spitze, 0.151, P.HOLZ, 7)
	b.rohr(fuss, fuss.lerp(spitze, 0.073), 0.158, P.BRETTER)
	for i: int in [-1, 0, 1]:
		var a: Vector3 = fuss.lerp(spitze, 0.813) + Vector3(0.841 * i, 0.138, 0.167 * i)
		if i != 0:
			b.balken(fuss.lerp(spitze, 0.813) + Vector3.UP * 0.138, a, 0.217, 0.198, P.BRETTER)
			b.balken(fuss.lerp(spitze, 0.565), a, 0.082, 0.105, P.EISEN)
		else:
			a = spitze
		b.rohr(a, a + Vector3.FORWARD * 0.331, 0.127, P.PETROL)
		b.rohr(a + Vector3.FORWARD * 0.183, a + Vector3.FORWARD * 0.274, 0.162, P.KALK)
		var v: int = -1 if i < 0 else 1
		_kabel(b, [a + Vector3.FORWARD * 0.331, Vector3(a.x + v * 0.418, 0.087, a.z - 0.62),
				Vector3(a.x + v * 0.651, 0.08, a.z - 0.156),
				Vector3(a.x + v * 0.572, 0.081, a.z + 0.686)], 0.068)
	_warnbake(b, 0, 0.569, 0.811)


## Ein gerissenes Feld, mittig am Boden. Beide Enden liegen bei z = ±3,25.
static func _gerissen(b: B) -> void:
	for s: float in [-1, 1]:
		var boden: float = 0.165 * cos(PI / 6)
		var h := Vector3(-0.398 * s, boden, -3.25 * s)
		b.rohr(h, h + Vector3.BACK * 0.419 * s, 0.165, P.SILBER, 6)
		var wicklung := PackedVector3Array()
		for p: Vector3 in [Vector3(-0.398, boden, -2.878), Vector3(-0.183, 0.138, -2.208),
				Vector3(-0.707, 0.149, -1.306), Vector3(-1.026, 0.194, -0.179),
				Vector3(-0.674, 0.141, 0.574), Vector3(-0.181, 0.239, 0.293),
				Vector3(-0.152, 0.531, -0.378)]:
			wicklung.append(Vector3(s * p.x, p.y, s * p.z))
		_kabel(b, wicklung, 0.132)
		_kabel(b, [Vector3(0.398 * s, 0.13, -3.25 * s), Vector3(0.398 * s, 0.13, -2.958 * s),
				Vector3(0.706 * s, 0.127, -2.364 * s),
				Vector3(0.512 * s, 0.122, -1.79 * s), Vector3(1.194 * s, 0.118, -1.453 * s),
				Vector3(1.337 * s, 0.207, -0.955 * s)], 0.109)


static func _kabel(b: B, weg: PackedVector3Array, radius: float) -> void:
	for i: int in range(1, weg.size()):
		var a: Vector3 = weg[i - 1]
		var c: Vector3 = weg[i]
		var d: Vector3 = (c - a).normalized()
		b.rohr(a if i == 1 else a - d * radius * 0.313, c + d * radius * 0.317, radius, P.KOHLE, 6)
		if radius > 0.1:
			var oben: Vector3 = Vector3.UP * radius * 0.851
			b.rohr(a + oben, c + oben, radius * 0.29, P.SILBER, 4, false)
	var ende := weg[-1]
	var weiter: Vector3 = (ende - weg[-2]).normalized() * radius
	b.rohr(ende - weiter * 2.269, ende, radius * 1.301, P.ROT, 6)
	b.rohr(ende, ende + weiter * 1.724, radius * 0.751, P.ORANGE, 6)


static func _warnbake(b: B, x: float, z: float, s: float) -> void:
	var a := Vector3(x, 0, z)
	for k: float in [-1, 1]:
		b.quader(x + 0.751 * s * k, 0, z, 0.327 * s, 0.157 * s, 0.449 * s, P.ASPHALT)
		b.quader(x + 0.751 * s * k, 0.157 * s, z, 0.134 * s, 0.709 * s, 0.124 * s, P.EISEN)
	for i: int in 7:
		var unten: Vector3 = a + Vector3((i - 3.5) * 0.301, 0.419, 0.237) * s
		var d := Vector3(0.119, 0.523, -0.295) * s
		var u: Vector3 = Vector3.RIGHT * 0.301 * s
		b.prisma([unten, unten + u, unten + u + d, unten + d], Vector3(0, 0.071, 0.122) * s,
				P.ROT if i % 2 == 0 else P.KALK)
