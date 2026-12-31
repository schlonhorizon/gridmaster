class_name Bedienung
extends Node
## Maus und Tasten in der Welt: treffen, waehlen, bauen, Leitungen ziehen, Karte schieben.

signal auswahl_neu
## Auswahlrad oeffnen. von ist leer oder der Ort, an dem die Leitung beginnt, nach ein Ziel ausser Reichweite.
signal rad_auf(maus: Vector2, boden: Vector2, von: String, nach: String)
signal rad_zu
## Rechtsklick ohne etwas in der Hand: eine Stufe zurueck.
signal zurueck
## Rechtsklick auf einen Ort oder eine Leitung: was man damit machen kann
signal taten_auf(maus: Vector2, art: String, id: Variant)
signal anfrage_auf(id: String)
## Zwischen den beiden Orten liegt schon eine umgestuerzte Leitung.
signal liegt_schon(l: Dictionary, neu: Callable)
## Vor dem Abriss eines Orts: erst zeigen, was sich aendert
signal abriss(w: Dictionary)
signal meldung(text: String, farbe: Color)

const SCHWELLE := 6.0

var land: Land
var kamera: Spielkamera
var orte: Orte
var leitungen: Leitungen
var bauen: Bauen
var fahnen: Fahnen

## {art = "ort" | "linie" | "feld", id}
## Anordnung im Netzplan
var lage := Planlage.new()
var auswahl: Dictionary = {}
## Solange eine eigene Gruppe entsteht, kommt jeder angeklickte Ort dazu oder faellt weg.
var sammelt := Gruppenwahl.new()
## Lager, dem gerade auf der Karte Kraftwerke zugeordnet werden, leer = keins
var ordnet := ""
var unter: Dictionary = {}
var maus := Vector2.INF
var boden := Vector2.ZERO
var rad_offen := false
## Steht gerade etwas offen, das ein Rechtsklick schliessen soll?
var offen: Callable = func() -> bool: return false
## Klick neben ein grosses Fenster schliesst es. Liefert, ob etwas zuging.
var daneben: Callable = func() -> bool: return false
var _dreht := false

## Vorschlaege zum Entlasten: [von, nach], gezeichnet von den Schildern
var vorschlaege: Array = []
## Im Netzplan ausgeblendete Sorten, siehe Netzplan.sorte
var plan_aus: Dictionary = {}
var _druck := Vector2.INF
var _druck_ort := ""
var _druck_linie := -1
var _stelle := Vector2.ZERO
var _schiebt := false
## Gerade wird die Flaeche eines Parks aufgezogen.
var _zieht := false


func waehle(art: String, id: Variant) -> void:
	## Geplantes hat noch kein Fenster.
	if Planung.ist(id):
		art = ""
	auswahl = {} if art.is_empty() else {art = art, id = id}
	if art != "ort" or str(id) != ordnet:
		ordnet = ""
	auswahl_neu.emit()


func gewaehlt(art: String, id: Variant) -> bool:
	return not auswahl.is_empty() and auswahl.art == art and auswahl.id == id


## Gibt es das Gewaehlte noch?
func auswahl_da() -> bool:
	match str(auswahl.get("art", "")):
		"ort":
			return not Spiel.ort(auswahl.id).is_empty()
		"linie":
			return not Spiel.leitung(auswahl.id).is_empty()
	return true


## Kamera hinfliegen lassen und auswaehlen.
func zeige(art: String, id: Variant) -> void:
	waehle(art, id)
	match art:
		"ort":
			var w := Spiel.ort(id)
			if kamera.plan_an and lage.ort.has(id):
				kamera.fliege(lage.welt(id))
			else:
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
	var p := im_bild(w.x, w.z, orte.hoehe_von(w.id))
	var k := _plan_anteil()
	if k > 0.0 and lage.ort.has(w.id):
		var q := lage.welt(w.id)
		p = p.lerp(im_bild(q.x, q.y), k)
	return p


## 0: alles am echten Ort, 1: alles auf dem Raster des Plans
func _plan_anteil() -> float:
	return smoothstep(0.35, 1.0, kamera.plan)


var _zuege: Dictionary = {}
var _zuege_fuer: Array = []


## Verlauf einer Leitung im Bild, in der Welt wie im Netzplan.
func linie_im_bild(l: Dictionary) -> PackedVector2Array:
	var fuer := [kamera.ort, kamera.weite, kamera.plan, lage.stand, get_viewport().get_visible_rect().size]
	if fuer != _zuege_fuer:
		_zuege_fuer = fuer
		_zuege.clear()
	var id := int(l.id)
	if not _zuege.has(id):
		_zuege[id] = _zug(l)
	return _zuege[id]


func _zug(l: Dictionary) -> PackedVector2Array:
	var p := PackedVector2Array()
	var k := _plan_anteil()
	if k <= 0.0 or not lage.wege.has(int(l.id)):
		for v in leitungen.verlauf(int(l.id)):
			p.append(im_bild(v.x, v.z, v.y))
		return p
	var w: Dictionary = lage.wege[int(l.id)]
	var a := Vector2(Spiel.ort(l.a).x, Spiel.ort(l.a).z)
	var b := Vector2(Spiel.ort(l.b).x, Spiel.ort(l.b).z)
	var n: int = w.ecken.size()
	for i in n:
		var q := a.lerp(b, i / (n - 1.0)).lerp(Vector2(w.ecken[i]) * Planlage.FEIN, k)
		p.append(im_bild(q.x, q.y))
	var g := clampf(sqrt(kamera.massstab() / 8.0), 0.75, 1.9)
	return Planlage.zug(p, float(w.platz) * 8.0 * g * k, 9.0 * g)


## Platz eines Orts im Netzplan, in Einheiten der Karte
func ort_im_plan(w: Dictionary) -> Vector2:
	return lage.welt(w.id) if lage.ort.has(w.id) else Vector2(w.x, w.z)


## Verlauf einer Leitung im Netzplan bei px Bildpunkten je Einheit, unabhaengig vom Bildausschnitt
func linie_im_plan(l: Dictionary, px: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	if not lage.wege.has(int(l.id)):
		return PackedVector2Array([ort_im_plan(Spiel.ort(l.a)) * px, ort_im_plan(Spiel.ort(l.b)) * px])
	var w: Dictionary = lage.wege[int(l.id)]
	for e: Variant in w.ecken:
		p.append(Vector2(e) * Planlage.FEIN * px)
	var g := clampf(sqrt(px / 8.0), 0.75, 1.9)
	return Planlage.zug(p, float(w.platz) * 8.0 * g, 9.0 * g)


func triff_ort(p: Vector2, nur_eigene: bool = false) -> String:
	var best := ""
	var nah := 1e9
	var b := kamera.auf_boden(p, land) if kamera.plan < 0.5 else Vector2.INF
	for id: String in _alle_orte():
		var w := Spiel.ort(id)
		if nur_eigene and not Spiel.meins(w):
			continue
		var r := maxf(float(Spiel.art(w).r) * kamera.massstab() * 0.95, 17.0)
		if kamera.plan > 0.5:
			r = 24.0
			if not Spiel.meins(w) or plan_aus.has(Netzplan.sorte(w)):
				continue
		var d := p - ort_im_bild(w)
		if kamera.plan < 0.5:
			d.y *= 1.25 if d.y > 0.0 else 0.85
		var a := d.length() / r
		if w.has("zellen") and kamera.plan < 0.5:
			for z: Dictionary in w.zellen:
				a = minf(a, Vector2(z.x, z.z).distance_to(b) / (Parkbild.R * 1.05))
		if a < 1.0 and a < nah:
			nah = a
			best = id
	return best


## Eigene und fremde Orte, beim Planen auch die geplanten
static func _alle_orte() -> Array:
	return (Spiel.s.sites as Dictionary).keys() + (Spiel.planung.orte().keys() if Spiel.planung.an else [])


func triff_leitung(p: Vector2) -> int:
	var best := -1
	## Auch zwischen den drei Seilen gilt als getroffen.
	var nah := maxf(9.0, kamera.massstab() * 0.9) if kamera.plan < 0.5 else 11.0
	for l: Dictionary in Spiel.s.lines:
		if kamera.plan > 0.5 and plan_aus.has(Netzplan.sorte_linie(l)):
			continue
		## Umgestuerzte Masten liegen am Boden, dort klickt man auch hin.
		if kamera.plan < 0.5 and Spiel.liegt(l):
			var a := Spiel.ort(l.a)
			var b := Spiel.ort(l.b)
			for i in 9:
				var q := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), (i + 1) / 10.0)
				var d := p.distance_to(im_bild(q.x, q.y, land.hoehe(q.x, q.y)))
				if d < maxf(nah, kamera.massstab() * 1.6):
					nah = minf(d, nah)
					best = int(l.id)
		var alt := Vector2.INF
		for q in linie_im_bild(l):
			if alt != Vector2.INF:
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, alt, q))
				if d < nah:
					nah = d
					best = int(l.id)
			alt = q
	return best


## Leitung unter der Maus, von der man abzweigen kann, sonst -1
func _abzweigbar(p: Vector2) -> int:
	if not Spiel.r2():
		return -1
	var l := triff_leitung(p)
	if l < 0 or Spiel.leitung(l).st != "ok" or Spiel.liegt(Spiel.leitung(l)):
		return -1
	return l if not bauen.zug.get("von", "") in [Spiel.leitung(l).a, Spiel.leitung(l).b] else -1


## Stelle auf dem Land, an der die Leitung unter der Maus laeuft
func stelle_auf(id: int, p: Vector2) -> Vector2:
	var bild := linie_im_bild(Spiel.leitung(id))
	var welt := leitungen.verlauf(id)
	var lang := 0.0
	var best := 0.0
	var nah := INF
	for i in bild.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, bild[i], bild[i + 1])
		if q.distance_to(p) < nah:
			nah = q.distance_to(p)
			best = lang + bild[i].distance_to(q)
			## In der Welt gehoert zu jedem Punkt im Bild genau einer auf dem Seil.
			if bild.size() == welt.size():
				var o := welt[i].lerp(welt[i + 1], bild[i].distance_to(q) / maxf(bild[i].distance_to(bild[i + 1]), 0.01))
				if kamera.plan <= 0.0:
					best = -1.0
					lang = 0.0
					_stelle = Vector2(o.x, o.z)
		lang += bild[i].distance_to(bild[i + 1])
	if best < 0.0:
		return _stelle
	var w := PackedVector2Array()
	for q in welt:
		w.append(Vector2(q.x, q.z))
	return Leitungen._auf(w, best / maxf(lang, 0.01) * Trassen._laenge(w))[0]


## Zeichen ueber einer umgestuerzten Leitung, im Bild immer gleich gross
func zeichen_stelle(l: Dictionary) -> Vector2:
	if kamera.plan > 0.4:
		var p := linie_im_bild(l)
		return p[p.size() >> 1] if p.size() > 1 else Vector2.INF
	var w := leitungen.trassen.weg(int(l.id))
	if w.size() < 2:
		return Vector2.INF
	var m := (w[w.size() >> 1] + w[(w.size() >> 1) - 1]) * 0.5
	return im_bild(m.x, m.y, land.boden(m.x, m.y)) - Vector2(0, 44)


func triff_zeichen(p: Vector2) -> int:
	for l: Dictionary in Spiel.s.lines:
		if Spiel.liegt(l) and zeichen_stelle(l).distance_to(p) < 24.0:
			return int(l.id)
	return -1


## Bauplatz unter der Maus: {id, platz, schluessel}
func triff_fahne(p: Vector2) -> Dictionary:
	for e: Dictionary in Fahnen.plaetze():
		var u := im_bild(e.x, e.z, fahnen.hoehe(e.schluessel))
		var o := im_bild(e.x, e.z, fahnen.spitze(e.schluessel))
		var halb := maxf(24.0, float(Spiel.arten[e.k].r) * kamera.massstab() * 0.7)
		if Rect2(u.x - halb, o.y - 38.0, halb * 2.0, maxf(0.0, u.y - o.y + 38.0 + halb * 0.5)).has_point(p):
			return e
	return {}


func brich_ab() -> void:
	bauen.lege_weg()
	bauen.lass_leitung()
	_druck = Vector2.INF
	_druck_ort = ""
	_schiebt = false
	_zieht = false
	bauen.zellen.ende()
	_dreht = false
	kamera.lass_los()


func _process(_dt: float) -> void:
	if maus == Vector2.INF:
		return
	var frei := get_viewport().gui_get_hovered_control() == null and not rad_offen and Spiel.halt == 0
	boden = kamera.auf_boden(maus, land)
	unter = {}
	if frei or not bauen.zug.is_empty():
		if Bauen.ist_park(bauen.werkzeug):
			bauen.zellen.ziele(boden)
		elif bauen.werkzeug:
			bauen.ziele(boden)
		elif not bauen.zug.is_empty():
			if not rad_offen:
				var z := triff_ort(maus, true)
				var l := _abzweigbar(maus) if z.is_empty() and bauen.zug.von and not bauen.zug.has("um") else -1
				bauen.zieh(boden, z if z != bauen.zug.von else "", l, stelle_auf(l, maus) if l >= 0 else Vector2.ZERO)
		elif not _schiebt:
			var o := triff_ort(maus)
			var q := triff_fahne(maus)
			var k := triff_zeichen(maus)
			if k >= 0:
				unter = {art = "linie", id = k, zeichen = true}
			elif not q.is_empty():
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
	var h: Dictionary = unter if unter.get("art") in ["linie", "ort"] else auswahl
	leitungen.kabel_an = not bauen.zug.is_empty() or bauen.wunsch >= 0
	leitungen.hervor = {}
	if not bauen.zug.is_empty() and bauen.zug.linie >= 0:
		leitungen.hervor = {int(bauen.zug.linie): true}
	elif bauen.zug.is_empty() and bauen.werkzeug.is_empty():
		if h.get("art") == "linie":
			leitungen.hervor = Leitungen.strang(int(h.id))
		elif h.get("art") == "ort":
			leitungen.hervor = Leitungen.straenge_von(h.id)
	orte.parks.hervor = str(h.id) if h.get("art") == "ort" and bauen.werkzeug.is_empty() else ""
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
	if _dreht:
		if e is InputEventMouseMotion:
			kamera.drehe(-(e as InputEventMouseMotion).relative.x * 0.006)
		elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_MIDDLE and not e.is_pressed():
			_dreht = false
	## Loslassen zaehlt auch ueber der Oberflaeche.
	if e is InputEventMouseButton and not e.is_pressed() and _druck != Vector2.INF:
		if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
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
			MOUSE_BUTTON_MIDDLE:
				_dreht = not kamera.plan_an
			MOUSE_BUTTON_LEFT:
				if rad_offen:
					rad_zu.emit()
					return
				if daneben.call():
					return
				_druck = b.position
				_druck_ort = triff_ort(b.position, true) if bauen.werkzeug.is_empty() else ""
				_druck_linie = _abzweigbar(b.position) if bauen.werkzeug.is_empty() and triff_ort(b.position).is_empty() else -1
				_schiebt = false
			MOUSE_BUTTON_RIGHT:
				if rad_offen or bauen.werkzeug or not bauen.zug.is_empty():
					rad_zu.emit()
					brich_ab()
				elif offen.call():
					zurueck.emit()
				else:
					_rechts(b.position)
	elif e is InputEventGesture:
		var stufen := Spielkamera.geste(e)
		if stufen != 0.0:
			rad_zu.emit()
			kamera.zoome(stufen, (e as InputEventGesture).position)
	elif e is InputEventMouseMotion and _druck != Vector2.INF:
		var p := (e as InputEventMouseMotion).position
		if _zieht:
			bauen.zellen.ziehe(kamera.auf_boden(p, land))
		elif _schiebt:
			kamera.ziehe(p)
		elif bauen.zug.is_empty() and p.distance_to(_druck) > SCHWELLE:
			if Bauen.ist_park(bauen.werkzeug):
				_zieht = true
				bauen.zellen.beginne(kamera.auf_boden(_druck, land))
				bauen.zellen.ziehe(kamera.auf_boden(p, land))
			elif _druck_ort:
				bauen.fass_an(_druck_ort)
			elif _druck_linie >= 0:
				bauen.fass_linie(_druck_linie, stelle_auf(_druck_linie, _druck))
			else:
				_schiebt = true
				kamera.ziehe_an(_druck)
				kamera.ziehe(p)
	elif e is InputEventKey and e.is_pressed() and not e.is_echo():
		match (e as InputEventKey).keycode:
			KEY_V:
				bauen.wechsle_spannung()
			KEY_X:
				bauen.wechsle_art()


func _los(p: Vector2, frei: bool) -> void:
	var start := _druck
	_druck = Vector2.INF
	if _zieht:
		_zieht = false
		bauen.zellen.ende()
		return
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
	if bauen.zug.has("um"):
		var um: int = bauen.zug.um
		var ende: String = bauen.zug.ende
		bauen.lass_leitung()
		if frei and nach and nach != ende:
			var g := Spiel.haenge_um(um, ende, nach)
			if g:
				meldung.emit(Texte.grund(g), Werte.ROT)
			else:
				zeige("linie", um)
		return
	if bauen.zug.linie >= 0:
		var ort := nach if von.is_empty() else von
		var plan: Dictionary = bauen.zug.plan
		var linie: int = bauen.zug.linie
		var stelle: Vector2 = bauen.zug.stelle
		bauen.lass_leitung()
		if not frei or ort.is_empty():
			return
		if plan.get("e", ""):
			meldung.emit(Texte.grund(plan.e), Werte.ROT)
		elif Spiel.planung.an:
			meldung.emit(Texte.t("planen.kein_abzweig"), Werte.WARN)
		else:
			Spiel.baue_abzweig(linie, stelle, ort)
		return
	if not frei or nach == von:
		bauen.lass_leitung()
		return
	if nach and not bauen.zug.plan.has("d") and str(bauen.zug.plan.get("e", "")).get_slice("|", 0) in ["grund.zu_weit", "grund.spannung_ungleich"]:
		rad_auf.emit(p, Vector2(Spiel.ort(nach).x, Spiel.ort(nach).z), von, nach)
		return
	if nach:
		var wunsch: int = bauen.zug.wunsch
		var wie: int = bauen.zug.wie
		var alt := Spiel.kaputte(von, nach)
		bauen.lass_leitung()
		if alt.is_empty():
			verbinde(von, nach, wunsch, wie)
		else:
			liegt_schon.emit(alt, verbinde.bind(von, nach, wunsch, wie))
		return
	var b := kamera.auf_boden(p, land)
	if Spiel.gehoert(Spiel.feld_bei(b.x, b.y)):
		rad_auf.emit(p, b, von, "")
	else:
		meldung.emit(Texte.t("grund.feld_fremd"), Werte.ROT)
		bauen.lass_leitung()


func verbinde(von: String, nach: String, wunsch: int = -1, wie: int = Leitungsart.EINFACH) -> bool:
	if Spiel.planung.an:
		var g := Spiel.planung.leitung(von, nach, wunsch, wie)
		if g:
			meldung.emit(Texte.grund(g), Werte.ROT)
		return g.is_empty()
	var plan := Spiel.plane(von, nach, wunsch, wie)
	if plan.get("e", ""):
		meldung.emit(Texte.grund(plan.e), Werte.ROT)
		return false
	return Spiel.baue_leitung(von, nach, wunsch, wie) >= 0


## Kraftwerk zum Lager dazu oder wieder weg
func ordne_zu(lager: String, werk: String) -> void:
	var l := Brennstoff.eines(lager)
	var z: Array = (l.ziele as Array).map(Brennstoff.id_von)
	if werk in z:
		z.erase(werk)
	elif not Boegen.in_reichweite(l, werk):
		meldung.emit(Texte.t("vorrat.zu_weit", [Spiel.ort(werk).n, int(l.get("reichweite", 60.0))]), Werte.WARN)
		return
	else:
		z.append(werk)
	var g := Brennstoff.setze(lager, {ziele = z})
	if g:
		meldung.emit(Texte.grund(g), Werte.ROT)


func _klick(p: Vector2) -> void:
	if sammelt.an:
		var x := triff_ort(p)
		if x:
			sammelt.schalte(x)
		return
	if ordnet and bauen.werkzeug.is_empty():
		var x := triff_ort(p, true)
		if x and x != ordnet and Brennstoff.brennstoff(Spiel.ort(x).k) == str(Brennstoff.eines(ordnet).get("roh", "-")):
			ordne_zu(ordnet, x)
			return
	var b := kamera.auf_boden(p, land)
	if Bauen.ist_park(bauen.werkzeug):
		var g := bauen.zellen.tippe(b)
		if g:
			meldung.emit(Texte.grund(g), Werte.ROT)
		return
	if bauen.werkzeug:
		bauen.ziele(b)
		if bauen.grund:
			meldung.emit(Texte.grund(bauen.grund), Werte.ROT)
			return
		var k := bauen.gezeigt
		var w := bauen.platz
		var wie := "projekt" if bauen.als_projekt(bauen.werkzeug) else "kasse"
		bauen.lege_weg()
		var id := Spiel.baue(k, w.x, w.y, wie)
		if id:
			waehle("ort", id)
		return
	var z := triff_zeichen(p)
	if z >= 0:
		var r := Spiel.reparatur(Spiel.leitung(z))
		if r.grund:
			waehle("linie", z)
			meldung.emit(Texte.grund(r.grund), Werte.WARN if r.laeuft else Werte.ROT)
		else:
			Spiel.repariere([z])
		return
	var q := triff_fahne(p)
	if not q.is_empty():
		anfrage_auf.emit(q.id)
		return
	var o := triff_ort(p)
	if o:
		Ton.spiele("klick")
		waehle("ort", o)
		return
	var l := triff_leitung(p)
	if l >= 0:
		Ton.spiele("klick")
		waehle("linie", l)
		return
	var f := Spiel.feld_bei(b.x, b.y)
	if f and not Spiel.gehoert(f):
		Ton.spiele("klick")
		waehle("feld", f)
		return
	waehle("", "")


func _rechts(p: Vector2) -> void:
	var q := triff_fahne(p)
	var o := triff_ort(p)
	var z := triff_zeichen(p)
	var l := triff_leitung(p) if z < 0 and o.is_empty() else z
	if not q.is_empty():
		anfrage_auf.emit(q.id)
	elif l >= 0:
		waehle("", "")
		taten_auf.emit(p, "linie", l)
	elif Planung.ist(o):
		Spiel.planung.streiche(Spiel.planung.eintrag_von(o))
	elif o:
		waehle("", "")
		taten_auf.emit(p, "ort", o)
	elif not auswahl.is_empty():
		waehle("", "")
	elif kamera.plan < 0.5:
		var b := kamera.auf_boden(p, land)
		var f := Spiel.feld_bei(b.x, b.y)
		if f and Spiel.gehoert(f):
			rad_auf.emit(p, b, "", "")
		elif f:
			waehle("feld", f)
