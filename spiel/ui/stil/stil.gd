class_name Stil
extends RefCounted
## Baut aus den Werten das eine Theme. Alles andere fragt nach Varianten, nie nach Farben oder Groessen.
##
## Label:  "" (Text), Zahl, Titel, Fett, Leise (= Beschriftung), Klein, KleinFett, Fluegel
## Button: "" und KnopfLeise (ruhig), KnopfHaupt, KnopfFlach, KnopfWahl (umschaltbar)
## PanelContainer: "" (Karte), Fenster, EckeLinks, EckeRechts, ListeLinks, Lasche, Tipp, Feld und Zeile (Vertiefung), Ohne

## Vom Spieler gewaehlte Groesse, 0,7 bis 1,5. Kommt aus den Optionen.
static var groesse := 1.0
static var bewegt := true

static var _thema: Theme
static var _schriften: Dictionary = {}


# ---------- Groesse ----------
## 1,0 bei 1440 Zeilen, 0,8 bei 1080. Breite Fenster richten sich nach der Hoehe, schmale nach der Breite.
static func passe_an(fenster: Window) -> void:
	var h := minf(fenster.size.y, fenster.size.x * 9.0 / 16.0)
	var f := clampf(remap(h, 1080.0, 1440.0, 0.8, 1.0), 0.66, 2.0) * groesse
	if not is_equal_approx(fenster.content_scale_factor, f):
		fenster.content_scale_factor = f


static func faktor(k: CanvasItem) -> float:
	return k.get_window().content_scale_factor if k.is_inside_tree() else 1.0


## Wie weit sich ein Wert in dieser Zeit seinem Ziel naehert.
static func weich(dt: float, traege: float = Werte.TRAEGE) -> float:
	return 1.0 - exp(-minf(0.05, dt) / traege) if bewegt else 1.0


# ---------- Schrift ----------
static func schrift(gewicht: int = Werte.MITTEL) -> Font:
	if not _schriften.has(gewicht):
		var f := FontVariation.new()
		match gewicht:
			Werte.STARK:
				f.base_font = preload("res://ui/stil/schrift/Barlow-Bold.ttf")
			Werte.FETT:
				f.base_font = preload("res://ui/stil/schrift/Barlow-SemiBold.ttf")
			_:
				f.base_font = preload("res://ui/stil/schrift/Barlow-Medium.ttf")
		## Alle Ziffern gleich breit, damit laufende Zahlen nicht zappeln.
		f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
		_schriften[gewicht] = f
	return _schriften[gewicht]


# ---------- Flaechen ----------
static func flaeche(farbe: Color, rund: float = Werte.RUND_KNOPF, innen: Vector2 = Vector2(12, 6), rand: Color = Color.TRANSPARENT, dick: int = 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = farbe
	b.set_corner_radius_all(int(rund))
	b.content_margin_left = innen.x
	b.content_margin_right = innen.x
	b.content_margin_top = innen.y
	b.content_margin_bottom = innen.y
	b.corner_detail = 6
	if dick > 0:
		b.set_border_width_all(dick)
		b.border_color = rand
	return b


static func leer(innen: Vector2 = Vector2.ZERO) -> StyleBoxEmpty:
	var b := StyleBoxEmpty.new()
	b.content_margin_left = innen.x
	b.content_margin_right = innen.x
	b.content_margin_top = innen.y
	b.content_margin_bottom = innen.y
	return b


static func thema() -> Theme:
	if _thema:
		return _thema
	var t := Theme.new()
	t.default_font = schrift()
	t.default_font_size = Werte.NORMAL
	t.set_color("font_color", "Label", Werte.TEXT)
	t.set_constant("line_spacing", "Label", 1)
	for e: Array in [["Zahl", Werte.GROSS, Werte.FETT, Werte.TEXT], ["Begleitertext", Werte.GROSS, Werte.MITTEL, Werte.TEXT], ["Titel", Werte.GROSS, Werte.STARK, Werte.TEXT], ["Name", Werte.NAME, Werte.STARK, Werte.TEXT], ["Fett", Werte.NORMAL, Werte.FETT, Werte.TEXT],
			["Leise", Werte.NORMAL, Werte.MITTEL, Werte.LEISE], ["Beschriftung", Werte.NORMAL, Werte.MITTEL, Werte.LEISE], ["Klein", Werte.KLEIN, Werte.MITTEL, Werte.LEISE], ["KleinFett", Werte.KLEIN, Werte.FETT, Werte.TEXT],
			["Zeitung", Werte.ZEITUNG, Werte.STARK, Werte.TEXT], ["Schlagzeile", Werte.SCHLAGZEILE, Werte.STARK, Werte.TEXT],
			["Fluegel", Werte.FLUEGEL, Werte.MITTEL, Werte.LEISE]]:
		t.set_type_variation(e[0], "Label")
		t.set_font_size("font_size", e[0], e[1])
		t.set_font("font", e[0], schrift(e[2]))
		t.set_color("font_color", e[0], e[3])

	_knopf(t, "Button", Werte.INNEN, Werte.INNEN.lightened(0.1), Werte.TEXT)
	t.set_type_variation("KnopfHaupt", "Button")
	_knopf(t, "KnopfHaupt", Werte.STROM, Werte.STROM.lightened(0.18), Werte.AUF_STROM)
	t.set_type_variation("KnopfLeise", "Button")
	_knopf(t, "KnopfLeise", Werte.INNEN, Werte.INNEN.lightened(0.1), Werte.TEXT)
	t.set_type_variation("KnopfFlach", "Button")
	_knopf(t, "KnopfFlach", Color.TRANSPARENT, Color(Werte.INNEN, 0.75), Werte.TEXT)
	t.set_type_variation("KnopfWahl", "Button")
	_knopf(t, "KnopfWahl", Color.TRANSPARENT, Color(Werte.KONTUR, 0.35), Werte.TEXT)
	for z: String in ["pressed", "hover_pressed"]:
		t.set_stylebox(z, "KnopfWahl", flaeche(Werte.STROM))
	for z: String in ["font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(z, "KnopfWahl", Werte.AUF_STROM)

	t.set_stylebox("panel", "PanelContainer", Doppelkasten.neu())
	for e: Array in [
			["Fenster", Doppelkasten.neu(Vector4.ONE * Werte.RUND_AUSSEN, [true, true, true, true], Vector4(24, 18, 24, 20))],
			["EckeLinks", Doppelkasten.neu(Vector4(0, 0, Werte.RUND_AUSSEN, 0), [false, false, true, true], Vector4(24, 0, 30, 0))],
			["EckeRechts", Doppelkasten.neu(Vector4(0, 0, 0, Werte.RUND_AUSSEN), [true, false, false, true], Vector4(26, 0, 8, 0))],
			["Ortsfenster", Doppelkasten.neu(Vector4.ONE * Werte.RUND_AUSSEN, [true, true, true, true], Vector4(17, 11, 17, 15))],
			["ListeLinks", Doppelkasten.neu(Vector4(0, Werte.RUND_AUSSEN, Werte.RUND_AUSSEN, 0), [false, true, true, true], Vector4(0, 4, 0, 0))],
			["Lasche", Doppelkasten.neu(Vector4(Werte.RUND_AUSSEN, 0, 0, Werte.RUND_AUSSEN), [true, true, false, true], Vector4(12, 0, 14, 0))],
			["Kopf", Doppelkasten.neu(Vector4.ZERO, [false, false, false, true], Vector4.ZERO)],
			["Tipp", _tipp()], ["Erklaerung", _erklaerung(Werte.KONTUR)], ["TippFest", _erklaerung(Werte.TEXT)], ["Feld", flaeche(Werte.INNEN, 10.0, Vector2(12, 8))], ["Mulde", flaeche(Werte.MULDE, 10.0, Vector2(16, 12))], ["Zeile", flaeche(Werte.INNEN, 10.0, Vector2(12, 8))], ["Ohne", leer()]]:
		t.set_type_variation(e[0], "PanelContainer")
		t.set_stylebox("panel", e[0], e[1])

	for n: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", n, flaeche(Color(Werte.INNEN, 0.5), 3.0, Vector2(3, 3)))
		t.set_stylebox("grabber", n, flaeche(Werte.KONTUR, 3.0, Vector2(3, 3)))
		for z: String in ["grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(z, n, flaeche(Werte.LEISE, 3.0, Vector2(3, 3)))
	t.set_stylebox("slider", "HSlider", flaeche(Werte.INNEN, 3.0, Vector2(0, 3)))
	for z: String in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(z, "HSlider", flaeche(Werte.STROM, 3.0, Vector2(0, 3)))
	for z: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(z, "HSlider", _griff())
	for z: Array in [["normal", 0], ["focus", 2], ["read_only", 0]]:
		t.set_stylebox(z[0], "LineEdit", flaeche(Werte.INNEN, Werte.RUND_KNOPF, Vector2(12, 7), Werte.STROM, z[1]))
	t.set_color("font_color", "LineEdit", Werte.TEXT)
	t.set_color("caret_color", "LineEdit", Werte.STROM)
	t.set_color("font_placeholder_color", "LineEdit", Color(Werte.LEISE, 0.55))
	t.set_color("selection_color", "LineEdit", Color(Werte.STROM, 0.4))

	_knopf(t, "OptionButton", Werte.INNEN, Werte.INNEN.lightened(0.1), Werte.TEXT)
	t.set_icon("arrow", "OptionButton", Symbole.textur("runter", 16))
	t.set_stylebox("panel", "PopupMenu", flaeche(Werte.FLAECHE, Werte.RUND_INNEN, Vector2(8, 8), Werte.KONTUR, 1))
	t.set_stylebox("hover", "PopupMenu", flaeche(Werte.INNEN))
	t.set_color("font_color", "PopupMenu", Werte.TEXT)
	t.set_color("font_hover_color", "PopupMenu", Werte.TEXT)
	t.set_constant("v_separation", "PopupMenu", 10)
	## Reiter und Rueckfragen im Hauptmenue
	t.set_stylebox("panel", "TabContainer", leer(Vector2(0, 14)))
	t.set_stylebox("tabbar_background", "TabContainer", leer(Vector2.ZERO))
	for e: Array in [["tab_unselected", Color.TRANSPARENT], ["tab_hovered", Werte.INNEN], ["tab_selected", Werte.STROM], ["tab_disabled", Color.TRANSPARENT]]:
		t.set_stylebox(e[0], "TabContainer", flaeche(e[1], Werte.RUND_KNOPF, Vector2(14, 7)))
	t.set_stylebox("tab_focus", "TabContainer", leer(Vector2.ZERO))
	t.set_color("font_selected_color", "TabContainer", Werte.AUF_STROM)
	t.set_color("font_unselected_color", "TabContainer", Werte.LEISE)
	t.set_color("font_hovered_color", "TabContainer", Werte.TEXT)
	t.set_font("font", "TabContainer", schrift(Werte.FETT))
	t.set_font_size("font_size", "TabContainer", Werte.NORMAL)
	t.set_constant("side_margin", "TabContainer", 0)
	t.set_stylebox("panel", "AcceptDialog", flaeche(Werte.FLAECHE, 0.0, Vector2(18, 16)))
	for z: Array in [["checked", true], ["unchecked", false]]:
		for a: String in ["", "_disabled"]:
			t.set_icon(z[0] + a, "CheckButton", _schalter(z[1]))
	for z: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(z, "CheckButton", leer(Vector2(0, 4)))
	for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(z, "CheckButton", Werte.TEXT)
	_thema = t
	return t


static func _tipp() -> StyleBox:
	return Doppelkasten.neu(Vector4.ONE * 10.0, [true, true, true, true], Vector4(8, 3, 8, 4))


static func _erklaerung(rand: Color) -> StyleBox:
	var d := Doppelkasten.neu(Vector4.ONE * Werte.RUND_INNEN, [true, true, true, true], Vector4(9, 7, 9, 8))
	d.umriss = rand
	return d


static func _knopf(t: Theme, art: String, ruhig: Color, ueber: Color, text_: Color) -> void:
	t.set_stylebox("normal", art, flaeche(ruhig))
	t.set_stylebox("hover", art, flaeche(ueber))
	t.set_stylebox("pressed", art, flaeche(ueber.darkened(0.08) if ueber.a > 0.9 else ueber))
	t.set_stylebox("hover_pressed", art, flaeche(ueber))
	t.set_stylebox("disabled", art, flaeche(Color(ruhig, ruhig.a * 0.5)))
	t.set_stylebox("focus", art, flaeche(Color.TRANSPARENT, Werte.RUND_KNOPF, Vector2(12, 6), Werte.STROM, 2))
	t.set_font("font", art, schrift(Werte.FETT))
	t.set_font_size("font_size", art, Werte.NORMAL)
	for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(z, art, text_)
	t.set_color("font_disabled_color", art, Color(text_, Werte.AUS))


static func _griff() -> Texture2D:
	return Symbole._male("<svg xmlns='http://www.w3.org/2000/svg' width='18' height='18'><circle cx='9' cy='9' r='8' fill='#%s'/></svg>" % Werte.TEXT.to_html(false), 1.0)


static func _schalter(an: bool) -> Texture2D:
	return Symbole._male("<svg xmlns='http://www.w3.org/2000/svg' width='44' height='24'><rect x='1' y='1' width='42' height='22' rx='11' fill='#%s'/><circle cx='%d' cy='12' r='8' fill='#%s'/></svg>" % [
		(Werte.STROM if an else Werte.INNEN).to_html(false), 32 if an else 12, (Werte.AUF_STROM if an else Werte.LEISE).to_html(false)], 1.0)


# ---------- Kleine Helfer ----------
static func text(inhalt: String, art: String = "", farbe: Color = Color.TRANSPARENT, umbruch: float = 0.0) -> Label:
	var l := Label.new()
	l.text = inhalt
	l.theme_type_variation = art
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if farbe.a > 0.0:
		l.add_theme_color_override("font_color", farbe)
	if umbruch > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = umbruch
	return l


static func faerbe(l: Label, farbe: Color) -> void:
	l.add_theme_color_override("font_color", farbe)


static func knopf(inhalt: String, tat: Callable = Callable(), art: String = "") -> Button:
	var b := Button.new()
	b.text = inhalt
	b.theme_type_variation = art
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 34
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if tat.is_valid():
		b.pressed.connect(tat)
	return b


static func stapel(abstand: int = Werte.ABSTAND) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", abstand)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func reihe(abstand: int = Werte.ABSTAND) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", abstand)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func strich() -> Control:
	var c := ColorRect.new()
	c.color = Color(Werte.KONTUR, 0.55)
	c.custom_minimum_size = Vector2(0, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Trennlinie zwischen zwei Spalten
static func senkrecht() -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = Color(Werte.KONTUR, 0.4)
	l.thickness = 1
	l.vertical = true
	return l


## Nimmt den freien Platz in einer Reihe oder einem Stapel ein.
static func luft() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func panel(art: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = art
	return p


static func leere(k: Node) -> void:
	for c in k.get_children():
		k.remove_child(c)
		c.queue_free()


## Text mitten in einer eigenen Zeichnung. Gibt die Breite zurueck.
static func schreibe(auf: CanvasItem, t: String, p: Vector2, groesse_: int = Werte.NORMAL, gewicht: int = Werte.MITTEL, farbe: Color = Werte.TEXT, ausrichtung: float = 0.0) -> float:
	var f := schrift(gewicht)
	var b := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse_).x
	auf.draw_string(f, Vector2(roundf(p.x - b * ausrichtung), roundf(p.y)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse_, farbe)
	return b


## Text, der in die Breite passt, sonst mit Auslassungspunkten.
static func kuerze(t: String, breite: float, groesse_: int, gewicht: int = Werte.MITTEL) -> String:
	var f := schrift(gewicht)
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse_).x <= breite:
		return t
	while t.length() > 1 and f.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, groesse_).x > breite:
		t = t.left(-1)
	return t.strip_edges(false, true) + "…"
