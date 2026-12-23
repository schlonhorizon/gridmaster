# Panel fuer „Neues Spiel“: Kartenauswahl, Firmenname, Schwierigkeit, Regelwerk.
class_name NeuesSpielPanel
extends PanelContainer

signal starten_gewaehlt(karte: String, firmenname: String, schwierigkeit: String, regelwerk: int)
signal zurueck_gewaehlt

var _karte: String = "buchtal"
var _schwierigkeit: String = "normal"
var _regelwerk: int = 2
var _firma_edit: LineEdit
var _schw_desc: Label
var _karte_desc: Label
var _karte_bild: TextureRect


func _ready() -> void:
	theme_type_variation = &"Fenster"
	_baue_ui()


func _baue_ui() -> void:
	var box: VBoxContainer = VBoxContainer.new()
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

	var b_buchtal: Button = Button.new()
	b_buchtal.theme_type_variation = &"KnopfHaupt"
	b_buchtal.text = MenueTexte.t("menue.karte_buchtal")
	b_buchtal.pressed.connect(func() -> void: _waehle_karte("buchtal"))
	k_row.add_child(b_buchtal)

	var b_nord: Button = Button.new()
	b_nord.theme_type_variation = &"KnopfLeise"
	b_nord.text = "%s (%s)" % [MenueTexte.t("menue.karte_nordland"), MenueTexte.t("menue.spaeter")]
	b_nord.disabled = true
	k_row.add_child(b_nord)

	_karte_bild = TextureRect.new()
	_karte_bild.custom_minimum_size = Vector2(280, 120)
	_karte_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_karte_bild.texture = _erzeuge_karten_vorschau()
	box.add_child(_karte_bild)

	_karte_desc = Label.new()
	_karte_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_karte_desc.text = MenueTexte.t("menue.karte_buchtal_d")
	box.add_child(_karte_desc)

	# Firmenname
	var f_lbl: Label = Label.new()
	f_lbl.theme_type_variation = &"Beschriftung"
	f_lbl.text = MenueTexte.t("menue.firma")
	box.add_child(f_lbl)

	_firma_edit = LineEdit.new()
	_firma_edit.text = MenueTexte.t("menue.firma_standard")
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
		btn.theme_type_variation = &"KnopfLeise"
		btn.text = MenueTexte.t("menue.schwierigkeit." + sch)
		btn.pressed.connect(func() -> void: _waehle_schwierigkeit(sch))
		s_row.add_child(btn)

	_schw_desc = Label.new()
	_schw_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schw_desc.text = MenueTexte.t("menue.schwierigkeit." + _schwierigkeit + "_d")
	box.add_child(_schw_desc)

	# Regelwerk (Standard: Regelwerk 2)
	var rw_row: HBoxContainer = HBoxContainer.new()
	rw_row.add_theme_constant_override(&"separation", 8)
	box.add_child(rw_row)
	var rw_lbl: Label = Label.new()
	rw_lbl.theme_type_variation = &"Beschriftung"
	rw_lbl.text = MenueTexte.t("menue.regelwerk")
	rw_row.add_child(rw_lbl)
	var rw_opt: OptionButton = OptionButton.new()
	rw_opt.add_item(MenueTexte.t("menue.regelwerk_2"), 2)
	rw_opt.add_item(MenueTexte.t("menue.regelwerk_1"), 1)
	rw_opt.select(0)
	rw_opt.item_selected.connect(func(idx: int) -> void: _regelwerk = rw_opt.get_item_id(idx))
	rw_row.add_child(rw_opt)

	# Aktionen
	var akt_row: HBoxContainer = HBoxContainer.new()
	akt_row.add_theme_constant_override(&"separation", 8)
	box.add_child(akt_row)

	var b_zurueck: Button = Button.new()
	b_zurueck.theme_type_variation = &"KnopfLeise"
	b_zurueck.text = MenueTexte.t("menue.zurueck")
	b_zurueck.pressed.connect(func() -> void: zurueck_gewaehlt.emit())
	akt_row.add_child(b_zurueck)

	var b_start: Button = Button.new()
	b_start.theme_type_variation = &"KnopfHaupt"
	b_start.text = MenueTexte.t("menue.starten")
	b_start.pressed.connect(func() -> void:
		var fn: String = _firma_edit.text.strip_edges()
		if fn.is_empty():
			fn = MenueTexte.t("menue.firma_standard")
		starten_gewaehlt.emit(_karte, fn, _schwierigkeit, _regelwerk)
	)
	akt_row.add_child(b_start)


func _waehle_karte(id: String) -> void:
	_karte = id
	_karte_desc.text = MenueTexte.t("menue.karte_" + id + "_d")


func _waehle_schwierigkeit(sch: String) -> void:
	_schwierigkeit = sch
	_schw_desc.text = MenueTexte.t("menue.schwierigkeit." + sch + "_d")


func _erzeuge_karten_vorschau() -> ImageTexture:
	# Erzeugt eine schlichte Hoehenrelief-Vorschau aus Regeln.hoehe (ohne feste UI-Farben).
	Regeln.lade_karte("buchtal")
	var w: int = 96
	var h: int = 48
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(w * h)
	for py: int in range(h):
		var z: float = lerpf(-75.0, 75.0, float(py) / float(h - 1))
		for px: int in range(w):
			var x: float = lerpf(-65.0, 95.0, float(px) / float(w - 1))
			var y_val: float = Regeln.hoehe(x, z)
			var hell: float = clampf((y_val + 3.5) / 18.0, 0.1, 0.95)
			bytes[py * w + px] = int(round(hell * 255.0))
	var img: Image = Image.create_from_data(w, h, false, Image.FORMAT_L8, bytes)
	return ImageTexture.create_from_image(img)
