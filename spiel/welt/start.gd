extends Node3D
## Setzt Welt, Bedienung und Oberflaeche zusammen.

var land := Land.new()
var kamera := Spielkamera.new()
var licht := Licht.new()
var orte := Orte.new()
var leitungen := Leitungen.new()
var baeume := Baeume.new()
var verkehr := Verkehr.new()
var mauern := Mauern.new()
var wetter := Wetter.new()
var bauen := Bauen.new()
var planbild := Planbild.new()
var fahnen := Fahnen.new()
var bed := Bedienung.new()
var ui := Oberflaeche.new()
var probe := Probe.new()
var _zuletzt := 1


func _ready() -> void:
	Fehlerbuch.richte_ein()
	var p := Probe.parameter()
	Spiel.speichern_an = not p.has("stand") and not p.has("tu") or p.has("speichern")
	if MenueUebergabe.hat_auftrag() or not p.has("stand") and not p.has("tu"):
		Spiel.uebernimm_auftrag()
	else:
		## --stand=<Datei> laedt nur die Welt oder einen ganzen Spielstand. Der kennt seine Karte, sonst sagt --karte=nordland12, welches Gelaende dazugehoert.
		var datei: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p.stand)) if p.has("stand") else {}
		Spiel.karte_id = p.get("karte", datei.get("karte", Spiel.beste_karte()))
		Spiel.bereite_vor()
		var stand: Dictionary = datei.get("s", datei) if p.has("stand") else Spiel.R.neues_spiel(77, Spiel.REGELWERK)
		RegelnHandel.stelle_netzanschluss_sicher(stand)
		Spiel.setze_stand(stand)
	if not InputMap.has_action("netzplan"):
		Optionen._wende_steuerung_an()
	add_child(licht)
	add_child(land)
	land.baue()
	for k: Node in [orte, leitungen, baeume, wetter, bauen, bed, verkehr]:
		k.set("land", land)
	baeume.leitungen = leitungen
	baeume.verkehr = verkehr
	verkehr.orte = orte
	mauern.land = land
	mauern.verkehr = verkehr
	mauern.orte = orte
	leitungen.trassen.orte = orte
	planbild.land = land
	planbild.orte = orte
	planbild.leitungen = leitungen
	planbild.baeume = baeume
	leitungen.einfach = Ansicht.hole("leitungen_einfach", false)
	for k: Node in [bauen, bed]:
		k.set("kamera", kamera)
		k.set("orte", orte)
	bed.leitungen = leitungen
	bed.bauen = bauen
	bed.fahnen = fahnen
	fahnen.orte = orte
	fahnen.kamera = kamera
	for k: Node in [orte, leitungen, verkehr, mauern, baeume, wetter, fahnen]:
		add_child(k)
	_alles_neu()
	add_child(kamera)
	kamera.make_current()
	kamera.richte_ein()
	add_child(bauen)
	add_child(planbild)
	add_child(bed)
	ui.bed = bed
	ui.fahnen = fahnen
	ui.land = land
	ui.start = self
	add_child(ui)
	Ton.welt.betrete(land, kamera, wetter)
	Spiel.spiel_neu.connect(_alles_neu)
	Spiel.tempo_neu.connect(func() -> void:
		if Spiel.tempo > 0:
			_zuletzt = Spiel.tempo)
	Spiel.stand_neu.connect(_gleiche_ab)
	if Ideen.an("licht_an"):
		Spiel.ereignisse.connect(func(liste: Array) -> void:
			for x: Dictionary in liste:
				if x.t == "join":
					orte.licht_an(x.id))
	probe.start = self
	add_child(probe)
	if Spiel.s.over:
		ui.zeige_pleite()
	probe.laufe(p)
	MenueUebergabe.registriere_spiel(Spiel.paket, _vorschaubild)
	wende_optionen_an()
	if (not p.has("tu") or p.has("willkommen")) and int(Spiel.s.m) == 0 and (Spiel.s.lines as Array).is_empty():
		ui.willkommen()


func _exit_tree() -> void:
	Spiel.verlasse(_vorschaubild() if ui.vorher else MenueUebergabe.hole_vorschaubild())


## Bild fuer den Spielstand. Bei offenem Pausemenue das Bild von davor.
func _vorschaubild() -> Image:
	var b: Image = ui.vorher if ui.vorher else get_viewport().get_texture().get_image()
	## So klein, wie die Liste es zeigt. Groessere Bilder schieben dort die Knoepfe aus der Zeile.
	b = b.duplicate()
	b.resize(144, 81, Image.INTERPOLATE_LANCZOS)
	return b


func wende_optionen_an() -> void:
	var o: Dictionary = Optionen.hole()
	Stil.bewegt = o.oberflaeche.animationen
	Stil.groesse = clampf(float(o.oberflaeche.ui_skala) / 100.0, 0.7, 1.5)
	Stil.passe_an(get_window())
	kamera.schnell = float(o.oberflaeche.kamera_tempo)
	kamera.am_rand = o.oberflaeche.rand_scrollen
	licht.stelle_ein(o.bild)


func _alles_neu() -> void:
	land.besitz_sofort()
	orte.gleiche_ab(true)
	verkehr.gleiche_ab(true)
	leitungen.gleiche_ab()
	fahnen.gleiche_ab()
	land.zeichne()
	mauern.gleiche_ab()
	if baeume.get_child_count() == 0:
		baeume.baue()
	else:
		baeume.pflanze()


func _gleiche_ab() -> void:
	orte.gleiche_ab()
	verkehr.gleiche_ab()
	leitungen.gleiche_ab()
	fahnen.gleiche_ab()
	land.zeichne()
	mauern.gleiche_ab()
	baeume.pflanze()
	bauen.erneuere()


func _process(dt: float) -> void:
	wetter.stelle(dt, kamera)
	leitungen.weite = kamera.weite
	licht.stelle(dt, kamera, wetter.sturm)
	## Der fertige Netzplan verdeckt die Welt ganz, dann muss sie niemand zeichnen.
	get_viewport().disable_3d = kamera.plan >= 1.0
	for f: String in Spiel.felder():
		var w := 0.0
		if Spiel.gehoert(f):
			w = 0.13
		elif Spiel.am_rand(f):
			w = 0.9 if bed.gewaehlt("feld", f) or bed.unter.get("id") is String and bed.unter.id == f else 0.5
		land.zeige_grenze(f, 0.0 if ui.foto.visible else w * (1.0 - kamera.plan))


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	if (e as InputEventKey).keycode == KEY_P and Ideen.an("fotomodus"):
		if ui.foto.visible:
			ui.foto.schliesse()
		elif Spiel.halt == 0:
			ui.fotografiere()
		return
	if ui.foto.visible and (e as InputEventKey).keycode != KEY_ESCAPE:
		return
	if (e as InputEventKey).keycode == KEY_L:
		ui.leiste.karten.vereinfache(not leitungen.einfach)
		return
	if (e as InputEventKey).keycode == KEY_G and Ideen.an("planungsmodus") and Spiel.halt == 0 and Begleiter.frei():
		Spiel.planung.an = not Spiel.planung.an
		return
	if e.is_action("netzplan"):
		kamera.plan_an = not kamera.plan_an
	elif e.is_action("bauen"):
		ui.leiste.oeffne("" if ui.leiste.bereich == "bauen" else "bauen")
	elif e.is_action("leitwarte") or e.is_action("entwicklung"):
		var b := "leitwarte" if e.is_action("leitwarte") else "entwicklung"
		if Spiel.halt == 0:
			ui.leiste.oeffne("" if ui.leiste.bereich == b else b)
	elif e.is_action("menue") or (e as InputEventKey).keycode == KEY_ESCAPE:
		ui.zurueck()
	elif e.is_action("schnellspeichern"):
		if Spiel.speichern_an and Spielstaende.schnellspeichern(Spiel.paket(), _vorschaubild()):
			ui.meldungen.melde(Texte.t("meldung.gespeichert"), Werte.GUT)
	elif Spiel.halt == 0:
		if e.is_action("pause"):
			Spiel.tempo = 0 if Spiel.tempo > 0 else _zuletzt
		for i in [1, 2, 3]:
			if e.is_action("tempo_%d" % i):
				Spiel.tempo = i
