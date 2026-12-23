class_name Bedienung
extends Node
## Maus und Tasten in der Welt: treffen, waehlen, bauen, Leitungen ziehen, Karte schieben.

signal auswahl_neu
## Auswahlrad oeffnen. von ist leer oder der Ort, an dem die Leitung beginnt, nach ein Ziel ausser Reichweite.
signal rad_auf(maus: Vector2, boden: Vector2, von: String, nach: String)
signal rad_zu
## Rechtsklick ohne etwas in der Hand: eine Stufe zurueck.
signal zurueck
signal anfrage_auf(id: String)
signal meldung(text: String, farbe: Color)

const SCHWELLE := 6.0

var land: Land
var kamera: Spielkamera
var orte: Orte
var leitungen: Leitungen
var bauen: Bauen
var fahnen: Fahnen

## {art = "ort" | "linie" | "feld", id}
var auswahl: Dictionary = {}
var unter: Dictionary = {}
var maus := Vector2.INF
var boden := Vector2.ZERO
var rad_offen := false

var _druck := Vector2.INF
var _druck_ort := ""
var _schiebt := false


func waehle(art: String, id: Variant) -> void:
	auswahl = {} if art.is_empty() else {art = art, id = id}
	auswahl_neu.emit()


func gewaehlt(art: String, id: Variant) -> bool:
	return not auswahl.is_empty() and auswahl.art == art and auswahl.id == id


## Kamera hinfliegen lassen und auswaehlen.
func zeige(art: String, id: Variant) -> void:
	waehle(art, id)
	match art:
		"ort":
			var w := Spiel.ort(id)
			kamera.fliege_zu(Vector3(w.x, orte.hoehe_von(id), w.z), clampf(kamera.ziel_weite, 40.0, 95.0))
		"linie":
			var l := Spiel.leitung(id)
			var a := Spiel.ort(l.a)
			var b := Spiel.ort(l.b)
			kamera.fliege(Vector2(a.x + b.x, a.z + b.z) * 0.5, clampf(maxf(kamera.ziel_weite, float(l.d) * 1.9), 50.0, 150.0))
		"feld":
			kamera.fliege(Vector2(Spiel.felder()[id].x, Spiel.felder()[id].z), 120.0)


## Bildpunkt eines Ortes am Boden. Im Netzplan liegt alles flach.
func im_bild(x: float, z: float, y: float = 0.0) -> Vector2:
	return kamera.unproject_position(Vector3(x, y * (1.0 - kamera.plan), z))


func ort_im_bild(w: Dictionary) -> Vector2:
	return im_bild(w.x, w.z, orte.hoehe_von(w.id))


func triff_ort(p: Vector2, nur_eigene: bool = false) -> String:
	var best := ""
	var nah := 1e9
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if nur_eigene and not Spiel.meins(w):
			continue
		var r := maxf(float(Spiel.art(w).r) * kamera.massstab() * 0.95, 17.0)
		var d := p - ort_im_bild(w)
		if kamera.plan < 0.5:
			d.y *= 1.25 if d.y > 0.0 else 0.85
		var a := d.length() / r
		if a < 1.0 and a < nah:
			nah = a
			best = id
	return best


func triff_leitung(p: Vector2) -> int:
	var best := -1
	## Auch zwischen den drei Seilen gilt als getroffen.
	var nah := maxf(9.0, kamera.massstab() * 0.9)
	for l: Dictionary in Spiel.s.lines:
		var v := leitungen.verlauf(int(l.id))
		var alt := Vector2.INF
		for i in v.size():
			var q := im_bild(v[i].x, v[i].z, v[i].y)
			if alt != Vector2.INF:
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, alt, q))
				if d < nah:
					nah = d
					best = int(l.id)
			alt = q
	return best


## Fahne unter der Maus: {id, platz, schluessel}
func triff_fahne(p: Vector2) -> Dictionary:
	for e: Dictionary in Fahnen.plaetze():
		var q := im_bild(e.x, e.z, fahnen.hoehe(e.schluessel) + 4.0)
		if Rect2(q.x - 24, q.y - 48, 48, 84).has_point(p):
			return e
	return {}


func brich_ab() -> void:
	bauen.lege_weg()
	bauen.lass_leitung()
	_druck = Vector2.INF
	_druck_ort = ""
	_schiebt = false
	kamera.lass_los()


func _process(_dt: float) -> void:
	if maus == Vector2.INF:
		return
	var frei := get_viewport().gui_get_hovered_control() == null and not rad_offen and Spiel.halt == 0
	boden = kamera.auf_boden(maus, land)
	unter = {}
	if frei or not bauen.zug.is_empty():
		if bauen.werkzeug:
			bauen.ziele(boden)
		elif not bauen.zug.is_empty():
			if not rad_offen:
				var z := triff_ort(maus, true)
				bauen.zieh(boden, z if z != bauen.zug.von else "")
		elif not _schiebt:
			var o := triff_ort(maus)
			var q := triff_fahne(maus)
			if not q.is_empty():
				unter = {art = "anfrage", id = q.id, platz = q.platz, schluessel = q.schluessel}
			elif o:
				unter = {art = "ort", id = o}
			else:
				var l := triff_leitung(maus)
				if l >= 0:
					unter = {art = "linie", id = l}
				else:
					var f := Spiel.feld_bei(boden.x, boden.y)
					if f and not Spiel.gehoert(f):
						unter = {art = "feld", id = f}
	var h := -1
	if unter.get("art") == "linie":
		h = unter.id
	elif auswahl.get("art") == "linie":
		h = auswahl.id
	leitungen.hervor = h
	bauen.zeige_wahl(auswahl.id if auswahl.get("art") == "ort" and Spiel.s.sites.has(auswahl.id) else "")
	var form := Control.CURSOR_ARROW
	if not unter.is_empty():
		form = Control.CURSOR_POINTING_HAND
	elif _schiebt:
		form = Control.CURSOR_DRAG
	Input.set_default_cursor_shape(form as Input.CursorShape)


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		maus = (e as InputEventMouse).position
	## Loslassen zaehlt auch ueber der Oberflaeche.
	if e is InputEventMouseButton and not e.is_pressed() and _druck != Vector2.INF:
		if (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			_los((e as InputEventMouseButton).position, get_viewport().gui_get_hovered_control() == null)


func _unhandled_input(e: InputEvent) -> void:
	if Spiel.halt > 0:
		return
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if not b.pressed:
			return
		match b.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				rad_zu.emit()
				kamera.zoome(-maxf(b.factor, 1.0), b.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				rad_zu.emit()
				kamera.zoome(maxf(b.factor, 1.0), b.position)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				if rad_offen:
					rad_zu.emit()
					return
				_druck = b.position
				_druck_ort = triff_ort(b.position, true) if b.button_index == MOUSE_BUTTON_LEFT and bauen.werkzeug.is_empty() else ""
				_schiebt = false
			MOUSE_BUTTON_RIGHT:
				if rad_offen or bauen.werkzeug or not bauen.zug.is_empty():
					rad_zu.emit()
					brich_ab()
				else:
					zurueck.emit()
	elif e is InputEventMouseMotion and _druck != Vector2.INF:
		var p := (e as InputEventMouseMotion).position
		if _schiebt:
			kamera.ziehe(p)
		elif bauen.zug.is_empty() and p.distance_to(_druck) > SCHWELLE:
			if _druck_ort:
				bauen.fass_an(_druck_ort)
			else:
				_schiebt = true
				kamera.ziehe_an(_druck)
				kamera.ziehe(p)
	elif e is InputEventKey and e.is_pressed() and not e.is_echo():
		if (e as InputEventKey).keycode == KEY_Q:
			bauen.wechsle_spannung()


func _los(p: Vector2, frei: bool) -> void:
	var start := _druck
	_druck = Vector2.INF
	if _schiebt:
		_schiebt = false
		kamera.lass_los()
		return
	if not bauen.zug.is_empty():
		_lass_leitung_los(p, frei)
		return
	if not frei or p.distance_to(start) > SCHWELLE:
		return
	_klick(p)


func _lass_leitung_los(p: Vector2, frei: bool) -> void:
	var von: String = bauen.zug.von
	var nach := triff_ort(p, true)
	if not frei or nach == von:
		bauen.lass_leitung()
		return
	if nach and not bauen.zug.plan.has("d") and str(bauen.zug.plan.get("e", "")).get_slice("|", 0) in ["grund.zu_weit", "grund.spannung_ungleich"]:
		rad_auf.emit(p, Vector2(Spiel.ort(nach).x, Spiel.ort(nach).z), von, nach)
		return
	if nach:
		verbinde(von, nach, bauen.zug.wunsch)
		bauen.lass_leitung()
		return
	var b := kamera.auf_boden(p, land)
	if Spiel.gehoert(Spiel.feld_bei(b.x, b.y)):
		rad_auf.emit(p, b, von, "")
	else:
		meldung.emit(Texte.t("grund.feld_fremd"), Werte.ROT)
		bauen.lass_leitung()


func verbinde(von: String, nach: String, wunsch: int = -1) -> bool:
	var plan := Spiel.plane(von, nach, wunsch)
	if plan.get("e", ""):
		meldung.emit(Texte.grund(plan.e), Werte.ROT)
		return false
	return Spiel.baue_leitung(von, nach, wunsch) >= 0


func _klick(p: Vector2) -> void:
	var b := kamera.auf_boden(p, land)
	if bauen.werkzeug:
		bauen.ziele(b)
		if bauen.grund:
			meldung.emit(Texte.grund(bauen.grund), Werte.ROT)
			return
		var k := bauen.werkzeug
		var w := bauen.platz
		bauen.lege_weg()
		var id := Spiel.baue(k, w.x, w.y)
		if id:
			waehle("ort", id)
		return
	var q := triff_fahne(p)
	if not q.is_empty():
		anfrage_auf.emit(q.id)
		return
	var o := triff_ort(p)
	if o:
		waehle("ort", o)
		return
	var l := triff_leitung(p)
	if l >= 0:
		waehle("linie", l)
		return
	var f := Spiel.feld_bei(b.x, b.y)
	if f and not Spiel.gehoert(f):
		waehle("feld", f)
		return
	if not auswahl.is_empty():
		waehle("", "")
		return
	if f:
		rad_auf.emit(p, b, "", "")
