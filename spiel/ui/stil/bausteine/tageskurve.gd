class_name Tageskurve
extends Control
## Ein Tag von 0 bis 24 Uhr: gestapelte Flaechen, Linien, waagerechte Marken und der Strich fuer jetzt.
## Beim Ueberfahren zeigt ein senkrechter Strich die Stunde und ein Kasten alle Werte.

const LINKS := 40.0
const OBEN := 26.0
const UNTEN := 24.0
const KASTEN := 224.0
const ZEILE := 19.0

## [{art, name, werte, farbe}] von unten nach oben. art: Quelle fuer die Streifen oder ""
var stapel: Array = []
## [{name, werte, farbe, strich, dick}]
var linien: Array = []
## Waagerechte Linien [{wert, text, farbe, strich}]
var marken: Array = []
## Nur im Kasten beim Ueberfahren: [{name, werte, farbe}]
var dazu: Array = []
## Zusaetzliche Zeichen in der Legende: [{name, farbe, linie, strich}]
var hinweis := ""
var mit_jetzt := false
var klein := false
var _hoch := 0.0
var _ueber := -1
var _bis := 1.0
var _schritt := 1.0
var _legende: Array = []
var _legende_hoch := 0.0
var _alt := -1.0


static func neu(breit: float, hoch: float) -> Tageskurve:
	var k := Tageskurve.new()
	k._hoch = hoch
	k.custom_minimum_size = Vector2(breit, hoch)
	return k


func _init() -> void:
	Streifen.bereite_vor(self)
	add_to_group("tageskurve")
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func() -> void:
		_ueber = -1
		queue_redraw())


## Nach dem Setzen der Reihen aufrufen.
func fertig() -> void:
	var hoch := 0.0
	for h in 24:
		var s := 0.0
		for r: Dictionary in stapel:
			s += maxf(0.0, float(r.werte[h]))
		hoch = maxf(hoch, s)
		for l: Dictionary in linien:
			hoch = maxf(hoch, float(l.werte[h]))
	## Liegt eine Marke weit ueber allem, wuerde sie die Kurve platt druecken. Dann steht sie oben mit einem Pfeil.
	var grenze := hoch * 2.4 if hoch > 0.05 else INF
	for m: Dictionary in marken:
		m.drueber = float(m.wert) > grenze
		if not m.drueber:
			hoch = maxf(hoch, float(m.wert))
	hoch = maxf(hoch * 1.06, 0.4)
	for s: float in [0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0, 2000.0]:
		_schritt = s
		if hoch / s <= 5.0:
			break
	_bis = ceilf(hoch / _schritt) * _schritt
	_legende.clear()
	_legende_hoch = 0.0
	if not klein:
		_lege_legende()
	custom_minimum_size.y = _hoch + _legende_hoch
	_erklaere()
	queue_redraw()


## Ueber der Beschriftung einer Linie steht, was sie zaehlt.
func _erklaere() -> void:
	for c in get_children():
		c.queue_free()
	for m: Dictionary in marken:
		if klein or not m.get("tipp", ""):
			continue
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.mouse_default_cursor_shape = Control.CURSOR_HELP
		Tipp.an(c, [[m.text, "Fett"], [m.tipp, "Klein"]])
		m.feld = c
		add_child(c)


func _lege_legende() -> void:
	var f := Stil.schrift()
	var x := 0.0
	var y := _hoch + 6.0
	var alle: Array = []
	for r: Dictionary in stapel:
		if (r.werte as Array).max() > 0.02:
			alle.append([r.name, r.farbe, "feld", r.get("art", "")])
	for l: Dictionary in linien:
		if l.name:
			alle.append([l.name, l.farbe, "strich" if l.get("strich", false) else "linie", ""])
	if hinweis:
		alle.append([hinweis, Color.TRANSPARENT, "", ""])
	if alle.size() < 2:
		return
	for e: Array in alle:
		var vorn := 0.0 if e[2] == "" else 17.0 if e[2] == "feld" else 28.0
		var b := vorn + f.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
		if x > 0.0 and x + b > custom_minimum_size.x:
			x = 0.0
			y += 20.0
		_legende.append([Vector2(x, y), e, vorn])
		x += b + 16.0
	_legende_hoch = y + 20.0 - _hoch


func _feld() -> Rect2:
	return Rect2(2, 4, size.x - 4.0, _hoch - 8.0) if klein else Rect2(LINKS, OBEN, size.x - LINKS - 4.0, _hoch - OBEN - UNTEN)


func _x(t: float) -> float:
	var f := _feld()
	return f.position.x + t / 24.0 * f.size.x


func _y(v: float) -> float:
	var f := _feld()
	return f.end.y - clampf(v / _bis, 0.0, 1.0) * f.size.y


## Punkte einer Reihe ueber den ganzen Tag, die Werte sitzen in der Mitte der Stunde.
func _punkte(werte: Array) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(_x(0.0), _y(werte[0]))])
	for h in 24:
		p.append(Vector2(_x(h + 0.5), _y(werte[h])))
	p.append(Vector2(_x(24.0), _y(werte[23])))
	return p


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var f := _feld()
		var p := (e as InputEventMouseMotion).position
		var h := -1
		## Ueber der Beschriftung einer Linie steht deren Erklaerung.
		if f.grow(4.0).has_point(p) and not marken.any(func(m: Dictionary) -> bool: return m.has("feld") and m.has("rect") and (m.rect as Rect2).has_point(p)):
			h = clampi(int((p.x - f.position.x) / f.size.x * 24.0), 0, 23)
		if h != _ueber:
			_ueber = h
			queue_redraw()


func _process(_dt: float) -> void:
	for m: Dictionary in marken:
		if m.has("rect") and is_instance_valid(m.get("feld")):
			m.feld.position = m.rect.position
			m.feld.size = m.rect.size
	if mit_jetzt and absf(Spiel.zeit - _alt) > 0.03:
		_alt = Spiel.zeit
		queue_redraw()


func _draw() -> void:
	if stapel.is_empty() and linien.is_empty():
		return
	var f := _feld()
	if not klein:
		var v := 0.0
		while v <= _bis + 0.001:
			var y := _y(v)
			draw_rect(Rect2(f.position.x, roundf(y), f.size.x, 1), Color(Werte.KONTUR, 0.6 if v == 0.0 else 0.22))
			Stil.schreibe(self, Texte.zahl(v, 1 if _schritt < 1.0 else 0), Vector2(LINKS - 8.0, y + 5.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
			v += _schritt
		Stil.schreibe(self, Texte.t("kurve.mw"), Vector2(LINKS - 8.0, f.position.y - 11.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
		for h: int in [0, 6, 12, 18, 24]:
			Stil.schreibe(self, Texte.t("ort.uhr", [h]), Vector2(_x(h), _hoch - 6.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, h / 24.0)
	var unter: Array[float] = []
	unter.resize(24)
	unter.fill(0.0)
	for r: Dictionary in stapel:
		if (r.werte as Array).max() <= 0.02:
			continue
		var ueber: Array[float] = []
		for h in 24:
			ueber.append(unter[h] + maxf(0.0, float(r.werte[h])))
		_flaeche(unter, ueber, r)
		unter = ueber
	for l: Dictionary in linien:
		var p := _punkte(l.werte)
		if l.get("strich", false):
			_gestrichelt(p, l.farbe, l.get("dick", 2.5))
		else:
			draw_polyline(p, Color(Werte.AUF_FARBE, 0.55), float(l.get("dick", 3.0)) + 2.0, true)
			draw_polyline(p, l.farbe, l.get("dick", 3.0), true)
	for m: Dictionary in marken:
		if m.drueber:
			continue
		var y := _y(m.wert)
		var p := PackedVector2Array([Vector2(f.position.x, y), Vector2(f.end.x, y)])
		if m.get("strich", false):
			_gestrichelt(p, m.farbe, 2.0)
		else:
			draw_line(p[0], p[1], m.farbe, 2.0)
	## Die Beschriftung steht ueber der Linie, bei wenig Platz darunter, auf dunklem Grund.
	var besetzt: Array[Rect2] = []
	for m: Dictionary in marken:
		if not m.get("text", ""):
			continue
		var b := Stil.schrift(Werte.FETT).get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 12.0
		var pfeil := 14.0 if m.drueber else 0.0
		b += pfeil
		var y := _y(m.wert) if not m.drueber else f.position.y + 14.0
		var r := Rect2(f.end.x - b - 6.0 if m.drueber else f.position.x + 6.0, y - 22.0, b, 19.0)
		if r.position.y < f.position.y - 8.0 or besetzt.any(func(q: Rect2) -> bool: return q.intersects(r)):
			r.position.y = y + 3.0
		besetzt.append(r)
		m.rect = r
		draw_style_box(Stil.flaeche(Color(Werte.FLAECHE, 0.88), 5.0), r)
		if m.drueber:
			var q := r.position + Vector2(11, 9.5)
			draw_colored_polygon(PackedVector2Array([q + Vector2(0, -5), q + Vector2(5, 3), q + Vector2(-5, 3)]), m.farbe)
		Stil.schreibe(self, m.text, r.position + Vector2(6.0 + pfeil, 14.5), Werte.KLEIN, Werte.FETT, m.farbe)
	if mit_jetzt:
		var x := _x(Spiel.zeit)
		draw_line(Vector2(x, f.position.y - 4.0), Vector2(x, f.end.y), Werte.STROM, 2.0)
		if not klein:
			draw_circle(Vector2(x, f.position.y - 4.0), 4.0, Werte.STROM, true, -1.0, true)
	for e: Array in _legende:
		var p: Vector2 = e[0]
		var z: Array = e[1]
		match str(z[2]):
			"feld":
				Streifen.stueck(self, Rect2(p + Vector2(0, 4), Vector2(11, 11)), z[3], z[1])
			"linie":
				draw_line(p + Vector2(0, 10), p + Vector2(22, 10), z[1], 3.0)
			"strich":
				_gestrichelt(PackedVector2Array([p + Vector2(0, 10), p + Vector2(22, 10)]), z[1], 2.5)
		Stil.schreibe(self, z[0], p + Vector2(e[2], 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
	if _ueber >= 0 and not klein:
		_kasten()


func _flaeche(a: Array[float], b: Array[float], r: Dictionary) -> void:
	## Stundenweise, damit duenne Stellen das Fuellen nicht stoeren
	var oben := _punkte(b)
	var unten := _punkte(a)
	var streift: bool = r.get("art", "") in Werte.GESTREIFT
	for i in oben.size() - 1:
		var p := PackedVector2Array([oben[i], oben[i + 1], unten[i + 1], unten[i]])
		if absf(p[0].y - p[3].y) < 0.05:
			p.remove_at(3)
		elif absf(p[1].y - p[2].y) < 0.05:
			p.remove_at(2)
		if p.size() < 4 and absf(oben[i].y - unten[i].y) < 0.05 and absf(oben[i + 1].y - unten[i + 1].y) < 0.05:
			continue
		if streift:
			Streifen.form(self, p, r.farbe)
		else:
			draw_colored_polygon(p, r.farbe)
	## Feine dunkle Fuge zur naechsten Schicht
	for i in oben.size() - 1:
		if unten[i].y - oben[i].y > 1.0 or unten[i + 1].y - oben[i + 1].y > 1.0:
			draw_line(oben[i], oben[i + 1], Color(Werte.AUF_FARBE, 0.7), 1.2, true)


func _gestrichelt(p: PackedVector2Array, farbe: Color, dick: float) -> void:
	var an := true
	var rest := 7.0
	for i in p.size() - 1:
		var a := p[i]
		var lang := a.distance_to(p[i + 1])
		var hin := a.direction_to(p[i + 1])
		while lang > 0.001:
			var s := minf(rest, lang)
			if an:
				draw_line(a, a + hin * s, farbe, dick, true)
			a += hin * s
			lang -= s
			rest -= s
			if rest <= 0.001:
				an = not an
				rest = 7.0 if an else 5.0


func _kasten() -> void:
	var f := _feld()
	var h := _ueber
	var x := _x(h + 0.5)
	draw_line(Vector2(x, f.position.y), Vector2(x, f.end.y), Color(Werte.TEXT, 0.85), 1.5)
	var z: Array = []
	for l: Dictionary in linien:
		if l.name:
			z.append([l.name, float(l.werte[h]), l.farbe, "", true])
	for r: Dictionary in dazu:
		if absf(float(r.werte[h])) > 0.02:
			z.append([r.name, float(r.werte[h]), r.farbe, "", false])
	for i in range(stapel.size() - 1, -1, -1):
		var r: Dictionary = stapel[i]
		if float(r.werte[h]) > 0.02:
			z.append([r.name, float(r.werte[h]), r.farbe, r.get("art", ""), false])
	var hoch := 32.0 + z.size() * ZEILE + 6.0
	var p := Vector2(x + 12.0 if x + 12.0 + KASTEN < size.x else x - 12.0 - KASTEN, clampf(f.position.y + 6.0, 2.0, maxf(2.0, size.y - hoch - 2.0)))
	draw_style_box(Stil.flaeche(Werte.FLAECHE, 8.0, Vector2.ZERO, Werte.KONTUR, 1), Rect2(p, Vector2(KASTEN, hoch)))
	Stil.schreibe(self, Texte.t("kurve.stunde", [h, h + 1]), p + Vector2(10, 21), Werte.KLEIN, Werte.FETT)
	var y := p.y + 32.0
	for e: Array in z:
		if e[4]:
			draw_line(Vector2(p.x + 10.0, y + 8.0), Vector2(p.x + 21.0, y + 8.0), e[2], 3.0)
		else:
			Streifen.stueck(self, Rect2(p.x + 10.0, y + 3.0, 11, 11), e[3], e[2])
		var r := Stil.schreibe(self, Texte.mw(e[1]), Vector2(p.x + KASTEN - 10.0, y + 13.0), Werte.KLEIN, Werte.FETT, Werte.TEXT, 1.0)
		Stil.schreibe(self, Stil.kuerze(e[0], KASTEN - 48.0 - r, Werte.KLEIN), Vector2(p.x + 28.0, y + 13.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		y += ZEILE


# ---------- Fuer den Begleiter ----------
## Was die eigenen Kraftwerke hoechstens schaffen, als Linie nachtragen
func setze_eigen(mw: float) -> void:
	if not marken.any(func(m: Dictionary) -> bool: return m.get("art", "") == "eigen"):
		marken.append({art = "eigen", wert = mw, text = Texte.t("kurve.eigen", [Texte.mw(mw)]), farbe = Werte.WARN})
		fertig()


func _marke(art: String) -> Dictionary:
	for m: Dictionary in marken:
		if m.get("art", "") == art and not m.get("drueber", false):
			return m
	return {}


func _schicht(art: String) -> int:
	for i in stapel.size():
		if stapel[i].get("art", "") == art and (stapel[i].werte as Array).max() > 0.02:
			return i
	return -1


## Verbrauch je Stunde: die erste Linie, sonst die Oberkante der Flaechen
func _verbrauch() -> Array:
	if not linien.is_empty():
		return linien[0].werte
	return range(24).map(func(h: int) -> float: return stapel.reduce(func(s: float, r: Dictionary) -> float: return s + maxf(0.0, float(r.werte[h])), 0.0))


func hat(was: String) -> bool:
	match was:
		"eigen", "hoechst":
			return not _marke("eigen").is_empty()
		"import":
			return _schicht("imp") >= 0
		"gesamt":
			return stapel.size() > 0 and linien.size() > 0
		"last", "spitze":
			return not stapel.is_empty() or not linien.is_empty()
	return false


## Formen fuer die Hervorhebung, in Bildkoordinaten
func zeichen(was: String) -> Array:
	var g := get_global_transform()
	match was:
		"eigen", "hoechst":
			var y := _y(_marke("eigen").wert)
			return [{art = "zug", p = PackedVector2Array([g * Vector2(_feld().position.x, y), g * Vector2(_feld().end.x, y)])}]
		"import":
			var i := _schicht("imp")
			## Nur die Stunden umranden, in denen wirklich etwas kommt.
			var l: Array = []
			var oben := PackedVector2Array()
			var unten := PackedVector2Array()
			for h in 25:
				var w := maxf(0.0, float(stapel[i].werte[h])) if h < 24 else 0.0
				if w > 0.02:
					var s := 0.0
					for k in i:
						s += maxf(0.0, float(stapel[k].werte[h]))
					if oben.is_empty():
						oben.append(g * Vector2(_x(h), _y(s)))
					oben.append(g * Vector2(_x(h + 0.5), _y(s + w)))
					unten.insert(0, g * Vector2(_x(h + 0.5), _y(s)))
				elif not oben.is_empty():
					oben.append(Vector2((g * Vector2(_x(h), 0.0)).x, unten[0].y))
					oben.append_array(unten)
					oben.append(oben[0])
					l.append({art = "zug", p = oben})
					oben = PackedVector2Array()
					unten = PackedVector2Array()
			return l
		"spitze":
			var w := _verbrauch()
			var h := w.find(w.max())
			return [{art = "kreis", m = g * Vector2(_x(h + 0.5), _y(w[h])), r = 22.0}]
	return [{art = "zug", p = g * _punkte(_verbrauch())}]


# ---------- Fertige Bilder ----------
## Ein Tag des ganzen Netzes in der Form aus Strombild.form. alt: der Tag vorher als gestrichelte Linie.
func zeige_tag(tag: Dictionary, reserve: Dictionary = {}, alt: Dictionary = {}) -> void:
	stapel.clear()
	linien.clear()
	marken.clear()
	dazu.clear()
	for q: String in Werte.FOLGE:
		var w: Array = tag.import if q == "imp" else tag.quellen.get(q, [])
		if not w.is_empty() and w.max() > 0.02:
			stapel.append({art = q, name = Texte.t("quelle." + q), werte = w, farbe = Werte.QUELLE[q]})
	if (tag.get("nicht_an", [0.0]) as Array).max() > 0.02:
		stapel.append({art = "nicht_an", name = Texte.t("begriff.nicht_an"), werte = tag.nicht_an, farbe = Werte.WARN})
	if (tag.fehlt as Array).max() > 0.02:
		stapel.append({art = "fehlt", name = Texte.t("begriff.fehlt"), werte = tag.fehlt, farbe = Werte.OHNE})
	linien.append({name = Texte.t("kurve.danach" if alt else "ecke.verbrauch"), werte = tag.last, farbe = Werte.TEXT, dick = 3.5})
	if alt:
		linien.append({name = Texte.t("kurve.bisher"), werte = alt.last, farbe = Werte.TEXT, strich = true, dick = 2.5})
	if reserve:
		marken.append({art = "eigen", wert = reserve.eigen, text = Texte.t("kurve.eigen", [Texte.mw(reserve.eigen)]), farbe = Werte.WARN, tipp = Texte.t("kurve.eigen_tipp")})
		if float(reserve.import_max) > 0.0:
			marken.append({wert = float(reserve.eigen) + float(reserve.import_max), text = Texte.t("kurve.mit_import", [Texte.mw(float(reserve.eigen) + float(reserve.import_max))]), farbe = Werte.IMPORT, tipp = Texte.t("kurve.mit_import_tipp")})
	dazu.append({name = Texte.t("abnehmer.export"), werte = tag.export, farbe = Werte.EXPORT})
	dazu.append({name = Texte.t("begriff.laedt"), werte = tag.laden, farbe = Werte.QUELLE.bat})
	dazu.append({name = Texte.t("begriff.abgeregelt"), werte = tag.abgeregelt, farbe = Werte.STROM})
	hinweis = Texte.t("kurve.darueber") if range(24).any(func(h: int) -> bool: return float(tag.export[h]) + float(tag.laden[h]) > 0.1) else ""
	fertig()
