class_name Baustellenzeile
extends Eintrag
## Ein Auftrag in der Liste der Baustellen, in der Leiste und in der Leitwarte.

var _p: Dictionary
var _i := 0
var _bild: Texture2D
var _symbol := ""


static func neu_auftrag(p: Dictionary) -> Array:
	## [Name, Bild, Symbol, was gemacht wird]
	match str(p.t):
		"line", "fix", "line_sys2":
			var l := Spiel.leitung(int(p.id))
			return [Merkzettel.name_linie(l) if not l.is_empty() else "", null, "umgestuerzt" if p.t == "fix" else "mast", Texte.t("spannung.%d" % int(l.get("v", 0))) if p.t == "line" else Texte.t("entlastung.zweites_system") if p.t == "line_sys2" else Texte.t("baustellen.reparatur")]
	var w := Spiel.ort(str(p.id))
	if w.is_empty():
		return ["", null, "baustellen", ""]
	var was := {"mod": "baustellen.modernisieren", "ausbau": "baustellen.ausbau"}.get(str(p.t), "") as String
	if p.t == "park_bau":
		was = "-"
	return [w.n, Modellbilder.bild(Groessen.form(w)), "", Parktafel.anlage(w.k, (p.zellen as Array).size()) if was == "-" else Texte.t(was) if was else ""]


static func fuer(p: Dictionary, i: int, bed: Bedienung) -> Baustellenzeile:
	var z := Baustellenzeile.new()
	z._p = p
	z._i = i
	var a := neu_auftrag(p)
	z.text = a[0]
	z._bild = a[1]
	z._symbol = a[2]
	z.custom_minimum_size.y = LeisteBaustellen.ZEILE
	z.focus_mode = Control.FOCUS_NONE
	z.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	z.pressed.connect(func() -> void:
		if str(p.t) in ["line", "fix", "line_sys2"]:
			bed.zeige("linie", int(p.id))
		else:
			bed.zeige("ort", str(p.id)))
	if i > 0:
		var b := Symbolknopf.neu("hoch", Texte.t("baustellen.vor"), func() -> void: Spiel.zieh_vor(i), Vector2(34, 34), 18.0)
		b.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		b.position = Vector2(-40, -17)
		z.add_child(b)
	return z


func _process(dt: float) -> void:
	super(dt)
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if _hell > 0.0:
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
	var m := Vector2(32, size.y * 0.5)
	var dran: bool = _i < Spiel.R.bautrupps(Spiel.s)
	draw_arc(m, 22, 0, TAU, 40, Werte.INNEN if _hell < 0.5 else Werte.KONTUR, 3.0, true)
	var f := Spiel.baufortschritt_i(_i)
	if f > 0.0:
		draw_arc(m, 22, -PI * 0.5, -PI * 0.5 + TAU * f, 40, Werte.STROM, 3.0, true)
	if _bild:
		var g := _bild.get_size()
		var x := minf(34.0 / g.x, 28.0 / g.y)
		draw_texture_rect(_bild, Rect2(m - g * x * 0.5, g * x), false, Color(Werte.TEXT, 1.0 if dran else 0.6))
	else:
		Symbole.zeichne(self, _symbol, m, 22, Werte.TEXT if dran else Color(Werte.TEXT, 0.6))
	var breit := size.x - 66.0 - (40.0 if _i > 0 else 8.0)
	draw_string(Stil.schrift(Werte.FETT), Vector2(66, m.y - 3), text, HORIZONTAL_ALIGNMENT_LEFT, breit, Werte.NORMAL, Werte.TEXT)
	Stil.schreibe(self, zeile(_p, _i), Vector2(66, m.y + 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)


static func zeile(p: Dictionary, i: int) -> String:
	var was: String = neu_auftrag(p)[3]
	var n: int = Spiel.R.bautrupps(Spiel.s)
	var z := Texte.t("baustellen.noch", [Texte.monate(int(p.left))]) if i < n else Texte.t("baustellen.wartet")
	return Texte.t("baustellen.zeile", [was, z]) if was else z
