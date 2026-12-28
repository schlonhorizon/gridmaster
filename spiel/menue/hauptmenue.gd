# Hauptmenue vor der lebendigen Spielwelt (buchtal mit gleitender Kamera und Tag/Nacht).
class_name Hauptmenue
extends Control

const VERSION: String = "Demo 0.7"
const LOGO_PFADE: Array[String] = [
	"res://modelle/menue/schriftzug.png",
	"res://modelle/menue/schriftzug.svg",
	"res://modelle/menue/logo.png",
	"res://modelle/menue/logo.svg",
]

var _haupt_box: VBoxContainer
var _neues_panel: NeuesSpielPanel
var _staende_panel: SpielstaendePanel
var _optionen_panel: OptionenPanel
var _fortsetzen_btn: Button
var _neues_btn: Button
var _fortsetzen_info: Label
var _neuester_stand: Dictionary = {}


func _ready() -> void:
	Optionen.lade()
	Optionen.wende_an(get_window())
	MenueTexte.wende_stil_an(self)

	var welt: Node3D
	if ResourceLoader.exists("res://welt/menuewelt.gd"):
		var mw_skript: Script = load("res://welt/menuewelt.gd")
		welt = mw_skript.new() as Node3D
	else:
		welt = MenueHintergrundWelt.new()
	add_child(welt)

	var schicht: CanvasLayer = CanvasLayer.new()
	add_child(schicht)

	var flaeche: Control = Control.new()
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	MenueTexte.wende_stil_an(flaeche)
	schicht.add_child(flaeche)

	# Ruhiger dunkler Verlauf links fuer klare Lesbarkeit ueber der 3D-Welt
	var verlauf_rect: TextureRect = TextureRect.new()
	verlauf_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	verlauf_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verlauf_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	verlauf_rect.stretch_mode = TextureRect.STRETCH_SCALE
	verlauf_rect.texture = _erzeuge_verlauf()
	flaeche.add_child(verlauf_rect)

	var rahmen: MarginContainer = MarginContainer.new()
	rahmen.set_anchors_preset(Control.PRESET_FULL_RECT)
	rahmen.add_theme_constant_override(&"margin_left", 64)
	rahmen.add_theme_constant_override(&"margin_top", 56)
	rahmen.add_theme_constant_override(&"margin_right", 64)
	rahmen.add_theme_constant_override(&"margin_bottom", 56)
	flaeche.add_child(rahmen)

	var spalten: HBoxContainer = HBoxContainer.new()
	spalten.add_theme_constant_override(&"separation", 48)
	rahmen.add_child(spalten)

	# Linke Spalte: Schriftzug und Hauptaktionen
	_haupt_box = VBoxContainer.new()
	_haupt_box.custom_minimum_size = Vector2(320, 0)
	_haupt_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_haupt_box.add_theme_constant_override(&"separation", 12)
	spalten.add_child(_haupt_box)

	_baue_kopf(_haupt_box)

	var luecke: Control = Control.new()
	luecke.custom_minimum_size = Vector2(0, 12)
	_haupt_box.add_child(luecke)

	_fortsetzen_btn = Button.new()
	_fortsetzen_btn.theme_type_variation = &"KnopfHaupt"
	_fortsetzen_btn.custom_minimum_size = Vector2(0, 44)
	_fortsetzen_btn.text = MenueTexte.t("menue.fortsetzen")
	_fortsetzen_btn.pressed.connect(_fortsetzen)
	_haupt_box.add_child(_fortsetzen_btn)

	_fortsetzen_info = Label.new()
	_fortsetzen_info.theme_type_variation = &"Klein"
	_haupt_box.add_child(_fortsetzen_info)

	_neues_btn = Button.new()
	_neues_btn.theme_type_variation = &"KnopfLeise"
	_neues_btn.custom_minimum_size = Vector2(0, 40)
	_neues_btn.text = MenueTexte.t("menue.neues_spiel")
	_neues_btn.pressed.connect(func() -> void: _zeige_panel(_neues_panel))
	_haupt_box.add_child(_neues_btn)

	var b_staende: Button = Button.new()
	b_staende.theme_type_variation = &"KnopfLeise"
	b_staende.custom_minimum_size = Vector2(0, 40)
	b_staende.text = MenueTexte.t("menue.spielstaende")
	b_staende.pressed.connect(func() -> void:
		_staende_panel.aktualisiere()
		_zeige_panel(_staende_panel)
	)
	_haupt_box.add_child(b_staende)

	var b_opt: Button = Button.new()
	b_opt.theme_type_variation = &"KnopfLeise"
	b_opt.custom_minimum_size = Vector2(0, 40)
	b_opt.text = MenueTexte.t("menue.optionen")
	b_opt.pressed.connect(func() -> void: _zeige_panel(_optionen_panel))
	_haupt_box.add_child(b_opt)

	if RegelnProtokoll.aktiv():
		var b_prot: Button = Button.new()
		b_prot.theme_type_variation = &"KnopfLeise"
		b_prot.custom_minimum_size = Vector2(0, 36)
		b_prot.text = MenueTexte.t("menue.protokoll_oeffnen")
		b_prot.pressed.connect(func() -> void: RegelnProtokoll.oeffne_protokoll())
		_haupt_box.add_child(b_prot)

	var trenn: Control = Control.new()
	trenn.custom_minimum_size = Vector2(0, 8)
	_haupt_box.add_child(trenn)

	var b_ende: Button = Button.new()
	b_ende.theme_type_variation = &"KnopfFlach"
	b_ende.custom_minimum_size = Vector2(0, 36)
	b_ende.text = MenueTexte.t("menue.beenden")
	b_ende.pressed.connect(func() -> void: get_tree().quit())
	_haupt_box.add_child(b_ende)

	# Rechte Spalte: Unterpanels
	var rechts: CenterContainer = CenterContainer.new()
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalten.add_child(rechts)

	_neues_panel = NeuesSpielPanel.new()
	_neues_panel.visible = false
	_neues_panel.starten_gewaehlt.connect(_starte_neu)
	_neues_panel.zurueck_gewaehlt.connect(_schliesse_panels)
	rechts.add_child(_neues_panel)

	_staende_panel = SpielstaendePanel.new()
	_staende_panel.speicher_modus = false
	_staende_panel.visible = false
	_staende_panel.laden_gewaehlt.connect(_lade_stand)
	_staende_panel.zurueck_gewaehlt.connect(_schliesse_panels)
	rechts.add_child(_staende_panel)

	_optionen_panel = OptionenPanel.new()
	_optionen_panel.visible = false
	_optionen_panel.zurueck_gewaehlt.connect(_schliesse_panels)
	rechts.add_child(_optionen_panel)

	# Versionsnummer dezent rechts unten
	var version_lbl: Label = Label.new()
	version_lbl.name = "VersionLabel"
	version_lbl.theme_type_variation = &"Klein"
	version_lbl.text = MenueTexte.t("menue.version")
	version_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version_lbl.offset_left = -220
	version_lbl.offset_top = -36
	version_lbl.offset_right = -24
	version_lbl.offset_bottom = -16
	flaeche.add_child(version_lbl)

	_aktualisiere_fortsetzen()


func _baue_kopf(parent: VBoxContainer) -> void:
	for pfad: String in LOGO_PFADE:
		if ResourceLoader.exists(pfad):
			var tex: Texture2D = load(pfad) as Texture2D
			if tex != null:
				var logo: TextureRect = TextureRect.new()
				logo.texture = tex
				logo.custom_minimum_size = Vector2(300, 72)
				logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
				logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				parent.add_child(logo)
				return

	var titel: Label = Label.new()
	titel.theme_type_variation = &"Zeitung"
	titel.text = MenueTexte.t("menue.titel")
	parent.add_child(titel)

	var linie: ColorRect = ColorRect.new()
	linie.color = Werte.STROM
	linie.custom_minimum_size = Vector2(72, 3)
	linie.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(linie)

	var unter: Label = Label.new()
	unter.theme_type_variation = &"Leise"
	unter.text = MenueTexte.t("menue.untertitel")
	parent.add_child(unter)


func _erzeuge_verlauf() -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	var links: Color = Werte.SCHATTEN_MENUE
	links.a = 0.88
	var mitte: Color = Werte.SCHATTEN_MENUE
	mitte.a = 0.42
	var rechts: Color = Werte.SCHATTEN_MENUE
	rechts.a = 0.0
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.62])
	g.colors = PackedColorArray([links, mitte, rechts])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 8
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _aktualisiere_fortsetzen() -> void:
	_neuester_stand = Spielstaende.neuester()
	var hat_stand: bool = not _neuester_stand.is_empty()
	_fortsetzen_btn.visible = hat_stand
	_fortsetzen_info.visible = hat_stand
	_neues_btn.theme_type_variation = &"KnopfLeise" if hat_stand else &"KnopfHaupt"
	if hat_stand:
		_fortsetzen_info.text = "%s · %s" % [
			String(_neuester_stand.get("firmenname", "")),
			String(_neuester_stand.get("datum_spiel", "")),
		]


func _zeige_panel(ziel: Control) -> void:
	_neues_panel.visible = ziel == _neues_panel
	_staende_panel.visible = ziel == _staende_panel
	_optionen_panel.visible = ziel == _optionen_panel


func _schliesse_panels() -> void:
	_zeige_panel(null)
	_aktualisiere_fortsetzen()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if _neues_panel.visible or _staende_panel.visible or _optionen_panel.visible:
				_schliesse_panels()
				get_viewport().set_input_as_handled()


func _fortsetzen() -> void:
	if _neuester_stand.is_empty():
		return
	var id: String = String(_neuester_stand["id"])
	var daten: Dictionary = Spielstaende.lade(id)
	if not daten.is_empty():
		_lade_stand(id, daten)


func _starte_neu(karte: String, firmenname: String, schwierigkeit: String, regelwerk: int, einfuehrung: bool = true) -> void:
	Optionen.setze("spiel", "begleiter_aktiv", einfuehrung)
	Optionen.speichere()
	RegelnProtokoll.starte_partie(karte, schwierigkeit, einfuehrung, VERSION)
	MenueUebergabe.setze_neues_spiel(karte, firmenname, schwierigkeit, regelwerk, einfuehrung)
	_wechsel_ins_spiel()


func _lade_stand(slot_id: String, daten: Dictionary) -> void:
	var s_d: Dictionary = daten.get("s", {}) if daten.get("s") is Dictionary else {}
	var prot_name: String = String(daten.get("protokoll", s_d.get("protokoll", "")))
	var karte_l: String = String(daten.get("karte", "buchtal2"))
	var schw_l: String = String(daten.get("schwierigkeit", s_d.get("schwierigkeit", "normal")))
	var einf_l: bool = int(s_d.get("einfuehrung", 1)) != 0
	RegelnProtokoll.fortsetzen_oder_starte(prot_name, karte_l, schw_l, einf_l, VERSION)
	MenueUebergabe.setze_spielstand(slot_id, daten)
	_wechsel_ins_spiel()


func _wechsel_ins_spiel() -> void:
	if ResourceLoader.exists("res://welt/start.tscn"):
		get_tree().change_scene_to_file("res://welt/start.tscn")
