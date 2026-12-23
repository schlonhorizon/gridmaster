class_name Thema
extends RefCounted
## Farben, Schrift und Bausteine der Oberflaeche. Klare Flaechen, kleine Rundungen.

const KARTE := Color("#fffaf1")
const TINTE := Color("#22303c")
const LEISE := Color("#55626d")
const LINIE := Color("#22303c26")
const GELB := Color("#f2a81d")
const ROT := Color("#c93a26")
const GRUEN := Color("#1d7f5f")
const GRAU := Color("#ebe5da")
const GRAU_AN := Color("#ddd6c9")

const QUELLE := {
	solar = Color("#ffcf3a"), wind = Color("#8fcfc6"), wasser = Color("#4f9bd0"), atom = Color("#e58fb0"),
	braun = Color("#8a5f43"), kohle = Color("#5b6068"), gas = Color("#d29b6c"), bat = Color("#3fc79a"), imp = Color("#8f82e8"),
}

static var _schriften: Dictionary = {}
static var _thema: Theme
static var _symbole: Dictionary = {}


static func schrift(gewicht: int = 500) -> Font:
	if not _schriften.has(gewicht):
		var f := FontVariation.new()
		f.base_font = preload("res://ui/schrift/Figtree.ttf")
		var ts := TextServerManager.get_primary_interface()
		f.variation_opentype = {ts.name_to_tag("wght"): gewicht}
		f.opentype_features = {ts.name_to_tag("tnum"): 1}
		_schriften[gewicht] = f
	return _schriften[gewicht]


static func kasten(farbe: Color, rund: int = 5, innen: Vector2 = Vector2(12, 8), rand: Color = Color.TRANSPARENT, dick: int = 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = farbe
	b.set_corner_radius_all(rund)
	b.content_margin_left = innen.x
	b.content_margin_right = innen.x
	b.content_margin_top = innen.y
	b.content_margin_bottom = innen.y
	if dick > 0:
		b.set_border_width_all(dick)
		b.border_color = rand
	b.anti_aliasing_size = 0.8
	return b


## Karte mit feiner Kante unten statt weichem Schatten.
static func karte(innen: Vector2 = Vector2(14, 12), rund: int = 5) -> StyleBoxFlat:
	var b := kasten(KARTE, rund, innen)
	b.shadow_color = Color(0.13, 0.19, 0.24, 0.22)
	b.shadow_size = 1
	b.shadow_offset = Vector2(0, 2)
	return b


static func thema() -> Theme:
	if _thema:
		return _thema
	var t := Theme.new()
	t.default_font = schrift(500)
	t.default_font_size = 15
	t.set_color("font_color", "Label", TINTE)
	for z: Array in [["normal", GRAU], ["hover", GRAU_AN], ["pressed", TINTE], ["disabled", Color("#f1ece2")]]:
		t.set_stylebox(z[0], "Button", kasten(z[1], 4, Vector2(12, 7)))
	t.set_stylebox("hover_pressed", "Button", kasten(TINTE, 4, Vector2(12, 7)))
	t.set_stylebox("focus", "Button", kasten(Color.TRANSPARENT, 4, Vector2(12, 7), GELB, 2))
	t.set_font("font", "Button", schrift(600))
	for z: Array in [["font_color", TINTE], ["font_hover_color", TINTE], ["font_pressed_color", KARTE], ["font_hover_pressed_color", KARTE], ["font_focus_color", TINTE], ["font_disabled_color", Color("#22303c80")]]:
		t.set_color(z[0], "Button", z[1])
	t.set_stylebox("panel", "PanelContainer", karte())
	for n: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", n, kasten(Color("#22303c10"), 3, Vector2(4, 4)))
		for z: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(z, n, kasten(Color("#22303c55") if z == "grabber" else Color("#22303c88"), 3, Vector2(4, 4)))
	t.set_stylebox("slider", "HSlider", kasten(GRAU_AN, 3, Vector2(0, 3)))
	t.set_stylebox("grabber_area", "HSlider", kasten(TINTE, 3, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", kasten(TINTE, 3, Vector2(0, 3)))
	var griff := _griff()
	for z: String in ["grabber", "grabber_highlight"]:
		t.set_icon(z, "HSlider", griff)
	_thema = t
	return t


## Runder Griff fuer Schieberegler.
static func _griff() -> Texture2D:
	var b := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	for y in 18:
		for x in 18:
			var d := Vector2(x - 8.5, y - 8.5).length()
			b.set_pixel(x, y, Color(TINTE, clampf(9.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(b)


# ---------- Bausteine ----------
static func text(inhalt: String, groesse: int = 15, gewicht: int = 500, farbe: Color = TINTE, umbruch: bool = false) -> Label:
	var l := Label.new()
	l.text = inhalt
	l.add_theme_font_override("font", schrift(gewicht))
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if umbruch:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func knopf(inhalt: String, tat: Callable, haupt: bool = false) -> Button:
	var b := Button.new()
	b.text = inhalt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 36
	if haupt:
		b.add_theme_stylebox_override("normal", kasten(TINTE, 4, Vector2(14, 7)))
		b.add_theme_stylebox_override("hover", kasten(Color("#35485a"), 4, Vector2(14, 7)))
		b.add_theme_stylebox_override("pressed", kasten(Color("#121b23"), 4, Vector2(14, 7)))
		for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(z, KARTE)
	if tat.is_valid():
		b.pressed.connect(tat)
	return b


## Knopf mit zweiter, kleiner Zeile.
static func knopf2(oben: String, unten: String, tat: Callable, haupt: bool = false, aus: bool = false) -> Button:
	var b := knopf("", tat, haupt)
	b.disabled = aus
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 6
	v.offset_bottom = -6
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var f := KARTE if haupt and not aus else TINTE
	if aus:
		f = Color(TINTE, 0.55)
	var a := text(oben, 15, 600, f)
	a.clip_text = true
	a.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(a)
	var hoch := 36.0
	if unten:
		var u := text(unten, 13, 500, Color(f, f.a * 0.78))
		u.clip_text = true
		u.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(u)
		hoch = 50.0
	b.add_child(v)
	b.custom_minimum_size.y = hoch
	return b


static func zeile(k: String, w: String, farbe: Color = TINTE) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := text(k, 14, 500, LEISE)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := text(w, 14, 600, farbe)
	b.name = "Wert"
	h.add_child(b)
	return h


static func strich() -> ColorRect:
	var c := ColorRect.new()
	c.color = LINIE
	c.custom_minimum_size = Vector2(0, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func stapel(abstand: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", abstand)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func reihe(abstand: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", abstand)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func leere(k: Node) -> void:
	for c in k.get_children():
		k.remove_child(c)
		c.queue_free()


## Symbol aus dem Bereich Modelle, null solange es noch keins gibt.
static func symbol(name: String) -> Texture2D:
	if not _symbole.has(name):
		var p := "res://modelle/symbole/%s.svg" % name
		_symbole[name] = load(p) if ResourceLoader.exists(p) else null
	return _symbole[name]


static func symbol_bild(name: String, groesse: float = 22.0, farbe: Color = TINTE) -> Control:
	var s := symbol(name)
	if s == null:
		var q := ColorRect.new()
		q.color = farbe
		q.custom_minimum_size = Vector2(groesse, groesse) * 0.6
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return q
	var t := TextureRect.new()
	t.texture = s
	t.modulate = farbe
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(groesse, groesse)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func guete(q: float) -> String:
	return Texte.t("guete.%d" % (4 if q > 1.35 else 3 if q > 1.15 else 2 if q > 0.95 else 1 if q > 0.8 else 0))
