class_name Einfuehrung
extends Zeigerkarte
## Nimmt im ersten Jahr an die Hand. Immer genau ein Schritt, ueberall derselbe: Liste links, Karte, Zeichen in der Welt.
## Jeder Schritt loest ein Problem und schafft das naechste (docs/auftraege/runde5-regeln.md, Abschnitt 4).
## Was noch nicht dran ist, ist gesperrt. Alle Preise in Euro je MWh.
## Der Stand liegt im Spielstand unter `lehre`: {weg = {Schritt: 1}, aus = 0 oder 1, r = 5}

signal schritt_neu

const KAPITEL := ["altdorf", "kunden", "wind", "flaute", "netz", "winter"]
const BREIT := 330.0
const SYMBOLE := {leitung = "leitungen", zeit = "uhr", warten = "uhr", preis = "geld", muehl = "stecker", anschluss = "umspannwerke", saege = "stecker", import = "import", wind = "wind", windnetz = "leitungen", vergleich = "kurve",
	reserve = "schild", flaute = "wind", sicher = "speicher", spannung = "mast", punkt = "entwicklung", winter = "wolke", auftrag = "brief",
	sturm = "sturm", voll = "mast", export = "export", abregeln = "rotor", feld = "feld", uw = "umspannwerke", gruen = "blatt", projekt = "geld", rohstoffe = "karten"}
## Ab welchem Kapitel sich etwas benutzen laesst
const AB := {bauen = 2, karten = 2, baustellen = 2, leitwarte = 3, entwicklung = 4, netzplan = 4, auftraege = 5}
const BAU_AB := {wind = 2, bat = 3, gas = 3}

var bed: Bedienung
## Name des Ziels in der Oberflaeche -> Rechteck, von der Oberflaeche beantwortet
var stelle_von: Callable
## Von wo nach wo gezogen werden soll: [ort, ort] oder leer
var zeig: Array = []
var schritt := "?"
var _takt := 0.0
var _auf := 0.0
var _puls := 0.0


var _aktuell: Array = []
## Tempo, das nach dem Lesen weitergeht
var _lief := 0
static var _stufe := {fuer = [], wert = 0}


# ---------- Stand ----------
static func _stand() -> Dictionary:
	if not Spiel.s.has("lehre"):
		## Wer laengst spielt, braucht die Einfuehrung nicht von vorn.
		Spiel.s.lehre = {weg = {}, aus = 1 if int(Spiel.s.m) >= 12 else 0, r = 5}
	elif not Spiel.s.lehre.has("r"):
		Spiel.s.lehre.r = 5
		if int(Spiel.s.m) >= 12:
			Spiel.s.lehre.aus = 1
	return Spiel.s.lehre


static func aus() -> bool:
	return int(_stand().aus) != 0 or not Spiel.r2()


static func schalte(an: bool) -> void:
	_stand().aus = 0 if an else 1
	Spiel.stand_neu.emit()


static func _gelesen(k: String) -> bool:
	return (_stand().weg as Dictionary).has(k)


func _weiter() -> void:
	_stand().weg[schritt] = 1
	_takt = 0.0
	Spiel.stand_neu.emit()


## Eigene Kraftwerke, die nach dem Start dazugekommen sind
static func _werke(quellen: Array) -> Array:
	return Spiel.s.sites.keys().filter(func(id: String) -> bool:
		var t := Spiel.art(Spiel.ort(id))
		return t.has("b") and t.t == "g" and not t.get("priv", 0) and (quellen.is_empty() or t.src in quellen))


static func _speist(id: String) -> bool:
	return Spiel.ort(id).st == "ok" and Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "ok")


static func _am_netz(id: String) -> bool:
	return not Spiel.s.sites.has(id) or not Spiel.leitungen_von(id).is_empty()


static func _beliefert(id: String) -> bool:
	return bool(Spiel.ort(id).get("on", 0)) and Spiel.d.get("cust", {}).has(id)


## Die feste Kette im ersten Jahr: [Schluessel, Kapitel, erledigt, an der Reihe, nur lesen]
static func _kette() -> Array:
	var s := Spiel.s
	var m := int(s.m)
	var wind := _werke([])
	var stille := bool(s.wx.get("calm", 0))
	## Neue Leitungen sind um Mitternacht fertig, erklaert wird bei Tageslicht.
	var hell := Spiel.zeit >= 8.0
	return [
		["leitung", "altdorf", _am_netz("alt"), true, false],
		["zeit", "altdorf", m > 0 or Spiel.tempo > 0, true, false],
		["preis", "altdorf", _gelesen("preis"), hell and _beliefert("alt"), true],
		["muehl", "kunden", _am_netz("muehl"), true, false],
		["anschluss", "kunden", _gelesen("anschluss"), true, true],
		["saege", "kunden", _am_netz("saege"), true, false],
		["import", "kunden", _gelesen("import"), hell and _beliefert("saege") and Strombild.summe(Spiel.d.imp) > 0.5, true],
		["wind", "wind", not wind.is_empty(), true, false],
		["windnetz", "wind", wind.any(_am_netz), true, false],
		["vergleich", "wind", _gelesen("vergleich"), hell and wind.any(_speist), true],
		["reserve", "flaute", _gelesen("reserve"), true, true],
		## Die Regeln legen die Flaute in Monat 8 bis 10. Wer spaeter baut, erlebt sie nicht mehr.
		["flaute", "flaute", _gelesen("flaute") or m > 10 and not stille, hell and stille, true],
		["sicher", "flaute", _werke(["bat", "psw", "gas"]).any(_am_netz) or m >= 16, true, false],
		["spannung", "netz", _gelesen("spannung"), true, true],
		["punkt", "netz", not (s.sk as Dictionary).is_empty() or int(s.pt) == 0, true, false],
		["winter", "winter", _gelesen("winter") or m >= 12, hell and m >= 9, true],
		["auftrag", "winter", _gelesen("auftrag") or m >= 14, hell and not _anfrage().is_empty(), true],
	]


## Was spaeter beim ersten Mal erklaert wird, wieder eins nach dem anderen
static func _spaeter() -> Array:
	var s := Spiel.s
	var m := int(s.m)
	var felder: int = (s.own as Array).size()
	var uw := 0
	for id: String in s.sites:
		if Spiel.ort(id).k == "uw":
			uw += 1
	var heute := Spiel.d
	var hell := Spiel.zeit >= 8.0
	return [
		["sturm", "", _gelesen("sturm"), _umgestuerzt() >= 0 and Spiel.halt == 0, true],
		["voll", "", _gelesen("voll"), hell and _volle() >= 0, true],
		["export", "", _gelesen("export"), hell and heute.has("exp") and Strombild.summe(heute.exp) > 1.0, true],
		["abregeln", "", _gelesen("abregeln"), hell and heute.has("load") and Strombild.summe(Strombild.form(heute).abgeregelt) > 1.0 and not Spiel.strom.abregeln.is_empty(), true],
		["feld", "", felder > 1, m >= 12 and not _kaufbar().is_empty(), false],
		["uw", "", uw > 0, felder > 1, false],
		["gruen", "", _gelesen("gruen"), hell and m >= 14 and not _werke(["wind", "solar", "wasser", "bio", "geo"]).is_empty(), true],
		["projekt", "", _gelesen("projekt"), hell and m >= 16, true],
		["rohstoffe", "", _gelesen("rohstoffe"), ["gasfeld_sk", "tagebau_sk", "bergwerk_sk", "bohrinsel_sk"].any(Spiel.hat), true],
	]


## Kapitel, in dem man steckt. Hinter dem letzten, wenn die Kette fertig oder ausgeblendet ist.
static func stufe() -> int:
	if Spiel.s.is_empty() or aus():
		return KAPITEL.size()
	var fuer := [Spiel.stand_nummer(), (_stand().weg as Dictionary).size(), Spiel.tempo > 0, int(Spiel.s.m)]
	if _stufe.fuer != fuer:
		_stufe = {fuer = fuer, wert = KAPITEL.size()}
		for e: Array in _kette():
			if not e[2]:
				_stufe.wert = KAPITEL.find(e[1])
				break
	return _stufe.wert


## Laeuft die Kette noch? Dann haelt die Welt alles zurueck, was nicht dran ist.
static func fuehrt() -> bool:
	return stufe() < KAPITEL.size()


## Laesst sich ein Bereich der Leiste oder ein Bauwerk schon benutzen?
static func frei(was: Variant) -> bool:
	var n := stufe()
	if n >= KAPITEL.size():
		return true
	if was is String and AB.has(was):
		return n >= int(AB[was]) or was == "entwicklung" and int(Spiel.s.pt) > 0 and n >= 3
	return n >= int(BAU_AB.get(was, 4)) if was is String else n >= 4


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
	for e: Array in _kette():
		if not e[2]:
			## Noch nicht so weit: Es wird gebaut, oder das Wetter kommt erst.
			return e if e[3] else ["warten", e[1], false, true, false, e[0]]
	for e: Array in _spaeter():
		if not e[2] and e[3]:
			return e
	return []


## [[Kapitel, fertig]] fuer Liste und Seite Auftraege
static func kapitel() -> Array:
	var offen := {}
	for e: Array in _kette():
		if not e[2]:
			offen[e[1]] = true
	return KAPITEL.map(func(k: String) -> Array: return [k, not offen.has(k)])


## Der Grund eines Notfalls bleibt gemerkt, bis er behoben ist (siehe Problemliste).
static func merke_notfall(n: Dictionary) -> void:
	_stand().notfall = str(n.ursache)


# ---------- Liste links ----------
func eintrag() -> Dictionary:
	var e := _aktuell
	if e.is_empty():
		return {}
	var k: String = e[0]
	var nr := KAPITEL.find(e[1]) + 1
	return {schluessel = k, symbol = SYMBOLE.get(k, "flagge"), kopf = Texte.t("lehre." + k), text = Texte.t("kapitel." + str(e[1])) if e[1] else "", stand = Texte.t("ecke.von", [nr, KAPITEL.size()]) if nr > 0 else "", blatt = _blatt}


func _blatt(b: Auftragsblatt) -> void:
	Stil.leere(b)
	b.add_child(Stil.text(Texte.t("lehre.titel"), "Titel"))
	var e := _aktuell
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


# ---------- Inhalt ----------
static func _je_mwh(v: float) -> String:
	return Texte.t("lw.je_mwh", [roundi(v)])


static func _mwh_tag(v: float) -> String:
	return Texte.t("lehre.mwh_tag", [roundi(v)])


static func _kosten(id: String) -> float:
	return float((Spiel.R.ortsdaten(Spiel.s, id).get("kosten_mwh", {}) as Dictionary).get("summe", 0.0))


static func _importpreis() -> float:
	return Strombild.summe(Spiel.strom.preise.import) / 24.0


static func _anschluss() -> String:
	for id: String in Spiel.s.sites:
		if Spiel.art(Spiel.ort(id)).t == "n" and not Spiel.leitungen_von(id).is_empty():
			return id
	return ""


## Der Satz zum Schritt, wo noetig mit den Zahlen aus dem Spiel
static func _satz(e: Array) -> String:
	var k: String = e[0]
	match k:
		"warten":
			return Texte.t("lehre.warten_" + str(e[5])) if Texte.gibt_es("lehre.warten_" + str(e[5])) else Texte.t("lehre.warten_text")
		"preis":
			var a: Dictionary = Spiel.R.ortsdaten(Spiel.s, "alt")
			return Texte.t("lehre.preis_text", [Texte.punkte(a.groesse), roundi(a.preis), roundi(_kosten("akw"))])
		"auftrag":
			return Texte.t("lehre.auftrag_text", [Auftragsblatt.titel(_anfrage())])
		"winter":
			var r := Spiel.reserve()
			return Texte.t("lehre.winter_knapp" if r < -0.05 else "lehre.winter_text", [Texte.mw(absf(r))])
	return Texte.t("lehre.%s_text" % k)


## Die Zahlen dazu: [Name, Wert, Farbe], [Name, vorher, nachher, Farbe] oder leer fuer einen Strich
static func _zahlen(k: String) -> Array:
	match k:
		"preis":
			var p := float(Spiel.R.ortsdaten(Spiel.s, "alt").preis)
			var c := _kosten("akw")
			return [[Texte.t("lehre.z_altdorf"), _je_mwh(p)], [Texte.t("lehre.z_werk"), _je_mwh(c)], [], [Texte.t("lehre.z_bleibt"), _je_mwh(p - c), Werte.GUT if p > c else Werte.ROT]]
		"import":
			return [[Begriffe.marke("import"), _mwh_tag(Strombild.summe(Spiel.d.imp))], [Texte.t("lehre.z_import"), _je_mwh(_importpreis()), Werte.WARN], [Texte.t("lehre.z_werk"), _je_mwh(_kosten("akw"))], [Texte.t("lehre.z_saege"), _je_mwh(Spiel.R.ortsdaten(Spiel.s, "saege").preis)]]
		"vergleich":
			var v := Strombild.vergleich(Spiel.s, _werke([]))
			return [[Begriffe.marke("import"), str(roundi(v.vorher.import)), _mwh_tag(v.nachher.import), Werte.GUT if v.nachher.import < v.vorher.import else Werte.TEXT],
				[Texte.t("lehre.z_mittel"), str(roundi(v.vorher.kosten)), _je_mwh(v.nachher.kosten), Werte.GUT if v.nachher.kosten < v.vorher.kosten else Werte.WARN], [Texte.t("lehre.z_kunden"), _je_mwh(v.nachher.preis)]]
		"reserve", "winter":
			var r: Dictionary = Spiel.strom.reserve
			return [[Texte.t("begriff.eigen"), Texte.mw(r.eigen)], [Begriffe.marke("import"), Texte.mw(r.import_max)], [Texte.t("begriff.hoechster_verbrauch"), Texte.mw(r.verbrauch_max)], [], [Begriffe.marke("reserve"), Texte.mw(r.reserve) if float(r.reserve) >= 0.0 else "−" + Texte.mw(-float(r.reserve)), Kopfleiste.reserveton(r.reserve)]]
		"flaute":
			return [[Begriffe.marke("import"), _mwh_tag(Strombild.summe(Spiel.d.imp)), Werte.WARN], [Texte.t("lehre.z_import"), _je_mwh(_importpreis())]]
		"sicher":
			var l: Array = []
			for x: String in ["bat", "gas"]:
				l.append([Texte.t("art." + x) + ", " + Texte.mw_rund(Spiel.arten[x].mw), Texte.geld(Spiel.kosten(x))])
			return l
		"spannung", "voll":
			var l: Array = []
			for i in Spiel.spannungen.size():
				l.append([Texte.t("spannung.%d" % i), Texte.t("lehre.bis_mw", [Texte.mw_rund(Spiel.spannungen[i].cap)])])
			var x := _wichtigste() if k == "spannung" else _volle()
			if x >= 0:
				l.append([])
				l.append([Merkzettel.name_linie(Spiel.leitung(x)), Texte.t("lehre.von_mw", [Texte.zahl(Spiel.spitze_linie(Spiel.leitung(x))), Texte.mw_rund(Spiel.kapazitaet(Spiel.leitung(x)))]), Werte.WARN])
			return l
		"export":
			return [[Begriffe.marke("export"), _mwh_tag(Strombild.summe(Spiel.d.exp))], [Texte.t("lehre.z_export"), _je_mwh(Strombild.summe(Spiel.strom.preise.export) / 24.0)], [Texte.t("lehre.z_kunden"), _je_mwh(Strombild.kundenpreis(Spiel.s))]]
		"abregeln":
			return [[Begriffe.marke("abgeregelt"), _mwh_tag(Strombild.summe(Strombild.form(Spiel.d).abgeregelt)), Werte.WARN]]
	return []


## Die am staerksten belastete Leitung
static func _wichtigste() -> int:
	var best := -1
	var hoch := 0.0
	for l: Dictionary in Spiel.s.lines:
		if l.st == "ok" and Spiel.spitze_linie(l) > hoch:
			hoch = Spiel.spitze_linie(l)
			best = int(l.id)
	return best


func _fuelle(e: Array) -> void:
	Stil.leere(inhalt)
	if e.is_empty():
		return
	## Wo etwas auf der Karte zu tun ist, gehen Klicks durch das Schild hindurch.
	mouse_filter = Control.MOUSE_FILTER_STOP if e[4] else Control.MOUSE_FILTER_IGNORE
	var k: String = e[0]
	var nr := KAPITEL.find(e[1])
	var oben := Stil.reihe(8)
	var kap := Stil.text(Texte.t("lehre.kapitel", [nr + 1, Texte.t("kapitel." + str(e[1]))]) if nr >= 0 else Texte.t("lehre.neu"), "Klein")
	kap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oben.add_child(kap)
	oben.add_child(Symbolknopf.neu("kreuz", Texte.t("lehre.aus"), func() -> void: schalte(false), Vector2(26, 22), 13.0))
	inhalt.add_child(oben)
	inhalt.add_child(Stil.text(Texte.t("lehre." + k), "Zahl"))
	inhalt.add_child(Erklaertext.neu(_satz(e), BREIT, Werte.NORMAL))
	var z := _zahlen(k)
	if not z.is_empty():
		var luft := Control.new()
		luft.custom_minimum_size.y = 2
		inhalt.add_child(luft)
		for x: Array in z:
			inhalt.add_child(Stil.strich() if x.is_empty() else Zeile.wechsel(x[0], x[1], x[2], x[3]) if x.size() == 4 else Zeile.neu(x[0], x[1], x[2] if x.size() > 2 else Werte.TEXT))
	if k == "sturm":
		Ereignisblatt.fuelle(inhalt, k, BREIT)
	if e[4]:
		var w := Stil.knopf(Texte.t("lehre.weiter"), _weiter, "KnopfHaupt")
		w.size_flags_horizontal = Control.SIZE_SHRINK_END
		w.custom_minimum_size.x = 110
		inhalt.add_child(w)


# ---------- Platz ----------
## Ort, um den es gerade geht. Nur dieser traegt in der Welt ein Zeichen.
func ziel() -> String:
	match schritt:
		"leitung", "preis":
			return "alt"
		"muehl", "saege":
			return schritt
	return ""


## Wohin der Zeiger zeigt: [Mitte, Abstand] oder leer, wenn die Stelle gerade nicht da ist.
func _wohin() -> Array:
	match schritt:
		"leitung":
			return _ort("alt" if not Spiel.s.sites.has("akw") else "akw")
		"preis", "uw", "gruen":
			return _ort("alt")
		"muehl", "saege":
			return _ort(schritt)
		"anschluss":
			return _ort("muehl")
		"import", "export":
			return _ort(_anschluss())
		"windnetz", "vergleich":
			for id: String in _werke([]):
				if schritt == "vergleich" or Spiel.leitungen_von(id).is_empty():
					return _ort(id)
			return []
		"abregeln":
			return _ort(Spiel.strom.abregeln[0]) if not Spiel.strom.abregeln.is_empty() else []
		"voll", "spannung":
			var l := Spiel.leitung(_volle() if schritt == "voll" else _wichtigste())
			if l.is_empty():
				return []
			return [bed.ort_im_bild(Spiel.ort(l.a)).lerp(bed.ort_im_bild(Spiel.ort(l.b)), 0.5), 24.0]
		"feld":
			var id := _kaufbar()
			if id.is_empty():
				return []
			var f: Dictionary = Spiel.felder()[id]
			return [bed.im_bild(f.x, f.z), 70.0]
		"warten":
			## Laeuft die Zeit schon, gibt es nichts zu zeigen.
			if Spiel.tempo > 0:
				return []
	var r: Rect2 = stelle_von.call(schritt)
	if not r.has_area():
		return []
	match schritt:
		"winter", "reserve", "flaute":
			return [Vector2(r.get_center().x, r.end.y), 0.0]
		"auftrag", "sturm":
			return [Vector2(r.end.x, r.get_center().y), 0.0]
	return [r.get_center(), maxf(r.size.x, r.size.y) * 0.5]


func _ort(id: String) -> Array:
	var w := Spiel.ort(id)
	return [] if w.is_empty() else [bed.ort_im_bild(w) - Vector2(0, 14), clampf(float(Spiel.art(w).r) * bed.kamera.massstab() * 0.8, 24.0, 160.0)]


## Solange etwas zu lesen oder zu tun ist, steht die Zeit. Danach laeuft sie von selbst weiter.
func _halte(neu: String) -> void:
	var haupt := fuehrt()
	## Waehrend der Kette loesen die Regeln keinen Notfall aus.
	Spiel.s.tut = 1 if haupt and int(Spiel.s.m) < 12 else 0
	if neu == "warten":
		if _lief > 0 and Spiel.tempo == 0 and schritt != "?":
			Spiel.tempo = _lief
	elif neu and neu != "zeit" and (haupt or _aktuell[4]) and Spiel.tempo > 0:
		_lief = Spiel.tempo
		Spiel.tempo = 0
	elif neu.is_empty() and _lief > 0 and Spiel.tempo == 0 and schritt != "?":
		Spiel.tempo = _lief
		_lief = 0


func folge(dt: float, belegt: Array[Rect2], still: bool) -> void:
	_takt -= dt
	if _takt <= 0.0:
		_takt = 0.25
		var e := _jetzt()
		var jetzt: String = e[0] if not e.is_empty() else ""
		if jetzt != schritt or jetzt == "warten" and e != _aktuell:
			_aktuell = e
			_halte(jetzt)
			schritt = jetzt
			schritt_neu.emit()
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
