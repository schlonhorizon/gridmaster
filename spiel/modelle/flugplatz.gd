extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Verkehr := preload("res://modelle/verkehr.gd")


static func baue(b: B, plan: Bauplan, akzent: Color) -> void:
	var feuer := B.new()
	# Vorfeld und Piste haben einen gemeinsamen Rand, aber getrennte Markierungen.
	b.platte(0, 0, 1.85, 15.96, 0.15, 7.72, 0.63, P.SCHOTTER)
	b.platte(0, 0, -3.4, 17.57, 0.15, 2.78, 0.34, P.ASPHALT)
	for i: int in range(-4, 5):
		_strich(b, i * 1.62, -3.4, 0.962, 0.126, P.WEISS)
		for z: float in [-4.62, -2.18]:
			feuer.quader(i * 2.03, 0.15, z, 0.148, 0.078, 0.119, P.LAMPE)
	for i: int in [-1, 1]:
		_strich(b, 0, -3.4 + i * 1.073, 16.71, 0.057, P.WEISS)
		for j: int in 6:
			_strich(b, 7.779 * i, -4.18 + j * 0.312, 0.91, 0.13, P.WEISS)
		_strich(b, 6.871 * i, -1.139, 0.093, 1.741, P.GELB)
	_strich(b, 0, -0.307, 13.66, 0.084, P.GELB)
	for x: float in [-3.02, 2.38]:
		_strich(b, x, 0.89, 0.082, 2.31, P.GELB)
		_strich(b, x, 2.045, 1.094, 0.092, P.GELB)
	var maschine := B.new()
	Verkehr.flugzeug(maschine)
	b.einsetzen(maschine, Vector3(-4.74, 0.15, 0.237), 1.34, 0.816)
	var wagen := B.new()
	Verkehr.lieferwagen(wagen, P.GELB)
	b.einsetzen(wagen, Vector3(1.43, 0.15, 0.23), -PI * 0.5, 0.68)
	# Abstellplätze der Bodendienste am Ende der Halle.
	for i: int in 4:
		_strich(b, -6.95 + 1.084 * i, 4.195, 0.067, 1.939, P.WEISS)
	b.einsetzen(wagen, Vector3(-6.394, 0.15, 4.209), 0, 0.74)
	for x: float in [-5.29, -4.21]:
		b.quader(x, 0.15, 3.826, 0.779, 0.137, 0.897, P.HOLZ)
		b.quader(x, 0.287, 3.826, 0.729, 0.531, 0.806, P.BRETTER)
		b.quader(x, 0.287, 3.826, 0.097, 0.551, 0.827, P.SAND)
	_terminal(b, akzent)
	_turm(b, plan)
	plan.teil("Licht1", feuer.netz(), Vector3.ZERO)


static func _strich(b: B, x: float, z: float, breite: float, tiefe: float, farbe: Color) -> void:
	var a := Vector3(x - breite * 0.5, 0.16, z + tiefe * 0.5)
	var u := Vector3.RIGHT * breite
	var v := Vector3.FORWARD * tiefe
	b.flaeche(a, a + u, a + u + v, a + v, farbe)


static func _terminal(b: B, akzent: Color) -> void:
	var x: float = 0.58
	b.platte(x, 0.15, 3.92, 7.38, 1.67, 2.21, 0.19, P.WEISS)
	b.platte(x, 1.82, 3.92, 7.68, 0.198, 2.59, 0.23, akzent)
	b.platte(x, 2.018, 3.92, 7.34, 0.093, 2.29, 0.18, P.SILBER)
	for i: int in [-1, 1]:
		b.fensterband(Vector3(x - 3.5 * i, 0.89, 3.92 + 1.117 * i),
				Vector3(x + 3.5 * i, 0.89, 3.92 + 1.117 * i), 0.821, 10, 0.089, P.FENSTER)
		var seite: float = x + 3.701 * i
		b.fensterband(Vector3(seite, 0.89, 3.92 + 0.922 * i),
				Vector3(seite, 0.89, 3.92 - 0.922 * i), 0.821, 3, 0.089, P.FENSTER)
	for i: int in 3:
		var tor: float = x - 2.406 + i * 2.406
		b.fensterband(Vector3(tor - 0.738, 0.17, 5.048), Vector3(tor + 0.738, 0.17, 5.048), 0.693, 3, 0.049)
		b.quader(tor, 0.875, 5.216, 1.932, 0.089, 0.553, akzent)
		b.quader(tor, 2.11, 3.92, 1.92, 0.157, 0.818, P.FENSTER)
		for j: int in [-1, 0, 1]:
			b.quader(tor + j * 0.94, 2.11, 3.92, 0.084, 0.183, 0.861, P.WEISS)


static func _turm(b: B, plan: Bauplan) -> void:
	var x: float = 6.01
	var z: float = 3.41
	b.zylinder(x, 0.15, z, 0.92, 0.86, 0.42, P.ASPHALT)
	b.zylinder(x, 0.57, z, 0.673, 0.481, 3.759, P.WEISS)
	b.zylinder(x, 4.329, z, 0.481, 1.05, 0.48, P.SILBER)
	b.zylinder(x, 4.809, z, 1.134, 1.134, 0.15, P.BLAU)
	b.zylinder(x, 4.959, z, 0.885, 1.161, 0.822, P.GLAS)
	for i: int in 8:
		var unten := Vector3(x, 4.959, z)
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8)
		b.rohr(unten + d * 0.885, unten + d * 1.161 + Vector3.UP * 0.822, 0.045, P.WEISS, 5, false)
	b.zylinder(x, 5.781, z, 1.255, 1.255, 0.176, P.BLAU)
	b.zylinder(x, 5.957, z, 1.15, 0.74, 0.169, P.WEISS)
	b.zylinder(x, 6.126, z, 0.151, 0.117, 0.491, P.EISEN)
	var warnlicht := B.new()
	warnlicht.zylinder(x, 6.617, z, 0.156, 0.121, 0.227, P.ROT)
	plan.teil("Licht2", warnlicht.netz(), Vector3.ZERO)
