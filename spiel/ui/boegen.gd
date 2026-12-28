class_name Boegen
extends Control
## Wer Brennstoff an wen liefert: duenne Boegen ueber der Karte, in der Welt wie im Netzplan.
## Beim Bauen eines Lagers, beim Ansehen eines Lagers oder Kraftwerks und in der Ansicht „Versorgung“.

const PUNKTE := 28
const TEMPO := 46.0

var bed: Bedienung
## Ansicht „Versorgung“
var alle := false
var _auf := 0.0
## Zuletzt gezeigte Boegen, damit sie weich verschwinden
var _letzte: Dictionary = {boegen = [], marken = []}
var _platz := Vector2.INF
var _bau: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	## Statisch, bleibt also beim naechsten Spielstart verbunden
	if not Spiel.rechnung_neu.is_connected(Brennstoff.vergiss):
		Spiel.rechnung_neu.connect(Brennstoff.vergiss)


func _process(dt: float) -> void:
	var neu := _soll() if Brennstoff.da() else {boegen = [], marken = []}
	var da: bool = not (neu.boegen as Array).is_empty() or not (neu.marken as Array).is_empty()
	if da:
		_letzte = neu
	_auf = move_toward(_auf, 1.0 if da else 0.0, dt / 0.2)
	visible = _auf > 0.0
	if visible:
		queue_redraw()


## {boegen: [{von, nach, menge, ton}], marken: [{ort, anteil, ton, symbol, text}]}, von und nach sind Orte oder Stellen
func _soll() -> Dictionary:
	var b := bed.bauen
	if Brennstoff.ist_lager(b.werkzeug):
		return _beim_bauen()
	if not b.werkzeug.is_empty() or not b.zug.is_empty():
		return {boegen = [], marken = []}
	if bed.ordnet:
		return _beim_ordnen(bed.ordnet)
	var id := str(bed.auswahl.id) if bed.auswahl.get("art", "") == "ort" else ""
	if id and not Spiel.ort(id).is_empty() and not alle:
		var l: Array = Brennstoff.lager().filter(func(x: Dictionary) -> bool: return x.id == id or (x.ziele as Array).any(func(z: Variant) -> bool: return Brennstoff.id_von(z) == id))
		return {boegen = _von_lagern(l, "" if l.any(func(x: Dictionary) -> bool: return x.id == id) else id), marken = []}
	if not alle:
		return {boegen = [], marken = []}
	return {boegen = _von_lagern(Brennstoff.lager(), ""), marken = _alle_marken()}


## nur: Kennung eines Kraftwerks, wenn allein seine Boegen gemeint sind
func _von_lagern(l: Array, nur: String) -> Array:
	var aus: Array = []
	for x: Dictionary in l:
		var ton := Brennstoff.farbe(x.roh)
		for z: Variant in x.ziele:
			if nur and Brennstoff.id_von(z) != nur or Spiel.ort(Brennstoff.id_von(z)).is_empty():
				continue
			aus.append({von = x.id, nach = Brennstoff.id_von(z), menge = float(z.get("menge", 0.0)) if z is Dictionary else 0.0, ton = ton})
		if nur:
			continue
		for f in Brennstoff.foerderung(x.roh):
			if in_reichweite(x, f):
				aus.append({von = f, nach = x.id, menge = minf(float(x.zugang), RegelnRohstoffe.foerderung_ort(Spiel.s, Spiel.ort(f))), ton = ton})
	return aus


func _beim_bauen() -> Dictionary:
	var b := bed.bauen
	if b.platz == Vector2.INF or not b.grund.is_empty() and b.grund.get_slice("|", 0) != "grund.kein_geld":
		return {boegen = [], marken = []}
	if b.platz != _platz or _bau.is_empty():
		_platz = b.platz
		_bau = Brennstoff.vorschau(b.gezeigt, b.platz)
	var aus: Array = []
	for z: Variant in _bau.get("ziele", []):
		var w := Spiel.ort(Brennstoff.id_von(z))
		if not w.is_empty():
			aus.append({von = b.platz, nach = w.id, menge = 0.0, ton = Brennstoff.farbe(Brennstoff.brennstoff(w.k))})
	return {boegen = aus, marken = []}


## Was der geplante Platz bringt: reicht_monate, spart_monat und wie viele Kraftwerke. Leer, solange nichts gezeigt wird.
func bauvorschau() -> Dictionary:
	return _bau if Brennstoff.ist_lager(bed.bauen.werkzeug) and bed.bauen.platz == _platz else {}


## Kraftwerke zum Anklicken, die zugeordneten mit Haken
func _beim_ordnen(id: String) -> Dictionary:
	var l := Brennstoff.eines(id)
	if l.is_empty():
		return {boegen = [], marken = []}
	var drin: Array = (l.ziele as Array).map(Brennstoff.id_von)
	var m: Array = []
	for w: String in Brennstoff.werke(l.roh):
		if w in drin or in_reichweite(l, w):
			m.append({ort = w, anteil = 1.0, ton = Brennstoff.farbe(l.roh) if w in drin else Werte.TEXT, symbol = "haken" if w in drin else "plus", text = ""})
	return {boegen = _von_lagern([l], ""), marken = m}


static func in_reichweite(l: Dictionary, id: String) -> bool:
	var a := Spiel.ort(l.id)
	var b := Spiel.ort(id)
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) <= float(l.get("reichweite", 60.0))


func _alle_marken() -> Array:
	var m: Array = []
	for l: Dictionary in Brennstoff.lager():
		m.append({ort = l.id, anteil = float(l.anteil), ton = Brennstoff.farbe(l.roh), symbol = Brennstoff.ART[l.roh][1], text = Texte.t("brett.prozent", [roundi(float(l.anteil) * 100.0)])})
	for r: String in Brennstoff.ART:
		for id in Brennstoff.werke(r):
			var v := Brennstoff.versorgung(id)
			var x := float(v.get("reicht_monate", 0.0))
			var ohne: bool = (v.get("lager", []) as Array).is_empty()
			m.append({ort = id, anteil = 1.0, ton = Werte.LEISE if ohne else Brennstoff.reicht_ton(x), symbol = "strom", text = Texte.t("vorrat.direkt") if ohne else Brennstoff.reicht_text(x)})
		for id in Brennstoff.foerderung(r):
			m.append({ort = id, anteil = 1.0, ton = Brennstoff.farbe(r), symbol = "hacke", text = ""})
	for id: String in Spiel.s.sites:
		if Spiel.ort(id).k == "kohlehafen" and Spiel.ort(id).st == "ok":
			m.append({ort = id, anteil = 1.0, ton = Brennstoff.farbe("steinkohle"), symbol = "schiff", text = ""})
	return m


# ---------- Zeichnen ----------
func _im_bild(x: Variant) -> Vector2:
	if x is Vector2:
		return bed.im_bild(x.x, x.y, bed.land.boden(x.x, x.y))
	return bed.ort_im_bild(Spiel.ort(x)) if not Spiel.ort(x).is_empty() else Vector2.INF


func _draw() -> void:
	var hoechst := 1.0
	for e: Dictionary in _letzte.boegen:
		hoechst = maxf(hoechst, e.menge)
	for e: Dictionary in _letzte.boegen:
		_bogen(_im_bild(e.von), _im_bild(e.nach), 2.2 + 5.0 * sqrt(float(e.menge) / hoechst), e.ton)
	for m: Dictionary in _letzte.marken:
		_marke(_im_bild(m.ort), m)


## Ein Bogen nach oben, dazu Punkte in Lieferrichtung
func _bogen(a: Vector2, b: Vector2, breit: float, ton: Color) -> void:
	if a == Vector2.INF or b == Vector2.INF or a.distance_to(b) < 4.0:
		return
	var hub := Vector2(0, -clampf(a.distance_to(b) * 0.3, 18.0, 170.0))
	var p := PackedVector2Array()
	for i in PUNKTE + 1:
		var t := i / float(PUNKTE)
		p.append(a.lerp(b, t) + hub * 4.0 * t * (1.0 - t))
	draw_polyline(p, Color(Werte.FLAECHE, 0.55 * _auf), breit + 3.0, true)
	draw_polyline(p, Color(ton, _auf), breit, true)
	var lang := 0.0
	for i in PUNKTE:
		lang += p[i].distance_to(p[i + 1])
	var n := maxi(1, int(lang / 90.0))
	var weiter := fposmod(Time.get_ticks_msec() * 0.001 * TEMPO / maxf(lang, 1.0) * n, 1.0) if Stil.bewegt else 0.5
	for i in n:
		var t := (i + weiter) / n
		var k := t * PUNKTE
		draw_circle(p[int(k)].lerp(p[mini(int(k) + 1, PUNKTE)], k - int(k)), breit * 0.5 + 1.6, Color(Werte.TEXT, _auf), true, -1.0, true)


func _marke(p: Vector2, m: Dictionary) -> void:
	if p == Vector2.INF:
		return
	var r := 17.0
	draw_circle(p, r + 3.0, Color(Werte.FLAECHE, 0.95 * _auf), true, -1.0, true)
	draw_arc(p, r, 0.0, TAU, 40, Color(Werte.INNEN, _auf), 4.0, true)
	if float(m.anteil) > 0.01:
		draw_arc(p, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(m.anteil, 0.0, 1.0), 40, Color(m.ton, _auf), 4.0, true)
	Symbole.zeichne(self, m.symbol, p, 17, Color(Werte.TEXT, _auf), 2.6)
	if m.text:
		var b := Stil.schrift(Werte.FETT).get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 16.0
		draw_style_box(Schilder._kasten(Color(Werte.FLAECHE, 0.92 * _auf)), Rect2(p.x + r + 7.0, p.y - 12.0, b, 24.0))
		Stil.schreibe(self, m.text, Vector2(p.x + r + 15.0, p.y + 5.0), Werte.KLEIN, Werte.FETT, Color(Werte.TEXT, _auf))
