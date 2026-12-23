class_name Netzplan
extends Control
## Das Netz als Plan, wie ein Liniennetz: Kreise fuer Kunden, Rauten fuer Kraftwerke, Quadrate fuer Umspannwerke.
## Linien nur gerade oder im 45-Grad-Winkel, Dicke nach Spannung, Farbe nach Auslastung.

const DICK := [2.8, 5.5, 9.5]
## Prozentzahlen stehen erst ab dieser Auslastung an der Linie, darueber ab 110 kV immer.
const KNAPP := 0.8
const VOLL := 0.97
const ZELLE := 8.0
const SEITEN := 8
## Farbe eines Rohstoffs: die seines Kraftwerks
const ROHSTOFF := {braunkohle = "braun", steinkohle = "kohle", gas = "gas", oel = "oel", hafen = "kohle", gas_oel = "oel"}

var bed: Bedienung
var land: Land
var gesperrt: Array[Rect2] = []
var _zellen := PackedByteArray()
var _breit := 0
var _hoch := 0
var _feldnamen: Array[Rect2] = []
var _seite: Dictionary = {}
var _namen: Array = []
var _namen_fuer: Array = []
var _namen_alter := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	visible = bed.kamera.plan > 0.01
	_namen_alter += dt
	if visible:
		queue_redraw()


static func farbe_last(anteil: float) -> Color:
	return Werte.PLAN_VOLL if anteil > VOLL else Werte.PLAN_KNAPP if anteil > KNAPP else Werte.PLAN_LINIE


func _p(x: float, z: float) -> Vector2:
	return bed.im_bild(x, z)


## Wie gross Linien und Zeichen sind. Waechst langsamer als der Zoom.
func gross() -> float:
	return clampf(sqrt(bed.kamera.massstab() / 8.0), 0.75, 1.9)


func _draw() -> void:
	modulate.a = smoothstep(0.35, 1.0, bed.kamera.plan)
	draw_rect(Rect2(Vector2.ZERO, size), Werte.PLAN_GRUND)
	var px := bed.kamera.massstab()
	_feldnamen.clear()
	for id: String in Spiel.felder():
		if not Spiel.gehoert(id):
			_feld(id, px)
	for id: String in Spiel.felder():
		if Spiel.gehoert(id):
			_feld(id, px)
	_fluss(px)
	var g := gross()
	_vorschau_unten(px, g)
	var zahlen: Array = []
	var linien: Array = (Spiel.s.lines as Array).duplicate()
	linien.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.v) < int(b.v))
	for l: Dictionary in linien:
		_linie(l, g, zahlen)
	_vorschau(g)
	var orte: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.meins(w):
			orte.append(w)
			_zeichen(w, g)
	_beschrifte(orte, zahlen, g)


# ---------- Land ----------
func _feld(id: String, px: float) -> void:
	var f: Dictionary = Spiel.felder()[id]
	var e := PackedVector2Array()
	for q in land.ecken(id, 0.985):
		e.append(_p(q.x, q.y))
	var eigen := Spiel.gehoert(id)
	var hell: bool = _hervor("feld", id)
	draw_colored_polygon(e, Werte.PLAN_FELD if eigen else Werte.PLAN_FREMD.lerp(Werte.PLAN_FELD, 0.6 if hell else 0.0))
	e.append(e[0])
	draw_polyline(e, Werte.PLAN_KANTE, 1.5, true)
	if eigen:
		var oben := e[0]
		for q in e:
			oben = q if q.y < oben.y else oben
		var q := Vector2(_p(f.x, f.z).x, oben.y + clampf(px * 5.0, 28.0, 60.0))
		_feldnamen.append(Rect2(q - Vector2(50, 15), Vector2(100, 19)))
		Stil.schreibe(self, f.n, q, Werte.GROSS, Werte.FETT, Werte.PLAN_BAU, 0.5)


func _fluss(px: float) -> void:
	var p := PackedVector2Array()
	for q: Array in Spiel.R.karte().fluss:
		p.append(_p(q[0], q[1]))
	## Gerundet, wie auf einer Karte
	var weich := PackedVector2Array()
	for i in p.size() - 1:
		for t in 6:
			weich.append(p[i].cubic_interpolate(p[i + 1], p[maxi(0, i - 1)], p[mini(p.size() - 1, i + 2)], t / 6.0))
	draw_polyline(weich, Werte.PLAN_WASSER, clampf(px * 1.6, 5.0, 26.0), true)


func _hervor(art: String, id: Variant) -> bool:
	return bed.gewaehlt(art, id) or (bed.unter.get("art") == art and typeof(bed.unter.id) == typeof(id) and bed.unter.id == id)


# ---------- Leitungen ----------
func _linie(l: Dictionary, g: float, zahlen: Array) -> void:
	var p := bed.linie_im_bild(l)
	if p.size() < 2:
		return
	var v := int(l.v)
	var dick: float = DICK[v] * g
	var h := _hervor("linie", int(l.id))
	if h:
		draw_polyline(p, Werte.STROM, dick + 8.0, true)
	if Spiel.liegt(l):
		_gestrichelt(p, Werte.PLAN_VOLL, maxf(3.0, dick * 0.8), 0.1, dick + 5.0)
		return
	if l.st == "bau":
		_gestrichelt(p, Werte.PLAN_BAU, dick, 9.0, 8.0)
		return
	var fluss := Spiel.fluss(l)
	var anteil := absf(fluss) / Spiel.kapazitaet(l)
	if anteil > KNAPP and v == 0:
		dick += 2.0 * g
	draw_polyline(p, farbe_last(anteil), dick, true)
	## Punkte wandern in Flussrichtung.
	if anteil > 0.01:
		var r := 2.1 * g if v == 0 and anteil <= KNAPP else 1.5 * g
		var ton := Werte.STROM if v == 0 and anteil <= KNAPP else Werte.PLAN_FELD
		var schritt := 30.0 * g
		_punkte(p, schritt, fposmod(Time.get_ticks_msec() * 0.03 * signf(fluss), schritt) if Stil.bewegt else 0.0, r, ton)
	if h or v > 0 or anteil > KNAPP:
		zahlen.append([l, p, Texte.t("brett.prozent", [roundi(anteil * 100.0)]), anteil > VOLL, h or anteil > KNAPP])


func _punkte(p: PackedVector2Array, schritt: float, ab: float, r: float, ton: Color) -> void:
	var weg := ab
	for i in p.size() - 1:
		var lang := p[i].distance_to(p[i + 1])
		while weg < lang:
			var q := p[i].lerp(p[i + 1], weg / lang)
			if q.x > -9.0 and q.y > -9.0 and q.x < size.x + 9.0 and q.y < size.y + 9.0:
				draw_circle(q, r, ton)
			weg += schritt
		weg -= lang


func _gestrichelt(p: PackedVector2Array, ton: Color, dick: float, strich: float, luecke: float) -> void:
	if strich < 1.0:
		_punkte(p, luecke, 0.0, dick * 0.62, ton)
		return
	var weg := 0.0
	for i in p.size() - 1:
		var lang := p[i].distance_to(p[i + 1])
		while weg < lang:
			draw_line(p[i].lerp(p[i + 1], maxf(0.0, weg) / lang), p[i].lerp(p[i + 1], minf(lang, weg + strich) / lang), ton, dick, true)
			weg += strich + luecke
		weg -= lang


# ---------- Vorschau beim Bauen ----------
func _vorschau_unten(px: float, g: float) -> void:
	var b := bed.bauen
	if b.zug.is_empty():
		return
	var a := bed.ort_im_bild(Spiel.ort(b.zug.von)) if b.zug.von else _p(b.zug.stelle.x, b.zug.stelle.y)
	if b.reichweite < 100.0:
		draw_circle(a, b.reichweite * px, Color(Werte.STROM, 0.10), true, -1.0, true)
		draw_arc(a, b.reichweite * px, 0, TAU, 96, Color(Werte.STROM_KANTE, 0.7), 2.0, true)
	for id in b.moeglich:
		var w := Spiel.ort(id)
		draw_circle(bed.ort_im_bild(w), radius(w, g) + 8.0, Color(Werte.JA, 0.55), true, -1.0, true)


## Leitung, die gerade gezogen wird, und der gedachte Platz aus dem Auswahlrad.
func _vorschau(g: float) -> void:
	var b := bed.bauen
	var p := PackedVector2Array()
	for q: Vector2 in b.weg:
		p.append(_wegpunkt(q))
	if not b.zug.is_empty() and b.zug.nach and p.size() > 1:
		p[p.size() - 1] = bed.ort_im_bild(Spiel.ort(b.zug.nach))
	if p.size() > 1:
		var ton := b.weg_farbe if b.weg_farbe.s > 0.2 else Werte.PLAN_BAU
		for i in p.size() - 1:
			draw_polyline(Planlage.zug(knick(p[i], p[i + 1]), 0.0, 10.0), ton, 6.0 * g, true)
	if b.gedacht != Vector2.INF:
		var q := _p(b.gedacht.x, b.gedacht.y)
		draw_circle(q, 11.0 * g, Werte.PLAN_LINIE, true, -1.0, true)
		draw_circle(q, 8.0 * g, Werte.STROM, true, -1.0, true)


## Steht an der Stelle ein Ort, gilt sein Platz im Plan.
func _wegpunkt(q: Vector2) -> Vector2:
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if absf(float(w.x) - q.x) < 0.01 and absf(float(w.z) - q.y) < 0.01:
			return bed.ort_im_bild(w)
	return _p(q.x, q.y)


## Weg aus Gerade, Schraege, Gerade fuer die Vorschau.
static func knick(a: Vector2, b: Vector2) -> PackedVector2Array:
	var d := (b - a).abs()
	var s := (b - a).sign()
	var m := minf(d.x, d.y)
	if d.x >= d.y:
		var r := (d.x - m) * 0.5
		return PackedVector2Array([a, a + Vector2(s.x * r, 0), Vector2(a.x + s.x * (r + m), b.y), b])
	var r := (d.y - m) * 0.5
	return PackedVector2Array([a, a + Vector2(0, s.y * r), Vector2(b.x, a.y + s.y * (r + m)), b])


# ---------- Orte ----------
static func radius(w: Dictionary, g: float) -> float:
	var t := Spiel.art(w)
	match str(t.t):
		"c":
			return clampf(4.0 + sqrt(float(w.get("mw", 1.0))) * 1.9, 6.0, 17.0) * g
		"k":
			return (8.5 if t.has("tr") else 4.5) * g
		"n":
			return 12.0 * g
		"r":
			return 9.0 * g
	return clampf(5.0 + sqrt(float(w.get("mw", t.get("mw", 1.0)))) * 1.1, 7.5, 16.0) * g


func _zeichen(w: Dictionary, g: float) -> void:
	var p := bed.ort_im_bild(w)
	var r := radius(w, g)
	if not Rect2(-40, -40, size.x + 80, size.y + 80).has_point(p):
		return
	var ziel: bool = not bed.bauen.zug.is_empty() and (bed.bauen.zug.nach == w.id or bed.bauen.zug.von == w.id)
	if _hervor("ort", w.id) or ziel:
		draw_circle(p, r + 7.0 * g, Werte.STROM, true, -1.0, true)
	var z := Schilder.zustand(w)
	zeichen(self, p, r, w, z, g)


## Zeichen eines Ortes, auch fuer die Legende.
static func zeichen(c: CanvasItem, p: Vector2, r: float, w: Dictionary, z: String, g: float) -> void:
	var t := Spiel.art(w)
	var bau := z == "bau"
	var rand := Werte.PLAN_BAU if bau else Werte.PLAN_VOLL if z in ["fehlt", "defekt"] else Werte.PLAN_LINIE
	match str(t.t):
		"c":
			c.draw_circle(p, r + 1.5 * g, rand, true, -1.0, true)
			var f := Werte.PLAN_KUNDE if w.get("on", 0) else Werte.PLAN_FREMD
			c.draw_circle(p, r - 1.5 * g, Werte.PLAN_VOLL if z == "fehlt" else Werte.STROM if z == "will" else f, true, -1.0, true)
		"k":
			c.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), rand)
			if t.has("tr"):
				c.draw_rect(Rect2(p - Vector2(2.0 * g, r - 3.5 * g), Vector2(4.0 * g, (r - 3.5 * g) * 2.0)), Werte.PLAN_FELD)
		"r":
			var q: Color = Werte.QUELLE.get(ROHSTOFF.get(w.get("roh", t.roh), "kohle"), Werte.QUELLE.kohle)
			_vieleck(c, p, r + 1.8 * g, 3, -PI * 0.5, rand)
			_vieleck(c, p, r - 1.4 * g, 3, -PI * 0.5, q.lerp(Werte.PLAN_FELD, 0.6) if bau else q)
		"n":
			_vieleck(c, p, r + 1.2 * g, 6, 0.0, rand)
			_vieleck(c, p, r - 1.2 * g, 6, 0.0, Werte.QUELLE.imp)
		_:
			var f: Color = Werte.QUELLE.get(str(t.get("src", "imp")), Werte.QUELLE.imp)
			_vieleck(c, p, r + 1.6 * g, 4, 0.0, rand)
			_vieleck(c, p, r - 1.2 * g, 4, 0.0, f.lerp(Werte.PLAN_FELD, 0.6) if bau else f)


static func _vieleck(c: CanvasItem, p: Vector2, r: float, n: int, dreh: float, ton: Color) -> void:
	var e := PackedVector2Array()
	for i in n:
		e.append(p + Vector2.from_angle(dreh + TAU * i / n) * r)
	c.draw_colored_polygon(e, ton)
	e.append(e[0])
	c.draw_polyline(e, ton, 1.0, true)


# ---------- Beschriftung ----------
## Belegung in groben Zellen: 1 Linie, 2 Ort oder Schild
func _belege(r: Rect2, was: int) -> void:
	var a := Vector2i((r.position / ZELLE).floor())
	var b := Vector2i((r.end / ZELLE).floor())
	for y in range(maxi(0, a.y), mini(_hoch - 1, b.y) + 1):
		for x in range(maxi(0, a.x), mini(_breit - 1, b.x) + 1):
			_zellen[y * _breit + x] |= was


func _frei(r: Rect2, was: int) -> bool:
	var a := Vector2i((r.position / ZELLE).floor())
	var b := Vector2i((r.end / ZELLE).floor())
	if a.x < 0 or a.y < 0 or b.x >= _breit or b.y >= _hoch:
		return false
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _zellen[y * _breit + x] & was:
				return false
	return true


func _beschrifte(orte: Array, zahlen: Array, g: float) -> void:
	## Die Plaetze aendern sich nur mit dem Bild oder dem Stand, nicht mit jedem Bild.
	var fuer := [bed.kamera.ort, bed.kamera.weite, bed.kamera.plan, bed.lage.stand, Spiel.stand_nummer(), bed.unter.get("id"), bed.auswahl.get("id"), size]
	if fuer != _namen_fuer or _namen_alter > 0.5:
		_namen_fuer = fuer
		_namen_alter = 0.0
		_verteile(orte, zahlen, g)
	for e: Array in _namen:
		var r: Rect2 = e[0]
		var voll: bool = e[2]
		if e[3]:
			draw_style_box(Stil.flaeche(Werte.PLAN_VOLL if voll else Werte.PLAN_FELD, 5.0, Vector2.ZERO, Color.TRANSPARENT if voll else Werte.PLAN_KANTE, 1), r)
		else:
			draw_style_box(Stil.flaeche(Color(Werte.STROM if e[4] else Werte.PLAN_FELD, 1.0 if e[4] else 0.85), 5.0, Vector2.ZERO), r)
		Stil.schreibe(self, e[1], Vector2(r.get_center().x, r.position.y + 14.0), Werte.KLEIN, Werte.FETT, Werte.PLAN_FELD if voll and e[3] else Werte.PLAN_VOLL if voll else Werte.PLAN_LINIE, 0.5)


func _verteile(orte: Array, zahlen: Array, g: float) -> void:
	_namen.clear()
	_breit = ceili(size.x / ZELLE)
	_hoch = ceili(size.y / ZELLE)
	_zellen.resize(_breit * _hoch)
	_zellen.fill(0)
	for l: Dictionary in Spiel.s.lines:
		var p := bed.linie_im_bild(l)
		for i in p.size() - 1:
			var n := maxi(1, ceili(p[i].distance_to(p[i + 1]) / 6.0))
			for k in n:
				_belege(Rect2(p[i].lerp(p[i + 1], float(k) / n), Vector2.ZERO), 1)
	for w: Dictionary in orte:
		var r := radius(w, g) + 1.0
		_belege(Rect2(bed.ort_im_bild(w) - Vector2(r, r), Vector2(r, r) * 2.0), 2)
	for r in gesperrt + _feldnamen:
		_belege(r, 2)
	var f := Stil.schrift(Werte.FETT)
	zahlen.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3]) * 2 + int(a[4]) > int(b[3]) * 2 + int(b[4]))
	for e: Array in zahlen:
		var b := f.get_string_size(e[2], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 12.0
		var p: PackedVector2Array = e[1]
		## Auf dem laengsten geraden Stueck
		var best := 0
		for i in p.size() - 1:
			if p[i].distance_to(p[i + 1]) > p[best].distance_to(p[best + 1]):
				best = i
		if p[best].distance_to(p[best + 1]) < 40.0 and not e[4]:
			continue
		for t: float in [0.5, 0.3, 0.7]:
			var r := Rect2(p[best].lerp(p[best + 1], t) - Vector2(b * 0.5, 10.0), Vector2(b, 20.0))
			if _frei(r, 2):
				_belege(r, 2)
				_namen.append([r, e[2], e[3], true, false])
				break
	var liste: Array = []
	for w: Dictionary in orte:
		var t: String = Spiel.art(w).t
		var h := _hervor("ort", w.id)
		var z := Schilder.zustand(w)
		liste.append([(1000.0 if h else 0.0) + (200.0 if z in ["fehlt", "will", "defekt"] else 0.0) + ({c = 20.0, n = 30.0, g = 8.0, r = 6.0, k = 4.0 if Spiel.art(w).has("tr") else 0.0}[t] as float) + sqrt(float(w.get("mw", 1.0))), w, h, z])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for e: Array in liste:
		var w: Dictionary = e[1]
		var p := bed.ort_im_bild(w)
		var b := Vector2(f.get_string_size(w.n, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 8.0, 19.0)
		var r := radius(w, g) + 4.0
		var gefunden := false
		for was: int in [3, 2]:
			for i in range(-1, SEITEN):
				## Zuerst die Seite von eben, dann springt nichts beim Schieben.
				var s: int = _seite.get(w.id, 0) if i < 0 else i
				var q := Rect2(p + _wo(s, r, b), b)
				if _frei(q, was):
					_belege(q, 2)
					_seite[w.id] = s
					_namen.append([q, w.n, e[3] in ["fehlt", "defekt"], false, e[2]])
					gefunden = true
					break
			if gefunden:
				break
		if not gefunden and e[2]:
			_namen.append([Rect2(p + _wo(0, r, b), b), w.n, false, false, true])


static func _wo(s: int, r: float, b: Vector2) -> Vector2:
	match s:
		0:
			return Vector2(-b.x * 0.5, r)
		1:
			return Vector2(-b.x * 0.5, -r - b.y)
		2:
			return Vector2(r + 2.0, -b.y * 0.5)
		3:
			return Vector2(-r - 2.0 - b.x, -b.y * 0.5)
		4:
			return Vector2(r * 0.6, r * 0.7)
		5:
			return Vector2(-r * 0.6 - b.x, r * 0.7)
		6:
			return Vector2(r * 0.6, -r * 0.7 - b.y)
	return Vector2(-r * 0.6 - b.x, -r * 0.7 - b.y)
