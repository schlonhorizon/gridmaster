# Pausemenue im laufenden Spiel. Nutzt dieselben Panels wie das Hauptmenue.
class_name Pausemenue
extends Control

signal fortgesetzt
signal gespeichert(slot_id: String)
signal spielstand_geladen(slot_id: String, daten: Dictionary)
signal hauptmenue_gewaehlt

var _mitte: CenterContainer
var _haupt_panel: PanelContainer
var _staende_panel: SpielstaendePanel
var _optionen_panel: OptionenPanel
var _status_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MenueTexte.wende_stil_an(self)

	# Sanfter Schleier hinter dem Pausemenue; Klick daneben schliesst das Menue
	var schleier: ColorRect = ColorRect.new()
	schleier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schleier.color = Werte.SCHLEIER
	schleier.gui_input.connect(_on_schleier_input)
	add_child(schleier)

	_mitte = CenterContainer.new()
	_mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mitte)

	_haupt_panel = PanelContainer.new()
	_haupt_panel.theme_type_variation = &"Fenster"
	_mitte.add_child(_haupt_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(300, 0)
	box.add_theme_constant_override(&"separation", 10)
	_haupt_panel.add_child(box)

	var titel: Label = Label.new()
	titel.theme_type_variation = &"Titel"
	titel.text = MenueTexte.t("menue.pause")
	box.add_child(titel)

	_status_lbl = Label.new()
	_status_lbl.theme_type_variation = &"Klein"
	box.add_child(_status_lbl)

	var b_weiter: Button = Button.new()
	b_weiter.theme_type_variation = &"KnopfHaupt"
	b_weiter.text = MenueTexte.t("menue.weiterspielen")
	b_weiter.pressed.connect(_schliessen)
	box.add_child(b_weiter)

	var b_schnell: Button = Button.new()
	b_schnell.theme_type_variation = &"KnopfLeise"
	b_schnell.text = MenueTexte.t("menue.schnellspeichern")
	b_schnell.pressed.connect(_schnellspeichern)
	box.add_child(b_schnell)

	var b_staende: Button = Button.new()
	b_staende.theme_type_variation = &"KnopfLeise"
	b_staende.text = MenueTexte.t("menue.spielstaende")
	b_staende.pressed.connect(func() -> void:
		_staende_panel.aktualisiere()
		_zeige(_staende_panel)
	)
	box.add_child(b_staende)

	var b_opt: Button = Button.new()
	b_opt.theme_type_variation = &"KnopfLeise"
	b_opt.text = MenueTexte.t("menue.optionen")
	b_opt.pressed.connect(func() -> void: _zeige(_optionen_panel))
	box.add_child(b_opt)

	if RegelnProtokoll.aktiv():
		var b_prot: Button = Button.new()
		b_prot.theme_type_variation = &"KnopfLeise"
		b_prot.text = MenueTexte.t("menue.protokoll_oeffnen")
		b_prot.pressed.connect(func() -> void: RegelnProtokoll.oeffne_protokoll())
		box.add_child(b_prot)

	var b_hm: Button = Button.new()
	b_hm.theme_type_variation = &"KnopfLeise"
	b_hm.text = MenueTexte.t("menue.hauptmenue")
	b_hm.pressed.connect(_zum_hauptmenue)
	box.add_child(b_hm)

	var b_ende: Button = Button.new()
	b_ende.theme_type_variation = &"KnopfFlach"
	b_ende.text = MenueTexte.t("menue.beenden")
	b_ende.pressed.connect(func() -> void:
		RegelnProtokoll.beende_partie()
		get_tree().quit()
	)
	box.add_child(b_ende)

	_staende_panel = SpielstaendePanel.new()
	_staende_panel.speicher_modus = true
	_staende_panel.visible = false
	_staende_panel.laden_gewaehlt.connect(func(slot_id: String, daten: Dictionary) -> void:
		RegelnProtokoll.beende_partie()
		var s_d: Dictionary = daten.get("s", {}) if daten.get("s") is Dictionary else {}
		var prot_name: String = String(daten.get("protokoll", s_d.get("protokoll", "")))
		var karte_l: String = String(daten.get("karte", "buchtal2"))
		var schw_l: String = String(daten.get("schwierigkeit", s_d.get("schwierigkeit", "normal")))
		var einf_l: bool = int(s_d.get("einfuehrung", 1)) != 0
		RegelnProtokoll.fortsetzen_oder_starte(prot_name, karte_l, schw_l, einf_l, Hauptmenue.VERSION)
		MenueUebergabe.setze_spielstand(slot_id, daten)
		spielstand_geladen.emit(slot_id, daten)
		_schliessen()
	)
	_staende_panel.gespeichert.connect(func(slot_id: String) -> void:
		gespeichert.emit(slot_id)
	)
	_staende_panel.zurueck_gewaehlt.connect(func() -> void: _zeige(_haupt_panel))
	_mitte.add_child(_staende_panel)

	_optionen_panel = OptionenPanel.new()
	_optionen_panel.visible = false
	_optionen_panel.zurueck_gewaehlt.connect(func() -> void: _zeige(_haupt_panel))
	_mitte.add_child(_optionen_panel)


func _on_schleier_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if not _haupt_panel.visible:
				_zeige(_haupt_panel)
			else:
				_schliessen()


func _zeige(ziel: Control) -> void:
	_haupt_panel.visible = ziel == _haupt_panel
	_staende_panel.visible = ziel == _staende_panel
	_optionen_panel.visible = ziel == _optionen_panel


func _schnellspeichern() -> void:
	var daten: Dictionary = MenueUebergabe.hole_laufenden_stand()
	if daten.is_empty():
		return
	var bild: Image = MenueUebergabe.hole_vorschaubild()
	if Spielstaende.schnellspeichern(daten, bild):
		_status_lbl.text = MenueTexte.t("menue.stand.gespeichert")
		gespeichert.emit("schnell")


func _schliessen() -> void:
	MenueUebergabe.rufe_fortsetzen()
	fortgesetzt.emit()
	queue_free()


func _zum_hauptmenue() -> void:
	RegelnProtokoll.beende_partie()
	MenueUebergabe.loese_spiel_ab()
	hauptmenue_gewaehlt.emit()
	if ResourceLoader.exists("res://menue/hauptmenue.tscn"):
		get_tree().change_scene_to_file("res://menue/hauptmenue.tscn")


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if not _haupt_panel.visible:
				_zeige(_haupt_panel)
			else:
				_schliessen()
			get_viewport().set_input_as_handled()
