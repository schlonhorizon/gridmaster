# Panel fuer „Neues Spiel“: Kartenauswahl, Firmenname und Schwierigkeit.
# Startet immer mit dem aktuellen Regelwerk (2).
class_name NeuesSpielPanel
extends PanelContainer

signal starten_gewaehlt(karte: String, firmenname: String, schwierigkeit: String, regelwerk: int, einfuehrung: bool)
signal zurueck_gewaehlt

const KARTEN_BILDER: Dictionary = {
	"buchtal2": "res://modelle/menue/karte_buchtal.png",
	"buchtal": "res://modelle/menue/karte_buchtal.png",
	"nordland12": "res://modelle/menue/karte_nordland.png",
	"nordland": "res://modelle/menue/karte_nordland.png",
}

var _karte: String = "buchtal2"
var _schwierigkeit: String = "normal"
var _einfuehrung: bool = true
var _firma_eigen: bool = false
var _firma_intern: bool = false
var _firma_edit: LineEdit
var _schw_desc: Label
var _karte_desc: Label
var _einf_desc: Label
var _karte_bild: TextureRect


func _ready() -> void:
	theme_type_variation = &"Fenster"
	_baue_ui()


func _baue_ui() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_constant_override(&"separation", 12)
	add_child(box)

	var titel: Label = Label.new()
	titel.theme_type_variation = &"Titel"
	titel.text = MenueTexte.t("menue.neues_spiel")
	box.add_child(titel)

	# Kartenauswahl
	var k_lbl: Label = Label.new()
	k_lbl.theme_type_variation = &"Beschriftung"
	k_lbl.text = MenueTexte.t("menue.karte")
	box.add_child(k_lbl)

	var k_row: HBoxContainer = HBoxContainer.new()
	k_row.add_theme_constant_override(&"separation", 8)
	box.add_child(k_row)

	var k_gruppe: ButtonGroup = ButtonGroup.new()
	var b_buchtal: Button = Button.new()
	b_buchtal.toggle_mode = true
	b_buchtal.button_group = k_gruppe
	b_buchtal.button_pressed = true
	b_buchtal.theme_type_variation = &"KnopfWahl"
	b_buchtal.text = MenueTexte.t("menue.karte_buchtal")
	b_buchtal.pressed.connect(func() -> void: _waehle_karte("buchtal2"))
	k_row.add_child(b_buchtal)

	var b_nord: Button = Button.new()
	b_nord.toggle_mode = true
	b_nord.button_group = k_gruppe
	b_nord.theme_type_variation = &"KnopfWahl"
	b_nord.text = MenueTexte.t("menue.karte_nordland12")
	b_nord.pressed.connect(func() -> void: _waehle_karte("nordland12"))
	k_row.add_child(b_nord)

	var bild_rahmen: PanelContainer = PanelContainer.new()
	bild_rahmen.theme_type_variation = &"Feld"
	box.add_child(bild_rahmen)

	_karte_bild = TextureRect.new()
	_karte_bild.custom_minimum_size = Vector2(420, 176)
	_karte_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_karte_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_karte_bild.texture = _lade_oder_erzeuge_kartenbild("buchtal2")
	bild_rahmen.add_child(_karte_bild)

	_karte_desc = Label.new()
	_karte_desc.theme_type_variation = &"Klein"
	_karte_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_karte_desc.text = MenueTexte.t("menue.karte_buchtal_d")
	box.add_child(_karte_desc)

	# Firmenname
	var f_lbl: Label = Label.new()
	f_lbl.theme_type_variation = &"Beschriftung"
	f_lbl.text = MenueTexte.t("menue.firma")
	box.add_child(f_lbl)

	_firma_edit = LineEdit.new()
	_firma_edit.text = standard_firmenname(_karte)
	_firma_edit.text_changed.connect(_bei_firma_geaendert)
	box.add_child(_firma_edit)

	# Schwierigkeit
	var s_lbl: Label = Label.new()
	s_lbl.theme_type_variation = &"Beschriftung"
	s_lbl.text = MenueTexte.t("menue.schwierigkeit")
	box.add_child(s_lbl)

	var s_row: HBoxContainer = HBoxContainer.new()
	s_row.add_theme_constant_override(&"separation", 8)
	box.add_child(s_row)

	var gruppe: ButtonGroup = ButtonGroup.new()
	for sch: String in ["entspannt", "normal", "hart"]:
		var btn: Button = Button.new()
		btn.toggle_mode = true
		btn.button_group = gruppe
		btn.button_pressed = sch == _schwierigkeit
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = &"KnopfWahl"
		btn.text = MenueTexte.t("menue.schwierigkeit." + sch)
		btn.pressed.connect(func() -> void: _waehle_schwierigkeit(sch))
		s_row.add_child(btn)

	_schw_desc = Label.new()
	_schw_desc.theme_type_variation = &"Klein"
	_schw_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schw_desc.text = MenueTexte.t("menue.schwierigkeit." + _schwierigkeit + "_d")
	box.add_child(_schw_desc)

	# Einfuehrung (An / Aus)
	var e_lbl: Label = Label.new()
	e_lbl.theme_type_variation = &"Beschriftung"
	e_lbl.text = MenueTexte.t("menue.einfuehrung")
	box.add_child(e_lbl)

	var e_row: HBoxContainer = HBoxContainer.new()
	e_row.add_theme_constant_override(&"separation", 8)
	box.add_child(e_row)

	var e_gruppe: ButtonGroup = ButtonGroup.new()
	var b_einf_an: Button = Button.new()
	b_einf_an.toggle_mode = true
	b_einf_an.button_group = e_gruppe
	b_einf_an.button_pressed = _einfuehrung
	b_einf_an.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_einf_an.theme_type_variation = &"KnopfWahl"
	b_einf_an.text = MenueTexte.t("menue.an")
	b_einf_an.pressed.connect(func() -> void: _waehle_einfuehrung(true))
	e_row.add_child(b_einf_an)

	var b_einf_aus: Button = Button.new()
	b_einf_aus.toggle_mode = true
	b_einf_aus.button_group = e_gruppe
	b_einf_aus.button_pressed = not _einfuehrung
	b_einf_aus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_einf_aus.theme_type_variation = &"KnopfWahl"
	b_einf_aus.text = MenueTexte.t("menue.aus")
	b_einf_aus.pressed.connect(func() -> void: _waehle_einfuehrung(false))
	e_row.add_child(b_einf_aus)

	_einf_desc = Label.new()
	_einf_desc.theme_type_variation = &"Klein"
	_einf_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_einf_desc.text = MenueTexte.t("menue.einfuehrung_an_d")
	box.add_child(_einf_desc)

	# Aktionen
	var akt_row: HBoxContainer = HBoxContainer.new()
	akt_row.add_theme_constant_override(&"separation", 8)
	box.add_child(akt_row)

	var b_zurueck: Button = Button.new()
	b_zurueck.theme_type_variation = &"KnopfLeise"
	b_zurueck.text = MenueTexte.t("menue.zurueck")
	b_zurueck.pressed.connect(func() -> void: zurueck_gewaehlt.emit())
	akt_row.add_child(b_zurueck)

	var fueller: Control = Control.new()
	fueller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	akt_row.add_child(fueller)

	var b_start: Button = Button.new()
	b_start.theme_type_variation = &"KnopfHaupt"
	b_start.text = MenueTexte.t("menue.starten")
	b_start.pressed.connect(func() -> void:
		var fn: String = _firma_edit.text.strip_edges()
		if fn.is_empty():
			fn = standard_firmenname(_karte)
		starten_gewaehlt.emit(_karte, fn, _schwierigkeit, 2, _einfuehrung)
	)
	akt_row.add_child(b_start)


static func standard_firmenname(karte_id: String) -> String:
	if karte_id.begins_with("nordland"):
		return MenueTexte.t("menue.firma_nordland")
	return MenueTexte.t("menue.firma_standard")


func _bei_firma_geaendert(_neu: String) -> void:
	if not _firma_intern:
		_firma_eigen = true


func _waehle_karte(id: String) -> void:
	_karte = id
	_karte_desc.text = MenueTexte.t("menue.karte_" + id + "_d")
	_karte_bild.texture = _lade_oder_erzeuge_kartenbild(id)
	if not _firma_eigen and _firma_edit != null:
		_firma_intern = true
		_firma_edit.text = standard_firmenname(id)
		_firma_intern = false


func _waehle_schwierigkeit(sch: String) -> void:
	_schwierigkeit = sch
	_schw_desc.text = MenueTexte.t("menue.schwierigkeit." + sch + "_d")


func _waehle_einfuehrung(an: bool) -> void:
	_einfuehrung = an
	_einf_desc.text = MenueTexte.t("menue.einfuehrung_an_d" if an else "menue.einfuehrung_aus_d")


func _lade_oder_erzeuge_kartenbild(id: String) -> Texture2D:
	var bild_pfad: String = String(KARTEN_BILDER.get(id, ""))
	if not bild_pfad.is_empty() and ResourceLoader.exists(bild_pfad):
		var tex: Texture2D = load(bild_pfad) as Texture2D
		if tex != null:
			return tex
	return _erzeuge_karten_vorschau(id)


func _erzeuge_karten_vorschau(id: String) -> ImageTexture:
	# Farbige Relief-Vorschau aus Regeln.hoehe/fluss_abstand mit Design-System-Farben (Werte.*).
	Regeln.lade_karte(id)
	var w: int = 160
	var h: int = 72
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c_wasser: Color = Werte.PLAN_WASSER.darkened(0.28)
	var c_fluss: Color = Werte.PLAN_WASSER.darkened(0.14)
	var c_ebene: Color = Werte.INNEN.lightened(0.10)
	var c_hoch: Color = Werte.KONTUR.lightened(0.18)
	var c_fremd: Color = Werte.FLAECHE.lightened(0.06)
	var kf: float = RegelnLand.karten_faktor()
	var start_id: String = String(Regeln.karte().get("start", "alt"))
	var felder: Dictionary = Regeln.karte().get("felder", {})
	var min_x: float = -62.0 * kf
	var max_x: float = 96.0 * kf
	var min_z: float = -78.0 * kf
	var max_z: float = 78.0 * kf
	if not felder.is_empty():
		min_x = 1e9
		max_x = -1e9
		min_z = 1e9
		max_z = -1e9
		for fid: String in felder:
			var fd: Dictionary = felder[fid]
			min_x = minf(min_x, float(fd["x"]) - 48.0 * kf)
			max_x = maxf(max_x, float(fd["x"]) + 48.0 * kf)
			min_z = minf(min_z, float(fd["z"]) - 48.0 * kf)
			max_z = maxf(max_z, float(fd["z"]) + 48.0 * kf)
	for py: int in range(h):
		var z: float = lerpf(min_z, max_z, float(py) / float(h - 1))
		for px: int in range(w):
			var x: float = lerpf(min_x, max_x, float(px) / float(w - 1))
			var y_val: float = Regeln.hoehe(x, z)
			var col: Color
			if y_val < -0.5:
				col = c_wasser
			elif Regeln.fluss_abstand(x, z) < 3.0:
				col = c_fluss
			else:
				var t: float = clampf((y_val + 0.5) / 14.0, 0.0, 1.0)
				var fb: Variant = Regeln.feld_bei(x, z)
				var basis: Color = c_ebene if fb != null else c_fremd
				col = basis.lerp(c_hoch, t)
				if fb != null and String(fb) == start_id:
					col = col.lerp(Werte.STROM, 0.16)
			img.set_pixel(px, py, col)
	return ImageTexture.create_from_image(img)
