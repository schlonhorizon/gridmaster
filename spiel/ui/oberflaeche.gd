class_name Oberflaeche
extends CanvasLayer
## Alle Leisten und Fenster ueber der Welt.

var bed: Bedienung
var fahnen: Fahnen
var flaeche := Control.new()
var kopf := Kopf.new()
var schilder := Schilder.new()
var baumenue := Baumenue.new()
var infokarte := Infokarte.new()
var tafel := Tafel.new()
var merkzettel := Merkzettel.new()
var nachrichten := Nachrichten.new()
var fenster := Fenster.new()
var anfrage := Anfragefenster.new()
var bilder := Modellbilder.new()
var rad := Rad.new()
var firma := Firma.new()
var brett := Klemmbrett.new()
var lehre := Einfuehrung.new()
var netzplan := Netzplan.new()
var legende := Legende.new()
var land: Land
var _aktion_rad: Dictionary = {}
var _links := Thema.stapel(8)
var _aktion_baumenue := ""
var _aktion_fenster: Dictionary = {}
var _aktion_symbol: Dictionary = {}
var _bilanz_schluessel := ""
var _werkzeug := ""
## Fenster, die nacheinander aufgehen sollen
var _warten: Array[Callable] = []


func _ready() -> void:
	flaeche.theme = Thema.thema()
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flaeche)
	netzplan.bed = bed
	netzplan.land = land
	flaeche.add_child(netzplan)
	schilder.bed = bed
	schilder.fahnen = fahnen
	flaeche.add_child(schilder)

	nachrichten.bed = bed
	flaeche.add_child(nachrichten)
	nachrichten.anfrage_auf.connect(anfrage.zeige)
	nachrichten.ueber.connect(func(a: Dictionary) -> void: _aktion_symbol = a)
	bed.anfrage_auf.connect(anfrage.zeige)
	bed.meldung.connect(nachrichten.melde)

	_links.position = Vector2(12, Kopf.HOCH + 10)
	flaeche.add_child(_links)
	tafel.bed = bed
	_links.add_child(lehre)
	_links.add_child(tafel)
	schilder.lehre = lehre
	tafel.bauen_gewuenscht.connect(nimm)

	flaeche.add_child(baumenue)
	baumenue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 10)
	baumenue.grow_horizontal = Control.GROW_DIRECTION_BOTH
	baumenue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	baumenue.gewaehlt.connect(nimm)
	baumenue.ueber.connect(_ueber_baumenue)
	flaeche.add_child(infokarte)

	flaeche.add_child(legende)
	legende.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	legende.offset_top -= 128
	legende.offset_bottom -= 128

	rad.bed = bed
	flaeche.add_child(rad)
	rad.ueber.connect(func(a: Dictionary) -> void: _aktion_rad = a)
	bed.rad_auf.connect(rad.auf)
	bed.rad_zu.connect(rad.zu)

	merkzettel.bed = bed
	flaeche.add_child(merkzettel)

	anfrage.bed = bed
	anfrage.fahnen = fahnen
	anfrage.ueber.connect(func(a: Dictionary) -> void: _aktion_fenster = a)
	anfrage.entschieden.connect(_entschieden)
	flaeche.add_child(anfrage)
	flaeche.add_child(firma)
	brett.bed = bed
	flaeche.add_child(brett)
	flaeche.add_child(fenster)
	for f: Fenster in [fenster, anfrage, firma, brett]:
		f.zu_gemacht.connect(_naechstes.call_deferred)

	flaeche.add_child(kopf)
	kopf.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	kopf.netzplan.connect(func() -> void: bed.kamera.plan_an = not bed.kamera.plan_an)
	kopf.menue.connect(menue)
	kopf.firma.connect(_oeffne.bind(firma))
	kopf.klemmbrett.connect(_oeffne.bind(brett))

	add_child(bilder)
	bilder.fertig.connect(func(k: String) -> void:
		baumenue.setze_bild(k)
		nachrichten.frische_auf())
	var alle: Array[String] = []
	for k: String in Spiel.arten:
		alle.append(k)
	bilder.male(alle)

	Spiel.stand_neu.connect(frische_auf)
	Spiel.spiel_neu.connect(func() -> void:
		_warten.clear()
		bed.waehle("", ""))
	Spiel.ereignisse.connect(_ereignisse)
	Spiel.sturm_los.connect(_sturm)
	bed.auswahl_neu.connect(frische_auf)
	frische_auf()


func frische_auf() -> void:
	baumenue.frische_auf(bed.bauen.werkzeug)


## Bauwerk in die Hand nehmen, "" legt es weg.
func nimm(k: String) -> void:
	if k.is_empty():
		bed.brich_ab()
	else:
		var warum := Baumenue.sperre(k)
		if warum:
			nachrichten.melde(warum, Thema.ROT)
			return
		bed.waehle("", "")
		bed.kamera.plan_an = false
		bed.bauen.nimm(k)
	frische_auf()


func _ueber_baumenue(k: String) -> void:
	_aktion_baumenue = k
	infokarte.zeige(k)
	if k:
		infokarte.stelle(baumenue.mitte_von(k), baumenue.global_position.y)


## Esc: eins nach dem anderen schliessen, zuletzt das Menue.
func zurueck() -> void:
	if rad.visible:
		rad.zu()
	elif anfrage.visible:
		anfrage.schliesse()
	elif firma.visible:
		firma.schliesse()
	elif brett.visible:
		brett.schliesse()
	elif fenster.visible:
		if fenster.weg_klickbar:
			fenster.schliesse()
	elif bed.bauen.werkzeug or not bed.bauen.zug.is_empty():
		bed.brich_ab()
	elif not bed.auswahl.is_empty():
		bed.waehle("", "")
	else:
		menue()


func _process(_dt: float) -> void:
	if _werkzeug != bed.bauen.werkzeug:
		_werkzeug = bed.bauen.werkzeug
		frische_auf()
	var k := bed.kamera
	kopf.setze_plan(k.plan_an)
	## Umbrechende Texte kennen ihre Hoehe erst im naechsten Bild, darum laufend anpassen.
	_links.size = _links.get_combined_minimum_size()
	schilder.gesperrt.assign([kopf.get_global_rect(), nachrichten.symbolflaeche(), baumenue.get_global_rect()])
	if k.plan > 0.95:
		lehre.merke_plan()
	legende.visible = k.plan > 0.5
	legende.modulate.a = smoothstep(0.5, 1.0, k.plan)
	netzplan.gesperrt.assign(schilder.gesperrt)
	netzplan.gesperrt.append(legende.get_global_rect())
	_bilanz()


# ---------- Bilanz mit Vorschau ----------
## Woran die Maus gerade ist und was es an der Bilanz aendern wuerde.
func _aktion() -> Dictionary:
	if not _aktion_fenster.is_empty():
		return _aktion_fenster
	if not _aktion_rad.is_empty():
		return _aktion_rad
	if _aktion_baumenue:
		return {art = "bauen", k = _aktion_baumenue}
	if not _aktion_symbol.is_empty():
		return _aktion_symbol
	if bed.bauen.werkzeug:
		var a := {art = "bauen", k = bed.bauen.werkzeug}
		if bed.bauen.platz != Vector2.INF and bed.bauen.grund.is_empty():
			a.x = bed.bauen.platz.x
			a.z = bed.bauen.platz.y
		return a
	if not bed.bauen.zug.is_empty():
		## Beim Ziehen zaehlt, wer am anderen Ende noch wartet.
		for id: String in [bed.bauen.zug.nach, bed.bauen.zug.von]:
			if id and Spiel.leitungen_von(id).is_empty():
				return {art = "ort", id = id}
		return {}
	match str(bed.unter.get("art", "")):
		"ort":
			return {art = "ort", id = bed.unter.id}
		"anfrage":
			return {art = "anfrage", id = bed.unter.id, platz = bed.unter.platz}
	return {}


func _bilanz() -> void:
	var a := _aktion()
	var schluessel := "%s|%d|%d" % [a, int(Spiel.zeit * 4.0), Spiel.stand_nummer()]
	if schluessel == _bilanz_schluessel:
		return
	_bilanz_schluessel = schluessel
	var jetzt := Spiel.bilanz()
	var danach := Spiel.vorschau(a) if not a.is_empty() else {}
	if not danach.is_empty():
		var anders := false
		for z: String in ["sicher", "mittel", "bedarf_max"]:
			anders = anders or absf(float(danach[z]) - float(jetzt[z])) > 0.04
		if not anders:
			danach = {}
	kopf.bilanz.setze(jetzt, danach)


# ---------- Ereignisse ----------
func _zeige_ort(id: String) -> Callable:
	return func() -> void:
		if not Spiel.ort(id).is_empty():
			bed.zeige("ort", id)


func _ereignisse(liste: Array) -> void:
	for e: Dictionary in liste:
		match str(e.t):
			"done":
				var p: Dictionary = e.p
				if p.t == "site":
					var w := Spiel.ort(str(p.id))
					if not w.is_empty():
						nachrichten.melde(Texte.t("meldung.fertig", [w.n]), Thema.GRUEN, _zeige_ort(w.id))
				else:
					var l := Spiel.leitung(int(p.id))
					if not l.is_empty():
						nachrichten.melde(Texte.t("meldung.fertig" if p.t == "line" else "meldung.repariert", [Merkzettel.name_linie(l)]), Thema.GRUEN, func() -> void:
							if not Spiel.leitung(int(p.id)).is_empty():
								bed.zeige("linie", int(p.id)))
			"join":
				var b := float(e.get("b", 0.0))
				nachrichten.melde(Texte.t("meldung.anschluss_geld", [Spiel.ort(e.id).n, Texte.geld_vz(b)]) if b > 0.0 else Texte.t("meldung.anschluss", [Spiel.ort(e.id).n]), Thema.GRUEN, _zeige_ort(e.id))
			"feed":
				nachrichten.melde(Texte.t("meldung.einspeisung", [Spiel.ort(e.id).n]), Thema.GRUEN, _zeige_ort(e.id))
			"ask":
				nachrichten.melde(Texte.t("meldung.fragt", [Spiel.ort(e.id).n]), Thema.GELB, _zeige_ort(e.id))
			"anfrage":
				var id: String = e.id
				_zeige_bald(func() -> void: anfrage.zeige(id))
			"ziel":
				nachrichten.melde(Texte.t("meldung.ziel", [Texte.t("ziel." + e.id)]), Thema.GELB)
			"weg":
				nachrichten.melde(Texte.t("meldung.weg", [e.n]), Thema.ROT)
			"hitze":
				nachrichten.melde(Texte.t("meldung.hitze"), Thema.GELB)
			"wachs":
				nachrichten.melde(Texte.t("meldung.wachstum"), Thema.GELB)
			"krisend":
				nachrichten.melde(Texte.t("meldung.krisenende"), Thema.GRUEN)
			"vertrag":
				nachrichten.melde(Texte.t("meldung.vertrag", [Texte.t("quelle." + e.k)]), Thema.GELB)
			"warn":
				if int(Spiel.s.m) < 12:
					_zeige_bald(func() -> void: _hinweis("fenster.sturm", "fenster.sturm_text", [], "fenster.netz_pruefen", "netz"))
				else:
					nachrichten.melde(Texte.t("meldung.warnung"), Thema.GELB)
			"krise":
				_zeige_bald(func() -> void: _hinweis("fenster.krise", "fenster.krise_text", [int(Spiel.s.px.gas)], "fenster.werke_ansehen", "werke"))
			"over":
				_warten.clear()
				_zeige_bald(_pleite)


func _sturm(ids: Array) -> void:
	var l := Spiel.leitung(ids[0])
	nachrichten.melde(Texte.t("meldung.sturm_1", [Merkzettel.name_linie(l)]) if ids.size() == 1 else Texte.t("meldung.sturm_n", [ids.size()]), Thema.ROT)
	bed.zeige("linie", ids[0])


func _entschieden(name_: String, id: String, platz: int) -> void:
	if platz < 0:
		nachrichten.melde(Texte.t("meldung.abgesagt", [name_]), Thema.LEISE)
	elif id.is_empty():
		nachrichten.melde(Texte.t("meldung.platz_weg"), Thema.ROT)
	else:
		nachrichten.melde(Texte.t("meldung.zusage", [name_]), Thema.GRUEN, _zeige_ort(id))
		bed.zeige("ort", id)


## Fenster kommen nacheinander, nie zwei uebereinander.
func _zeige_bald(f: Callable) -> void:
	_warten.append(f)
	_naechstes.call_deferred()


func _naechstes() -> void:
	if not _warten.is_empty() and not _fenster_offen():
		(_warten.pop_front() as Callable).call()


func _hinweis(kopf_: String, text_: String, werte: Array, knopf_: String, reiter: String) -> void:
	fenster.oeffne(480)
	fenster.titel(Texte.t(kopf_))
	fenster.satz(Texte.t(text_, werte))
	fenster.knoepfe([[Texte.t(knopf_), func() -> void:
		fenster.schliesse()
		brett.zeige(reiter)], [Texte.t("knopf.verstanden"), fenster.schliesse, true]])


func _pleite() -> void:
	Spiel.tempo = 0
	fenster.oeffne(480, 0.55)
	fenster.weg_klickbar = false
	fenster.titel(Texte.t("fenster.pleite"), "", false)
	fenster.satz(Texte.t("fenster.pleite_text"))
	fenster.knoepfe([[Texte.t("knopf.neues_spiel"), _neues_spiel, true]])


func _neues_spiel() -> void:
	fenster.schliesse()
	Spiel.neues_spiel()
	willkommen()


func _fenster_offen() -> bool:
	return fenster.visible or anfrage.visible or firma.visible or brett.visible


func _oeffne(f: Fenster) -> void:
	if not _fenster_offen():
		bed.brich_ab()
		rad.zu()
		f.call("zeige")


## Ein Spielstand kann schon verloren sein, wenn er geladen wird.
func zeige_pleite() -> void:
	_zeige_bald(_pleite)


func willkommen() -> void:
	_zeige_bald(func() -> void:
		fenster.oeffne(500)
		fenster.titel(Texte.t("fenster.willkommen"), "", false)
		fenster.satz(Texte.t("fenster.willkommen_text"))
		fenster.knoepfe([[Texte.t("knopf.los"), fenster.schliesse, true]]))


func menue() -> void:
	if _fenster_offen():
		return
	fenster.oeffne(300)
	fenster.titel(Texte.t("spiel.name"))
	fenster.inhalt.add_child(Thema.knopf(Texte.t("knopf.weiter"), fenster.schliesse, true))
	var neu := Thema.knopf(Texte.t("knopf.neues_spiel"), Callable())
	neu.pressed.connect(func() -> void:
		if neu.has_meta("sicher"):
			_neues_spiel()
		else:
			neu.set_meta("sicher", true)
			neu.text = Texte.t("knopf.sicher_neu"))
	fenster.inhalt.add_child(neu)
	fenster.inhalt.add_child(Thema.knopf(Texte.t("knopf.beenden"), func() -> void:
		Spiel.speichere()
		get_tree().quit()))
