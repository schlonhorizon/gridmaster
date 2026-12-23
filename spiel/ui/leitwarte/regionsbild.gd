class_name Regionsbild
extends Control
## Luftbild des eigenen Gebiets, aufgenommen in der echten Welt. Darauf Namen und Probleme an ihrem Platz.
## Klick auf einen Ort fliegt dorthin.

const NEIGUNG := 0.92
const OEFFNUNG := 24.0
const RAND := 6.0

var bed: Bedienung
## Klick: art, id
signal geklickt(art: String, id: Variant)
var _bild: SubViewport
var _kamera: Camera3D
var _unter := ""
var _frisch := 0
var _marken: Array = []


static func neu(bed_: Bedienung) -> Regionsbild:
	var r := Regionsbild.new()
	r.bed = bed_
	return r


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_exited.connect(func() -> void: _setze_unter(""))
	Tipp.an(self, _tipp)


func _ready() -> void:
	_bild = SubViewport.new()
	_bild.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_bild.msaa_3d = Viewport.MSAA_4X
	add_child(_bild)
	_kamera = Camera3D.new()
	_kamera.fov = OEFFNUNG
	_kamera.far = 900.0
	_kamera.cull_mask &= ~Wetter.EBENE
	_bild.add_child(_kamera)
	_kamera.current = true
	resized.connect(_stelle)
	_stelle()


## Kamera so weit weg, dass alles Eigene ins Bild passt, dann ein Foto.
func _stelle() -> void:
	if _bild == null or size.x < 40.0 or size.y < 40.0:
		return
	var masz := get_viewport().get_screen_transform().get_scale().x
	_bild.size = Vector2i(size * maxf(1.0, masz))
	var p := PackedVector3Array()
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.meins(w):
			for q: Vector2 in [Vector2(-RAND, -RAND), Vector2(RAND, -RAND), Vector2(-RAND, RAND), Vector2(RAND, RAND)]:
				p.append(Vector3(w.x + q.x, 0, w.z + q.y))
	if p.is_empty():
		return
	_kamera.basis = Basis.from_euler(Vector3(-NEIGUNG, 0, 0))
	var th := tan(deg_to_rad(OEFFNUNG) * 0.5)
	var tb := th * size.x / size.y
	## In den Achsen der Kamera: Mitte und Abstand, bei denen die aeusseren Punkte gerade am Rand liegen.
	var links := INF
	var rechts := -INF
	var unten := INF
	var oben := -INF
	var vorn := -INF
	for q in p:
		var k := q * _kamera.basis
		links = minf(links, k.x - k.z * tb)
		rechts = maxf(rechts, k.x + k.z * tb)
		unten = minf(unten, k.y - k.z * th)
		oben = maxf(oben, k.y + k.z * th)
		vorn = maxf(vorn, k.z)
	var weit := maxf(maxf((rechts - links) * 0.5 / tb, (oben - unten) * 0.5 / th), vorn + 60.0)
	_kamera.position = _kamera.basis * Vector3((links + rechts) * 0.5, (unten + oben) * 0.5, weit)
	_nimm_auf()


func _nimm_auf() -> void:
	## Kamera und Groesse gelten erst ab dem naechsten Bild, darum ein paar Bilder lang aufnehmen.
	_bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_frisch = 4
	queue_redraw()


func _process(_dt: float) -> void:
	if _frisch > 0:
		_frisch -= 1
		_setze_marken()
		queue_redraw()
		if _frisch == 0:
			_bild.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _punkt(x: float, z: float) -> Vector2:
	return _kamera.unproject_position(Vector3(x, 0, z)) * size / Vector2(_bild.size)


## Erst Probleme, dann grosse Kunden und Kraftwerke. Was keinen Platz hat, zeigt erst die Maus.
func _setze_marken() -> void:
	_marken.clear()
	for l: Dictionary in Spiel.s.lines:
		if Spiel.liegt(l):
			var a := Spiel.ort(l.a)
			var b := Spiel.ort(l.b)
			_marken.append({art = "linie", id = int(l.id), p = _punkt((float(a.x) + float(b.x)) * 0.5, (float(a.z) + float(b.z)) * 0.5), symbol = "umgestuerzt", ton = Werte.ROT, name = Merkzettel.name_linie(l), rang = 1e6})
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if not Spiel.meins(w):
			continue
		var z := Schilder.zustand(w)
		var t := Spiel.art(w)
		var m := {art = "ort", id = id, p = _punkt(w.x, w.z), symbol = {will = "stecker", fehlt = "strom", bau = "baustellen", defekt = "werkzeug"}.get(z, ""), ton = {will = Werte.STROM, bau = Werte.TEXT}.get(z, Werte.ROT), name = str(w.n)}
		m.rang = (0.0 if z.is_empty() else 1e5) + (1000.0 + float(Spiel.R.spitze(w)) if t.t == "c" else 500.0 if t.t == "g" else 0.0)
		_marken.append(m)
	_marken.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rang > b.rang)
	var voll: Array[Rect2] = []
	for m: Dictionary in _marken:
		var b := Stil.schrift(Werte.FETT).get_string_size(m.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 14.0
		if m.symbol:
			m.r = _hinein(Rect2(m.p - Vector2(15, 15), Vector2(30, 30)))
			m.zu_sehen = true
			voll.append(m.r)
			continue
		## Unter dem Ort, sonst darueber, sonst daneben
		m.zu_sehen = false
		for weg: Vector2 in [Vector2(-b * 0.5, 14), Vector2(-b * 0.5, -36), Vector2(18, -11), Vector2(-b - 18, -11), Vector2(-b * 0.5, 34)]:
			var r := _hinein(Rect2((m.p as Vector2) + weg, Vector2(b, 22)))
			m.r = r
			if not voll.any(func(v: Rect2) -> bool: return v.intersects(r.grow(2.0))):
				m.zu_sehen = true
				voll.append(r)
				break


func _hinein(r: Rect2) -> Rect2:
	return Rect2(r.position.clamp(Vector2(4, 4), size - r.size - Vector2(4, 4)), r.size)


func _draw() -> void:
	if _bild == null:
		return
	draw_texture_rect(_bild.get_texture(), Rect2(Vector2.ZERO, size), false)
	## Von hinten nach vorn, damit das Wichtigste oben liegt.
	for i in range(_marken.size() - 1, -1, -1):
		var m: Dictionary = _marken[i]
		if m.zu_sehen and _schluessel(m) != _unter:
			_marke(m, false)
	for m: Dictionary in _marken:
		if _schluessel(m) == _unter:
			_marke(m, true)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.75), Werte.KONTUR, false, 1.5)


func _marke(m: Dictionary, hell: bool) -> void:
	if m.symbol:
		var p: Vector2 = (m.r as Rect2).get_center()
		draw_circle(p, 15.0, Werte.TEXT if hell else Werte.FLAECHE, true, -1.0, true)
		draw_circle(p, 13.0, m.ton, true, -1.0, true)
		Symbole.zeichne(self, m.symbol, p, 18, Werte.FLAECHE)
		if not hell:
			return
	var b := Stil.schrift(Werte.FETT).get_string_size(m.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 14.0
	var r := _hinein(Rect2((m.p as Vector2) + Vector2(-b * 0.5, 18), Vector2(b, 22))) if m.symbol or not m.zu_sehen else m.r as Rect2
	draw_style_box(Stil.flaeche(Werte.STROM if hell else Color(Werte.FLAECHE, 0.88), 4.0), r)
	Stil.schreibe(self, m.name, r.position + Vector2(7, 16), Werte.KLEIN, Werte.FETT, Werte.FLAECHE if hell else Werte.TEXT)


static func _schluessel(m: Dictionary) -> String:
	return "%s:%s" % [m.art, m.id]


func _naechste(p: Vector2) -> Dictionary:
	for m: Dictionary in _marken:
		if m.zu_sehen and (m.r as Rect2).has_point(p):
			return m
	var bestes := {}
	var weit := 52.0
	for m: Dictionary in _marken:
		## Gebaeude stehen im Bild ueber ihrem Fusspunkt.
		var d := ((m.p as Vector2) - Vector2(0, 12)).distance_to(p)
		if d < weit:
			weit = d
			bestes = m
	return bestes


func _setze_unter(k: String) -> void:
	if k != _unter:
		_unter = k
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if k else Control.CURSOR_ARROW
		queue_redraw()


func _tipp() -> Variant:
	for m: Dictionary in _marken:
		if _schluessel(m) != _unter or m.art != "ort":
			continue
		var w := Spiel.ort(m.id)
		var z := Schilder.zustand(w)
		if z in ["will", "fehlt", "defekt"]:
			return Texte.t({will = "lw.karte_will", fehlt = "lw.karte_fehlt", defekt = "lw.karte_defekt"}[z])
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var m := _naechste(e.position)
		_setze_unter("" if m.is_empty() else _schluessel(m))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var m := _naechste(e.position)
		if not m.is_empty():
			accept_event()
			geklickt.emit(m.art, m.id)
