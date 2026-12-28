class_name Oberflaeche
extends CanvasLayer
## Setzt den Spielbildschirm zusammen. Jeder Platz hat eine Aufgabe:
## oben ueber die ganze Breite, was gerade passiert, darunter links die Liste mit Schritt, Auftraegen und Problemen.
## Unter der Leiste in der Mitte Warnungen. Unten Mitte die Leiste. Unten rechts Nachrichten. In der Bildmitte nur Entscheidungen.

var bed: Bedienung
var fahnen: Fahnen
var land: Land
var flaeche := Control.new()
var schilder := Schilder.new()
var boegen := Boegen.new()
var karte := Ortskarte.new()
var ort := Ortsfenster.new()
var park := Parktafel.new()
var plan := Plantafel.new()
var gruppe := Gruppentafel.new()
var begleiter := Begleiterfenster.new()
var kopf := Kopfleiste.new()
var fristen := Fristen.new()
var probleme := Problemliste.new()
var aufgaben := Aufgaben.new()
var meldungen := Meldungen.new()
var leiste := Leiste.new()
var leitstand := Leitwarte.new()
var entwicklung := Entwicklung.new()
var merkzettel := Merkzettel.new()
var rad := Rad.new()
var anfrage := Anfragefenster.new()
var fenster := Fenster.new()
var tipp := Tipp.new()
var netzplan := Netzplan.new()
var netzleiste := Netzleiste.new()
var bilder := Modellbilder.new()
var zeitung := Zeitung.new()
var notfall := Notfallfenster.new()
var foto := Fotomodus.new()
var kompass := Kompass.new()
var pause: Pausemenue
## Bild der Welt ohne Pausemenue, fuer den Spielstand
var vorher: Image
## Wurzel der Welt
var start: Node3D
var _abdunkeln := ColorRect.new()
var _werkzeug := ""
## Die Uebersicht wurde ueber die Reserve oben in der Leiste geoeffnet.
var _reserve_auf := false
## Fenster, die nacheinander aufgehen sollen
var _warten: Array[Callable] = []


func _ready() -> void:
	flaeche.name = "Flaeche"
	flaeche.theme = Stil.thema()
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flaeche)
	add_child(foto)
	netzplan.bed = bed
	netzplan.land = land
	netzleiste.netzplan = netzplan
	schilder.bed = bed
	boegen.bed = bed
	leiste.bauen.boegen = boegen
	merkzettel.boegen = boegen
	schilder.fahnen = fahnen
	probleme.bed = bed
	add_child(probleme)
	aufgaben.probleme = probleme
	for c: Control in [aufgaben, karte, ort, park, plan, gruppe, fristen, meldungen, leiste, rad, merkzettel, anfrage, zeitung, foto]:
		c.set("bed", bed)
	begleiter.ui = self
	anfrage.fahnen = fahnen
	leitstand.bed = bed
	leitstand.leiste = leiste
	leitstand.probleme = probleme
	leitstand.mach.connect(_mach)
	gruppe.zur_liste.connect(func() -> void: leiste.oeffne("leitwarte"))
	kompass.kamera = bed.kamera
	for c: Control in [netzplan, boegen, schilder, gruppe.ringe, netzleiste, karte, ort, park, plan, gruppe, kopf, kompass, meldungen, fristen, leiste, aufgaben, rad, anfrage, begleiter.karte, begleiter.hervor, begleiter, merkzettel, zeitung, fenster, notfall, tipp]:
		flaeche.add_child(c)
	_abdunkeln.color = Werte.SCHLEIER
	_abdunkeln.visible = false
	_abdunkeln.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flaeche.add_child(_abdunkeln)
	entwicklung.leiste = leiste
	leiste.melde_gross("leitwarte", leitstand)
	leiste.melde_gross("entwicklung", entwicklung)

	bed.abriss.connect(_frage_abriss)
	bed.meldung.connect(func(t: String, ton: Color) -> void:
		meldungen.melde(t, ton)
		if ton in [Werte.ROT, Werte.WARN]:
			Ton.spiele("geht_nicht"))
	bed.anfrage_auf.connect(anfrage.zeige)
	bed.rad_auf.connect(rad.auf)
	bed.liegt_schon.connect(_liegt_schon)
	bed.rad_zu.connect(rad.zu)
	bed.zurueck.connect(zurueck.bind(false))
	bed.taten_auf.connect(rad.taten)
	rad.abreissen.connect(_frage_abriss)
	rad.park_an.connect(func(k: String, p: Vector2) -> void:
		nimm(k)
		bed.bauen.zellen.nimm_stelle(p))
	bed.offen = func() -> bool: return not leiste.bereich.is_empty() or fristen.sturm_offen()
	bed.daneben = func() -> bool:
		if not leiste.gross_offen():
			return false
		## Auch im Fenster gibt es Stellen, die nichts mit dem Klick anfangen.
		if not leiste.flaeche().has_point(bed.maus):
			leiste.oeffne("")
		return true
	bed.auswahl_neu.connect(frische_auf)
	aufgaben.mach.connect(_mach)
	leiste.gewechselt.connect(func(_b: String) -> void:
		if leiste.gross_offen():
			aufgaben.schliesse())
	probleme.kraftwerk_bauen.connect(func() -> void:
		leiste.oeffne("bauen")
		leiste.bauen.waehle_kategorie("erneuerbar"))
	probleme.bauen.connect(func(k: String) -> void:
		leiste.oeffne("bauen")
		leiste.bauen.nimm(k))
	probleme.seite_auf.connect(func(seite: String, auswahl: Variant) -> void:
		leitwarte(seite)
		leitstand.gehe(seite, auswahl))
	ort.lieferanten_auf.connect(func(roh: String) -> void:
		leitwarte("rohstoffe")
		leitstand.gehe("rohstoffe", roh))
	kopf.geld_auf.connect(func() -> void: leitwarte("geld"))
	kopf.strom_auf.connect(func() -> void: leitwarte("strom"))
	kopf.tag_auf.connect(func() -> void: leitwarte("uebersicht"))
	kopf.reserve_auf.connect(func() -> void:
		leitwarte("uebersicht")
		_reserve_auf = true)
	leiste.gewechselt.connect(func(_b: String) -> void: _reserve_auf = false)
	leiste.netzplan.connect(func() -> void: bed.kamera.plan_an = not bed.kamera.plan_an)
	leiste.menue.connect(menue)
	leiste.kartenart.connect(func(a: String) -> void:
		boegen.alle = a == "versorgung"
		if boegen.alle:
			a = ""
		bed.bauen.zeige_karte(a)
		if bed.kamera.plan_an and a:
			netzplan.zeige(a))
	rad.groesse = leiste.bauen.bauart
	anfrage.entschieden.connect(_entschieden)
	notfall.bed = bed
	notfall.entschieden.connect(_nach_notfall)
	for f: Fenster in [fenster, anfrage, zeitung, notfall]:
		f.zu_gemacht.connect(_naechstes.call_deferred)

	Stil.passe_an(get_window())
	get_window().size_changed.connect(func() -> void: Stil.passe_an(get_window()))
	add_child(bilder)
	bilder.fertig.connect(anfrage.bild_da)
	bilder.fertig.connect(func(_k: String) -> void:
		leiste.bauen.frische_auf())
	var alle: Array[String] = []
	for k: String in Spiel.arten:
		alle.append(k)
	for v in Spiel.spannungen.size():
		alle.append("leitung_%d" % v)
	bilder.male(alle)

	bed.kamera.plan_umriss = bed.lage.umriss
	bed.lage.gleiche_ab()
	Spiel.stand_neu.connect(bed.lage.gleiche_ab)
	Spiel.stand_neu.connect(frische_auf)
	Spiel.spiel_neu.connect(func() -> void:
		_warten.clear()
		zeitung.vergiss()
		bed.lage.vergiss()
		bed.lage.gleiche_ab()
		bed.waehle("", ""))
	Spiel.ereignisse.connect(_ereignisse)
	Spiel.sturm_los.connect(_sturm)
	frische_auf()


func frische_auf() -> void:
	leiste.frische_auf()


## Bauwerk in die Hand nehmen.
func nimm(k: String) -> void:
	leiste.oeffne("bauen")
	leiste.bauen.nimm(k)


## Was die Liste links und die Seite Auftraege ausloesen koennen
func _mach(was: String, wert: Variant) -> void:
	match was:
		"ort", "linie":
			leiste.oeffne("")
			bed.zeige(was, wert)
		"bauen":
			nimm(wert)
		"seite":
			leitwarte(wert)
		"anfrage":
			leiste.oeffne("")
			anfrage.zeige(wert)
		"tat":
			leiste.oeffne("")
			(wert as Callable).call()
		"frei":
			if leiste.gross_offen():
				leiste.oeffne("")


## Leitwarte auf einer bestimmten Seite aufschlagen.
func leitwarte(seite: String, auswahl: Variant = null) -> void:
	if _fenster_offen() or not Begleiter.frei("leitwarte"):
		return
	leiste.oeffne("leitwarte")
	leitstand.gehe(seite, auswahl)


## Ist dieses Fenster offen? Namen wie in den Bedingungen des Begleiters: leitwarte, netzplan, planung, ort:alt, karte:wind, projektkredit ...
func ist_offen(n: String) -> bool:
	if n.begins_with("ort:"):
		if not ort.visible or leiste.gross_offen() or bed.auswahl.get("art", "") != "ort":
			return false
		var w := Spiel.ort(str(bed.auswahl.id))
		match n.substr(4):
			"kraftwerk":
				## Erst mit der Tageskurve, vorher gibt es in dem Fenster nichts zu erklaeren.
				return not w.is_empty() and Spiel.art(w).t == "g" and w.st == "ok" and get_tree().get_nodes_in_group("tageskurve").any(func(k: Node) -> bool: return ort.is_ancestor_of(k))
			"lager":
				return not w.is_empty() and str(w.k).begins_with("lager_")
		return bed.gewaehlt("ort", n.substr(4))
	if n.begins_with("leitwarte:"):
		return leiste.bereich == "leitwarte" and leitstand.offen(n.substr(10))
	if n == "karte:rohstoffe":
		return ["kohle", "gas", "oel"].any(func(x: String) -> bool: return ist_offen("karte:" + x))
	if n == "karte:versorgung":
		return boegen.alle
	if n.begins_with("karte:"):
		return bed.bauen.ansicht == n.substr(6) or bed.kamera.plan_an and netzplan.ansicht == n.substr(6)
	match n:
		"netzplan":
			return bed.kamera.plan_an
		"planung":
			return Spiel.planung.an
		"projektkredit":
			return bed.bauen.zahlen == "projekt" and leiste.bereich == "bauen" and not bed.bauen.werkzeug.is_empty()
		"anleihe":
			return leiste.bereich == "leitwarte" and leitstand.offen("finanzen") and Spiel.hat("anleihe_sk")
		"foerderung":
			return leiste.bereich == "leitwarte" and leitstand.offen("finanzen") and Spiel.hat("foerderung_sk")
		"anfrage":
			return anfrage.visible
		"tafel:reserve":
			return _reserve_auf and leiste.bereich == "leitwarte" and leitstand.offen("uebersicht")
		"lieferanten":
			return leiste.bereich == "leitwarte" and leitstand.offen("rohstoffe") and Brennstoff.da()
		"baufirma":
			return leiste.bereich == "leitwarte" and leitstand.offen("bau")
	return leiste.bereich == n or leiste.bereich == "leitwarte" and leitstand.offen(n)


## Esc: eins nach dem anderen schliessen, zuletzt das Menue.
func zurueck(mit_menue: bool = true) -> void:
	if foto.visible:
		foto.schliesse()
	elif rad.visible:
		rad.zu()
	elif anfrage.visible:
		anfrage.schliesse()
	elif zeitung.visible:
		zeitung.schliesse()
	elif notfall.visible:
		notfall.zurueck()
	elif fenster.visible:
		if fenster.weg_klickbar:
			fenster.schliesse()
	elif bed.bauen.werkzeug or not bed.bauen.zug.is_empty():
		bed.brich_ab()
	elif bed.ordnet:
		bed.ordnet = ""
		ort.baue()
	elif bed.sammelt.an and not aufgaben.offen():
		bed.sammelt.brich_ab()
	elif aufgaben.zurueck() or fristen.zurueck() or leiste.zurueck():
		pass
	elif not bed.auswahl.is_empty():
		bed.waehle("", "")
	elif Spiel.planung.an:
		Spiel.planung.an = false
	elif mit_menue:
		menue()


## Rechtsklick auf der Leiste geht ebenfalls eine Stufe zurueck.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		var c := get_viewport().gui_get_hovered_control()
		if c and leiste.is_ancestor_of(c):
			get_viewport().set_input_as_handled()
			zurueck(false)


func _process(dt: float) -> void:
	if pause:
		## Die Optionen setzen den Massstab des Fensters selbst, hier gilt der eigene.
		Stil.groesse = clampf(float(Optionen.hole().oberflaeche.ui_skala) / 100.0, 0.7, 1.5)
		Stil.passe_an(get_window())
	if Spiel.notfall_offen() and not Spiel.s.over and not _fenster_offen() and not foto.visible:
		bed.brich_ab()
		rad.zu()
		leiste.oeffne("")
		bed.waehle("", "")
		notfall.zeige()
	if _werkzeug != bed.bauen.werkzeug:
		_werkzeug = bed.bauen.werkzeug
		frische_auf()
	var k := bed.kamera
	var gross := leiste.gross_offen()
	meldungen.schmal = gross
	merkzettel.still = gross and leiste.flaeche().has_point(bed.maus) or begleiter.flaechen().any(func(r: Rect2) -> bool: return r.has_point(bed.maus))
	var belegt: Array[Rect2] = []
	belegt.append_array(kopf.flaechen())
	aufgaben.oben = Kopfleiste.HOCH + 14.0
	aufgaben.eng = gross and leiste.flaeche().position.x < Aufgaben.BREIT + 12.0
	belegt.append_array(aufgaben.flaechen())
	belegt.append_array(fristen.flaechen())
	belegt.append(meldungen.flaeche())
	belegt.append(leiste.flaeche())
	netzleiste.visible = k.plan > 0.5 and not gross
	netzleiste.modulate.a = smoothstep(0.5, 1.0, k.plan)
	var rechts := 0.0
	if netzleiste.visible:
		netzleiste.stelle()
		belegt.append(netzleiste.get_global_rect())
		rechts = Netzleiste.BREIT + 12.0
	ort.rechts = rechts
	var liste := aufgaben.flaechen()
	ort.links = liste[0].end.x if not liste.is_empty() else 0.0
	ort.folge(dt)
	if gross:
		ort.modulate.a = 0.0
	ort.mouse_filter = Control.MOUSE_FILTER_IGNORE if gross else Control.MOUSE_FILTER_STOP
	if ort.visible and not gross:
		belegt.append(ort.get_global_rect())
	if park.visible:
		park.stelle(rechts)
		belegt.append(park.get_global_rect())
	plan.modulate.a = 0.0 if gross else 1.0
	if plan.visible and not gross:
		plan.stelle(rechts)
		belegt.append(plan.get_global_rect())
		## Zwei Tafeln passen nebeneinander, das Ortsfenster rueckt zur Seite.
	gruppe.visible = bed.sammelt.an and not gross
	gruppe.ringe.visible = gruppe.visible
	if gruppe.visible:
		if not bed.auswahl.is_empty():
			bed.waehle("", "")
		gruppe.stelle(rechts)
		belegt.append(gruppe.get_global_rect())
	karte.folge(dt, belegt)
	if gross and karte.visible:
		karte.modulate.a = 0.0
	if karte.visible:
		belegt.append(karte.get_global_rect())
	var nur_anfrage := anfrage.visible and Spiel.halt == 1
	begleiter.folge(dt, not nur_anfrage and (Spiel.halt > 0 or _fenster_offen()) or pause != null or foto.visible, nur_anfrage)
	leiste.bauen.links_zu = begleiter.visible
	belegt.append_array(begleiter.flaechen())
	schilder.gesperrt.assign(belegt)
	schilder.gefahr = fristen.gefahr()
	schilder.wahl = notfall.wahl()
	schilder.nur = begleiter.wunschort() if not Begleiter.frei() else null
	netzplan.gesperrt.assign(belegt)


# ---------- Ereignisse ----------
func _zeige_ort(id: String) -> Callable:
	return func() -> void:
		if not Spiel.ort(id).is_empty():
			bed.zeige("ort", id)


## Was eine Meldung ueber einen Ort beim Aufklappen zeigt
static func _mehr_ort(id: String) -> Array:
	var w := Spiel.ort(id)
	if w.is_empty():
		return []
	if Spiel.art(w).t == "c":
		var v := Spiel.erwartet(w)
		return [[Texte.t("ort.braucht"), Texte.mw_rund(Spiel.R.spitze(w))], [Texte.t("ort.bringt"), Texte.t("ort.etwa", [Texte.geld(v)]), Werte.GUT if v >= 0.0 else Werte.ROT]]
	var mw := float(w.get("mw", Spiel.art(w).get("mw", 0.0)))
	return [[Texte.t("ort.leistung"), Texte.mw_rund(mw)]] if mw > 0.0 else []


## Was die Regeln jeden Monat wieder melden, kommt nur beim ersten Mal. {Was: letzter Monat}
var _gemeldet: Dictionary = {}

func _ist_neu(was: String) -> bool:
	var m := int(Spiel.s.m)
	var neu: bool = int(_gemeldet.get(was, -9)) < m - 1
	_gemeldet[was] = m
	return neu


## Bei hohem Tempo ist das Geld in Sekunden weg. Deshalb haelt das Spiel einmal an, solange noch etwas zu retten ist.
func _pruefe_geldnot() -> void:
	var n := Problemliste.monate_bis_pleite()
	if n < 0 or n > 3 or not _ist_neu("geldnot"):
		return
	Spiel.tempo = 0
	Ton.meldung("warnung")
	meldungen.melde(Texte.t("problem.pleite", [Texte.monaten(n)]), Werte.ROT, func() -> void: leitwarte("geld"), Texte.t("ecke.geld_monat", [Texte.geld_vz(float(Spiel.geld.get("erwartet", Spiel.ergebnis)))]), "geld")


## Der juengste gespeicherte Stand dieses Spiels, in dem noch nichts verloren ist
static func _rettung() -> Dictionary:
	for m: Dictionary in Spielstaende.liste():
		if m.get("veraltet", false) or m.get("karte", "") != Spiel.karte_id or int(m.get("monat", 0)) >= int(Spiel.s.m):
			continue
		var daten := Spielstaende.lade(m.id)
		if daten.get("s") is Dictionary and not daten.s.get("over", 0) and _gleiche_partie(daten.s):
			return {id = m.id, m = int(daten.s.m), daten = daten}
	return {}


## Zwei Staende gehoeren zusammen, wenn sie dieselben Monate hinter sich haben.
static func _gleiche_partie(alt: Dictionary) -> bool:
	var a: Array = alt.get("hist", [])
	var b: Array = Spiel.s.get("hist", [])
	if a.is_empty() or a.size() > b.size():
		return false
	var x: Dictionary = a[-1]
	var y: Dictionary = b[a.size() - 1]
	return ["E", "U"].all(func(k: String) -> bool: return is_equal_approx(float(x.get(k, 0.0)), float(y.get(k, 0.0))))


func _ereignisse(liste: Array) -> void:
	_pruefe_geldnot()
	if Ideen.an("zeitung"):
		zeitung.sammle(liste)
		if int(Spiel.s.m) % 12 == 0 and not Spiel.s.over:
			var schlagzeile := zeitung.drucke()
			meldungen.melde(Zeitung.name_(), Werte.TEXT, func() -> void: _zeige_bald(zeitung.zeige), schlagzeile, "brief")
	## Im ersten Jahr gibt es keinen Sturm, und Wuensche kommen erst nach der Einfuehrung zur Sprache.
	var still: Array = (["warn", "warn_nah"] if int(Spiel.s.m) < 12 and Spiel.r2() else []) + (["wunsch_neu", "ask"] if not Begleiter.frei() else [])
	for e: Dictionary in liste:
		if e.t in still:
			continue
		_melde_ereignis(e)


func _melde_ereignis(e: Dictionary) -> void:
	var bisher := meldungen.anzahl() + _warten.size()
	match str(e.t):
		"done":
			var p: Dictionary = e.p
			if p.t in ["line", "fix", "line_sys2"]:
				var l := Spiel.leitung(int(p.id))
				if not l.is_empty():
					meldungen.melde(Texte.t("meldung.repariert" if p.t == "fix" else "meldung.fertig"), Werte.GUT, func() -> void:
						if not Spiel.leitung(int(p.id)).is_empty():
							bed.zeige("linie", int(p.id)), Merkzettel.name_linie(l), "mast")
			else:
				var w := Spiel.ort(str(p.id))
				if not w.is_empty():
					meldungen.melde(Texte.t("meldung.fertig"), Werte.GUT, _zeige_ort(w.id), w.n, "", _mehr_ort(w.id))
		"join":
			var b := float(e.get("b", 0.0))
			meldungen.melde(Texte.t("meldung.anschluss", [Spiel.ort(e.id).n]), Werte.GUT, _zeige_ort(e.id), Texte.t("meldung.praemie", [Texte.geld_vz(b)]) if b > 0.0 else "", "stecker", _mehr_ort(e.id))
		"feed":
			meldungen.melde(Texte.t("meldung.einspeisung", [Spiel.ort(e.id).n]), Werte.GUT, _zeige_ort(e.id), "", "strom", _mehr_ort(e.id))
		"plan_fertig":
			meldungen.melde(Texte.t("planen.fertig"), Werte.GUT, Callable(), Texte.t("planen.abgerissen"), "planen")
		## Wer schon eine Leitung bekommt, muss nicht mehr fragen.
		"ask" when not Begleiterlage.hat_leitung(e.id):
			meldungen.melde(Texte.t("meldung.fragt", [Spiel.ort(e.id).n]), Werte.WARN, _zeige_ort(e.id), "", "stecker", _mehr_ort(e.id))
		"anfrage":
			var id: String = e.id
			var q := Anfragefenster.frage(id)
			if not q.is_empty():
				meldungen.melde(Texte.t("auftrag.bauplatz", [q.n]), Werte.TEXT, func() -> void: anfrage.zeige(id), Texte.t("liste.neuer_auftrag"), "brief")
		"ziel":
			meldungen.melde(Texte.t("ziel." + e.id), Werte.STROM, func() -> void: leiste.oeffne("entwicklung"), Texte.t("meldung.punkt") if int(e.get("pt", 1)) > 0 else "", "entwicklung")
		"weg":
			meldungen.melde(Texte.t("meldung.weg", [e.n]), Werte.ROT, Callable(), Texte.t("meldung.weg_text"))
		"hitze":
			meldungen.melde(Texte.t("meldung.hitze"), Werte.WARN, Callable(), Texte.t("meldung.hitze_text"), "sonne")
		"wachs":
			meldungen.melde(Texte.t("meldung.wachstum"), Werte.WARN, Callable(), Texte.t("meldung.wachstum_text"), "kurve")
		"krisend":
			meldungen.melde(Texte.t("meldung.krisenende"), Werte.GUT)
		"vertrag":
			meldungen.melde(Texte.t("meldung.vertrag"), Werte.WARN, func() -> void: leitwarte("strom"), Texte.t("quelle." + e.k), "brief")
		"umwelt_strafe":
			meldungen.melde(Texte.t("meldung.strafe"), Werte.WARN, func() -> void: leitwarte("umwelt"), Texte.t("meldung.strafe_text", [Texte.geld(e.c)]), "blatt")
		"bau_verzug":
			meldungen.melde(Texte.t("meldung.verzug", [_bauname(str(e.id))]), Werte.WARN, func() -> void: leitwarte("bau"), Texte.t("meldung.verzug_text"), "baustellen")
		"bau_nachforderung":
			meldungen.melde(Texte.t("meldung.nachforderung", [Texte.geld(e.c)]), Werte.WARN, func() -> void: leitwarte("bau"), _bauname(str(e.id)), "baustellen")
		"bauvertrag_ende":
			meldungen.melde(Texte.t("meldung.bauvertrag_ende"), Werte.WARN, func() -> void: leitwarte("bau"), _firmenname(str(e.id)), "brief")
		"projekt_verwertet":
			meldungen.melde(Texte.t("meldung.verwertet", [e.n]), Werte.ROT, func() -> void: leitwarte("finanzen"), Texte.t("meldung.verwertet_text"), "geld")
		"wunsch_neu":
			var w: Dictionary = Spiel.R.buergermeister_wunsch(Spiel.s)
			if not w.is_empty():
				meldungen.melde(Texte.t("wunsch.kopf", [w.ort_name]), Werte.TEXT, func() -> void: leitwarte("auftraege"), Texte.t("wunsch." + str(w.art), [int(w.ziel)]), "stern")
		"wunsch_erfuellt":
			meldungen.melde(Texte.t("meldung.wunsch_erfuellt", [Spiel.ort(e.ort).get("n", "")]), Werte.GUT, _zeige_ort(e.ort), Texte.t("meldung.praemie", [Texte.geld_vz(e.b)]), "stern")
		"defekt":
			if Optionen.hole().spiel.pause_bei_ereignis:
				Spiel.tempo = 0
			meldungen.melde(Texte.t("meldung.defekt", [Spiel.ort(e.id).n]), Werte.ROT, _zeige_ort(e.id), Texte.t("meldung.defekt_text", [Texte.geld(float(e.get("c", 0.0)))]), "werkzeug")
		"mangel_warnung":
			meldungen.melde(Texte.t("meldung.mangel", [e.n]), Werte.ROT, _zeige_ort(e.id), Texte.t("meldung.mangel_text", [Texte.monaten(int(e.in_monaten))]), "kunden")
		"kunde_kuendigt":
			meldungen.melde(Texte.t("meldung.gekuendigt", [e.n]), Werte.ROT, _zeige_ort(e.id), Texte.t("meldung.gekuendigt_text", [int(e.ausfaelle)]) if e.has("ausfaelle") else Texte.t("meldung.gekuendigt_mangel"), "stecker")
		"alter_hinweis" when not Begleiter.fuehrt() or int(Spiel.s.m) >= Begleiterlage.ALTER_AB:
			meldungen.melde(Texte.t("alter.kopf", [Spiel.ort(e.id).get("n", "")]), Werte.WARN, func() -> void: leitwarte("werke"); leitstand.gehe("werke", e.id), Texte.t("alter.noch", [Texte.monate(int(e.monate_rest))]), "werkzeug")
		"mod_gestartet":
			meldungen.melde(Texte.t("meldung.mod_los"), Werte.GUT, _zeige_ort(e.id), Spiel.ort(e.id).get("n", ""), "werkzeug")
		"mod_verschoben":
			meldungen.melde(Texte.t("meldung.mod_spaeter"), Werte.WARN, _zeige_ort(e.id), Spiel.ort(e.id).get("n", ""), "werkzeug")
		"oekostrom_knapp":
			meldungen.melde(Texte.t("meldung.oeko_knapp"), Werte.WARN, func() -> void: leitwarte("umwelt"), SeiteUmwelt.frei_text(), "blatt")
		"reserve_knapp":
			meldungen.melde(Texte.t("meldung.reserve"), Werte.WARN, func() -> void: leitwarte("strom"), Texte.t("meldung.reserve_text", [Texte.geld(float(e.abgabe))]) if float(e.abgabe) >= 1.0 else Texte.t("meldung.reserve_bald"), "strom")
		"notfall_notstrom":
			if e.get("automatisch", false):
				meldungen.melde(Texte.t("meldung.notstrom"), Werte.WARN, Callable(), Texte.geld_vz(-float(e.kosten)), "notfall")
		"notfall_abgeschaltet":
			if not (e.orte as Array).is_empty():
				meldungen.melde(Texte.t("meldung.abgeschaltet_1", [Spiel.ort(e.orte[0]).get("n", "")]) if e.orte.size() == 1 else Texte.t("meldung.abgeschaltet_n", [e.orte.size()]), Werte.ROT, _zeige_ort(e.orte[0]), Texte.t("meldung.entschaedigung", [Texte.geld(float(e.entschaedigung))]), "notfall")
		"vorrat_knapp" when float(Brennstoff.eines(e.lager).get("reicht_monate", 0.0)) < Brennstoff.KNAPP and _ist_neu("lager " + str(e.lager)):
			meldungen.melde(Texte.t("meldung.vorrat_knapp", [Spiel.ort(e.lager).get("n", "")]), Werte.WARN, _zeige_ort(e.lager), Brennstoff.reicht_satz(float(e.reicht_monate)), "tropfen")
		"lieferausfall" when Brennstoff.trifft_uns(str(e.lieferant), str(e.roh)):
			meldungen.melde(Texte.t("meldung.lieferausfall", [e.name]), Werte.WARN, func() -> void: leitwarte("rohstoffe"), Texte.t("meldung.lieferausfall_text", [Texte.t("rohstoff." + str(e.roh)), Texte.monate(int(e.monate))]), "brief")
		"liefervertrag_bald":
			var neu := Texte.t("meldung.liefervertrag_preis", [e.name, roundi(e.preis_neu), roundi(e.preis_alt)])
			meldungen.melde(Texte.t("meldung.liefervertrag_bald" if e.verlaengern else "meldung.liefervertrag_endet", [Texte.monat(posmod(int(e.ende_monat), 12))]), Werte.TEXT if e.verlaengern else Werte.WARN, func() -> void: leitwarte("rohstoffe", str(e.roh)), neu, "brief")
		"liefervertrag_verlaengert":
			meldungen.melde(Texte.t("meldung.liefervertrag_verlaengert"), Werte.TEXT, func() -> void: leitwarte("rohstoffe", str(e.roh)), Texte.t("meldung.liefervertrag_preis", [e.name, roundi(e.preis_neu), roundi(e.preis_alt)]), "brief")
		"liefervertrag_ende":
			meldungen.melde(Texte.t("meldung.liefervertrag_ende"), Werte.WARN, func() -> void: leitwarte("rohstoffe"), Texte.t("rohstoff." + str(e.roh)), "brief")
		"kraftwerk_ohne_brennstoff" when _ist_neu("brennstoff " + str(e.ort)):
			meldungen.melde(Texte.t("meldung.ohne_brennstoff"), Werte.ROT, _zeige_ort(e.ort), Spiel.ort(e.ort).get("n", ""), "flamme")
		"warn_nah":
			meldungen.melde(Texte.t("meldung.sturm_nah"), Werte.WARN, Callable(), Texte.t("meldung.sturm_nah_text"), "sturm")
		"warn":
			if not Begleiter.stand().has("sturm_kommt"):
				Begleiter.stand().sturm_kommt = 1
				_zeige_bald(_sturmhinweis)
			else:
				meldungen.melde(Texte.t("meldung.warnung"), Werte.WARN, Callable(), "", "sturm")
		"krise":
			## Beim ersten Mal erklaert es der Begleiter.
			if Begleiter.kommt_noch("krise"):
				meldungen.melde(Texte.t("fenster.krise"), Werte.WARN, func() -> void: leitwarte("werke"), "", "flamme")
			else:
				_zeige_bald(_krise)
		"over":
			_warten.clear()
			Ton.meldung("notfall")
			_zeige_bald(_pleite)
	## Was still bleibt, macht auch keinen Ton.
	if meldungen.anzahl() + _warten.size() != bisher:
		Ton.meldung(Ton.fertig(e.p) if e.t == "done" else Ton.EREIGNIS.get(str(e.t), ""))


static func _firmenname(id: String) -> String:
	for f: Dictionary in Spiel.R.baufirmen(Spiel.s):
		if f.id == id:
			return f.firma
	return ""


## Name dessen, was gerade gebaut wird: Ort oder Leitung
static func _bauname(id: String) -> String:
	var w := Spiel.ort(id)
	if not w.is_empty():
		return w.n
	var l := Spiel.leitung(int(id)) if id.is_valid_int() else {}
	return Merkzettel.name_linie(l) if not l.is_empty() else ""


## Was die Wahl im Notfall bewirkt hat
func _nach_notfall() -> void:
	var n: Dictionary = Spiel.s.notfall
	Begleiter.merke_notfall(n)
	if n.wahl == "notstrom":
		meldungen.melde(Texte.t("meldung.notstrom"), Werte.WARN, Callable(), Texte.geld_vz(-float(n.notstrom_kosten)), "notfall")
	else:
		var a: Array = n.abgeschaltet
		meldungen.melde(Texte.t("meldung.abgeschaltet_1", [Spiel.ort(a[0]).n]) if a.size() == 1 else Texte.t("meldung.abgeschaltet_n", [a.size()]), Werte.ROT, _zeige_ort(a[0]), Texte.t("meldung.entschaedigung", [Texte.geld_vz(-float(n.entschaedigung))]), "notfall")
		for id: String in a:
			if Spiel.ort(id).get("gekuendigt", 0):
				meldungen.melde(Texte.t("meldung.gekuendigt", [Spiel.ort(id).n]), Werte.ROT, _zeige_ort(id), Texte.t("meldung.gekuendigt_text", [int(Spiel.ort(id).ausfaelle)]), "stecker")
		if Spiel.s.over:
			_warten.clear()
			_zeige_bald(_pleite)
		elif Spiel.s.st.get("lizenz_warnung", 0):
			meldungen.melde(Texte.t("meldung.lizenz"), Werte.ROT, Callable(), Texte.t("meldung.lizenz_text", [int(Spiel.s.st.notfaelle_ausfall), RegelnNotfall.LIZENZ_VERLUST_HART]), "schild")


func _sturm(ids: Array) -> void:
	Ton.meldung("warnung")
	zeitung.sturm(ids)
	bed.zeige("linie", ids[0])


func _entschieden(name_: String, id: String, platz: int) -> void:
	if platz < 0:
		meldungen.melde(Texte.t("meldung.abgesagt", [name_]), Werte.LEISE)
	elif id.is_empty():
		meldungen.melde(Texte.t("meldung.platz_weg"), Werte.ROT)
	else:
		var w := Spiel.ort(id)
		var frist := int(w.get("due", 0)) - int(Spiel.s.m)
		meldungen.melde(Texte.t("meldung.zusage", [name_]), Werte.GUT, _zeige_ort(id), Texte.t("meldung.zusage_text", [Texte.monate(frist)]) if frist > 0 else "")
		bed.zeige("ort", id)


## Fenster kommen nacheinander, nie zwei uebereinander.
func _zeige_bald(f: Callable) -> void:
	_warten.append(f)
	_naechstes.call_deferred()


func _naechstes() -> void:
	if not _warten.is_empty() and not _fenster_offen():
		(_warten.pop_front() as Callable).call()


func _sturmhinweis() -> void:
	fenster.oeffne(480)
	fenster.titel(Texte.t("fenster.sturm"))
	fenster.satz(Texte.t("fenster.sturm_text"))
	Ereignisblatt.fuelle(fenster.inhalt, "sturm", 420.0)
	fenster.knoepfe([[Texte.t("knopf.verstanden"), fenster.schliesse], [Texte.t("fenster.gefahr_zeigen"), func() -> void:
		fenster.schliesse()
		leiste.oeffne("")
		fristen.zeige_sturm(), true]])


func fotografiere() -> void:
	bed.brich_ab()
	bed.waehle("", "")
	leiste.oeffne("")
	bed.kamera.plan_an = false
	foto.oeffne()


func _liegt_schon(l: Dictionary, neu: Callable) -> void:
	var r := Spiel.reparatur(l)
	fenster.oeffne(480)
	fenster.titel(Texte.t("fenster.liegt"))
	fenster.satz(Texte.t("fenster.liegt_text", [Spiel.ort(l.a).n, Spiel.ort(l.b).n]))
	if r.grund:
		fenster.satz(Texte.grund(r.grund), "Leise")
	var liste: Array = [[Texte.t("knopf.neue_leitung"), func() -> void:
		fenster.schliesse()
		neu.call()]]
	if not r.grund:
		liste.append([Texte.t("knopf.mit_preis", [Texte.t("knopf.reparieren"), Texte.geld(r.preis)]), func() -> void:
			fenster.schliesse()
			Spiel.repariere([int(l.id)]), true])
	fenster.knoepfe(liste)


## Vor dem Abriss steht da, was er veraendert. Gerechnet wird beides, mit und ohne Schaltpunkt, damit der Schalter sofort antwortet.
func _frage_abriss(was: Dictionary) -> void:
	if not was.has("a") and Spiel.r2():
		_frage_ortsabriss(was)
		return
	fenster.oeffne(440)
	fenster.titel(Texte.t("fenster.abreissen", [Merkzettel.name_linie(was) if was.has("a") else was.n]))
	fenster.satz(Texte.t("fenster.abreissen_text"))
	fenster.knoepfe([[Texte.t("knopf.behalten"), fenster.schliesse], [Texte.t("knopf.abreissen"), func() -> void:
		fenster.schliesse()
		Spiel.reisse_ab(was), true]])


func _frage_ortsabriss(w: Dictionary) -> void:
	var id: String = w.id
	fenster.oeffne(480)
	fenster.titel(Texte.t("fenster.abreissen", [w.n]))
	var platz := Stil.stapel(6)
	platz.add_child(Stil.text(Texte.t("abriss.rechnet"), "Leise"))
	fenster.inhalt.add_child(platz)
	var ja := Stil.knopf(Texte.t("knopf.abreissen"), Callable(), "KnopfHaupt")
	ja.disabled = true
	var merk := {behalten = true, folge = []}
	fenster.knoepfe([[Texte.t("knopf.behalten"), fenster.schliesse]])
	(fenster.inhalt.get_child(-1) as Control).add_child(ja)
	var zeige := func() -> void:
		Stil.leere(platz)
		var a: Dictionary = merk.folge[0 if merk.behalten else 1]
		if merk.folge[0].kann_behalten:
			var c := CheckButton.new()
			c.text = Texte.t("abriss.leitungen_behalten")
			c.focus_mode = Control.FOCUS_NONE
			c.button_pressed = merk.behalten
			c.toggled.connect(func(an: bool) -> void:
				merk.behalten = an
				merk.zeige.call())
			platz.add_child(c)
			platz.add_child(Stil.text(Texte.t("abriss.schaltpunkt" if merk.behalten else "abriss.weg"), "Klein", Color.TRANSPARENT, 430.0))
		for k: String in ["reserve", "import"]:
			var vor := float(a[k + "_vor"])
			var nach := float(a[k + "_nach"])
			var gleich := absf(vor - nach) < 0.05
			platz.add_child(Zeile.neu(Texte.t("abriss." + k), Texte.t("abriss.gleich", [Texte.mw(nach)]) if gleich else Texte.t("abriss.danach", [Texte.mw_vz(vor) if k == "reserve" else Texte.mw(vor), Texte.mw_vz(nach) if k == "reserve" else Texte.mw(nach)]), Werte.TEXT if gleich else Werte.ROT if nach < vor else Werte.GUT))
		var dunkel: Array = (a.ohne_strom as Array).map(func(x: String) -> String: return Spiel.ort(x).get("n", x))
		if not dunkel.is_empty():
			platz.add_child(Stil.text(Texte.t("abriss.ohne_strom", [", ".join(dunkel.slice(0, 4)) + (" " + Texte.t("problem.weitere", [dunkel.size() - 4]) if dunkel.size() > 4 else "")]), "Fett", Werte.ROT, 430.0))
		var preis := float(a.kosten)
		if preis > 0.05:
			platz.add_child(Zeile.neu(Texte.t("abriss.kosten"), Texte.geld(preis)))
		var grund := Spiel.zahlbar(preis) if preis > 0.05 else ""
		ja.disabled = not grund.is_empty()
		if grund:
			platz.add_child(Stil.text(Texte.grund(grund), "Fett", Werte.ROT))
	merk.zeige = zeige
	ja.pressed.connect(func() -> void:
		fenster.schliesse()
		if Spiel.ort(id).is_empty():
			return
		bed.waehle("", "")
		Spiel.reisse_ab(Spiel.ort(id), merk.behalten and merk.folge[0].kann_behalten))
	Spiel.nebenher(func(k: Dictionary) -> Array: return [Spiel.R.abriss_vorschau(k, id, true), Spiel.R.abriss_vorschau(k, id, false)], func(e: Array) -> void:
		if is_instance_valid(platz) and platz.is_inside_tree():
			merk.folge = e
			zeige.call())


func _krise() -> void:
	fenster.oeffne(480)
	fenster.titel(Texte.t("fenster.krise"))
	fenster.satz(Texte.t("fenster.krise_text", [int(Spiel.s.px.gas)]))
	Ereignisblatt.fuelle(fenster.inhalt, "krise", 420.0)
	fenster.knoepfe([[Texte.t("fenster.werke_ansehen"), func() -> void:
		fenster.schliesse()
		leitwarte("werke")], [Texte.t("knopf.verstanden"), fenster.schliesse, true]])


func _pleite() -> void:
	Spiel.tempo = 0
	fenster.oeffne(480)
	fenster.weg_klickbar = false
	var lizenz: bool = Spiel.s.get("over_grund", "") == "lizenz_verlust"
	fenster.titel(Texte.t("fenster.lizenz" if lizenz else "fenster.pleite"), "", false)
	fenster.satz(Texte.t("fenster.lizenz_text" if lizenz else "fenster.pleite_text", [Texte.geld(-RegelnR2.pleite_grenze(Spiel.s))]))
	var r := _rettung()
	var liste: Array = [[Texte.t("menue.hauptmenue"), func() -> void: get_tree().change_scene_to_file("res://menue/hauptmenue.tscn")], [Texte.t("knopf.neues_spiel"), _neues_spiel, r.is_empty()]]
	if not r.is_empty():
		liste.append([Texte.t("knopf.zurueck_zu", [Auftragsblatt.datum(r.m)]), func() -> void:
			MenueUebergabe.setze_spielstand(r.id, r.daten)
			get_tree().reload_current_scene.call_deferred(), true])
	fenster.knoepfe(liste)


func _neues_spiel() -> void:
	fenster.schliesse()
	Spiel.neues_spiel()
	willkommen()


func _fenster_offen() -> bool:
	return fenster.visible or anfrage.visible or zeitung.visible or notfall.visible


## Ein Spielstand kann schon verloren sein, wenn er geladen wird.
func zeige_pleite() -> void:
	_zeige_bald(_pleite)


func willkommen() -> void:
	_zeige_bald(func() -> void:
		fenster.oeffne(500)
		fenster.titel(Texte.t("fenster.willkommen_nordland" if Spiel.karte_id.begins_with("nordland") else "fenster.willkommen"), "", false)
		fenster.satz(Texte.t("fenster.willkommen_text"))
		fenster.knoepfe([[Texte.t("knopf.los"), fenster.schliesse, true]]))


## Das Pausemenue gehoert dem Bereich Regeln, hier wird es nur geoeffnet.
func menue() -> void:
	if _fenster_offen() or pause:
		return
	vorher = get_viewport().get_texture().get_image()
	pause = Pausemenue.new()
	Spiel.halt += 1
	pause.fortgesetzt.connect(func() -> void:
		Spiel.halt -= 1
		pause = null
		vorher = null
		start.wende_optionen_an(), CONNECT_ONE_SHOT)
	## Klick neben das Menue schliesst es wie jedes andere Fenster.
	pause.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and pause and not pause.is_queued_for_deletion():
			pause.call("_schliessen"))
	pause.spielstand_geladen.connect(func(_slot: String, _daten: Dictionary) -> void:
		get_tree().reload_current_scene.call_deferred())
	_abdunkeln.visible = true
	flaeche.add_child(pause)
	pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause.tree_exited.connect(func() -> void: _abdunkeln.visible = false)
