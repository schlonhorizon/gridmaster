class_name Schilder
extends Control
## Namen an Orten und Feldern, Zeichen ueber Kunden, die ans Netz wollen, Ringe an Baustellen.
## Wichtiges zuerst, nichts ueberlappt.

const HOCH := 24.0

var bed: Bedienung
var fahnen: Fahnen
## Bereiche, unter denen keine Schilder liegen sollen
var gesperrt: Array[Rect2] = []
## Vom Sturm bedrohte Leitungen: [{id, risiko}]
var gefahr: Array = []
## Weg, den die Einfuehrung vormacht: [ort, ort]
var weg: Array = []
## Waehrend der Einfuehrung wartet nur dieser Ort sichtbar auf Anschluss, sonst null
var nur: Variant = null
## Beim Abschalten im Notfall: {Ort: gewaehlt}
var wahl: Dictionary = {}
var _belegt: Array[Rect2] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_dt: float) -> void:
	queue_redraw()


func _frei(r: Rect2, trotzdem: bool = false) -> bool:
	if not trotzdem:
		for b in _belegt:
			if b.intersects(r):
				return false
	_belegt.append(r)
	return true


static func zustand(w: Dictionary) -> String:
	if Spiel.wartet(w) and not Auftragsblatt.im_bau(w.id):
		return "will"
	if w.get("on", 0) and Spiel.fehlt_strom(w.id):
		return "fehlt"
	if str(w.st) in ["bau", "umbau"]:
		return "bau"
	return "defekt" if w.st == "defekt" else ""


func _draw() -> void:
	if Spiel.s.is_empty():
		return
	_belegt.assign(gesperrt)
	var plan := bed.kamera.plan
	_felder()
	_fahnen()
	_gefahr()
	_wink()
	_liegende()
	if Spiel.planung.an and plan < 0.4:
		for id: int in Spiel.planung.abriss():
			var p := bed.linie_im_bild(Spiel.leitung(id))
			if p.size() > 1:
				draw_circle(p[p.size() >> 1], 14.0, Werte.PLAN_VOLL, true, -1.0, true)
				Symbole.zeichne(self, "kreuz", p[p.size() >> 1], 13, Werte.PLAN_FELD, 3.4)
	_vorschlaege()
	if plan > 0.4:
		return
	var deckt := 1.0 - smoothstep(0.0, 0.4, plan)
	var liste: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var h: bool = bed.unter.get("id") is String and bed.unter.get("id") == id
		var z := zustand(w)
		if wahl.has(id):
			z = "aus" if wahl[id] else "an"
		elif not wahl.is_empty() and z == "will":
			z = ""
		if z == "will" and nur != null and nur != id:
			z = ""
		if not Spiel.meins(w) and not h:
			continue
		var t: String = Spiel.art(w).t
		var rang := (1000.0 if h else 0.0) + (500.0 if z in ["fehlt", "will", "defekt", "an", "aus"] else 0.0) + (100.0 if t == "c" else 40.0 if t == "g" else 0.0) + float(w.get("mw", 0.0))
		liste.append([rang, w, z, h, t])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var fern := bed.kamera.weite
	for e: Array in liste:
		var w: Dictionary = e[1]
		var z: String = e[2]
		var h: bool = e[3]
		var p := bed.ort_im_bild(w)
		if not Rect2(-60, -20, size.x + 120, size.y + 80).has_point(p):
			continue
		var r := float(Spiel.art(w).r) * bed.kamera.massstab()
		if z and z != "fehlt":
			_zeichen(p - Vector2(0, r * 0.75 + 26.0), w, z, deckt)
		if bed.gewaehlt("ort", w.id):
			continue
		if not h and z.is_empty() and (w.k == "abzw" or (e[4] == "k" and fern > 85.0) or (e[4] == "g" and fern > 140.0)):
			continue
		_schild(p + Vector2(0, r * 0.62 + 6.0), w.n, z, h, deckt)


## Rundes Zeichen ueber dem Ort: will ans Netz, ist ausgefallen, wird gebaut.
func _zeichen(p: Vector2, w: Dictionary, z: String, deckt: float) -> void:
	var kreis := 17.0
	if z == "will" and Stil.bewegt:
		p.y -= absf(sin(Time.get_ticks_msec() * 0.0022 + float(w.x))) * 5.0
	if not _frei(Rect2(p - Vector2.ONE * kreis, Vector2.ONE * kreis * 2.0)):
		return
	draw_circle(p + Vector2(0, 2), kreis + 2.0, Color(Werte.SCHATTEN, 0.25 * deckt), true, -1.0, true)
	draw_circle(p, kreis, Color(Werte.FLAECHE, deckt), true, -1.0, true)
	match z:
		"will":
			draw_arc(p, kreis - 3.5, 0, TAU, 32, Color(Werte.STROM, deckt), 2.0, true)
			Symbole.zeichne(self, "stecker", p, 17, Color(Werte.STROM, deckt), 2.6)
		"an":
			draw_arc(p, kreis - 3.5, 0, TAU, 32, Color(Werte.STROM, deckt), 2.0, true)
			Symbole.zeichne(self, "strom", p, 17, Color(Werte.STROM, deckt), 2.6)
		"aus":
			draw_circle(p, kreis, Color(Werte.ROT, deckt), true, -1.0, true)
			Symbole.zeichne(self, "kreuz", p, 15, Color(Werte.AUF_STROM, deckt), 3.4)
		"defekt":
			draw_arc(p, kreis - 3.5, 0, TAU, 32, Color(Werte.ROT, deckt), 2.0, true)
			Symbole.zeichne(self, "werkzeug", p, 17, Color(Werte.ROT, deckt), 2.6)
		"bau":
			var f := Spiel.baufortschritt(w.id)
			draw_arc(p, kreis - 4.0, 0, TAU, 32, Color(Werte.INNEN, deckt), 3.0, true)
			if f > 0.0:
				draw_arc(p, kreis - 4.0, -PI * 0.5, -PI * 0.5 + TAU * f, 32, Color(Werte.STROM, deckt), 3.0, true)
			Symbole.zeichne(self, "hammer", p, 14, Color(Werte.TEXT, deckt), 3.0)


## Bedrohte Leitungen nachziehen und das Risiko daran schreiben.
func _gefahr() -> void:
	for g: Dictionary in gefahr:
		var l := Spiel.leitung(int(g.id))
		var p := bed.linie_im_bild(l) if not l.is_empty() else PackedVector2Array()
		if p.size() < 2:
			continue
		var ton := Werte.ROT if float(g.risiko) > 0.3 else Werte.WARN
		draw_polyline(p, Color(Werte.FLAECHE, 0.75), 9.0, true)
		draw_polyline(p, ton, 5.0, true)
		_marke(p[p.size() >> 1], Texte.t("brett.prozent", [roundi(float(g.risiko) * 100.0)]), ton)


## Umgestuerzte Leitungen: rundes Zeichen, aus jeder Hoehe gleich gross. Klick repariert.
func _liegende() -> void:
	for l: Dictionary in Spiel.s.lines:
		if not Spiel.liegt(l) or bed.kamera.plan > 0.5 and bed.plan_aus.has(Netzplan.sorte_linie(l)):
			continue
		var p := bed.zeichen_stelle(l)
		if not Rect2(Vector2.ZERO, size).grow(30.0).has_point(p):
			continue
		var laeuft: bool = Spiel.reparatur(l).laeuft
		var h: bool = bed.unter.get("zeichen", false) and bed.unter.id == int(l.id)
		var ton := Werte.WARN if laeuft else Werte.ROT
		var r := 24.0 if h else 21.0
		_frei(Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), true)
		if not laeuft and Stil.bewegt:
			var t := fposmod(Time.get_ticks_msec() * 0.0007 + float(l.id) * 0.3, 1.0)
			draw_arc(p, r + t * 16.0, 0, TAU, 40, Color(ton, 0.7 * (1.0 - t)), 3.0, true)
		if bed.kamera.plan < 0.4:
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, r - 3.0), p + Vector2(8, r - 3.0), p + Vector2(0, r + 9.0)]), ton)
		draw_circle(p, r, ton, true, -1.0, true)
		draw_arc(p, r, 0, TAU, 48, Werte.FLAECHE, 2.5, true)
		Symbole.zeichne(self, "hammer" if laeuft or h else "umgestuerzt", p, 26, Werte.AUF_STROM, 2.8)


## Wo die Vorschlaege der gewaehlten Leitung langgehen, mit der Nummer aus dem Fenster
func _vorschlaege() -> void:
	var mitten := {}
	for i in bed.vorschlaege.size():
		var e: Array = bed.vorschlaege[i]
		if e.is_empty():
			continue
		if Spiel.ort(e[0]).is_empty() or Spiel.ort(e[1]).is_empty():
			continue
		var a := bed.ort_im_bild(Spiel.ort(e[0]))
		var b := bed.ort_im_bild(Spiel.ort(e[1]))
		var k := "%s %s" % [e[0], e[1]]
		var m := a.lerp(b, 0.5) + (b - a).normalized() * 34.0 * int(mitten.get(k, 0))
		if not mitten.has(k):
			draw_dashed_line(a, b, Color(Werte.FLAECHE, 0.6), 8.0, 12.0, true, true)
			draw_dashed_line(a, b, Werte.STROM, 4.0, 12.0, true, true)
		mitten[k] = int(mitten.get(k, 0)) + 1
		draw_circle(m, 14.0, Werte.STROM, true, -1.0, true)
		Stil.schreibe(self, str(i + 1), m + Vector2(0, 6), Werte.NORMAL, Werte.FETT, Werte.AUF_STROM, 0.5)


func _marke(p: Vector2, t: String, ton: Color) -> void:
	var b := Stil.schrift(Werte.FETT).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 16.0
	var r := Rect2(p.x - b * 0.5, p.y - 13.0, b, 26.0)
	_frei(r, true)
	draw_style_box(_kasten(Werte.FLAECHE), r)
	Stil.schreibe(self, t, Vector2(p.x, p.y + 5.0), Werte.KLEIN, Werte.FETT, ton, 0.5)


## Die Einfuehrung macht vor, von wo nach wo gezogen wird.
func _wink() -> void:
	if weg.size() < 2 or not bed.bauen.zug.is_empty() or Spiel.halt > 0:
		return
	var a := Spiel.ort(weg[0])
	var b := Spiel.ort(weg[1])
	if a.is_empty() or b.is_empty():
		return
	var p := bed.ort_im_bild(a) - Vector2(0, 14)
	var q := bed.ort_im_bild(b) - Vector2(0, 14)
	draw_dashed_line(p, q, Color(Werte.TEXT, 0.9), 4.0, 11.0, true, true)
	var t := fposmod(Time.get_ticks_msec() * 0.0006, 1.25)
	var m := p.lerp(q, smoothstep(0.0, 1.0, minf(t, 1.0)))
	draw_circle(m, 13.0, Werte.FLAECHE, true, -1.0, true)
	draw_circle(m, 9.0, Werte.STROM, true, -1.0, true)


## Buchstabe oder Name ueber jedem Bauplatz, in Welt und Netzplan.
func _fahnen() -> void:
	for e: Dictionary in Fahnen.plaetze():
		var p := bed.im_bild(e.x, e.z, fahnen.spitze(e.schluessel))
		if not get_viewport_rect().grow(200.0).has_point(p):
			continue
		var an: bool = fahnen.hervor == e.schluessel
		var t: String = e.buchstabe if e.buchstabe else e.name
		var b := maxf(Stil.schrift(Werte.STARK).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.GROSS).x + 18.0, 32.0)
		var r := Rect2(p.x - b * 0.5, p.y - 38.0, b, 32.0)
		_frei(r, true)
		var grund := Werte.STROM if an else Werte.FLAECHE
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 6, r.end.y - 1), Vector2(p.x + 6, r.end.y - 1), Vector2(p.x, r.end.y + 7)]), grund)
		draw_style_box(_kasten(grund), r)
		Stil.schreibe(self, t, Vector2(p.x, r.position.y + 22.0), Werte.GROSS, Werte.STARK, Werte.AUF_STROM if an else Werte.TEXT, 0.5)


func _schild(p: Vector2, text_: String, z: String, h: bool, deckt: float) -> void:
	var b := Stil.schrift(Werte.FETT).get_string_size(text_, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + (18.0 if z == "fehlt" else 0.0)
	var r := Rect2(p.x - b * 0.5 - 8.0, p.y, b + 16.0, HOCH)
	if not _frei(r.grow(2.0), h):
		return
	draw_style_box(_kasten(Color(Werte.INNEN if h else Werte.FLAECHE, (0.96 if h or z else 0.8) * deckt)), r)
	var x := r.position.x + 8.0
	var ton := Color(Werte.ROT if z == "fehlt" else Werte.TEXT, deckt)
	if z == "fehlt":
		Symbole.zeichne(self, "strom", Vector2(x + 6.0, r.get_center().y), 15, ton, 3.0)
		x += 18.0
	Stil.schreibe(self, text_, Vector2(x, r.position.y + 17.0), Werte.KLEIN, Werte.FETT, ton)


static var _kaesten: Dictionary = {}


static func _kasten(f: Color) -> StyleBoxFlat:
	var k := f.to_rgba32()
	if not _kaesten.has(k):
		if _kaesten.size() > 200:
			_kaesten.clear()
		_kaesten[k] = Stil.flaeche(f, 7.0, Vector2.ZERO)
	return _kaesten[k]


func _felder() -> void:
	if nur != null:
		return
	for id: String in Spiel.felder():
		if Spiel.gehoert(id) or bed.gewaehlt("feld", id):
			continue
		var f: Dictionary = Spiel.felder()[id]
		var p := bed.im_bild(f.x, f.z)
		if not Rect2(Vector2.ZERO, size).grow(100).has_point(p):
			continue
		var h: bool = bed.unter.get("art") == "feld" and bed.unter.id == id
		var rand := Spiel.am_rand(id)
		var zeilen: Array = [[f.n, Werte.GROSS, Werte.FETT, Werte.TEXT]]
		if rand:
			var geht: bool = Spiel.R.darf_feld(Spiel.s, id).is_empty()
			zeilen.append([Texte.geld(f.preis), Werte.KLEIN, Werte.FETT, Werte.GUT if geht else Werte.LEISE])
			if RegelnBauen.bedingung_wert(Spiel.s, f.cond) < float(f.cond.v):
				zeilen.append([Texte.t("bedingung." + f.cond.k, [int(f.cond.v)]), Werte.KLEIN, Werte.MITTEL, Werte.LEISE])
		var breit := 0.0
		var hoch := 12.0
		for z: Array in zeilen:
			breit = maxf(breit, Stil.schrift(z[2]).get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z[1]).x)
			hoch += z[1] * 1.3
		var r := Rect2(p - Vector2(breit * 0.5 + 14.0, hoch * 0.5), Vector2(breit + 28.0, hoch))
		if not _frei(r):
			continue
		draw_style_box(_kasten(Color(Werte.INNEN if h else Werte.FLAECHE, 0.96 if h else 0.82 if rand else 0.55)), r)
		var y := r.position.y + 6.0
		for z: Array in zeilen:
			y += z[1] * 1.3
			Stil.schreibe(self, z[0], Vector2(p.x, y - z[1] * 0.35), z[1], z[2], Color(z[3], 1.0 if rand or h else 0.8), 0.5)
