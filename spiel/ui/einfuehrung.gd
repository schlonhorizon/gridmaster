class_name Einfuehrung
extends Zeigerkarte
## Die Einfuehrung in acht kurzen Kapiteln. Jeder Schritt haengt mit einem Zeiger an der Stelle, um die es geht.
## Entweder ist etwas zu tun, dann ist der Schritt fertig, sobald es getan ist, oder es gibt etwas zu lesen, dann geht es mit „Weiter“ weiter.
## Der Stand liegt im Spielstand unter `lehre`: {weg = {Schritt: 1}, aus = 0 oder 1}

const KAPITEL := ["werk", "dorf", "kunden", "wind", "winter", "voll", "auftrag", "feld"]
const PLAN_GESEHEN := 1
const BREIT := 290.0
const SYMBOLE := {leitung = "leitungen", zeit = "uhr", punkt = "entwicklung", werk = "kraftwerke", geld = "geld", verbrauch = "strom", muehl = "stecker", saege = "stecker", wind = "wind", windnetz = "leitungen", mix = "wind",
	winter = "wolke", voll = "mast", auftrag = "brief", feld = "feld", uw = "umspannwerke", hoch = "mast", plan = "netzplan", sturm = "sturm", import = "leitungen", projekt = "geld", rohstoffe = "karten", gruen = "blatt"}

var bed: Bedienung
## Name des Ziels in der Oberflaeche -> Rechteck, von der Oberflaeche beantwortet
var stelle_von: Callable
## Von wo nach wo gezogen werden soll: [ort, ort] oder leer
var zeig: Array = []
var schritt := "?"
var _takt := 0.0
var _auf := 0.0
var _puls := 0.0


# ---------- Stand ----------
static func _stand() -> Dictionary:
	if not Spiel.s.has("lehre"):
		## Wer laengst spielt, braucht die Einfuehrung nicht von vorn.
		Spiel.s.lehre = {weg = {}, aus = 1 if int(Spiel.s.m) >= 12 else 0}
	return Spiel.s.lehre


static func aus() -> bool:
	return int(_stand().aus) != 0


static func schalte(an: bool) -> void:
	_stand().aus = 0 if an else 1
	Spiel.stand_neu.emit()


static func _gelesen(k: String) -> bool:
	return (_stand().weg as Dictionary).has(k)


func _weiter() -> void:
	_stand().weg[schritt] = 1
	_takt = 0.0
	Spiel.stand_neu.emit()


## [Schluessel, Kapitel, erledigt, an der Reihe, nur lesen]
static func _schritte() -> Array:
	var s := Spiel.s
	var m := int(s.m)
	var werke: Array = []
	var uw := 0
	for id: String in s.sites:
		var t := Spiel.art(Spiel.ort(id))
		if t.has("b") and t.t == "g" and not t.get("priv", 0):
			werke.append(id)
		if Spiel.ort(id).k == "uw":
			uw += 1
	var felder: int = (s.own as Array).size()
	var hoch := (s.lines as Array).any(func(l: Dictionary) -> bool: return int(l.v) >= 1)
	var laeuft: bool = Spiel.d.has("gen") and s.sites.has("akw") and float(Spiel.ertrag(Spiel.ort("akw")).get("mwh_monat", 0.0)) > 0.0
	var am_netz := werke.filter(func(id: String) -> bool: return not Spiel.leitungen_von(id).is_empty())
	var speist := am_netz.filter(func(id: String) -> bool: return Spiel.ort(id).st == "ok" and Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "ok"))
	var l: Array = [
		["leitung", "werk", not (s.lines as Array).is_empty(), true, false],
		["zeit", "werk", m > 0 or Spiel.tempo > 0, true, false],
		["werk", "werk", _gelesen("werk"), laeuft, true],
		["geld", "dorf", _gelesen("geld"), laeuft, true],
		["verbrauch", "dorf", _gelesen("verbrauch"), laeuft, true],
		["punkt", "", not (s.sk as Dictionary).is_empty(), int(s.pt) > 0, false],
		## Was von selbst eintritt, geht vor, damit es zur rechten Zeit kommt.
		["sturm", "", _gelesen("sturm"), _umgestuerzt() >= 0 and Spiel.halt == 0, true],
		["voll", "voll", _gelesen("voll"), m > 0 and _volle() >= 0, true],
		["winter", "winter", _gelesen("winter"), m >= 6 and m % 12 >= 6 and m % 12 <= 10 and not Spiel.schlimmste.is_empty(), true],
		["auftrag", "auftrag", _gelesen("auftrag"), not _anfrage().is_empty(), true],
		["muehl", "kunden", not Spiel.leitungen_von("muehl").is_empty(), m >= 1 and s.sites.has("muehl") and (_gelesen("verbrauch") or m >= 6), false],
		["saege", "kunden", not Spiel.leitungen_von("saege").is_empty(), m >= 1 and s.sites.has("saege") and _gelesen("verbrauch"), false],
		["wind", "wind", not werke.is_empty(), m >= 1 and (_gelesen("verbrauch") or m >= 6), false],
		["windnetz", "wind", werke.is_empty() or not am_netz.is_empty(), not werke.is_empty(), false],
		["mix", "wind", _gelesen("mix"), not speist.is_empty() and laeuft, true],
		["feld", "feld", felder > 1, m >= 2 and not _kaufbar().is_empty(), false],
		["uw", "feld", uw > 1 or hoch, felder > 1, false],
		["hoch", "feld", hoch, felder > 1 and uw > 1, false],
		["plan", "feld", int(s.get("tut", 0)) & PLAN_GESEHEN != 0, felder > 1, false],
		["import", "", _gelesen("import"), s.sites.has("grenz") and Spiel.leitungen_von("grenz").any(func(x: Dictionary) -> bool: return x.st == "ok"), true],
		["gruen", "", _gelesen("gruen"), Spiel.r2() and m >= 12 and not speist.is_empty() and speist.any(func(id: String) -> bool: return Spiel.art(Spiel.ort(id)).get("src", "") in ["wind", "solar", "wasser", "bio", "geo"]), true],
		["projekt", "", _gelesen("projekt"), Spiel.r2() and m >= 14 and not speist.is_empty(), true],
		["rohstoffe", "", _gelesen("rohstoffe"), ["gasfeld_sk", "tagebau_sk", "bergwerk_sk", "bohrinsel_sk"].any(Spiel.hat), true],
	]
	return l


static func _umgestuerzt() -> int:
	for l: Dictionary in Spiel.s.lines:
		if Spiel.liegt(l):
			return int(l.id)
	return -1


static func _volle() -> int:
	for l: Dictionary in Spiel.s.lines:
		if l.st == "ok" and not Spiel.liegt(l) and Spiel.spitze_linie(l) > Spiel.kapazitaet(l) * 0.985:
			return int(l.id)
	return -1


static func _anfrage() -> Dictionary:
	for a: Dictionary in Auftragsblatt.alle():
		if a.status == "neu" and a.art != "anschluss":
			return a
	return {}


static func _kaufbar() -> String:
	for id: String in Spiel.felder():
		if Spiel.am_rand(id) and Spiel.R.darf_feld(Spiel.s, id).get_slice("|", 0) in ["", "grund.kein_geld"]:
			return id
	return ""


static func _jetzt() -> Array:
	if aus():
		return []
	for e: Array in _schritte():
		if not e[2] and e[3]:
			return e
	return []


## [[Kapitel, fertig]] fuer Liste und Seite Auftraege
static func kapitel() -> Array:
	var offen := {}
	for e: Array in _schritte():
		if not e[2]:
			offen[e[1]] = true
	return KAPITEL.map(func(k: String) -> Array: return [k, not offen.has(k)])


# ---------- Liste links ----------
func eintrag() -> Dictionary:
	var e := _jetzt()
	if e.is_empty():
		return {}
	var k: String = e[0]
	var nr := KAPITEL.find(e[1]) + 1
	return {schluessel = k, symbol = SYMBOLE.get(k, "flagge"), kopf = Texte.t("lehre." + k), text = Texte.t("kapitel." + str(e[1])) if e[1] and Texte.t("kapitel." + str(e[1])) != Texte.t("lehre." + k) else "", stand = Texte.t("ecke.von", [nr, KAPITEL.size()]) if nr > 0 else "", blatt = _blatt}


func _blatt(b: Auftragsblatt) -> void:
	Stil.leere(b)
	b.add_child(Stil.text(Texte.t("lehre.titel"), "Titel"))
	var e := _jetzt()
	for x: Array in kapitel():
		var h := Stil.reihe(10)
		h.custom_minimum_size = Vector2(Auftragsblatt.BREIT, 28)
		var dran: bool = not e.is_empty() and e[1] == x[0]
		h.add_child(Stil.text(Texte.t("kapitel." + str(x[0])), "Fett" if dran else "Leise"))
		h.add_child(Stil.luft())
		if x[1] or dran:
			h.add_child(Symbolbild.neu("haken" if x[1] else "zurueck", 18, Werte.GUT if x[1] else Werte.STROM))
		b.add_child(h)
	var k := Stil.knopf(Texte.t("lehre.aus"), func() -> void:
		schalte(false))
	b.add_child(k)


func merke_plan() -> void:
	if int(Spiel.s.get("tut", 0)) & PLAN_GESEHEN == 0:
		Spiel.s.tut = int(Spiel.s.get("tut", 0)) | PLAN_GESEHEN


# ---------- Inhalt ----------
static func _je_mwh(v: float) -> String:
	return Texte.t("lw.je_mwh", [roundi(v)])


## Der Satz zum Schritt, wo noetig mit den Zahlen aus dem Spiel
static func _satz(k: String) -> String:
	match k:
		"winter":
			var h := Spiel.schlimmste
			var u := float(h.uebrig)
			return Texte.t("lehre.winter_knapp" if u < -0.05 else "lehre.winter_text", [Texte.monat(h.monat), Texte.mw(absf(u))])
		"auftrag":
			return Texte.t("lehre.auftrag_text", [Auftragsblatt.titel(_anfrage())])
	return Texte.t("lehre.%s_text" % k)


## Die Zahlen dazu: [[Name, Wert, Farbe]]
static func _zahlen(k: String) -> Array:
	match k:
		"werk":
			var e := Spiel.ertrag(Spiel.ort("akw"))
			var n := maxf(0.001, float(e.mwh_monat)) / 1000.0
			var alt := float(e.get("ersparnis_mod", 0.0))
			var l: Array = [[Texte.t("lehre.z_gas"), _je_mwh(float(e.brennstoff) / n)]]
			if float(e.get("co2", 0.0)) > 0.0:
				l.append([Texte.t("lw.co2"), _je_mwh(float(e.co2) / n)])
			l.append([Texte.t("lehre.z_betrieb"), _je_mwh((float(e.unterhalt) - alt) / n)])
			if alt > 0.0:
				l.append([Texte.t("lehre.z_alter"), _je_mwh(alt / n)])
			l.append([Texte.t("lehre.z_zusammen"), _je_mwh(float(e.ausgaben) / n), Werte.STROM])
			return l
		"geld":
			var ein := 0.0
			var werk := 0.0
			for id: String in Spiel.s.sites:
				var w := Spiel.ort(id)
				if Spiel.meins(w) and w.st == "ok":
					var x := Spiel.ertrag(w)
					if Spiel.art(w).t == "c":
						ein += float(x.get("einnahmen", 0.0))
					else:
						werk += float(x.get("ausgaben", 0.0))
			return [[Texte.t("lehre.z_erloes"), Texte.geld_vz(ein)], [Texte.t("lehre.z_werk"), Texte.geld_vz(-werk)], [Texte.t("lehre.z_netz"), Texte.geld_vz(Spiel.ergebnis - ein + werk)],
				[Texte.t("lehre.z_gewinn"), Texte.geld_vz(Spiel.ergebnis), Werte.GUT if Spiel.ergebnis >= 0.0 else Werte.ROT]]
		"verbrauch":
			for e: Dictionary in Spiel.spanne.orte:
				if e.id == "alt":
					return [[Texte.t("lehre.z_nacht"), Texte.mw(e.mindest)], [Texte.t("lehre.z_schnitt"), Texte.mw(e.schnitt)], [Texte.t("lehre.z_abend"), Texte.mw(e.hoechst), Werte.STROM]]
		"mix":
			var l: Array = []
			for id: String in Spiel.s.sites:
				var w := Spiel.ort(id)
				if Spiel.art(w).t == "g" and w.st == "ok" and Spiel.meins(w) and l.size() < 4:
					var x := float(Spiel.ertrag(w).get("kosten_je_mwh", 0.0))
					if x > 0.0:
						l.append([w.n, _je_mwh(x)])
			return l
	return []


func _fuelle(e: Array) -> void:
	Stil.leere(inhalt)
	if e.is_empty():
		return
	## Wo etwas auf der Karte zu tun ist, gehen Klicks durch das Schild hindurch.
	mouse_filter = Control.MOUSE_FILTER_STOP if e[4] else Control.MOUSE_FILTER_IGNORE
	var k: String = e[0]
	var nr := KAPITEL.find(e[1])
	var oben := Stil.reihe(8)
	var kap := Stil.text(Texte.t("lehre.kapitel", [nr + 1, Texte.t("kapitel." + str(e[1]))]) if nr >= 0 else Texte.t("lehre.titel"), "Klein")
	kap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oben.add_child(kap)
	oben.add_child(Symbolknopf.neu("kreuz", Texte.t("lehre.aus"), func() -> void: schalte(false), Vector2(26, 22), 13.0))
	inhalt.add_child(oben)
	inhalt.add_child(Stil.text(Texte.t("lehre." + k), "Zahl"))
	inhalt.add_child(Stil.text(_satz(k), "Leise", Color.TRANSPARENT, BREIT))
	var z := _zahlen(k)
	if not z.is_empty():
		var luft := Control.new()
		luft.custom_minimum_size.y = 2
		inhalt.add_child(luft)
		for i in z.size():
			if z.size() > 2 and i == z.size() - 1 and k in ["werk", "geld"]:
				inhalt.add_child(Stil.strich())
			inhalt.add_child(Zeile.neu(z[i][0], z[i][1], z[i][2] if z[i].size() > 2 else Werte.TEXT))
	if e[4]:
		var w := Stil.knopf(Texte.t("lehre.weiter"), _weiter, "KnopfHaupt")
		w.size_flags_horizontal = Control.SIZE_SHRINK_END
		w.custom_minimum_size.x = 110
		inhalt.add_child(w)


# ---------- Platz ----------
## Wohin der Zeiger zeigt: [Mitte, Abstand] oder leer, wenn die Stelle gerade nicht da ist.
func _wohin() -> Array:
	match schritt:
		"leitung", "werk":
			return _ort("alt" if not Spiel.s.sites.has("akw") else "akw")
		"geld", "verbrauch", "uw", "gruen":
			return _ort("alt")
		"muehl", "saege":
			return _ort(schritt)
		"import":
			return _ort("grenz")
		"windnetz", "mix":
			for id: String in Spiel.s.sites:
				var t := Spiel.art(Spiel.ort(id))
				if t.has("b") and t.t == "g" and (schritt == "mix" or Spiel.leitungen_von(id).is_empty()):
					return _ort(id)
			return []
		"hoch":
			for id: String in Spiel.s.sites:
				if Spiel.ort(id).k == "uw":
					return _ort(id)
		"voll":
			var l := Spiel.leitung(_volle())
			if l.is_empty():
				return []
			return [bed.ort_im_bild(Spiel.ort(l.a)).lerp(bed.ort_im_bild(Spiel.ort(l.b)), 0.5), 24.0]
		"feld":
			var id := _kaufbar()
			if id.is_empty():
				return []
			var f: Dictionary = Spiel.felder()[id]
			return [bed.im_bild(f.x, f.z), 70.0]
	var r: Rect2 = stelle_von.call(schritt)
	if not r.has_area():
		return []
	match schritt:
		"winter":
			return [Vector2(r.get_center().x, r.end.y), 0.0]
		"auftrag", "sturm":
			return [Vector2(r.end.x, r.get_center().y), 0.0]
	return [r.get_center(), maxf(r.size.x, r.size.y) * 0.5]


func _ort(id: String) -> Array:
	var w := Spiel.ort(id)
	return [] if w.is_empty() else [bed.ort_im_bild(w) - Vector2(0, 14), clampf(float(Spiel.art(w).r) * bed.kamera.massstab() * 0.8, 24.0, 160.0)]


func folge(dt: float, belegt: Array[Rect2], still: bool) -> void:
	_takt -= dt
	if _takt <= 0.0:
		_takt = 0.25
		var e := _jetzt()
		var jetzt: String = e[0] if not e.is_empty() else ""
		if jetzt != schritt:
			schritt = jetzt
			_auf = 0.0
			zeig = {leitung = ["akw", "alt"], muehl = ["alt", "muehl"], saege = ["alt", "saege"]}.get(jetzt, [])
			_fuelle(e)
	var p := _wohin() if schritt and not still else []
	visible = not p.is_empty()
	if not visible:
		_auf = 0.0
		return
	_auf = lerpf(_auf, 1.0, Stil.weich(dt, 0.12)) if _auf < 0.997 else 1.0
	_puls += dt
	modulate.a = _auf
	## Liegt die Stelle ausserhalb, zeigt die Karte vom Rand aus dorthin.
	var bild := get_viewport_rect().size
	var m: Vector2 = (p[0] as Vector2).clamp(Vector2(20, 60), bild - Vector2(20, 60)) if p[1] > 0.0 else p[0]
	## Den vorgemachten Weg nicht zudecken.
	if zeig.size() == 2 and not Spiel.ort(zeig[0]).is_empty() and not Spiel.ort(zeig[1]).is_empty():
		var a := bed.ort_im_bild(Spiel.ort(zeig[0]))
		var b := bed.ort_im_bild(Spiel.ort(zeig[1]))
		for i in 6:
			belegt.append(Rect2(a.lerp(b, i / 5.0), Vector2.ZERO).grow(26.0))
	stelle(m, float(p[1]) + (2.0 + 4.0 * sin(_puls * 3.0) if Stil.bewegt else 4.0), belegt)
