class_name Graph
extends Control
## Ein Bild aus Zahlenreihen: Linien, Flaechen, gestapelte Flaechen oder Balken. Beim Ueberfahren stehen die Werte dabei.
## Zeichnet nie ueber die eigene Flaeche hinaus.

signal geklickt(i: int)

## [{name, werte: Array, ton: Color, art: "linie" | "flaeche" | "stapel" | "balken", strich: bool, luecke: bool}]
## luecke: gestreifte Schicht im Stapel, die fehlt
var reihen: Array = []:
	set(v):
		reihen = v
		_auf = 0.0
		queue_redraw()
## Funktion Stelle -> kurzer Text unter der Achse, "" laesst sie aus
var x_text: Callable
## Funktion Stelle -> Ueberschrift beim Ueberfahren
var x_lang: Callable
## Funktion Zahl -> Text
var y_text := func(v: float) -> String: return Texte.zahl(v, 0)
## Senkrechte Marke, zum Beispiel die Uhrzeit. -1 = keine. Darf zwischen zwei Stellen liegen.
var marke := -1.0:
	set(v):
		if v != marke:
			marke = v
			queue_redraw()
## Weitere senkrechte Striche mit einem Wort oben dran: [{stelle: float, text, ton}]
var marken: Array = []:
	set(v):
		marken = v
		queue_redraw()
var gewaehlt := -1:
	set(v):
		gewaehlt = v
		queue_redraw()
var legende := true
## Kleine Fassung fuer Karten: ohne Achsen und Legende
var klein := false
## So hoch reicht die Achse mindestens, zum Beispiel 100 bei Prozent
var mindestens := 0.0
var _ueber := -1
var _auf := 0.0
var _von := 0.0
var _bis := 1.0


static func neu(hoch: float = 240.0) -> Graph:
	var g := Graph.new()
	g.custom_minimum_size.y = hoch
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


func _init() -> void:
	clip_contents = true
	mouse_exited.connect(func() -> void:
		_ueber = -1
		queue_redraw())


func _process(dt: float) -> void:
	if _auf < 1.0:
		_auf = 1.0 if not Stil.bewegt or _auf > 0.995 else lerpf(_auf, 1.0, Stil.weich(dt, 0.09))
		queue_redraw()


## Ohne Einblenden, wenn nur neue Zahlen kommen
func ruhig() -> void:
	_auf = 1.0


func anzahl() -> int:
	var n := 0
	for r: Dictionary in reihen:
		n = maxi(n, (r.werte as Array).size())
	return n


func _balken() -> bool:
	return reihen.any(func(r: Dictionary) -> bool: return r.art == "balken")


func _feld() -> Rect2:
	if klein:
		return Rect2(7, 7, size.x - 14.0, size.y - 9.0)
	return Rect2(62, 30.0 if legende else 8.0, size.x - 74.0, size.y - (56.0 if legende else 34.0))


## Waagerechte Lage einer Stelle
func _x(i: float) -> float:
	var f := _feld()
	var n := anzahl()
	if _balken():
		return f.position.x + (i + 0.5) / maxf(1.0, n) * f.size.x
	return f.position.x + i / maxf(1.0, n - 1.0) * f.size.x


func _y(v: float) -> float:
	var f := _feld()
	return f.end.y - (v - _von) / maxf(0.0001, _bis - _von) * f.size.y


func _messe() -> void:
	var hoch := 0.0
	var tief := 0.0
	var stapel := PackedFloat64Array()
	stapel.resize(anzahl())
	var balken_auf := stapel.duplicate()
	var balken_ab := stapel.duplicate()
	for r: Dictionary in reihen:
		for i in (r.werte as Array).size():
			var v := float(r.werte[i])
			if is_nan(v):
				continue
			if r.art == "stapel":
				stapel[i] += maxf(0.0, v)
				hoch = maxf(hoch, stapel[i])
			elif r.art == "balken":
				if v >= 0.0:
					balken_auf[i] += v
					hoch = maxf(hoch, balken_auf[i])
				else:
					balken_ab[i] += v
					tief = minf(tief, balken_ab[i])
			else:
				hoch = maxf(hoch, v)
				tief = minf(tief, v)
	if klein:
		_von = tief
		_bis = maxf(hoch * 1.06, tief + 0.001)
		return
	hoch = maxf(hoch, mindestens)
	var s := schritt(maxf(hoch - tief, 0.001) / 4.0)
	_bis = ceilf(hoch / s - 0.001) * s
	_von = floorf(tief / s + 0.001) * s
	if _bis <= _von:
		_bis = _von + s


## Runde Schrittweite: 1, 2, 5 mal Zehnerpotenz
static func schritt(roh: float) -> float:
	var z := pow(10.0, floorf(log(roh) / log(10.0)))
	for f: float in [1.0, 2.0, 5.0, 10.0]:
		if roh <= f * z * 1.0001:
			return f * z
	return 10.0 * z


func _draw() -> void:
	var n := anzahl()
	if n == 0 or size.x < 20.0:
		return
	_messe()
	var f := _feld()
	if not klein:
		var s := schritt((_bis - _von) / 4.0)
		var v := _von
		while v <= _bis + s * 0.01:
			var y := roundf(_y(v))
			draw_line(Vector2(f.position.x, y), Vector2(f.end.x, y), Color(Werte.KONTUR, 0.9 if absf(v) < s * 0.01 else 0.35), 1.0)
			Stil.schreibe(self, y_text.call(v), Vector2(f.position.x - 10.0, y + 5.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
			v += s
		if x_text.is_valid():
			var ende := -99.0
			for i in n:
				var t: String = x_text.call(i)
				if t.is_empty():
					continue
				var b := Stil.schrift().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
				var x := clampf(_x(i) - b * 0.5, 0.0, size.x - b)
				if x > ende + 8.0:
					Stil.schreibe(self, t, Vector2(x, f.end.y + 19.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
					ende = x + b
		if legende:
			_male_legende(f)
	if gewaehlt >= 0 and gewaehlt < n:
		_spalte(gewaehlt, Color(Werte.STROM, 0.16))
	if _ueber >= 0 and _balken():
		_spalte(_ueber, Color(Werte.INNEN, 1.0))
	_male_stapel(n)
	_male_balken(n, f)
	for r: Dictionary in reihen:
		if r.art in ["linie", "flaeche"]:
			_male_linie(r)
	if marke >= 0.0 and klein:
		## Punkt auf der ersten Reihe: hier stehen wir gerade.
		var w: Array = reihen[0].werte
		var i := clampi(int(marke), 0, w.size() - 1)
		var q := Vector2(_x(clampf(marke, 0.0, n - 1.0)), _y(lerpf(float(w[i]), float(w[mini(i + 1, w.size() - 1)]), marke - i)))
		draw_circle(q, 6.0, Werte.TEXT, true, -1.0, true)
		draw_circle(q, 4.2, Werte.STROM, true, -1.0, true)
	elif marke >= 0.0:
		var x := _x(clampf(marke, 0.0, n - 1.0))
		draw_line(Vector2(x, f.position.y), Vector2(x, f.end.y), Color(Werte.TEXT, 0.75), 1.5)
	var davor: Array[Rect2] = []
	for m: Dictionary in marken:
		var x := roundf(_x(clampf(m.stelle, 0.0, n - 1.0)))
		draw_dashed_line(Vector2(x, f.position.y), Vector2(x, f.end.y), m.ton, 1.5, 5.0, true)
		var b := Stil.schrift(Werte.FETT).get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 12.0
		## Das Wort steht rechts vom Strich, am rechten Rand links davon.
		var r := Rect2(x + 5.0 if x + 5.0 + b < f.end.x else x - 5.0 - b, f.position.y + 2.0, b, 22.0)
		for q in davor:
			if q.intersects(r):
				r.position.y = q.end.y + 2.0
		davor.append(r)
		draw_style_box(Stil.flaeche(Color(Werte.FLAECHE, 0.85), 5.0), r)
		Stil.schreibe(self, m.text, Vector2(r.position.x + 6.0, r.position.y + 16.0), Werte.KLEIN, Werte.FETT, m.ton)
	if _ueber >= 0 and _ueber < n:
		_male_werte(f)


func _spalte(i: int, ton: Color) -> void:
	var f := _feld()
	var b := f.size.x / maxf(1.0, anzahl() - (0.0 if _balken() else 1.0))
	draw_rect(Rect2(_x(i) - b * 0.5, f.position.y, b, f.size.y).intersection(f), ton)


func _male_legende(f: Rect2) -> void:
	var breit := 0.0
	var wie_viele := 0
	for r: Dictionary in reihen:
		if r.get("name", ""):
			breit += 22.0 + Stil.schrift().get_string_size(r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
			wie_viele += 1
	## Wird es eng, faengt die Legende am Rand an und rueckt zusammen.
	var x := f.position.x if breit + 20.0 * wie_viele < f.size.x else 0.0
	var luft := clampf((size.x - x - breit) / maxf(1.0, wie_viele), 4.0, 20.0)
	for r: Dictionary in reihen:
		if not r.get("name", ""):
			continue
		if r.art in ["linie", "flaeche"]:
			if r.get("strich", false):
				for i in 3:
					draw_line(Vector2(x + i * 6.0, 11), Vector2(x + i * 6.0 + 4.0, 11), r.ton, 3.0, true)
			else:
				draw_line(Vector2(x, 11), Vector2(x + 16, 11), r.ton, 3.0, true)
		else:
			draw_style_box(Stil.flaeche(r.ton, 3.0), Rect2(x + 2, 5, 12, 12))
		x += 22.0
		x += Stil.schreibe(self, r.name, Vector2(x, 16), Werte.KLEIN, Werte.MITTEL, Werte.LEISE) + luft


## NAN ist eine Luecke, dort setzt die Linie aus.
func _male_linie(r: Dictionary) -> void:
	var p := PackedVector2Array()
	for i in (r.werte as Array).size():
		if is_nan(float(r.werte[i])):
			_male_zug(r, p)
			p = PackedVector2Array()
			continue
		p.append(Vector2(_x(i), _y(lerpf(maxf(_von, 0.0), float(r.werte[i]), _auf))))
	_male_zug(r, p)


func _male_zug(r: Dictionary, p: PackedVector2Array) -> void:
	if p.size() < 2:
		if p.size() == 1:
			draw_circle(p[0], 4.0, r.ton, true, -1.0, true)
		return
	if r.art == "flaeche":
		var null_ := _y(clampf(0.0, _von, _bis))
		var g := p.duplicate()
		for i in range(p.size() - 1, -1, -1):
			g.append(Vector2(p[i].x, null_ + 0.5))
		if p.size() >= 2 and not Geometry2D.triangulate_polygon(g).is_empty():
			draw_colored_polygon(g, Color(r.ton, 0.22))
	if r.get("strich", false):
		for i in p.size() - 1:
			draw_dashed_line(p[i], p[i + 1], r.ton, 2.0, 5.0, true, true)
	else:
		draw_polyline(p, r.ton, 2.0, true)


func _male_stapel(n: int) -> void:
	var unten := PackedFloat64Array()
	unten.resize(n)
	for r: Dictionary in reihen:
		if r.art != "stapel":
			continue
		var da := false
		for v: Variant in r.werte:
			da = da or float(v) > 0.001
		if not da:
			continue
		## Streifen fuer Streifen, damit leere Stellen kein kaputtes Vieleck ergeben.
		for i in n - 1:
			var a := unten[i]
			var b := unten[i + 1]
			var a2 := a + maxf(0.0, float(r.werte[i])) * _auf
			var b2 := b + maxf(0.0, float(r.werte[i + 1])) * _auf
			if a2 - a < 0.0005 and b2 - b < 0.0005:
				continue
			var q := PackedVector2Array([Vector2(_x(i), _y(a)), Vector2(_x(i), _y(a2)), Vector2(_x(i + 1) + 0.3, _y(b2)), Vector2(_x(i + 1) + 0.3, _y(b))])
			if r.get("luecke", false):
				_male_luecke(q, r.ton)
				continue
			draw_primitive(PackedVector2Array([q[0], q[1], q[2]]), PackedColorArray([r.ton, r.ton, r.ton]), PackedVector2Array())
			draw_primitive(PackedVector2Array([q[0], q[2], q[3]]), PackedColorArray([r.ton, r.ton, r.ton]), PackedVector2Array())
		var oben := PackedVector2Array()
		for i in n:
			unten[i] += maxf(0.0, float(r.werte[i])) * _auf
			oben.append(Vector2(_x(i), _y(unten[i])))
		## Schmale Fuge zwischen den Schichten
		draw_polyline(oben, Werte.FLAECHE, 1.5, true)


func _male_luecke(q: PackedVector2Array, ton: Color) -> void:
	var f := Color(ton, 0.28)
	draw_primitive(PackedVector2Array([q[0], q[1], q[2]]), PackedColorArray([f, f, f]), PackedVector2Array())
	draw_primitive(PackedVector2Array([q[0], q[2], q[3]]), PackedColorArray([f, f, f]), PackedVector2Array())
	var x := ceilf(q[0].x / 7.0) * 7.0
	while x < q[2].x:
		var t := (x - q[0].x) / maxf(0.01, q[2].x - q[0].x)
		draw_line(Vector2(x, lerpf(q[0].y, q[3].y, t)), Vector2(x, lerpf(q[1].y, q[2].y, t)), ton, 2.5)
		x += 7.0


func _male_balken(n: int, f: Rect2) -> void:
	var auf := PackedFloat64Array()
	auf.resize(n)
	var ab := auf.duplicate()
	var b := clampf(f.size.x / n * 0.62, 3.0, 26.0)
	for r: Dictionary in reihen:
		if r.art != "balken":
			continue
		for i in (r.werte as Array).size():
			var v := float(r.werte[i]) * _auf
			if absf(v) < 0.0001:
				continue
			var a: float = auf[i] if v >= 0.0 else ab[i]
			var y1 := _y(a)
			var y2 := _y(a + v)
			var q := Rect2(_x(i) - b * 0.5, minf(y1, y2), b, maxf(1.0, absf(y2 - y1) - 1.0))
			draw_style_box(Stil.flaeche(r.ton, 2.0), q)
			if v >= 0.0:
				auf[i] += v
			else:
				ab[i] += v


func _male_werte(f: Rect2) -> void:
	var x := _x(_ueber)
	if not _balken():
		draw_line(Vector2(x, f.position.y), Vector2(x, f.end.y), Color(Werte.LEISE, 0.6), 1.0)
	var zeilen: Array = []
	for r: Dictionary in reihen:
		if _ueber < (r.werte as Array).size():
			var v := float(r.werte[_ueber])
			if is_nan(v):
				continue
			if r.art in ["linie", "flaeche"]:
				var q := Vector2(x, _y(v))
				draw_circle(q, 6.0, Werte.FLAECHE, true, -1.0, true)
				draw_circle(q, 4.0, r.ton, true, -1.0, true)
			elif absf(v) < 0.005:
				continue
			zeilen.append([r.get("name", ""), y_text.call(v), r.ton])
	if klein:
		if not zeilen.is_empty():
			var t := "%s  %s" % [x_lang.call(_ueber) if x_lang.is_valid() else "", zeilen[0][1]]
			var b := Stil.schrift(Werte.FETT).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 12.0
			var px := clampf(x - b * 0.5, 0.0, size.x - b)
			draw_style_box(Stil.flaeche(Werte.INNEN, 6.0), Rect2(px, 0, b, 20))
			Stil.schreibe(self, t, Vector2(px + 6.0, 15), Werte.KLEIN, Werte.FETT)
		return
	zeilen.reverse()
	var kopf: String = x_lang.call(_ueber) if x_lang.is_valid() else ""
	var breit := Stil.schrift(Werte.FETT).get_string_size(kopf, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
	for z: Array in zeilen:
		breit = maxf(breit, 18.0 + Stil.schrift().get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 18.0 + Stil.schrift(Werte.FETT).get_string_size(z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x)
	var r := Rect2(x + 12.0, f.position.y + 4.0, breit + 24.0, 16.0 + 20.0 * (zeilen.size() + (1 if kopf else 0)))
	if r.end.x > size.x:
		r.position.x = x - 12.0 - r.size.x
	r.position = r.position.clamp(Vector2.ZERO, (size - r.size).max(Vector2.ZERO))
	draw_style_box(Stil.flaeche(Color(Werte.INNEN, 0.96), Werte.RUND_KNOPF, Vector2.ZERO, Werte.KONTUR, 1), r)
	var y := r.position.y + 22.0
	if kopf:
		Stil.schreibe(self, kopf, Vector2(r.position.x + 12.0, y), Werte.KLEIN, Werte.FETT)
		y += 20.0
	for z: Array in zeilen:
		draw_style_box(Stil.flaeche(z[2], 3.0), Rect2(r.position.x + 12.0, y - 10.0, 10, 10))
		Stil.schreibe(self, z[0], Vector2(r.position.x + 30.0, y), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		Stil.schreibe(self, z[1], Vector2(r.end.x - 12.0, y), Werte.KLEIN, Werte.FETT, Werte.TEXT, 1.0)
		y += 20.0


func _stelle_bei(x: float) -> int:
	var f := _feld()
	var n := anzahl()
	if n == 0:
		return -1
	var t := (x - f.position.x) / maxf(1.0, f.size.x)
	return clampi(int(t * n) if _balken() else roundi(t * (n - 1)), 0, n - 1)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var i := _stelle_bei((e as InputEventMouseMotion).position.x)
		if i != _ueber:
			_ueber = i
			queue_redraw()
	elif e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not geklickt.get_connections().is_empty():
		accept_event()
		geklickt.emit(_stelle_bei((e as InputEventMouseButton).position.x))
