class_name Schilder
extends Control
## Namen an Orten und Feldern. Wichtiges zuerst, nichts ueberlappt.

const HOCH := 21.0
const GROSS := 13

var bed: Bedienung
var fahnen: Fahnen
var lehre: Einfuehrung
## Bereiche, unter denen keine Schilder liegen sollen
var gesperrt: Array[Rect2] = []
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
	if Spiel.wartet(w):
		return "anschluss" if Spiel.art(w).t == "c" else "einspeisen"
	if w.get("on", 0) and Spiel.fehlt_strom(w.id):
		return "fehlt"
	if w.st == "bau":
		return "bau"
	return ""


func _draw() -> void:
	if Spiel.s.is_empty():
		return
	_belegt.assign(gesperrt)
	var plan := bed.kamera.plan
	_felder(1.0)
	_fahnen()
	_wink()
	if plan > 0.4:
		return
	var liste: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var h: bool = bed.unter.get("id") is String and bed.unter.get("id") == id or bed.gewaehlt("ort", id)
		var z := zustand(w)
		if not Spiel.meins(w) and not h:
			continue
		var t: String = Spiel.art(w).t
		var rang := (1000.0 if h else 0.0) + (500.0 if z in ["fehlt", "anschluss", "einspeisen"] else 0.0) + (100.0 if t == "c" else 40.0 if t == "g" else 0.0) + float(w.get("mw", 0.0))
		liste.append([rang, w, z, h, t])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var fern := bed.kamera.weite
	for e: Array in liste:
		var w: Dictionary = e[1]
		var z: String = e[2]
		var h: bool = e[3]
		if not h and z.is_empty() and ((e[4] == "k" and fern > 85.0) or (e[4] == "g" and fern > 140.0)):
			continue
		var p := bed.ort_im_bild(w)
		if not Rect2(-60, 40, size.x + 120, size.y).has_point(p):
			continue
		p.y += float(Spiel.art(w).r) * bed.kamera.massstab() * 0.62 + 6.0
		var text_: String = w.n if z.is_empty() else Texte.t("schild." + z, [w.n])
		_schild(p, text_, z, h, 1.0 - smoothstep(0.0, 0.4, plan))


## In der Einfuehrung: gestrichelte Linie von Ort zu Ort mit wanderndem Punkt.
func _wink() -> void:
	if lehre.zeig.is_empty() or not lehre.visible or not bed.bauen.zug.is_empty() or Spiel.halt > 0:
		return
	var a := Spiel.ort(lehre.zeig[0])
	var b := Spiel.ort(lehre.zeig[1])
	if a.is_empty() or b.is_empty():
		return
	var p := bed.ort_im_bild(a) - Vector2(0, 14)
	var q := bed.ort_im_bild(b) - Vector2(0, 14)
	draw_dashed_line(p, q, Color(1, 0.98, 0.93, 0.9), 4.0, 11.0, true, true)
	var t := fposmod(Time.get_ticks_msec() * 0.0006, 1.25)
	var m := p.lerp(q, smoothstep(0.0, 1.0, minf(t, 1.0)))
	draw_circle(m, 13.0, Color(Thema.TINTE, 0.9), true, -1.0, true)
	draw_circle(m, 10.0, Thema.GELB, true, -1.0, true)


## Buchstabe und Name ueber jeder Fahne, in Welt und Netzplan.
func _fahnen() -> void:
	for e: Dictionary in Fahnen.plaetze():
		var p := bed.im_bild(e.x, e.z, fahnen.spitze(e.schluessel))
		var an: bool = fahnen.hervor == e.schluessel
		var t: String = e.buchstabe if e.buchstabe else e.name
		var f := Thema.schrift(700)
		var g := 22 if an else 18
		var b := maxf(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x + 14.0, 30.0)
		var r := Rect2(p.x - b * 0.5, p.y - 34.0, b, g + 12.0)
		_frei(r, true)
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 6, r.end.y - 1), Vector2(p.x + 6, r.end.y - 1), Vector2(p.x, r.end.y + 7)]), Thema.TINTE)
		draw_style_box(_kasten(Thema.TINTE), r.grow(2.0))
		draw_style_box(_kasten(Color.WHITE if an else Thema.GELB), r)
		draw_string(f, Vector2(r.position.x, r.position.y + g * 0.92 + 3.0), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, g, Thema.TINTE)


func _schild(p: Vector2, text_: String, z: String, h: bool, deckt: float) -> void:
	var f := Thema.schrift(600)
	var b := f.get_string_size(text_, HORIZONTAL_ALIGNMENT_LEFT, -1, GROSS).x
	var r := Rect2(p.x - b * 0.5 - 7.0, p.y, b + 14.0, HOCH)
	if not _frei(r.grow(2.0), h):
		return
	var grund := Thema.KARTE
	var schrift := Thema.TINTE
	match z:
		"fehlt":
			grund = Thema.ROT
			schrift = Color.WHITE
		"anschluss", "einspeisen":
			grund = Thema.GELB
	if h and z.is_empty():
		grund = Color.WHITE
	draw_rect(Rect2(r.position + Vector2(0, 1.5), r.size), Color(0.13, 0.19, 0.24, 0.25 * deckt))
	draw_style_box(_kasten(Color(grund, (0.96 if h or z else 0.86) * deckt)), r)
	draw_string(f, Vector2(r.position.x + 7.0, r.position.y + 15.0), text_, HORIZONTAL_ALIGNMENT_LEFT, -1, GROSS, Color(schrift, deckt))


static var _kaesten: Dictionary = {}


static func _kasten(f: Color) -> StyleBoxFlat:
	var k := f.to_rgba32()
	if not _kaesten.has(k):
		if _kaesten.size() > 200:
			_kaesten.clear()
		_kaesten[k] = Thema.kasten(f, 3, Vector2.ZERO)
	return _kaesten[k]


func _felder(deckt: float) -> void:
	for id: String in Spiel.felder():
		if Spiel.gehoert(id):
			continue
		var f: Dictionary = Spiel.felder()[id]
		var p := bed.im_bild(f.x, f.z)
		if not Rect2(Vector2.ZERO, size).grow(100).has_point(p):
			continue
		var h: bool = bed.gewaehlt("feld", id) or (bed.unter.get("art") == "feld" and bed.unter.id == id)
		var rand := Spiel.am_rand(id)
		var zeilen: Array = [[f.n, 17, 700, Thema.TINTE]]
		if rand:
			var geht: bool = Spiel.R.darf_feld(Spiel.s, id).is_empty()
			zeilen.append([Texte.geld(f.preis), 14, 600, Thema.GRUEN if geht else Thema.TINTE])
			if RegelnBauen.bedingung_wert(Spiel.s, f.cond) < float(f.cond.v):
				zeilen.append([Texte.t("bedingung." + f.cond.k, [int(f.cond.v)]), 13, 500, Thema.LEISE])
		var breit := 0.0
		var hoch := 10.0
		for z: Array in zeilen:
			breit = maxf(breit, Thema.schrift(z[2]).get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z[1]).x)
			hoch += z[1] * 1.3
		var r := Rect2(p - Vector2(breit * 0.5 + 12.0, hoch * 0.5), Vector2(breit + 24.0, hoch))
		_frei(r, true)
		draw_rect(Rect2(r.position + Vector2(0, 2), r.size), Color(0.13, 0.19, 0.24, 0.22 * deckt))
		draw_style_box(_kasten(Color(Color.WHITE if h else Thema.KARTE, (0.98 if h else 0.88 if rand else 0.6) * deckt)), r)
		var y := r.position.y + 5.0
		for z: Array in zeilen:
			y += z[1] * 1.3
			draw_string(Thema.schrift(z[2]), Vector2(r.position.x, y - z[1] * 0.35), z[0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, z[1], Color(z[3], deckt))
