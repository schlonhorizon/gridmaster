# Panel fuer Spielstaende: Laden, Speichern (im Spiel), Autosaves, Loeschen mit Rueckfrage.
class_name SpielstaendePanel
extends PanelContainer

signal laden_gewaehlt(slot_id: String, daten: Dictionary)
signal gespeichert(slot_id: String)
signal zurueck_gewaehlt

var speicher_modus: bool = false
var _liste_box: VBoxContainer
var _status_lbl: Label
var _loesch_dialog: ConfirmationDialog
var _loesch_ziel: String = ""


func _ready() -> void:
	theme_type_variation = &"Fenster"
	_baue_ui()
	aktualisiere()


func _baue_ui() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	add_child(box)

	var titel: Label = Label.new()
	titel.theme_type_variation = &"Titel"
	titel.text = MenueTexte.t("menue.spielstaende")
	box.add_child(titel)

	if speicher_modus:
		var neu_btn: Button = Button.new()
		neu_btn.theme_type_variation = &"KnopfHaupt"
		neu_btn.text = MenueTexte.t("menue.stand.neu_speichern")
		neu_btn.pressed.connect(_speichere_neu)
		box.add_child(neu_btn)

	_status_lbl = Label.new()
	_status_lbl.theme_type_variation = &"Beschriftung"
	box.add_child(_status_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 320)
	box.add_child(scroll)

	_liste_box = VBoxContainer.new()
	_liste_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_box.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_liste_box)

	var b_zurueck: Button = Button.new()
	b_zurueck.theme_type_variation = &"KnopfLeise"
	b_zurueck.text = MenueTexte.t("menue.zurueck")
	b_zurueck.pressed.connect(func() -> void: zurueck_gewaehlt.emit())
	box.add_child(b_zurueck)

	_loesch_dialog = ConfirmationDialog.new()
	_loesch_dialog.ok_button_text = MenueTexte.t("menue.stand.ja")
	_loesch_dialog.cancel_button_text = MenueTexte.t("menue.stand.abbrechen")
	_loesch_dialog.confirmed.connect(_loeschen_bestaetigt)
	add_child(_loesch_dialog)


func aktualisiere() -> void:
	if _liste_box == null:
		return
	for kind: Node in _liste_box.get_children():
		kind.queue_free()
	var staende: Array[Dictionary] = Spielstaende.liste()
	if staende.is_empty():
		var leer: Label = Label.new()
		leer.text = MenueTexte.t("menue.stand.leer")
		_liste_box.add_child(leer)
		return
	for meta: Dictionary in staende:
		_liste_box.add_child(_baue_zeile(meta))


func _baue_zeile(meta: Dictionary) -> PanelContainer:
	var zeile: PanelContainer = PanelContainer.new()
	zeile.theme_type_variation = &"Zeile"
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 12)
	zeile.add_child(hbox)

	var bild_pfad: String = String(meta.get("bild_pfad", ""))
	if not bild_pfad.is_empty():
		var img: Image = Image.load_from_file(bild_pfad)
		if img != null and not img.is_empty():
			var tr: TextureRect = TextureRect.new()
			tr.custom_minimum_size = Vector2(96, 54)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture = ImageTexture.create_from_image(img)
			hbox.add_child(tr)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(info)

	var kopf: String = String(meta.get("firmenname", ""))
	if bool(meta.get("autosave", false)):
		kopf += " [%s]" % MenueTexte.t("menue.stand.autosave")
	elif String(meta["id"]) == "schnell":
		kopf += " [%s]" % MenueTexte.t("menue.stand.schnell")
	var l1: Label = Label.new()
	l1.theme_type_variation = &"Fett"
	l1.text = kopf
	info.add_child(l1)

	var karte_id: String = String(meta.get("karte", ""))
	var karte_schluessel: String = "menue.karte_%s" % karte_id
	var karte_name: String = MenueTexte.t(karte_schluessel)
	if karte_name == karte_schluessel:
		karte_name = karte_id.capitalize()
	var geld_wert: float = float(meta.get("geld", 0.0))
	var geld_txt: String
	if absf(geld_wert) >= 1000.0:
		geld_txt = ("%.2f Mio. €" % (geld_wert / 1000.0)).replace(".", ",")
	else:
		geld_txt = MenueTexte.t("menue.stand.geld", [int(round(geld_wert))])

	var veraltet: bool = bool(meta.get("veraltet", false))
	var l2: Label = Label.new()
	l2.theme_type_variation = &"Beschriftung"
	if veraltet:
		l2.text = MenueTexte.t("menue.stand.veraltet")
	else:
		l2.text = "%s · %s · %s" % [
			karte_name,
			String(meta.get("datum_spiel", "")),
			geld_txt,
		]
	info.add_child(l2)

	var slot_id: String = String(meta["id"])
	if not veraltet:
		if speicher_modus and not bool(meta.get("autosave", false)):
			var b_sp: Button = Button.new()
			b_sp.theme_type_variation = &"KnopfLeise"
			b_sp.text = MenueTexte.t("menue.stand.speichern")
			b_sp.pressed.connect(func() -> void: _speichere_auf(slot_id))
			hbox.add_child(b_sp)

		var b_lad: Button = Button.new()
		b_lad.theme_type_variation = &"KnopfHaupt"
		b_lad.text = MenueTexte.t("menue.stand.laden")
		b_lad.pressed.connect(func() -> void:
			var daten: Dictionary = Spielstaende.lade(slot_id)
			if not daten.is_empty():
				laden_gewaehlt.emit(slot_id, daten)
		)
		hbox.add_child(b_lad)

	var b_del: Button = Button.new()
	b_del.theme_type_variation = &"KnopfLeise"
	b_del.text = MenueTexte.t("menue.stand.loeschen")
	b_del.pressed.connect(func() -> void: _frage_loeschen(slot_id, kopf))
	hbox.add_child(b_del)
	return zeile


func _speichere_neu() -> void:
	var slot_id: String = "stand_%d" % Time.get_unix_time_from_system()
	_speichere_auf(slot_id)


func _speichere_auf(slot_id: String) -> void:
	var daten: Dictionary = MenueUebergabe.hole_laufenden_stand()
	if daten.is_empty():
		return
	var bild: Image = MenueUebergabe.hole_vorschaubild()
	if Spielstaende.speichere(slot_id, daten, bild):
		_status_lbl.text = MenueTexte.t("menue.stand.gespeichert")
		aktualisiere()
		gespeichert.emit(slot_id)


func _frage_loeschen(slot_id: String, anzeige: String) -> void:
	_loesch_ziel = slot_id
	_loesch_dialog.dialog_text = MenueTexte.t("menue.stand.loeschen_frage", [anzeige])
	_loesch_dialog.popup_centered()


func _loeschen_bestaetigt() -> void:
	if not _loesch_ziel.is_empty():
		Spielstaende.loesche(_loesch_ziel)
		_loesch_ziel = ""
		aktualisiere()
