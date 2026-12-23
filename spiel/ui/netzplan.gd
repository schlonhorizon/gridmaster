class_name Netzplan
extends Control
## Draufsicht als Plan: gerade Linien, Dicke nach Spannung, Farbe nach Auslastung.

const DICK := [3.5, 6.5, 10.5]
const RUHIG := Color("#2f7f9e")
const FARBE_FELD := {E = Color("#e3ead2"), K = Color("#efe6cd"), G = Color("#dfe2e0"), S = Color("#dfe2e0"), C = Color("#e9dccb"), M = Color("#cfe2ea")}

var bed: Bedienung
var land: Land
var _belegt: Array[Rect2] = []
var gesperrt: Array[Rect2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	visible = bed.kamera.plan > 0.01
	if visible:
		queue_redraw()


static func farbe_last(anteil: float) -> Color:
	if anteil > 0.97:
		return Color("#d93a26")
	if anteil > 0.8:
		return Color("#ee9d1c")
	return RUHIG


func _p(x: float, z: float) -> Vector2:
	return bed.im_bild(x, z)


func _draw() -> void:
	var plan := smoothstep(0.35, 1.0, bed.kamera.plan)
	modulate.a = plan
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f4efe4"))
	var px := bed.kamera.massstab()
	for id: String in Spiel.felder():
		_feld(id, px)
	_fluss(px)
	_belegt.assign(gesperrt)
	var gross := clampf(px / 7.0, 0.7, 1.7)
	for l: Dictionary in Spiel.s.lines:
		_linie(l, gross)
	_vorschau(px)
	_orte(gross)


## Leitung, die gerade gezogen wird, und der gedachte Platz aus dem Auswahlrad.
func _vorschau(px: float) -> void:
	var b := bed.bauen
	if not b.zug.is_empty():
		var a := Spiel.ort(b.zug.von)
		if b.reichweite < 100.0:
			var kreis := PackedVector2Array()
			for i in 97:
				var q := Vector2(a.x, a.z) + Vector2.from_angle(TAU * i / 96.0) * b.reichweite
				kreis.append(_p(q.x, q.y))
			for i in range(0, 96, 2):
				draw_line(kreis[i], kreis[i + 1], Color("#22303c55"), 2.0, true)
		for id in b.moeglich:
			var w := Spiel.ort(id)
			draw_circle(_p(w.x, w.z), _radius(w, clampf(px / 7.0, 0.7, 1.7)) + 8.0, Color(Bauen.FARBE_JA, 0.85), true, -1.0, true)
	for i in b.weg.size() - 1:
		var f := b.weg_farbe if b.weg_farbe.s > 0.2 else Color("#22303c99")
		draw_line(_p(b.weg[i].x, b.weg[i].y), _p(b.weg[i + 1].x, b.weg[i + 1].y), f, 6.0, true)
	if b.gedacht != Vector2.INF:
		draw_circle(_p(b.gedacht.x, b.gedacht.y), 11.0, Thema.KARTE, true, -1.0, true)
		draw_circle(_p(b.gedacht.x, b.gedacht.y), 8.0, Bauen.FARBE_JA, true, -1.0, true)


func _feld(id: String, px: float) -> void:
	var f: Dictionary = Spiel.felder()[id]
	var e := PackedVector2Array()
	for q in land.ecken(id, 0.985):
		e.append(_p(q.x, q.y))
	var c: Color = FARBE_FELD.get(f.t, Color("#e3ead2"))
	var eigen := Spiel.gehoert(id)
	draw_colored_polygon(e, c if eigen else c.lerp(Color("#f4efe4"), 0.6))
	e.append(e[0])
	if eigen:
		draw_polyline(e, Color("#22303c40"), 1.5, true)
		draw_string(Thema.schrift(700), _p(f.x, f.z - 24.0) - Vector2(100, 0), f.n, HORIZONTAL_ALIGNMENT_CENTER, 200, int(clampf(px * 2.0, 11, 20)), Color("#22303c4d"))
	else:
		for i in 6:
			draw_dashed_line(e[i], e[i + 1], Color("#22303c33"), 1.5, 7.0)


func _fluss(px: float) -> void:
	var p := PackedVector2Array()
	for q: Array in Spiel.R.karte().fluss:
		p.append(_p(q[0], q[1]))
	## Gerundet, wie auf einer Karte
	var weich := PackedVector2Array()
	for i in p.size() - 1:
		for t in 6:
			weich.append(p[i].cubic_interpolate(p[i + 1], p[maxi(0, i - 1)], p[mini(p.size() - 1, i + 2)], t / 6.0))
	draw_polyline(weich, Color("#b9d7e3"), maxf(4.0, px * 4.0), true)


func _hervor(art: String, id: Variant) -> bool:
	return bed.gewaehlt(art, id) or (bed.unter.get("art") == art and typeof(bed.unter.id) == typeof(id) and bed.unter.id == id)


func _linie(l: Dictionary, gross: float) -> void:
	var a := Spiel.ort(l.a)
	var b := Spiel.ort(l.b)
	var p := _p(a.x, a.z)
	var q := _p(b.x, b.z)
	var dick: float = DICK[int(l.v)] * gross
	var u := (q - p).normalized()
	var n := Vector2(-u.y, u.x)
	if int(l.get("n", 0)) > 0:
		p += n * (dick + 3.0)
		q += n * (dick + 3.0)
	var h := _hervor("linie", int(l.id))
	if h:
		draw_line(p, q, Color("#22303c55"), dick + 8.0, true)
	if Spiel.liegt(l):
		draw_dashed_line(p, q, Color("#d93a26"), dick, 6.0 + dick, true, true)
		var m := (p + q) * 0.5
		var r := 6.0 + dick
		draw_line(m - Vector2(r, r), m + Vector2(r, r), Color("#d93a26"), 4.0, true)
		draw_line(m - Vector2(r, -r), m + Vector2(r, -r), Color("#d93a26"), 4.0, true)
		return
	if l.st == "bau":
		draw_dashed_line(p, q, Color("#22303c55"), dick, 9.0, true, true)
		return
	var v := Spiel.fluss(l)
	var anteil := absf(v) / Spiel.kapazitaet(l)
	var f := farbe_last(anteil)
	draw_line(p, q, f, dick, true)
	var lang := p.distance_to(q)
	## Pfeile wandern in Flussrichtung.
	if absf(v) > 0.05:
		var s := signf(v)
		var schritt := 58.0
		var weg := fposmod(Time.get_ticks_msec() * 0.02 * s, schritt)
		var g := 3.0 + dick * 0.55
		while weg < lang - 8.0:
			if weg > 8.0:
				var m := p + u * weg
				draw_colored_polygon(PackedVector2Array([m + u * g * 1.3 * s, m - u * g * 0.7 * s + n * g, m - u * g * 0.7 * s - n * g]), f.darkened(0.28))
			weg += schritt
	if h or (lang > 130.0 and gross > 1.15) or anteil > 0.97:
		var t := "%s / %d" % [Texte.zahl(absf(v)), int(Spiel.kapazitaet(l))]
		_schild((p + q) * 0.5 - Vector2(0, 9), t, 12, Thema.KARTE, f.darkened(0.25), h)


func _orte(gross: float) -> void:
	var liste: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var h := _hervor("ort", id)
		if not Spiel.meins(w) and not h:
			continue
		var z := Schilder.zustand(w)
		liste.append([(1000.0 if h else 0.0) + (500.0 if z in ["fehlt", "anschluss", "einspeisen"] else 0.0) + float(w.get("mw", Spiel.art(w).get("mw", 0.0))), w, z, h])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in liste:
		_zeichen(e[1], e[2], e[3], gross)
	liste.reverse()
	for e: Array in liste:
		var w: Dictionary = e[1]
		var z: String = e[2]
		var t := Spiel.art(w)
		if t.t == "k" and gross < 1.05 and not e[3]:
			continue
		var name_: String = w.n if z.is_empty() else Texte.t("schild." + z, [w.n])
		var grund := Thema.KARTE
		var farbe := Thema.TINTE
		if z == "fehlt":
			grund = Thema.ROT
			farbe = Color.WHITE
		elif z in ["anschluss", "einspeisen"]:
			grund = Thema.GELB
		_schild(_p(w.x, w.z) + Vector2(0, _radius(w, gross) + 5.0), name_, 13, grund, farbe, e[3])


func _radius(w: Dictionary, gross: float) -> float:
	var t := Spiel.art(w)
	if t.t == "k":
		return 7.5 * gross + (2.5 if w.k == "uw3" else 0.0)
	return (7.0 + 1.7 * sqrt(float(w.get("mw", t.get("mw", 1.0))))) * gross


func _zeichen(w: Dictionary, z: String, h: bool, gross: float) -> void:
	var p := _p(w.x, w.z)
	var r := _radius(w, gross)
	var t := Spiel.art(w)
	var rand := Thema.TINTE
	var dick := 2.0
	if z == "fehlt":
		rand = Color("#d93a26")
		dick = 4.0
	elif z in ["anschluss", "einspeisen"]:
		rand = Thema.GELB
		dick = 4.0
	if h:
		draw_circle(p, r + 8.0, Color("#22303c2e"))
	var deckt := 0.45 if w.st == "bau" else 1.0
	match str(t.t):
		"c":
			draw_circle(p, r + dick, Color(rand, deckt), true, -1.0, true)
			var voll := Spiel.versorgung(w.id) if w.get("on", 0) else 0.0
			draw_circle(p, r, Color(Color("#c9683f") if voll > 0.99 else Color("#f1ddcf"), deckt), true, -1.0, true)
			if voll > 0.0 and voll <= 0.99:
				draw_arc(p, r * 0.5, -PI * 0.5, -PI * 0.5 + TAU * voll, 32, Color("#c9683f"), r, true)
		"k":
			for e: Array in [[r + 2.0, rand], [r, Color("#fffaf1")], [r * 0.45, rand]]:
				var g: float = e[0]
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -g * 1.2), p + Vector2(g * 1.2, 0), p + Vector2(0, g * 1.2), p + Vector2(-g * 1.2, 0)]), Color(e[1], deckt))
		_:
			var f: Color = Thema.QUELLE.get(str(t.get("src", "imp")), Thema.QUELLE.imp)
			var q := r * 0.92
			draw_rect(Rect2(p - Vector2(q + dick, q + dick), Vector2(q + dick, q + dick) * 2.0), Color(rand, deckt))
			draw_rect(Rect2(p - Vector2(q, q), Vector2(q, q) * 2.0), Color(f, 1.0))


func _schild(p: Vector2, t: String, g: int, grund: Color, farbe: Color, trotzdem: bool) -> void:
	var f := Thema.schrift(600)
	var b := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
	var r := Rect2(p.x - b * 0.5 - 6.0, p.y, b + 12.0, g + 7.0)
	if not trotzdem:
		for x in _belegt:
			if x.intersects(r):
				return
	_belegt.append(r)
	draw_style_box(Schilder._kasten(Color(grund, 0.94)), r)
	draw_string(f, Vector2(r.position.x + 6.0, r.position.y + g + 1.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, farbe)
