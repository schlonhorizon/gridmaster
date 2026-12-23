# Hauptmenue vor der lebendigen Spielwelt (buchtal mit gleitender Kamera und Tag/Nacht).
class_name Hauptmenue
extends Control

var _haupt_box: VBoxContainer
var _neues_panel: NeuesSpielPanel
var _staende_panel: SpielstaendePanel
var _optionen_panel: OptionenPanel
var _fortsetzen_btn: Button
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

	var rahmen: MarginContainer = MarginContainer.new()
	rahmen.set_anchors_preset(Control.PRESET_FULL_RECT)
	rahmen.add_theme_constant_override(&"margin_left", 64)
	rahmen.add_theme_constant_override(&"margin_top", 64)
	rahmen.add_theme_constant_override(&"margin_right", 64)
	rahmen.add_theme_constant_override(&"margin_bottom", 64)
	flaeche.add_child(rahmen)

	var spalten: HBoxContainer = HBoxContainer.new()
	spalten.add_theme_constant_override(&"separation", 48)
	rahmen.add_child(spalten)

	# Linke Spalte: Titel und Hauptaktionen
	_haupt_box = VBoxContainer.new()
	_haupt_box.custom_minimum_size = Vector2(320, 0)
	_haupt_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_haupt_box.add_theme_constant_override(&"separation", 12)
	spalten.add_child(_haupt_box)

	var titel: Label = Label.new()
	titel.theme_type_variation = &"Titel"
	titel.text = MenueTexte.t("menue.titel")
	_haupt_box.add_child(titel)

	var unter: Label = Label.new()
	unter.theme_type_variation = &"Beschriftung"
	unter.text = MenueTexte.t("menue.untertitel")
	_haupt_box.add_child(unter)

	_fortsetzen_btn = Button.new()
	_fortsetzen_btn.theme_type_variation = &"KnopfHaupt"
	_fortsetzen_btn.text = MenueTexte.t("menue.fortsetzen")
	_fortsetzen_btn.pressed.connect(_fortsetzen)
	_haupt_box.add_child(_fortsetzen_btn)

	_fortsetzen_info = Label.new()
	_fortsetzen_info.theme_type_variation = &"Beschriftung"
	_haupt_box.add_child(_fortsetzen_info)

	var b_neu: Button = Button.new()
	b_neu.theme_type_variation = &"KnopfLeise"
	b_neu.text = MenueTexte.t("menue.neues_spiel")
	b_neu.pressed.connect(func() -> void: _zeige_panel(_neues_panel))
	_haupt_box.add_child(b_neu)

	var b_staende: Button = Button.new()
	b_staende.theme_type_variation = &"KnopfLeise"
	b_staende.text = MenueTexte.t("menue.spielstaende")
	b_staende.pressed.connect(func() -> void:
		_staende_panel.aktualisiere()
		_zeige_panel(_staende_panel)
	)
	_haupt_box.add_child(b_staende)

	var b_opt: Button = Button.new()
	b_opt.theme_type_variation = &"KnopfLeise"
	b_opt.text = MenueTexte.t("menue.optionen")
	b_opt.pressed.connect(func() -> void: _zeige_panel(_optionen_panel))
	_haupt_box.add_child(b_opt)

	var b_ende: Button = Button.new()
	b_ende.theme_type_variation = &"KnopfLeise"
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

	_aktualisiere_fortsetzen()


func _aktualisiere_fortsetzen() -> void:
	_neuester_stand = Spielstaende.neuester()
	var hat_stand: bool = not _neuester_stand.is_empty()
	_fortsetzen_btn.visible = hat_stand
	_fortsetzen_info.visible = hat_stand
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


func _fortsetzen() -> void:
	if _neuester_stand.is_empty():
		return
	var id: String = String(_neuester_stand["id"])
	var daten: Dictionary = Spielstaende.lade(id)
	if not daten.is_empty():
		_lade_stand(id, daten)


func _starte_neu(karte: String, firmenname: String, schwierigkeit: String, regelwerk: int) -> void:
	MenueUebergabe.setze_neues_spiel(karte, firmenname, schwierigkeit, regelwerk)
	_wechsel_ins_spiel()


func _lade_stand(slot_id: String, daten: Dictionary) -> void:
	MenueUebergabe.setze_spielstand(slot_id, daten)
	_wechsel_ins_spiel()


func _wechsel_ins_spiel() -> void:
	if ResourceLoader.exists("res://welt/start.tscn"):
		get_tree().change_scene_to_file("res://welt/start.tscn")
