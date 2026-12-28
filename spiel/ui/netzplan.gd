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

## Was die Farben zeigen, siehe Regeln.netzansicht und die Karten
signal ansicht_neu

var bed: Bedienung
var land: Land
var ansicht := "auslastung"
## Ausgeblendete Sorten
var aus: Dictionary = {}
var _werte: Dictionary = {}
var _werte_nr := 0
var _werte_h := -1
var gesperrt: Array[Rect2] = []
var _zellen := PackedByteArray()
var _breit := 0
var _hoch := 0
## Drei Ebenen: Land und Linien, wandernde Punkte, Zeichen und Schilder. Nur die Punkte werden in jedem Bild gezeichnet.
## Die beiden anderen stehen, bis sich etwas aendert. Beim Schieben und Zoomen werden sie so lange nur verschoben.
## Node2D statt Control: Ein Control ohne Groesse laesst Godot weg, sobald seine Stelle aus dem Bild rutscht.
var _unten := Node2D.new()
var _mitte := Node2D.new()
var _oben := Node2D.new()
## Ebene, auf die gerade gezeichnet wird
var _c: CanvasItem = self
## Was auf den Ebenen steht: [Massstab, Stelle des Nullpunkts, Zustand, Zeitpunkt]
var _steht: Array = []
## Punkte und Pfeile, die laufen: [Zug, Schritt, Groesse, Farbe, Sinn, Pfeil?]
var _laufend: Array = []
var _zahlen: Array = []
var _letzte_weite := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Spiel.stand_neu.connect(_rechne)
	for c: Node2D in [_unten, _mitte, _oben]:
		add_child(c)
	_unten.draw.connect(_male_unten)
	_mitte.draw.connect(_male_mitte)
	_oben.draw.connect(_male_oben)


func _process(_dt: float) -> void:
	visible = bed.kamera.plan > 0.01
	if visible:
		if _werte.is_empty() or ansicht == "bilanz" and int(Spiel.zeit) != _werte_h:
			_rechne()
		_stelle()


## Weiter als so viele Pixel wird nichts verschoben, dann kommen neue Schilder ins Bild.
const SAUM := 260.0
## Fluesse und Prozente laufen mit der Uhr, so oft (in s) stehen sie neu da.
const TAKT := 0.25

func _stelle() -> void:
	var k := bed.kamera
	var px := k.massstab()
	var null_ := _p(0.0, 0.0)
	var b := bed.bauen
	var zustand := [k.plan, k.dreh, size, ansicht, aus, _werte_nr, _werte.size(), Spiel.stand_nummer(), Spiel.rechnung_nummer(), bed.auswahl, bed.unter, Spiel.planung.an]
	var ruht := is_equal_approx(_letzte_weite, k.weite)
	_letzte_weite = k.weite
	var frisch: bool = not _steht.is_empty() and k.plan >= 1.0 and b.werkzeug.is_empty() and b.zug.is_empty() and b.gedacht == Vector2.INF and _steht[2] == zustand.hash()
	if frisch:
		var mal := px / float(_steht[0])
		var weg: Vector2 = null_ - (_steht[1] as Vector2) * mal
		if absf(mal - 1.0) > (0.001 if ruht else 0.08) or weg.length() > SAUM or Spiel.tempo > 0 and Time.get_ticks_msec() - int(_steht[3]) > TAKT * 1000.0:
			frisch = false
		else:
			for c: Node2D in [_unten, _mitte, _oben]:
				c.position = weg
				c.scale = Vector2(mal, mal)
	if not frisch:
		_steht = [px, null_, zustand.hash(), Time.get_ticks_msec()]
		for c: Node2D in [_unten, _mitte, _oben]:
			c.position = Vector2.ZERO
			c.scale = Vector2.ONE
		queue_redraw()
		_unten.queue_redraw()
		_oben.queue_redraw()
	if not frisch or Stil.bewegt:
		_mitte.queue_redraw()


## Stelle auf der verschobenen Ebene im Bild oder knapp daneben
func _im_blick(q: Vector2, saum: float) -> bool:
	return Rect2(Vector2.ZERO, size).grow(saum).has_point(q)


# ---------- Ansichten ----------
func zeige(a: String) -> void:
	ansicht = a
	_werte = {}
	ansicht_neu.emit()


static func ist_karte(a: String) -> bool:
	return LeisteKarten.ARTEN.any(func(e: Array) -> bool: return e[0] == a)


## Auslastung und Fluss laufen mit der Uhr, das weiss die Tagesrechnung schon. Den Rest liefern die Regeln.
func _rechne() -> void:
	_werte_h = int(Spiel.zeit)
	_werte_nr += 1
	if ansicht in ["auslastung", "fluss"] or ist_karte(ansicht):
		_werte = {linien = {}, orte = {}, felder = {}}
		return
	if not visible:
		_werte = {}
		return
	if _werte.is_empty():
		_werte = {linien = {}, orte = {}, felder = {}}
	var a := ansicht
	var h := _werte_h
	Spiel.nebenher(func(k: Dictionary) -> Dictionary:
		k.h = h
		return Spiel.R.netzansicht(k, a), _fertig.bind(_werte_nr))


func _fertig(e: Dictionary, nr: int) -> void:
	if nr == _werte_nr:
		_werte = e


## Farbe zu einem Wert von 0 bis 1
static func skala(a: String, t: float) -> Color:
	match a:
		"auslastung", "winter":
			return farbe_last(t)
		"ausfall", "risiko":
			return Werte.PLAN_RUHIG.lerp(Werte.PLAN_KNAPP, clampf(t * 2.0, 0.0, 1.0)) if t < 0.5 else Werte.PLAN_KNAPP.lerp(Werte.PLAN_VOLL, t * 2.0 - 1.0)
		"fluss":
			return Werte.PLAN_RUHIG.lerp(Werte.PLAN_FLUSS, smoothstep(0.0, 0.6, t))
		"bilanz":
			return Werte.PLAN_BEDARF.lerp(Werte.PLAN_FELD, t * 2.0) if t < 0.5 else Werte.PLAN_FELD.lerp(Werte.PLAN_UEBERSCHUSS, t * 2.0 - 1.0)
		"spannung":
			return Werte.PLAN_SPANNUNG[clampi(int(t * 3.0), 0, 2)]
	return Bauen.farbe_karte(a, t)


# ---------- Sorten zum Ausblenden ----------
static func sorte_linie(l: Dictionary) -> String:
	return "kabel" if l.get("kabel", 0) else "v%d" % int(l.v)


static func sorte(w: Dictionary) -> String:
	var t := Spiel.art(w)
	match str(t.t):
		"c":
			return "stadt" if Orte.STADT.has(w.k) else "industrie"
		"k":
			return "uw"
		"n":
			return "netz"
		"r":
			return "roh"
	return str(t.get("src", "imp"))


## Kleines Beispiel fuer die Leiste rechts
static func muster(c: CanvasItem, s: String, p: Vector2) -> void:
	match s:
		"v0", "v1", "v2":
			c.draw_line(p - Vector2(11, 0), p + Vector2(11, 0), Werte.PLAN_LINIE, DICK[int(s[1])], true)
		"kabel":
			c.draw_dashed_line(p - Vector2(11, 0), p + Vector2(11, 0), Werte.PLAN_LINIE, DICK[0], 5.0, true, true)
		"stadt", "industrie":
			zeichen(c, p, 7.0, {k = "dorf" if s == "stadt" else "fabrik", on = 1}, "", 1.0)
		"uw":
			zeichen(c, p, 7.0, {k = "uw"}, "", 1.0)
		"netz":
			zeichen(c, p, 8.0, {k = "grenz"}, "", 1.0)
		"roh":
			zeichen(c, p, 8.0, {k = "bergwerk"}, "", 1.0)
		_:
			for k: String in Spiel.arten:
				if str(Spiel.arten[k].get("src", "")) == s:
					zeichen(c, p, 8.0, {k = k}, "", 1.0)
					return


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


func _male_unten() -> void:
	_c = _unten
	var px := bed.kamera.massstab()
	for id: String in Spiel.felder():
		if not Spiel.gehoert(id):
			_feld(id)
	for id: String in Spiel.felder():
		if Spiel.gehoert(id):
			_feld(id)
	if ist_karte(ansicht):
		_karte()
	_fluss(px)
	var g := gross()
	_vorschau_unten(px, g)
	_zahlen.clear()
	_laufend.clear()
	var linien: Array = (Spiel.s.lines as Array).duplicate()
	linien.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.v) < int(b.v))
	for l: Dictionary in linien:
		if not aus.has(sorte_linie(l)):
			_linie(l, g, _zahlen)


func _male_mitte() -> void:
	_c = _mitte
	for e: Array in _laufend:
		var schritt: float = e[1]
		var weg := fposmod(Time.get_ticks_msec() * 0.03 * float(e[4]), schritt) if Stil.bewegt else schritt * 0.5
		if e[5]:
			_pfeile(e[0], e[4], weg, schritt, e[2], e[3])
		else:
			_punkte(e[0], schritt, weg, e[2], e[3])


func _male_oben() -> void:
	_c = _oben
	var g := gross()
	_geplant(g)
	_vorschau(g)
	var orte: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.meins(w) and not aus.has(sorte(w)):
			orte.append(w)
			_zeichen(w, g)
	_beschrifte(orte, _zahlen, g)


# ---------- Land ----------
func _feld(id: String) -> void:
	var e := PackedVector2Array()
	for q in land.ecken(id, 0.985):
		e.append(_p(q.x, q.y))
	## Beim Umschalten liegen Ecken kurz hinter der Kamera.
	if Geometry2D.triangulate_polygon(e).is_empty():
		return
	var eigen := Spiel.gehoert(id)
	var hell: bool = _hervor("feld", id)
	var ton := Werte.PLAN_FELD
	var wert := float((_werte.get("felder", {}) as Dictionary).get(id, 0.5 if ansicht == "bilanz" else 0.0))
	if ansicht == "bilanz":
		ton = Werte.PLAN_FELD.lerp(skala(ansicht, wert), 0.75)
	_c.draw_colored_polygon(e, ton if eigen else Werte.PLAN_FREMD.lerp(Werte.PLAN_FELD, 0.6 if hell else 0.0))
	e.append(e[0])
	_c.draw_polyline(e, Werte.PLAN_KANTE, 1.5, true)


## Wind, Sonne oder Vorkommen unter dem Netz, auf den eigenen und fremden Feldern
func _karte() -> void:
	var bild := bed.bauen.karte_als_bild(ansicht)
	var ab := Vector2(land.x0, land.z0)
	var lang := maxf(land.nx, land.nz) * Land.SCHRITT
	for id: String in Spiel.felder():
		var p := PackedVector2Array()
		var uv := PackedVector2Array()
		for q in land.ecken(id, 0.985):
			p.append(_p(q.x, q.y))
			uv.append((q - ab) / lang)
		if not Geometry2D.triangulate_polygon(p).is_empty():
			_c.draw_polygon(p, PackedColorArray([Color(Werte.PLAN_FELD, 0.85 if Spiel.gehoert(id) else 0.4)]), uv, bild)


func _fluss(px: float) -> void:
	var p := PackedVector2Array()
	for q: Array in Spiel.R.karte().fluss:
		p.append(_p(q[0], q[1]))
	## Gerundet, wie auf einer Karte
	var weich := PackedVector2Array()
	for i in p.size() - 1:
		for t in 6:
			weich.append(p[i].cubic_interpolate(p[i + 1], p[maxi(0, i - 1)], p[mini(p.size() - 1, i + 2)], t / 6.0))
	_c.draw_polyline(weich, Werte.PLAN_WASSER, clampf(px * 1.6, 5.0, 26.0), true)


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
		_c.draw_polyline(p, Werte.STROM, dick + 8.0, true)
	if Spiel.unten(l):
		_gestrichelt(p, Werte.PLAN_VOLL, maxf(3.0, dick * 0.8), 0.1, dick + 5.0)
		return
	if Spiel.planung.an and Spiel.planung.abriss().has(int(l.id)):
		_gestrichelt(p, Werte.PLAN_VOLL, dick, 12.0, 6.0)
		_kreuz(p[p.size() >> 1], g)
		return
	if l.st == "bau":
		_gestrichelt(p, Werte.PLAN_BAU, dick, 9.0, 8.0)
		return
	var fluss := Spiel.fluss(l)
	var anteil := absf(fluss) / Spiel.kapazitaet(l)
	var ton_ := farbe_last(anteil)
	match ansicht:
		"auslastung":
			pass
		"fluss":
			var mw := sqrt(absf(fluss))
			dick = clampf(1.5 + mw * 1.3, 1.5, 14.0) * g
			ton_ = skala(ansicht, clampf(mw / 8.0, 0.0, 1.0))
		"bilanz":
			ton_ = Werte.PLAN_BAU
		"spannung":
			ton_ = Werte.PLAN_SPANNUNG[v]
		_:
			if ist_karte(ansicht):
				ton_ = Werte.PLAN_LINIE
			else:
				anteil = absf(float((_werte.get("linien", {}) as Dictionary).get(int(l.id), 0.0)))
				ton_ = skala(ansicht, anteil)
	if v == 0 and anteil > KNAPP and ansicht in ["auslastung", "winter"]:
		dick += 2.0 * g
	match Leitungsart.von(l):
		Leitungsart.KABEL:
			_gestrichelt(p, ton_, dick, 9.0 * g, 4.0 * g)
		Leitungsart.DOPPELT:
			## Zwei Stromkreise: ein heller Streifen teilt die Linie.
			_c.draw_polyline(p, ton_, dick + 3.0 * g, true)
			_c.draw_polyline(p, Werte.PLAN_FELD, 1.6 * g, true)
		_:
			_c.draw_polyline(p, ton_, dick, true)
	if ansicht == "fluss":
		if absf(fluss) > 0.05:
			_laufend.append([p, 64.0, dick * 0.5 + 5.0, ton_, signf(fluss), true])
		return
	if ansicht == "winter":
		if h or v > 0 or anteil > KNAPP:
			zahlen.append([l, p, Texte.t("brett.prozent", [roundi(anteil * 100.0)]), anteil > VOLL, h or anteil > KNAPP, h])
		return
	if ansicht != "auslastung":
		return
	## Punkte wandern in Flussrichtung.
	if anteil > 0.01:
		var r := 2.1 * g if v == 0 and anteil <= KNAPP else 1.5 * g
		var ton := Werte.STROM if v == 0 and anteil <= KNAPP else Werte.PLAN_FELD
		_laufend.append([p, 30.0 * g, r, ton, signf(fluss), false])
	if h or v > 0 or anteil > KNAPP:
		zahlen.append([l, p, Texte.t("brett.prozent", [roundi(anteil * 100.0)]), anteil > VOLL, h or anteil > KNAPP, h])


## Pfeile wandern in Flussrichtung.
func _pfeile(p: PackedVector2Array, sinn: float, weg: float, schritt: float, r: float, ton: Color) -> void:
	for i in p.size() - 1:
		var lang := p[i].distance_to(p[i + 1])
		var u := (p[i + 1] - p[i]).normalized() * sinn
		while weg < lang:
			var q := p[i].lerp(p[i + 1], weg / lang)
			_c.draw_colored_polygon(PackedVector2Array([q + u * r * 1.3, q - u * r * 0.7 + u.orthogonal() * r, q - u * r * 0.7 - u.orthogonal() * r]), ton)
			weg += schritt
		weg -= lang


func _kreuz(p: Vector2, g: float) -> void:
	_c.draw_circle(p, 10.0 * g, Werte.PLAN_VOLL, true, -1.0, true)
	for u: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		_c.draw_line(p - u * 4.0 * g, p + u * 4.0 * g, Werte.PLAN_FELD, 2.5 * g, true)


## Was geplant ist, halb durchsichtig
func _geplant(g: float) -> void:
	if not Spiel.planung.an:
		return
	for e: Dictionary in Spiel.planung.plan().bau:
		if e.has("a"):
			var a := Spiel.ort(e.a)
			var b := Spiel.ort(e.b)
			if a.is_empty() or b.is_empty():
				continue
			var zug_ := Planlage.zug(knick(bed.ort_im_bild(a), bed.ort_im_bild(b)), 0.0, 10.0)
			if Leitungsart.von(e) == Leitungsart.KABEL:
				_gestrichelt(zug_, Color(Werte.PLAN_LINIE, 0.5), DICK[0] * g, 7.0, 4.0)
			else:
				_c.draw_polyline(zug_, Color(Werte.STROM_KANTE, 0.6), (DICK[int(e.v)] + 2.0) * g, true)
	for id: String in Spiel.planung.orte():
		var w := Spiel.ort(id)
		var p := bed.ort_im_bild(w)
		_c.draw_arc(p, radius(w, g) + 6.0 * g, 0, TAU, 32, Werte.STROM_KANTE, 3.0 * g, true)
		zeichen(_c, p, radius(w, g), w, "bau", g)


func _punkte(p: PackedVector2Array, schritt: float, ab: float, r: float, ton: Color) -> void:
	var weg := ab
	for i in p.size() - 1:
		var lang := p[i].distance_to(p[i + 1])
		while weg < lang:
			var q := p[i].lerp(p[i + 1], weg / lang)
			if _im_blick(q, SAUM):
				_c.draw_circle(q, r, ton)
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
			_c.draw_line(p[i].lerp(p[i + 1], maxf(0.0, weg) / lang), p[i].lerp(p[i + 1], minf(lang, weg + strich) / lang), ton, dick, true)
			weg += strich + luecke
		weg -= lang


# ---------- Vorschau beim Bauen ----------
func _vorschau_unten(px: float, g: float) -> void:
	var b := bed.bauen
	if b.zug.is_empty():
		return
	var a := bed.ort_im_bild(Spiel.ort(b.zug.von)) if b.zug.von else _p(b.zug.stelle.x, b.zug.stelle.y)
	if b.reichweite < 100.0:
		_c.draw_circle(a, b.reichweite * px, Color(Werte.STROM, 0.10), true, -1.0, true)
		_c.draw_arc(a, b.reichweite * px, 0, TAU, 96, Color(Werte.STROM_KANTE, 0.7), 2.0, true)
	for id in b.moeglich:
		var w := Spiel.ort(id)
		_c.draw_circle(bed.ort_im_bild(w), radius(w, g) + 8.0, Color(Werte.JA, 0.55), true, -1.0, true)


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
			_c.draw_polyline(Planlage.zug(knick(p[i], p[i + 1]), 0.0, 10.0), ton, 6.0 * g, true)
	if b.gedacht != Vector2.INF:
		var q := _p(b.gedacht.x, b.gedacht.y)
		_c.draw_circle(q, 11.0 * g, Werte.PLAN_LINIE, true, -1.0, true)
		_c.draw_circle(q, 8.0 * g, Werte.STROM, true, -1.0, true)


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
	if not _im_blick(p, SAUM + 40.0):
		return
	var ziel: bool = not bed.bauen.zug.is_empty() and (bed.bauen.zug.nach == w.id or bed.bauen.zug.von == w.id)
	if _hervor("ort", w.id) or ziel:
		_c.draw_circle(p, r + 7.0 * g, Werte.STROM, true, -1.0, true)
	var wert := float((_werte.get("orte", {}) as Dictionary).get(w.id, 0.0))
	if ansicht in ["winter", "ausfall", "risiko"] and wert > 0.05:
		_c.draw_circle(p, r + 6.0 * g, skala("risiko", minf(wert, 0.5) if ansicht == "ausfall" else wert), true, -1.0, true)
	var z := Schilder.zustand(w)
	zeichen(_c, p, r, w, z, g)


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
## Die Plaetze stehen je Zoomstufe fest: Gerechnet wird im Plan selbst, nicht im Bildausschnitt,
## und immer mit dem kleinsten Massstab der Stufe. Beim Schieben und bei kleinen Zoomschritten bewegt sich nichts.
const STUFE := 1.28

var _stufe := -999
var _platz_fuer: Array = []
## Ort -> Seite des Namens, Leitung -> Anteil der Laenge, Feld -> Stelle im Plan
var _seite: Dictionary = {}
var _zahl_bei: Dictionary = {}
var _feld_bei: Dictionary = {}
var _null := Vector2.ZERO
## Zeichen und Schilder, genau
var _fest: Array[Rect2] = []


## 1 Linie in groben Zellen, 2 Ort oder Schild als genaues Rechteck
func _belege(r: Rect2, was: int) -> void:
	if was == 2:
		_fest.append(r)
		return
	var a := Vector2i(((r.position - _null) / ZELLE).floor())
	var b := Vector2i(((r.end - _null) / ZELLE).floor())
	for y in range(maxi(0, a.y), mini(_hoch - 1, b.y) + 1):
		for x in range(maxi(0, a.x), mini(_breit - 1, b.x) + 1):
			_zellen[y * _breit + x] |= was


## Wie viele Schilder oder Linienzellen in diesem Rechteck liegen
func _belegt(r: Rect2, was: int) -> int:
	if was == 2:
		var k := 0
		for f in _fest:
			if f.intersects(r):
				k += 1
		return k
	var a := Vector2i(((r.position - _null) / ZELLE).floor())
	var b := Vector2i(((r.end - _null) / ZELLE).floor())
	if a.x < 0 or a.y < 0 or b.x >= _breit or b.y >= _hoch:
		return 999
	var n := 0
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _zellen[y * _breit + x] & was:
				n += 1
	return n


func _merke_stufe() -> void:
	var px := bed.kamera.massstab()
	var x := log(px) / log(STUFE)
	## Etwas Spiel an der Grenze, damit nichts hin und her springt
	if x < _stufe - 0.12 or x > _stufe + 1.12:
		_stufe = floori(x)
	var fuer := [_stufe, bed.lage.stand, hash(Spiel.s.sites.keys()), (Spiel.s.lines as Array).size(), (Spiel.s.own as Array).size()]
	if fuer != _platz_fuer:
		_platz_fuer = fuer
		_verteile(pow(STUFE, _stufe))


## Staedte, dann Umspannwerke, dann Kraftwerke. Abzweige haben nur beim Ueberfahren einen Namen.
static func _rang(w: Dictionary) -> float:
	var t := Spiel.art(w)
	if Orte.STADT.has(w.k):
		return 400.0 + float(w.get("mw", 1.0))
	if t.has("tr"):
		return 300.0 + float(t.tr)
	match str(t.t):
		"n":
			return 290.0
		"g":
			return 200.0 + float(w.get("mw", t.get("mw", 1.0)))
		"c":
			return 100.0 + float(w.get("mw", 1.0))
		"r":
			return 50.0
	return 0.0


func _verteile(px: float) -> void:
	_seite.clear()
	_zahl_bei.clear()
	_feld_bei.clear()
	_fest.clear()
	var g := clampf(sqrt(px / 8.0), 0.75, 1.9)
	var rahmen := Rect2()
	var erst := true
	for id: String in Spiel.felder():
		for q in land.ecken(id):
			rahmen = Rect2(q * px, Vector2.ZERO) if erst else rahmen.expand(q * px)
			erst = false
	rahmen = rahmen.grow(260.0)
	_null = rahmen.position
	_breit = ceili(rahmen.size.x / ZELLE)
	_hoch = ceili(rahmen.size.y / ZELLE)
	_zellen.resize(_breit * _hoch)
	_zellen.fill(0)
	var zuege := {}
	for l: Dictionary in Spiel.s.lines:
		var p := bed.linie_im_plan(l, px)
		zuege[int(l.id)] = p
		for i in p.size() - 1:
			var n := maxi(1, ceili(p[i].distance_to(p[i + 1]) / 6.0))
			for k in n:
				_belege(Rect2(p[i].lerp(p[i + 1], float(k) / n), Vector2.ZERO), 1)
	var orte: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.meins(w):
			orte.append(w)
			var r := radius(w, g) + 1.0
			_belege(Rect2(bed.ort_im_plan(w) * px - Vector2(r, r), Vector2(r, r) * 2.0), 2)
	orte.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rang(a) > _rang(b))
	var gross_ := orte.filter(func(w: Dictionary) -> bool: return _rang(w) >= 200.0)
	_setze_namen(gross_, px, g)
	_setze_felder(px)
	_setze_zahlen(zuege, 1)
	_setze_namen(orte.slice(gross_.size()).filter(func(w: Dictionary) -> bool: return _rang(w) > 0.0), px, g)
	_setze_zahlen(zuege, 0)


static func _breite(t: String, rand: float) -> float:
	return Stil.schrift(Werte.FETT).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + rand


func _setze_namen(orte: Array, px: float, g: float) -> void:
	for w: Dictionary in orte:
		var p: Vector2 = bed.ort_im_plan(w) * px
		var b := Vector2(_breite(w.n, 8.0), 19.0)
		var r := radius(w, g) + 4.0
		## Am liebsten ganz frei, sonst ueber moeglichst wenig Linie
		var best := 9999
		for i in SEITEN:
			var q := Rect2(p + _wo(i, r, b), b)
			if _belegt(q, 2) > 0:
				continue
			var n := _belegt(q, 1)
			if n < best:
				best = n
				_seite[w.id] = i
		if _seite.has(w.id):
			_belege(Rect2(p + _wo(_seite[w.id], r, b), b), 2)


## Gebietsnamen dorthin, wo weder Zeichen noch Linien liegen, moeglichst weit oben im Feld
func _setze_felder(px: float) -> void:
	for id: String in Spiel.s.own:
		var f: Dictionary = Spiel.felder()[id]
		var r: float = float(Spiel.R.karte().R) * px
		var b := Vector2(Stil.schrift(Werte.FETT).get_string_size(f.n, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.GROSS).x + 12.0, 24.0)
		var best := INF
		for j in 13:
			for i in 9:
				var y := lerpf(-0.86, 0.8, j / 12.0) * r
				## So breit ist das Sechseck auf dieser Hoehe
				var halb := (minf(0.866 * r, (r - absf(y)) * 1.732) - b.x * 0.5 - 6.0)
				if halb < 0.0:
					continue
				var x := halb * (ceilf(i / 2.0) / 4.0) * (1.0 if i % 2 else -1.0)
				var q := Rect2(Vector2(f.x, f.z) * px + Vector2(x, y) - b * 0.5, b)
				var wert := _belegt(q, 2) * 50.0 + _belegt(q, 1) * 12.0 + j * 1.5 + absf(x) / r * 6.0
				if wert < best:
					best = wert
					_feld_bei[id] = (q.position + b * 0.5) / px
		if _feld_bei.has(id):
			_belege(Rect2(_feld_bei[id] * px - b * 0.5, b), 2)


## ab: 1 fuer 110 und 380 kV, 0 fuer den Rest
func _setze_zahlen(zuege: Dictionary, ab: int) -> void:
	var b := Vector2(_breite("100 %", 12.0), 20.0)
	for l: Dictionary in Spiel.s.lines:
		if mini(1, int(l.v)) != ab:
			continue
		var p: PackedVector2Array = zuege[int(l.id)]
		if p.size() < 2:
			continue
		## Auf dem laengsten geraden Stueck
		var best := 0
		var davor := 0.0
		var lang := 0.0
		for i in p.size() - 1:
			if p[i].distance_to(p[i + 1]) > p[best].distance_to(p[best + 1]):
				best = i
				davor = lang
			lang += p[i].distance_to(p[i + 1])
		var stueck := p[best].distance_to(p[best + 1])
		if stueck < 30.0:
			continue
		for t: float in [0.5, 0.3, 0.7, 0.15, 0.85]:
			var r := Rect2(p[best].lerp(p[best + 1], t) - b * 0.5, b)
			if _belegt(r, 2) == 0:
				_belege(r, 2)
				_zahl_bei[int(l.id)] = (davor + stueck * t) / maxf(lang, 1.0)
				break


func _beschrifte(orte: Array, zahlen: Array, g: float) -> void:
	_merke_stufe()
	for id: String in _feld_bei:
		if Spiel.felder().has(id):
			var q := _p(_feld_bei[id].x, _feld_bei[id].y)
			Stil.schreibe(_c, Spiel.felder()[id].n, q + Vector2(0, 6), Werte.GROSS, Werte.FETT, Werte.PLAN_BAU, 0.5)
	for e: Array in zahlen:
		var id := int(e[0].id)
		if not _zahl_bei.has(id) and not e[5]:
			continue
		var m := Leitungen._auf(e[1], float(_zahl_bei.get(id, 0.5)) * Trassen._laenge(e[1]))[0]
		var b := Vector2(_breite(e[2], 12.0), 20.0)
		var r := Rect2(m - b * 0.5, b)
		_c.draw_style_box(Stil.flaeche(Werte.PLAN_VOLL if e[3] else Werte.PLAN_FELD, 5.0, Vector2.ZERO, Color.TRANSPARENT if e[3] else Werte.PLAN_KANTE, 1), r)
		Stil.schreibe(_c, e[2], Vector2(m.x, r.position.y + 14.0), Werte.KLEIN, Werte.FETT, Werte.PLAN_FELD if e[3] else Werte.PLAN_LINIE, 0.5)
	## Das Ueberfahrene zuletzt, damit es oben liegt
	var oben: Array = []
	for w: Dictionary in orte:
		if _hervor("ort", w.id):
			oben.append(w)
		elif _seite.has(w.id):
			_name(w, g, false)
	for w: Dictionary in oben:
		_name(w, g, true)


func _name(w: Dictionary, g: float, hell: bool) -> void:
	var b := Vector2(_breite(w.n, 8.0), 19.0)
	var r := Rect2(bed.ort_im_bild(w) + _wo(_seite.get(w.id, 0), radius(w, g) + 4.0, b), b)
	if not r.intersects(Rect2(Vector2.ZERO, size).grow(SAUM)):
		return
	_c.draw_style_box(Stil.flaeche(Color(Werte.STROM if hell else Werte.PLAN_FELD, 1.0 if hell else 0.85), 5.0, Vector2.ZERO), r)
	Stil.schreibe(_c, w.n, Vector2(r.get_center().x, r.position.y + 14.0), Werte.KLEIN, Werte.FETT, Werte.PLAN_VOLL if Schilder.zustand(w) in ["fehlt", "defekt"] else Werte.PLAN_LINIE, 0.5)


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
