class_name Kueste
extends RefCounted
## Alle Stellen der Karte, an denen ein Kohlehafen stehen kann. Einmal im Hintergrund gesucht, denn
## Regeln.kohlehafen_platz braucht weit weg von der Kueste ueber eine halbe Sekunde.

static var _karte := ""
static var _stellen: Array[Vector2] = []
static var _auftrag := -1
static var _ufer: Array[Vector2] = []
static var _gut := PackedByteArray()


## Alle Stellen, wartet notfalls auf die Suche.
static func stellen(land: Land) -> Array[Vector2]:
	beginne(land)
	_warte()
	return _stellen


static func beginne(land: Land) -> void:
	var k := str(RegelnLand.karte().id)
	if k == _karte:
		return
	_warte()
	_karte = k
	_stellen = []
	_ufer = land.uferpunkte()
	_gut.resize(_ufer.size())
	_gut.fill(0)
	_auftrag = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var p := _ufer[i]
		if RegelnLand.ist_kueste(p.x, p.y) and _frei(p):
			_gut[i] = 1, _ufer.size())


static func _warte() -> void:
	if _auftrag < 0:
		return
	WorkerThreadPool.wait_for_group_task_completion(_auftrag)
	_auftrag = -1
	for i in _ufer.size():
		if _gut[i]:
			_stellen.append(_ufer[i])


## Vor dem Kai ist offenes Meer, auch die ganze Breite des Modells ueber, und der Fluss muendet nicht mitten hinein.
static func _frei(p: Vector2) -> bool:
	if RegelnLand.fluss_abstand(p.x, p.y) < 11.0:
		return false
	var w := float(RegelnLand.kuesten_pruefung(p.x, p.y).winkel)
	var n := Vector2(sin(w), cos(w))
	var q := Vector2(n.y, -n.x)
	for u: float in [-4.8, 0.0, 4.8]:
		for t: float in [10.0, 15.0]:
			var m := p + n * t + q * u
			if RegelnLand.hoehe(m.x, m.y) > Land.SPIEGEL - 0.4 or RegelnLand.fluss_abstand(m.x, m.y) < 5.0:
				return false
	return true


## Die naechste Stelle, an der hier wirklich gebaut werden darf. INF, wenn keine nah genug ist oder noch gesucht wird.
static func naechste(s: Dictionary, k: String, p: Vector2, weit: float) -> Vector2:
	if _auftrag >= 0 and not WorkerThreadPool.is_group_task_completed(_auftrag):
		return Vector2.INF
	_warte()
	var nah := _stellen.filter(func(a: Vector2) -> bool: return a.distance_to(p) < weit)
	nah.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p))
	for a: Vector2 in nah:
		if Groessen.darf_bauen(s, k, a.x, a.y).is_empty():
			return a
	return Vector2.INF
