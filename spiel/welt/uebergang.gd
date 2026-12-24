class_name Uebergang
extends RefCounted
## Einfache Modelle fuer Bauwerke, die es in spiel/modelle/ noch nicht gibt. Sobald dort eins dazukommt, gilt das.

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const ARTEN := ["bio", "geo", "psw", "oel", "tagebau", "bagger", "bergwerk", "gasfeld", "bohrinsel", "kohlehafen", "lager_k", "lager_g", "abzw"]

static var _plaene: Dictionary = {}


static func erzeuge(art: String) -> Node3D:
	if not art in ARTEN:
		return null
	if not _plaene.has(art):
		var plan := Bauplan.new()
		var b := B.new()
		match art:
			"abzw":
				## Nur der Schotter, den Mast stellen die Leitungen hin.
				b.fundament(1.7, 1.7, 0.4)
			"bio":
				_bio(b, plan)
			"geo":
				_geo(b, plan)
			"psw":
				_psw(b, plan)
			"oel":
				_oel(b, plan)
			"tagebau":
				_tagebau(b)
			"bagger":
				_bagger(b)
			"bergwerk":
				_bergwerk(b, plan)
			"gasfeld":
				_gasfeld(b)
			"bohrinsel":
				_bohrinsel(b, plan)
			"kohlehafen":
				_kohlehafen(b)
			"lager_k":
				_lager_k(b)
			"lager_g":
				_lager_g(b)
		plan.rumpf = b.netz()
		_plaene[art] = plan
	return _plaene[art].instanz(art)


static func _halle(b: B, x: float, z: float, breit: float, hoch: float, tief: float, wand: Color, dach: Color) -> void:
	b.quader(x, 0.15, z, breit, hoch, tief, wand)
	b.dach(x, 0.15 + hoch, z, breit + 0.16, tief * 0.22, tief + 0.16, dach, wand)
	var n := maxi(2, int(breit / 0.7))
	for i in n:
		b.fenster(x - breit * 0.5 + (i + 0.5) * breit / n, 0.15 + hoch * 0.42, z + tief * 0.5, breit / n * 0.5, hoch * 0.34)


static func _tank(b: B, x: float, z: float, r: float, hoch: float, farbe: Color) -> void:
	b.zylinder(x, 0.15, z, r, r, hoch, farbe, 14)
	b.zylinder(x, 0.15 + hoch, z, r, r * 0.3, r * 0.22, P.SILBER, 14)
	b.zylinder(x, 0.15 + hoch * 0.62, z, r + 0.03, r + 0.03, 0.09, P.EISEN, 14)


## Kegel aus Kohle, leicht gestaucht
static func _halde(b: B, x: float, z: float, r: float, hoch: float, farbe: Color) -> void:
	b.zylinder(x, 0.15, z, r, r * 0.55, hoch * 0.55, farbe, 9)
	b.zylinder(x, 0.15 + hoch * 0.55, z, r * 0.55, r * 0.06, hoch * 0.45, farbe.lightened(0.07), 9)


static func _band(b: B, von: Vector3, bis: Vector3) -> void:
	b.balken(von, bis, 0.42, 0.2, P.STAHL)
	b.balken(von + Vector3(0, 0.12, 0), bis + Vector3(0, 0.12, 0), 0.26, 0.1, P.KOHLE)
	for t: float in [0.35, 0.8]:
		var p := von.lerp(bis, t)
		b.quader(p.x, 0.1, p.z, 0.12, p.y - 0.15, 0.12, P.EISEN)


static func _bio(b: B, plan: Bauplan) -> void:
	b.fundament(5.0, 4.4, 0.6)
	for e: Array in [[-1.3, -0.9, 1.1], [1.25, -0.95, 1.0]]:
		b.zylinder(e[0], 0.15, e[1], e[2], e[2], 0.85, P.BETON, 14)
		b.zylinder(e[0], 0.92, e[1], e[2] + 0.05, e[2] + 0.05, 0.12, P.PETROL, 14)
		b.kuppel(e[0], 1.04, e[1], e[2], e[2] * 0.62, P.LAUB, 14, 4)
	_halle(b, -1.0, 1.35, 2.2, 0.85, 1.05, P.KALK, P.ZIEGEL)
	b.rohr(Vector3(-0.3, 0.9, -0.9), Vector3(0.4, 0.9, -0.9), 0.09, P.GELB)
	b.rohr(Vector3(1.25, 0.5, 0.0), Vector3(1.25, 0.5, 1.2), 0.09, P.GELB)
	for i in 3:
		b.zylinder(0.85 + i * 0.55, 0.15, 1.45, 0.26, 0.26, 0.34, P.LIND, 8)
	b.zylinder(0.32, 0.15, 1.5, 0.1, 0.08, 2.0, P.SILBER, 8)
	plan.rauch.append(Vector3(0.32, 2.2, 1.5))


static func _geo(b: B, plan: Bauplan) -> void:
	b.fundament(7.4, 6.2, 0.7)
	_halle(b, -1.5, -1.3, 3.6, 1.5, 2.1, P.WEISS, P.PETROL)
	for i in 3:
		b.quader(1.75, 0.15, -2.1 + i * 1.15, 1.7, 1.05, 0.95, P.SILBER)
		b.zylinder(1.75, 1.2, -2.1 + i * 1.15, 0.42, 0.46, 0.25, P.STAHL, 12)
		b.zylinder(1.75, 1.42, -2.1 + i * 1.15, 0.36, 0.36, 0.04, P.EISEN, 12)
		plan.rauch.append(Vector3(1.75, 1.6, -2.1 + i * 1.15))
	for x: float in [-2.2, 0.2]:
		b.quader(x, 0.15, 2.0, 0.9, 0.12, 0.9, P.ASPHALT)
		b.zylinder(x, 0.27, 2.0, 0.17, 0.17, 0.95, P.ROT, 8)
		b.quader(x, 0.75, 2.0, 0.62, 0.16, 0.16, P.ROT)
		b.zylinder(x, 1.2, 2.0, 0.24, 0.24, 0.1, P.EISEN, 8)
		b.rohr(Vector3(x, 0.62, 2.0), Vector3(x, 0.62, 0.55), 0.13, P.SILBER)
		b.rohr(Vector3(x, 0.62, 0.55), Vector3(x, 0.62, -0.3), 0.13, P.SILBER)
	b.rohr(Vector3(-2.2, 0.62, 0.7), Vector3(1.75, 0.62, 0.7), 0.13, P.SILBER)


static func _psw(b: B, plan: Bauplan) -> void:
	## Oberbecken auf einem Damm, Druckrohre hinunter zum Maschinenhaus
	b.fundament(9.2, 8.0, 0.9, P.WIESE)
	b.zylinder(-0.6, 0.15, -1.5, 3.3, 2.5, 1.9, P.MOOS, 12)
	b.zylinder(-0.6, 2.05, -1.5, 2.5, 2.5, 0.16, P.BETON, 12)
	b.zylinder(-0.6, 2.21, -1.5, 2.18, 2.18, 0.03, P.WASSER, 12)
	_halle(b, 0.0, 3.0, 3.6, 1.0, 1.3, P.KALK, P.SCHIEFER)
	for x: float in [-0.75, 0.0, 0.75]:
		b.rohr(Vector3(x, 1.95, 0.75), Vector3(x, 0.55, 2.45), 0.2, P.SILBER, 8)
	b.quader(2.75, 0.15, 2.9, 0.95, 0.8, 0.85, P.STAHL)
	var lampe := B.new()
	lampe.quader(0, 0.5, 3.68, 0.5, 0.28, 0.05, P.MINT)
	var netz: Mesh = lampe.netz()
	for i in 3:
		plan.teil("Ladung%d" % (i + 1), netz, Vector3((i - 1) * 1.1, 0.0, 0))


static func _oel(b: B, plan: Bauplan) -> void:
	b.fundament(6.2, 5.0, 0.6)
	_halle(b, -1.2, 0.9, 2.9, 1.3, 1.7, P.KLINKER, P.SCHIEFER)
	_tank(b, 1.75, -1.1, 0.95, 1.25, P.WEISS)
	_tank(b, -0.45, -1.35, 0.85, 1.05, P.WEISS)
	b.quader(0.75, 0.15, -1.25, 4.1, 0.22, 0.09, P.BETON)
	b.rohr(Vector3(1.75, 0.45, -0.2), Vector3(1.75, 0.45, 0.9), 0.11, P.EISEN)
	b.rohr(Vector3(1.75, 0.45, 0.9), Vector3(0.2, 0.45, 0.9), 0.11, P.EISEN)
	b.zylinder(1.2, 0.15, 1.5, 0.34, 0.24, 3.5, P.KALK, 10)
	b.zylinder(1.2, 3.1, 1.5, 0.285, 0.275, 0.3, P.ROT, 10)
	plan.rauch.append(Vector3(1.2, 3.8, 1.5))


static func _tagebau(b: B) -> void:
	## Der Boden laesst sich nicht ausheben, darum ein Wall mit Stufen nach innen
	b.fundament(11.0, 10.2, 1.6, P.ERDE)
	for e: Array in [[0.0, -4.35, 9.6, 1.1], [0.0, 4.45, 8.6, 0.7]]:
		b.quader(e[0], 0.15, e[1], e[2], 1.05, e[3], P.ERDE)
		b.quader(e[0], 0.15, e[1] - signf(e[1]) * 0.75, e[2] - 0.8, 0.62, 0.8, P.BRETTER.darkened(0.25))
		b.quader(e[0], 0.15, e[1] - signf(e[1]) * 1.4, e[2] - 1.6, 0.28, 0.7, P.BRAUNKOHLE)
	b.quader(-4.7, 0.15, 0, 1.0, 1.05, 8.0, P.ERDE)
	b.quader(-3.95, 0.15, 0, 0.8, 0.55, 6.4, P.BRAUNKOHLE.lightened(0.08))
	b.quader(0.4, 0.15, 0.1, 8.6, 0.06, 6.0, P.BRAUNKOHLE)
	_bagger(b)
	_band(b, Vector3(1.0, 0.7, 0.5), Vector3(4.6, 1.5, 1.6))
	_halde(b, 3.4, -1.6, 1.15, 1.0, P.BRAUNKOHLE.darkened(0.2))


## Schaufelradbagger
static func _bagger(b: B) -> void:
	for x: float in [-0.5, 0.6]:
		b.quader(x, 0.21, 0.4, 0.42, 0.42, 1.9, P.EISEN)
	b.quader(0.05, 0.63, 0.4, 1.5, 0.6, 1.4, P.GELB)
	b.quader(0.05, 1.23, 0.7, 0.8, 0.7, 0.8, P.WEISS)
	b.balken(Vector3(0.05, 1.2, 0.2), Vector3(-0.4, 1.7, -2.4), 0.3, 0.34, P.GELB)
	b.balken(Vector3(0.05, 1.3, 0.8), Vector3(0.5, 2.5, 2.4), 0.24, 0.26, P.GELB)
	b.quader(0.55, 2.2, 2.5, 0.7, 0.55, 0.5, P.STAHL)
	b.rohr(Vector3(0.05, 1.9, 0.7), Vector3(0.05, 3.1, 0.6), 0.08, P.EISEN)
	b.rohr(Vector3(0.05, 3.1, 0.6), Vector3(-0.38, 1.85, -2.2), 0.035, P.EISEN, 4)
	b.rohr(Vector3(0.05, 3.1, 0.6), Vector3(0.5, 2.6, 2.3), 0.035, P.EISEN, 4)
	b.rohr(Vector3(-0.62, 1.55, -2.6), Vector3(-0.22, 1.55, -2.6), 0.85, P.ORANGE, 12)
	b.rohr(Vector3(-0.66, 1.55, -2.6), Vector3(-0.18, 1.55, -2.6), 0.34, P.EISEN, 10)
	for i in 8:
		var w := TAU * i / 8.0
		b.quader(-0.42, 1.55 + sin(w) * 0.86 - 0.12, -2.6 + cos(w) * 0.86, 0.5, 0.24, 0.24, P.EISEN)


static func _bergwerk(b: B, plan: Bauplan) -> void:
	b.fundament(8.6, 7.4, 0.8)
	## Foerderturm mit schraeger Strebe und zwei Seilscheiben
	var f := Vector3(-1.4, 0.15, -0.9)
	for x: float in [-0.55, 0.55]:
		b.balken(f + Vector3(x, 0, -0.5), f + Vector3(x * 0.7, 4.5, 0), 0.17, 0.17, P.ROTBRAUN)
		b.balken(f + Vector3(x, 0, 0.5), f + Vector3(x * 0.7, 4.5, 0), 0.17, 0.17, P.ROTBRAUN)
		b.balken(f + Vector3(x, 0, 2.6), f + Vector3(x * 0.7, 4.4, 0.1), 0.19, 0.19, P.ROTBRAUN)
	for y: float in [1.2, 2.4, 3.5]:
		b.quader(f.x, y, f.z, 1.15 - y * 0.08, 0.1, 0.9 - y * 0.12, P.ROTBRAUN)
	b.quader(f.x, 4.55, f.z, 1.3, 0.14, 1.0, P.EISEN)
	for x: float in [-0.25, 0.25]:
		b.rohr(f + Vector3(x - 0.05, 5.05, 0), f + Vector3(x + 0.05, 5.05, 0), 0.52, P.EISEN, 14)
		b.rohr(f + Vector3(x - 0.07, 5.05, 0), f + Vector3(x + 0.07, 5.05, 0), 0.36, P.ROT, 12)
	b.quader(f.x, 0.15, f.z, 1.7, 1.1, 1.5, P.KLINKER)
	_halle(b, -1.4, 2.35, 3.2, 1.35, 1.6, P.KLINKER, P.SCHIEFER)
	_halle(b, 2.0, -2.1, 2.7, 1.1, 1.5, P.ZIEGEL.darkened(0.1), P.SCHIEFER)
	b.zylinder(0.95, 0.15, 2.7, 0.27, 0.2, 3.1, P.KLINKER, 9)
	plan.rauch.append(Vector3(0.95, 3.35, 2.7))
	_band(b, Vector3(-0.6, 1.2, -0.7), Vector3(2.1, 1.7, 1.1))
	_halde(b, 2.6, 1.6, 1.35, 1.45, P.KOHLE)


static func _gasfeld(b: B) -> void:
	b.fundament(7.4, 6.4, 0.7)
	## Bohrturm
	b.quader(-1.7, 0.15, -1.1, 1.9, 0.55, 1.7, P.STAHL)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			b.balken(Vector3(-1.7 + x, 0.7, -1.1 + z), Vector3(-1.7 + x * 0.25, 4.3, -1.1 + z * 0.25), 0.1, 0.1, P.ORANGE)
	for y: float in [1.4, 2.2, 3.0, 3.7]:
		var r := lerpf(1.05, 0.32, (y - 0.7) / 3.6)
		b.quader(-1.7, y, -1.1, r, 0.07, r, P.ORANGE)
	b.quader(-1.7, 4.3, -1.1, 0.4, 0.3, 0.4, P.EISEN)
	## Foerderkreuze mit Sammelleitung
	for i in 3:
		var x := 0.7 + i * 1.05
		b.quader(x, 0.15, -1.6, 0.6, 0.1, 0.6, P.ASPHALT)
		b.zylinder(x, 0.25, -1.6, 0.12, 0.12, 0.95, P.GELB, 8)
		b.quader(x, 0.72, -1.6, 0.5, 0.13, 0.13, P.GELB)
		b.zylinder(x, 1.2, -1.6, 0.2, 0.2, 0.07, P.ROT, 8)
		b.rohr(Vector3(x, 0.5, -1.6), Vector3(x, 0.5, 0.2), 0.08, P.GELB)
	b.rohr(Vector3(-1.4, 0.5, 0.2), Vector3(2.9, 0.5, 0.2), 0.11, P.GELB)
	for z: float in [1.2, 2.0]:
		b.rohr(Vector3(0.5, 0.65, z), Vector3(2.9, 0.65, z), 0.33, P.WEISS, 12)
		for x: float in [0.95, 2.45]:
			b.quader(x, 0.15, z, 0.16, 0.36, 0.5, P.BETON)
	_halle(b, -1.7, 1.75, 2.1, 0.9, 1.3, P.KALK, P.PETROL)


static func _bohrinsel(b: B, plan: Bauplan) -> void:
	for x: float in [-2.6, 2.6]:
		for z: float in [-2.2, 2.2]:
			b.zylinder(x, -2.5, z, 0.38, 0.38, 4.5, P.GELB, 10)
			b.zylinder(x, 0.25, z, 0.42, 0.42, 0.3, P.ROT, 10)
	for z: float in [-2.2, 2.2]:
		b.rohr(Vector3(-2.6, 0.2, z), Vector3(2.6, 1.8, z), 0.12, P.STAHL)
		b.rohr(Vector3(-2.6, 1.8, z), Vector3(2.6, 0.2, z), 0.12, P.STAHL)
	b.quader(0, 1.95, 0, 7.0, 0.42, 6.0, P.STAHL)
	b.quader(0, 2.37, 0, 7.1, 0.1, 6.1, P.KIES)
	b.quader(-2.1, 2.47, 1.6, 2.4, 1.6, 2.0, P.WEISS)
	for y: float in [2.9, 3.6]:
		for i in 4:
			b.fenster(-2.95 + i * 0.57, y, 2.6, 0.3, 0.28)
	b.zylinder(-2.1, 4.07, 1.6, 1.35, 1.35, 0.12, P.PETROL, 14)
	b.zylinder(-2.1, 4.19, 1.6, 0.8, 0.8, 0.02, P.GELB, 14)
	b.zylinder(-2.1, 4.2, 1.6, 0.62, 0.62, 0.02, P.PETROL, 14)
	b.quader(0.7, 2.47, -0.7, 1.9, 0.5, 1.9, P.EISEN)
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.7, 0.7]:
			b.balken(Vector3(0.7 + x, 2.9, -0.7 + z), Vector3(0.7 + x * 0.25, 7.2, -0.7 + z * 0.25), 0.13, 0.13, P.ROT)
	for y: float in [3.8, 4.8, 5.8, 6.6]:
		var r := lerpf(1.4, 0.42, (y - 2.9) / 4.3)
		b.quader(0.7, y, -0.7, r, 0.09, r, P.ROT)
	b.quader(0.7, 7.2, -0.7, 0.5, 0.35, 0.5, P.EISEN)
	for i in 2:
		b.rohr(Vector3(1.6, 2.85, 1.3 + i * 0.85), Vector3(3.2, 2.85, 1.3 + i * 0.85), 0.34, P.ORANGE, 12)
	b.balken(Vector3(3.1, 2.5, -2.5), Vector3(5.0, 4.6, -3.2), 0.14, 0.14, P.STAHL)
	var glut := B.new()
	glut.zylinder(0, 0, 0, 0.16, 0.02, 0.6, P.LAMPE, 7)
	plan.teil("Licht1", glut.netz(), Vector3(5.0, 4.62, -3.2))


static func _kohlehafen(b: B) -> void:
	b.platte(0, 0, -0.9, 9.4, 0.46, 7.0, 0.8, P.ASPHALT)
	b.platte(0, 0.46, -0.9, 9.3, 0.08, 6.9, 0.8, P.KIES)
	b.platte(0, 0, 3.4, 9.2, 0.1, 2.6, 0.7, P.WASSER)
	for e: Array in [[-3.0, -2.5, 1.3], [-0.2, -2.6, 1.45], [2.7, -2.5, 1.25]]:
		_halde(b, e[0], e[1], e[2], 1.6, P.KOHLE)
	## Kran ueber der Kaikante
	for x: float in [-1.7, -0.1]:
		for z: float in [0.2, 2.0]:
			b.quader(x, 0.5, z, 0.2, 3.1, 0.2, P.BLAU)
	b.quader(-0.9, 3.55, 1.1, 2.0, 0.3, 2.3, P.BLAU)
	b.balken(Vector3(-0.9, 4.0, -1.8), Vector3(-0.9, 4.0, 4.4), 0.34, 0.3, P.BLAU)
	b.quader(-0.9, 3.4, 2.7, 0.6, 0.55, 0.6, P.WEISS)
	b.rohr(Vector3(-0.9, 3.9, 3.6), Vector3(-0.9, 1.5, 3.6), 0.03, P.EISEN, 4)
	b.quader(-0.9, 1.1, 3.6, 0.6, 0.45, 0.6, P.GELB)
	## Frachter
	b.quader(0, 0.1, 3.75, 7.0, 0.75, 1.3, P.ROTBRAUN)
	b.quader(0, 0.8, 3.75, 7.1, 0.12, 1.4, P.EISEN)
	for i in 3:
		b.quader(-1.9 + i * 1.6, 0.9, 3.75, 1.2, 0.2, 0.9, P.KOHLE)
	b.quader(2.85, 0.9, 3.75, 0.9, 1.1, 1.1, P.WEISS)
	_band(b, Vector3(0.4, 1.1, 0.9), Vector3(3.6, 2.1, -1.2))


static func _lager_k(b: B) -> void:
	b.fundament(7.0, 5.8, 0.6)
	for z: float in [-2.45, 0.0, 2.45]:
		b.quader(-0.4, 0.15, z, 5.4, 0.75, 0.18, P.BETON)
	for e: Array in [[-2.0, -1.2, 1.05], [0.3, -1.25, 1.1], [-1.4, 1.25, 1.1], [0.9, 1.2, 1.0]]:
		_halde(b, e[0], e[1], e[2], 1.25, P.KOHLE)
	_band(b, Vector3(2.9, 0.7, 2.0), Vector3(-2.4, 2.3, 0.0))
	b.quader(2.9, 0.15, 1.9, 0.9, 0.9, 1.0, P.GELB)


static func _lager_g(b: B) -> void:
	b.fundament(7.0, 5.4, 0.6)
	for e: Array in [[-1.75, -0.5], [1.35, -0.5]]:
		for i in 6:
			var p := Vector2.from_angle(TAU * i / 6.0) * 1.12
			b.rohr(Vector3(e[0] + p.x, 0.15, e[1] + p.y), Vector3(e[0] + p.x, 1.75, e[1] + p.y), 0.07, P.STAHL)
		_kugel(b, Vector3(e[0], 1.85, e[1]), 1.32, P.WEISS)
	b.rohr(Vector3(-1.75, 0.5, -0.5), Vector3(-1.75, 0.5, 1.7), 0.1, P.GELB)
	b.rohr(Vector3(1.35, 0.5, -0.5), Vector3(1.35, 0.5, 1.7), 0.1, P.GELB)
	b.rohr(Vector3(-2.4, 0.5, 1.7), Vector3(1.9, 0.5, 1.7), 0.12, P.GELB)
	b.quader(2.4, 0.15, 1.7, 0.95, 0.85, 0.9, P.KALK)


static func _kugel(b: B, m: Vector3, r: float, farbe: Color) -> void:
	const N := 14
	const M := 8
	for j in M:
		var a := PI * j / M - PI * 0.5
		var c := PI * (j + 1) / M - PI * 0.5
		var ton := farbe if j != 4 else P.SILBER
		for i in N:
			var u := TAU * i / N
			var v := TAU * (i + 1) / N
			var q: Array = []
			for e: Array in [[a, u], [a, v], [c, v], [c, u]]:
				q.append(m + Vector3(cos(e[0]) * cos(e[1]), sin(e[0]), -cos(e[0]) * sin(e[1])) * r)
			if j == 0:
				b.dreieck(q[0], q[2], q[3], ton)
			elif j == M - 1:
				b.dreieck(q[0], q[1], q[2], ton)
			else:
				b.flaeche(q[0], q[1], q[2], q[3], ton)
