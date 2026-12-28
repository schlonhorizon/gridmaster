# Optionen-Panel: Bild, Oberflaeche, Ton, Steuerung, Spiel.
# Wirkt sofort, speichert in user://optionen.cfg, bei Aufloesung/Modus mit 10s Ruecksprung.
class_name OptionenPanel
extends PanelContainer

signal zurueck_gewaehlt

var _tabs: TabContainer
var _warte_aktion: String = ""
var _tasten_knoepfe: Dictionary = {}
var _bild_vorher: Dictionary = {}
var _behalten_dialog: ConfirmationDialog
var _behalten_timer: Timer
var _behalten_rest: int = 10


func _ready() -> void:
	theme_type_variation = &"Fenster"
	Optionen.lade()
	_baue_ui()


func _baue_ui() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	add_child(box)

	var titel: Label = Label.new()
	titel.theme_type_variation = &"Titel"
	titel.text = MenueTexte.t("menue.optionen")
	box.add_child(titel)

	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(560, 360)
	box.add_child(_tabs)

	_tabs.add_child(_baue_bild_tab())
	_tabs.set_tab_title(0, MenueTexte.t("opt.bild"))
	_tabs.add_child(_baue_oberflaeche_tab())
	_tabs.set_tab_title(1, MenueTexte.t("opt.oberflaeche"))
	_tabs.add_child(_baue_ton_tab())
	_tabs.set_tab_title(2, MenueTexte.t("opt.ton"))
	_tabs.add_child(_baue_steuerung_tab())
	_tabs.set_tab_title(3, MenueTexte.t("opt.steuerung"))
	_tabs.add_child(_baue_spiel_tab())
	_tabs.set_tab_title(4, MenueTexte.t("opt.spiel"))

	var b_zurueck: Button = Button.new()
	b_zurueck.theme_type_variation = &"KnopfLeise"
	b_zurueck.text = MenueTexte.t("menue.zurueck")
	b_zurueck.pressed.connect(func() -> void:
		Optionen.speichere()
		zurueck_gewaehlt.emit()
	)
	box.add_child(b_zurueck)

	_behalten_dialog = ConfirmationDialog.new()
	_behalten_dialog.title = MenueTexte.t("opt.behalten_titel")
	_behalten_dialog.ok_button_text = MenueTexte.t("opt.behalten_ja")
	_behalten_dialog.cancel_button_text = MenueTexte.t("opt.behalten_nein")
	_behalten_dialog.confirmed.connect(_bild_behalten)
	_behalten_dialog.canceled.connect(_bild_zuruecksetzen)
	add_child(_behalten_dialog)

	_behalten_timer = Timer.new()
	_behalten_timer.wait_time = 1.0
	_behalten_timer.timeout.connect(_behalten_tick)
	add_child(_behalten_timer)


func _zeile(parent: VBoxContainer, text_schluessel: String, ctrl: Control) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var lbl: Label = Label.new()
	lbl.theme_type_variation = &"Beschriftung"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text = MenueTexte.t(text_schluessel)
	row.add_child(lbl)
	row.add_child(ctrl)
	parent.add_child(row)


func _sofort_anwenden() -> void:
	Optionen.wende_an(get_window())
	Optionen.speichere()


func _baue_bild_tab() -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 8)
	sc.add_child(vb)
	var b: Dictionary = Optionen.hole()["bild"]

	# Monitor
	var mon_opt: OptionButton = OptionButton.new()
	var mon_anz: int = maxi(1, DisplayServer.get_screen_count())
	for i: int in range(mon_anz):
		mon_opt.add_item(str(i + 1), i)
	mon_opt.select(clampi(int(b["monitor"]), 0, mon_anz - 1))
	mon_opt.item_selected.connect(func(idx: int) -> void:
		_mit_ruecksprung(func() -> void: Optionen.setze("bild", "monitor", idx))
	)
	_zeile(vb, "opt.monitor", mon_opt)

	# Aufloesung
	var auf_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.AUFLOESUNGEN.size()):
		auf_opt.add_item(Optionen.AUFLOESUNGEN[i], i)
	var auf_idx: int = Optionen.AUFLOESUNGEN.find(String(b["aufloesung"]))
	auf_opt.select(auf_idx if auf_idx >= 0 else 2)
	auf_opt.item_selected.connect(func(idx: int) -> void:
		_mit_ruecksprung(func() -> void: Optionen.setze("bild", "aufloesung", Optionen.AUFLOESUNGEN[idx]))
	)
	_zeile(vb, "opt.aufloesung", auf_opt)

	# Modus
	var mod_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.MODI.size()):
		mod_opt.add_item(MenueTexte.t("opt.modus." + Optionen.MODI[i]), i)
	var mod_idx: int = Optionen.MODI.find(String(b["modus"]))
	mod_opt.select(mod_idx if mod_idx >= 0 else 0)
	mod_opt.item_selected.connect(func(idx: int) -> void:
		_mit_ruecksprung(func() -> void: Optionen.setze("bild", "modus", Optionen.MODI[idx]))
	)
	_zeile(vb, "opt.modus", mod_opt)

	# VSync
	var vs: CheckButton = CheckButton.new()
	vs.button_pressed = bool(b["vsync"])
	vs.toggled.connect(func(an: bool) -> void:
		Optionen.setze("bild", "vsync", an)
		_sofort_anwenden()
	)
	_zeile(vb, "opt.vsync", vs)

	# FPS
	var fps_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.FPS_WERTE.size()):
		var v: int = Optionen.FPS_WERTE[i]
		fps_opt.add_item(MenueTexte.t("opt.fps_unbegrenzt") if v == 0 else str(v), i)
	var fps_idx: int = Optionen.FPS_WERTE.find(int(b["fps_grenze"]))
	fps_opt.select(fps_idx if fps_idx >= 0 else 0)
	fps_opt.item_selected.connect(func(idx: int) -> void:
		Optionen.setze("bild", "fps_grenze", Optionen.FPS_WERTE[idx])
		_sofort_anwenden()
	)
	_zeile(vb, "opt.fps", fps_opt)

	# Qualitaet
	var q_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.QUALITAETEN.size()):
		q_opt.add_item(MenueTexte.t("opt.qual." + Optionen.QUALITAETEN[i]), i)
	var q_idx: int = Optionen.QUALITAETEN.find(String(b["qualitaet"]))
	q_opt.select(q_idx if q_idx >= 0 else 2)
	q_opt.item_selected.connect(func(idx: int) -> void:
		Optionen.setze("bild", "qualitaet", Optionen.QUALITAETEN[idx])
		_sofort_anwenden()
	)
	_zeile(vb, "opt.qualitaet", q_opt)

	# Schatten
	var sch_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.SCHATTEN_WERTE.size()):
		var sv: String = Optionen.SCHATTEN_WERTE[i]
		sch_opt.add_item(MenueTexte.t("opt.aus") if sv == "aus" else MenueTexte.t("opt.qual." + sv), i)
	var sch_idx: int = Optionen.SCHATTEN_WERTE.find(String(b["schatten"]))
	sch_opt.select(sch_idx if sch_idx >= 0 else 3)
	sch_opt.item_selected.connect(func(idx: int) -> void:
		Optionen.setze("bild", "schatten", Optionen.SCHATTEN_WERTE[idx])
		_sofort_anwenden()
	)
	_zeile(vb, "opt.schatten", sch_opt)

	# MSAA
	var ms_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.MSAA_WERTE.size()):
		var mv: String = Optionen.MSAA_WERTE[i]
		ms_opt.add_item(MenueTexte.t("opt.aus") if mv == "aus" else mv, i)
	var ms_idx: int = Optionen.MSAA_WERTE.find(String(b["msaa"]))
	ms_opt.select(ms_idx if ms_idx >= 0 else 1)
	ms_opt.item_selected.connect(func(idx: int) -> void:
		Optionen.setze("bild", "msaa", Optionen.MSAA_WERTE[idx])
		_sofort_anwenden()
	)
	_zeile(vb, "opt.msaa", ms_opt)

	# SSAO
	var ssao_btn: CheckButton = CheckButton.new()
	ssao_btn.button_pressed = bool(b["ssao"])
	ssao_btn.toggled.connect(func(an: bool) -> void:
		Optionen.setze("bild", "ssao", an)
		_sofort_anwenden()
	)
	_zeile(vb, "opt.ssao", ssao_btn)
	return sc


func _baue_oberflaeche_tab() -> VBoxContainer:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	var o: Dictionary = Optionen.hole()["oberflaeche"]

	var sk_box: HBoxContainer = HBoxContainer.new()
	var sk_sl: HSlider = HSlider.new()
	sk_sl.min_value = 70
	sk_sl.max_value = 150
	sk_sl.step = 5
	sk_sl.custom_minimum_size = Vector2(160, 0)
	sk_sl.value = float(o["ui_skala"])
	var sk_lbl: Label = Label.new()
	sk_lbl.text = "%d %%" % int(o["ui_skala"])
	sk_sl.value_changed.connect(func(v: float) -> void:
		sk_lbl.text = "%d %%" % int(v)
		Optionen.setze("oberflaeche", "ui_skala", int(v))
		_sofort_anwenden()
	)
	sk_box.add_child(sk_sl)
	sk_box.add_child(sk_lbl)
	_zeile(vb, "opt.skala", sk_box)

	var ani: CheckButton = CheckButton.new()
	ani.button_pressed = bool(o["animationen"])
	ani.toggled.connect(func(an: bool) -> void:
		Optionen.setze("oberflaeche", "animationen", an)
		_sofort_anwenden()
	)
	_zeile(vb, "opt.animationen", ani)

	var kt: HSlider = HSlider.new()
	kt.min_value = 0.5
	kt.max_value = 2.0
	kt.step = 0.1
	kt.custom_minimum_size = Vector2(180, 0)
	kt.value = float(o["kamera_tempo"])
	kt.value_changed.connect(func(v: float) -> void:
		Optionen.setze("oberflaeche", "kamera_tempo", v)
		_sofort_anwenden()
	)
	_zeile(vb, "opt.kamera_tempo", kt)

	var rs: CheckButton = CheckButton.new()
	rs.button_pressed = bool(o["rand_scrollen"])
	rs.toggled.connect(func(an: bool) -> void:
		Optionen.setze("oberflaeche", "rand_scrollen", an)
		_sofort_anwenden()
	)
	_zeile(vb, "opt.rand_scrollen", rs)
	return vb


func _baue_ton_tab() -> VBoxContainer:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	var ton: Dictionary = Optionen.hole()["ton"]
	for paar: Array in [["gesamt", "opt.ton_gesamt"], ["musik", "opt.ton_musik"], ["effekte", "opt.ton_effekte"], ["umgebung", "opt.ton_umgebung"]]:
		var k: String = String(paar[0])
		var sl: HSlider = HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.custom_minimum_size = Vector2(200, 0)
		sl.value = float(ton[k])
		sl.value_changed.connect(func(v: float) -> void:
			Optionen.setze("ton", k, v)
			_sofort_anwenden()
		)
		_zeile(vb, String(paar[1]), sl)
	return vb


func _baue_steuerung_tab() -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 6)
	sc.add_child(vb)

	var st: Dictionary = Optionen.hole()["steuerung"]
	for aktion: String in Optionen.STANDARD_TASTEN:
		var btn: Button = Button.new()
		btn.theme_type_variation = &"KnopfLeise"
		btn.custom_minimum_size = Vector2(140, 0)
		btn.text = Optionen.tasten_name(int(st.get(aktion, Optionen.STANDARD_TASTEN[aktion])))
		btn.pressed.connect(func() -> void:
			_warte_aktion = aktion
			btn.text = MenueTexte.t("opt.taste_druecken")
		)
		_tasten_knoepfe[aktion] = btn
		_zeile(vb, "opt.taste." + aktion, btn)

	var reset_btn: Button = Button.new()
	reset_btn.theme_type_variation = &"KnopfLeise"
	reset_btn.text = MenueTexte.t("opt.tasten_zurueck")
	reset_btn.pressed.connect(func() -> void:
		Optionen.steuerung_zuruecksetzen()
		Optionen.speichere()
		_aktualisiere_tasten_labels()
	)
	vb.add_child(reset_btn)
	return sc


func _baue_spiel_tab() -> VBoxContainer:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	var sp: Dictionary = Optionen.hole()["spiel"]

	var as_opt: OptionButton = OptionButton.new()
	for i: int in range(Optionen.AUTOSAVE_WERTE.size()):
		var v: int = Optionen.AUTOSAVE_WERTE[i]
		as_opt.add_item(MenueTexte.t("opt.aus") if v == 0 else MenueTexte.t("opt.autosave_monate", [v]), i)
	var as_idx: int = Optionen.AUTOSAVE_WERTE.find(int(sp["autosave_abstand"]))
	as_opt.select(as_idx if as_idx >= 0 else 2)
	as_opt.item_selected.connect(func(idx: int) -> void:
		Optionen.setze("spiel", "autosave_abstand", Optionen.AUTOSAVE_WERTE[idx])
		_sofort_anwenden()
	)
	_zeile(vb, "opt.autosave", as_opt)

	var pe: CheckButton = CheckButton.new()
	pe.button_pressed = bool(sp["pause_bei_ereignis"])
	pe.toggled.connect(func(an: bool) -> void:
		Optionen.setze("spiel", "pause_bei_ereignis", an)
		_sofort_anwenden()
	)
	_zeile(vb, "opt.pause_ereignis", pe)

	# Aiden (fest in den Optionen, im Hauptmenue und im Pausemenue)
	var beg_aktiv: bool = bool(sp.get("begleiter_aktiv", true))
	var hat_begleiter: bool = _hat_aktiven_begleiter()
	if hat_begleiter:
		var beg_sk: Script = load("res://ui/begleiter/begleiter.gd")
		if beg_sk != null:
			beg_aktiv = not bool(beg_sk.call("aus"))

	var beg_btn: CheckButton = CheckButton.new()
	beg_btn.name = "AidenSchalter"
	beg_btn.button_pressed = beg_aktiv
	beg_btn.toggled.connect(func(an: bool) -> void:
		Optionen.setze("spiel", "begleiter_aktiv", an)
		_sofort_anwenden()
		if _hat_aktiven_begleiter():
			var beg_sk: Script = load("res://ui/begleiter/begleiter.gd")
			if beg_sk != null:
				beg_sk.call("schalte", an)
	)
	_zeile(vb, "opt.begleiter_an", beg_btn)

	var b_nochmal: Button = Button.new()
	b_nochmal.name = "AidenNochmal"
	b_nochmal.theme_type_variation = &"KnopfLeise"
	b_nochmal.text = MenueTexte.t("opt.begleiter_nochmal")
	b_nochmal.pressed.connect(func() -> void:
		Optionen.setze("spiel", "begleiter_aktiv", true)
		_sofort_anwenden()
		beg_btn.set_pressed_no_signal(true)
		if _hat_aktiven_begleiter():
			var beg_sk: Script = load("res://ui/begleiter/begleiter.gd")
			if beg_sk != null:
				beg_sk.call("von_vorn")
	)
	vb.add_child(b_nochmal)

	if RegelnProtokoll.aktiv():
		var b_prot: Button = Button.new()
		b_prot.name = "ProtokollOeffnen"
		b_prot.theme_type_variation = &"KnopfLeise"
		b_prot.text = MenueTexte.t("menue.protokoll_oeffnen")
		b_prot.pressed.connect(func() -> void: RegelnProtokoll.oeffne_protokoll())
		vb.add_child(b_prot)

	return vb


func _hat_aktiven_begleiter() -> bool:
	return (
		not MenueUebergabe.hole_laufenden_stand().is_empty()
		and get_tree() != null
		and get_tree().root.has_node("Spiel")
		and ResourceLoader.exists("res://ui/begleiter/begleiter.gd")
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if _warte_aktion.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		Optionen.setze("steuerung", _warte_aktion, int(kev.physical_keycode))
		_warte_aktion = ""
		_sofort_anwenden()
		_aktualisiere_tasten_labels()
		get_viewport().set_input_as_handled()


func _aktualisiere_tasten_labels() -> void:
	var st: Dictionary = Optionen.hole()["steuerung"]
	for aktion: String in _tasten_knoepfe:
		var btn: Button = _tasten_knoepfe[aktion]
		btn.text = Optionen.tasten_name(int(st.get(aktion, Optionen.STANDARD_TASTEN[aktion])))


func _mit_ruecksprung(aenderung: Callable) -> void:
	_bild_vorher = (Optionen.hole()["bild"] as Dictionary).duplicate()
	aenderung.call()
	Optionen.wende_an(get_window())
	_behalten_rest = 10
	_behalten_dialog.dialog_text = MenueTexte.t("opt.behalten_text", [_behalten_rest])
	_behalten_dialog.popup_centered()
	_behalten_timer.start()


func _behalten_tick() -> void:
	_behalten_rest -= 1
	if _behalten_rest <= 0:
		_bild_zuruecksetzen()
	else:
		_behalten_dialog.dialog_text = MenueTexte.t("opt.behalten_text", [_behalten_rest])


func _bild_behalten() -> void:
	_behalten_timer.stop()
	_bild_vorher.clear()
	Optionen.speichere()


func _bild_zuruecksetzen() -> void:
	_behalten_timer.stop()
	_behalten_dialog.hide()
	if not _bild_vorher.is_empty():
		Optionen.hole()["bild"] = _bild_vorher.duplicate()
		_bild_vorher.clear()
		Optionen.wende_an(get_window())
		Optionen.speichere()
