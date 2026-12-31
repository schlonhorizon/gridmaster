class_name Spielkamera
extends Camera3D
## Schraege Sicht von oben. Zoomt zum Mauszeiger, folgt weich, kippt fuer den Netzplan in die Draufsicht.

signal plan_neu

const NAH := 24.0
const OEFFNUNG := 32.0
const PLAN_DAUER := 0.75

var ziel := Vector2(-2, 6)
var ziel_weite := 66.0
var ort := Vector2(-2, 6)
var weite := 66.0
## 0 = Welt, 1 = Netzplan
var plan := 0.0
var plan_an := false:
	set(v):
		if v != plan_an:
			plan_an = v
			_wechsle()
			plan_neu.emit()
## Liefert den Umriss des Netzes im Plan
var plan_umriss: Callable
var _davor: Array = []
var gesperrt := false
## Aus den Optionen: Tempo und ob der Bildrand schiebt
var schnell := 1.0
## Um die Bildmitte gedreht, der Netzplan bleibt immer genordet.
var dreh := 0.0
var ziel_dreh := 0.0
## Nur im Fotomodus
var kipp := 0.0
var am_rand := false

var _fern := 260.0
var _grenze := Rect2(-60, -80, 150, 160)
## Umrisse der Gebiete. Im Netzplan bleibt die Bildmitte darin, sonst zeigt er irgendwann nichts mehr.
var _gebiete: Array[PackedVector2Array] = []
var _zieht := false
var _griff := Vector2.ZERO
var _tasten := {}
var _plan_roh := 0.0
static var _letzte_geste := ""


func _ready() -> void:
	fov = OEFFNUNG
	near = 1.0
	far = 1500.0


func richte_ein() -> void:
	var r := Rect2()
	var erst := true
	_gebiete.clear()
	for i: String in Spiel.felder():
		var f: Dictionary = Spiel.felder()[i]
		var e := PackedVector2Array()
		for n in 6:
			e.append(Vector2(f.x, f.z) + Vector2.from_angle(PI / 3.0 * n + PI / 6.0) * float(Spiel.R.karte().R))
		_gebiete.append(e)
		var q := Rect2(f.x, f.z, 0.01, 0.01)
		r = q if erst else r.merge(q)
		erst = false
	var f: float = Spiel.R.karte().R
	_grenze = r.grow(f * 0.8)
	_fern = maxf(r.size.y + f * 2.35, (r.size.x + f * 2.5) * 0.6) / (2.0 * tan(deg_to_rad(OEFFNUNG) * 0.5))
	_setze()


## Der Plan hat seine eigene Sicht: Er zeigt zuerst das ganze Netz. Zurueck geht es dorthin, wo man war.
func _wechsle() -> void:
	if plan_an:
		_davor = [ziel, ziel_weite]
		if plan_umriss.is_valid():
			var r: Rect2 = plan_umriss.call()
			var b := get_viewport().get_visible_rect().size
			var px := minf((b.x - 200.0) / r.size.x, (b.y - 330.0) / r.size.y)
			ziel_weite = clampf(b.y / (2.0 * tan(deg_to_rad(OEFFNUNG) * 0.5) * px), NAH, _fern * 1.1)
			ziel = _klemme(r.get_center() + Vector2(0, 24.0 / px))
			_davor.append(ziel)
	elif _davor.size() > 2:
		## Wer im Plan gewandert ist, landet dort.
		if ziel.distance_to(_davor[2]) < 6.0:
			ziel = _davor[0]
		ziel_weite = _davor[1]


func springe() -> void:
	ort = ziel
	dreh = ziel_dreh
	weite = ziel_weite
	_plan_roh = 1.0 if plan_an else 0.0
	_setze()


func fliege(p: Vector2, w: float = -1.0) -> void:
	ziel = _klemme(p)
	if w > 0.0:
		ziel_weite = clampf(w, NAH, _fern)


func neigung(w: float) -> float:
	return lerpf(0.62, 0.95, clampf(log(w / NAH) / log(_fern / NAH), 0.0, 1.0))


## Wie fliege, aber der Punkt darf auf einem Berg liegen.
func fliege_zu(p: Vector3, w: float) -> void:
	w = clampf(w, NAH, _fern)
	fliege(Vector2(p.x, p.z) - Vector2(sin(ziel_dreh), cos(ziel_dreh)) * p.y / tan(neigung(w)), w)


## Zur Kamera hin, also im Bild nach unten
func her() -> Vector2:
	return Vector2(sin(ziel_dreh), cos(ziel_dreh))


func drehe(um: float) -> void:
	ziel_dreh += um


func norde() -> void:
	## Kuerzester Weg zurueck
	dreh = wrapf(dreh, -PI, PI)
	ziel_dreh = 0.0



## Bildpunkte je Einheit am Boden in der Bildmitte.
func massstab() -> float:
	return get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(OEFFNUNG) * 0.5) * weite)


func auf_boden(maus: Vector2, land: Land) -> Vector2:
	var von := project_ray_origin(maus)
	var dir := project_ray_normal(maus)
	if dir.y > -0.02:
		return ort
	var y := 0.0
	var p := Vector2.ZERO
	for i in 5:
		var t := (y - von.y) / dir.y
		p = Vector2(von.x + dir.x * t, von.z + dir.z * t)
		if plan > 0.5:
			break
		y = land.boden(p.x, p.y) if land else 0.0
	return p


func _ebene(maus: Vector2) -> Vector2:
	var von := project_ray_origin(maus)
	var dir := project_ray_normal(maus)
	var t := -von.y / minf(dir.y, -0.02)
	return Vector2(von.x + dir.x * t, von.z + dir.z * t)


func zoome(stufen: float, maus: Vector2) -> void:
	var alt := ziel_weite
	ziel_weite = clampf(ziel_weite * pow(1.14, stufen), NAH, _fern)
	## Der Punkt unter der Maus bleibt, wo er ist.
	var unter := _ebene(maus)
	var k := ziel_weite / alt
	var bezug := unter + (ziel - ort)
	ziel = _klemme(bezug + (ziel - bezug) * k)


## Trackpad: zwei Finger schieben wie das Mausrad, zusammen- und auseinanderziehen zoomt. 0 = keine Geste.
## Godot 4.8 liefert jede Geste zweimal im selben Bild, deshalb zaehlt die zweite gleiche nicht.
static func geste(e: InputEvent) -> float:
	var wie := "%d %s" % [Engine.get_process_frames(), e]
	if wie == _letzte_geste:
		_letzte_geste = ""
		return 0.0
	_letzte_geste = wie
	if e is InputEventPanGesture:
		return (e as InputEventPanGesture).delta.y
	if e is InputEventMagnifyGesture:
		return -log(maxf((e as InputEventMagnifyGesture).factor, 0.05)) / log(1.14)
	return 0.0


func ziehe_an(maus: Vector2) -> void:
	_zieht = true
	_griff = _ebene(maus)


func ziehe(maus: Vector2) -> void:
	if not _zieht:
		return
	var weg := _griff - _ebene(maus)
	ziel = _klemme(ort + weg)
	ort = ziel
	_setze()


func lass_los() -> void:
	_zieht = false


func _klemme(p: Vector2) -> Vector2:
	p = p.clamp(_grenze.position, _grenze.end)
	return _ins_gebiet(p) if plan_an else p


## Die naechste Stelle, die in einem Gebiet liegt
func _ins_gebiet(p: Vector2) -> Vector2:
	var nah := p
	var weg := INF
	for e in _gebiete:
		if Geometry2D.is_point_in_polygon(p, e):
			return p
		for n in 6:
			var q := Geometry2D.get_closest_point_to_segment(p, e[n], e[(n + 1) % 6])
			if q.distance_squared_to(p) < weg:
				weg = q.distance_squared_to(p)
				nah = q
	return nah


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and not k.echo and not k.ctrl_pressed:
		_tasten[k.physical_keycode] = k.pressed


func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT or was == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_tasten.clear()


func _an(aktion: String, b: Key) -> float:
	return 1.0 if _tasten.get(int(Optionen.hole().steuerung[aktion]), false) or _tasten.get(b, false) else 0.0


## Liegt die Maus ganz am Bildrand und nicht auf der Oberflaeche, schiebt sie die Karte.
func _vom_rand() -> Vector2:
	var w := get_window()
	if not am_rand or _zieht or not w.has_focus() or get_viewport().gui_get_hovered_control():
		return Vector2.ZERO
	var m := DisplayServer.mouse_get_position() - w.position
	var g := w.size
	if m.x < 0 or m.y < 0 or m.x >= g.x or m.y >= g.y:
		return Vector2.ZERO
	return Vector2(float(m.x >= g.x - 4) - float(m.x < 4), float(m.y >= g.y - 4) - float(m.y < 4))


func _process(dt: float) -> void:
	if not gesperrt:
		var r := Vector2(_an("kamera_rechts", KEY_RIGHT) - _an("kamera_links", KEY_LEFT), _an("kamera_zurueck", KEY_DOWN) - _an("kamera_vor", KEY_UP)) + _vom_rand()
		if r != Vector2.ZERO:
			ziel = _klemme(ziel + r.normalized().rotated(-dreh * (1.0 - plan)) * dt * ziel_weite * 0.85 * schnell)
		var q := float(_tasten.get(KEY_E, false)) - float(_tasten.get(KEY_Q, false))
		if q != 0.0 and not plan_an:
			drehe(q * dt * 1.7 * schnell)
	dreh = lerpf(dreh, ziel_dreh, 1.0 - exp(-dt * 12.0)) if absf(ziel_dreh - dreh) > 0.0005 else ziel_dreh
	var k := 1.0 - exp(-dt * 9.0)
	ort = ort.lerp(ziel, k)
	weite = exp(lerpf(log(weite), log(ziel_weite), 1.0 - exp(-dt * 10.0)))
	_plan_roh = move_toward(_plan_roh, 1.0 if plan_an else 0.0, dt / PLAN_DAUER)
	_setze()


func _setze() -> void:
	plan = smoothstep(0.0, 1.0, _plan_roh)
	var n := lerpf(neigung(weite), PI * 0.5, plan)
	if kipp != 0.0:
		n = clampf(n + kipp, 0.2, PI * 0.49)
	var w := wrapf(dreh, -PI, PI) * (1.0 - plan)
	position = Vector3(ort.x + weite * cos(n) * sin(w), weite * sin(n), ort.y + weite * cos(n) * cos(w))
	rotation = Vector3(-n, w, 0.0)
