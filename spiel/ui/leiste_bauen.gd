class_name LeisteBauen
extends Control
## Inhalt der Leiste beim Bauen: Kategorien unten, Bauwerke darueber, Einzelheiten im Fluegel.

## Name, Platz, Symbol
const KATEGORIEN := [["leitungen", -402.0, "leitungen"], ["umspannwerke", -290.0, "umspannwerke"], ["erneuerbar", -178.0, "blatt"], ["klassisch", 158.0, "werk"], ["speicher", 250.0, "speicher"], ["rohstoffe", 342.0, "lore"]]
const PLANEN := 454.0
const PLAETZE := [-462.0, -366.0, -270.0, -174.0, 78.0, 174.0, 270.0, 366.0]
## Was in welcher Kategorie an welchem Platz liegt. Zahlen sind Spannungen.
const INHALT := {
	leitungen = [0, 1, 2],
	umspannwerke = ["sp", "uw", "uw3"],
	erneuerbar = [null, "windpark", "solarpark", "wasser", "seepark", "bio", "geo"],
	klassisch = [null, "gas", "kohle", "braun", "oel", "atom"],
	speicher = [null, null, null, null, "bat", "psw"],
	rohstoffe = ["tagebau", "bergwerk", "gasfeld", "bohrinsel", "kohlehafen", "lager_k", "lager_g", "lager_o"],
}
const NAME := ["klein", "mittel", "gross"]
const BREIT := 378.0

var bed: Bedienung
var leiste: Leiste
var boegen: Boegen
var kategorie := "erneuerbar"
## Gewaehlter Eintrag, null = keiner
var wahl: Variant = null
## Zuletzt gezeigter Eintrag, bleibt beim Zuklappen stehen
var _letzt: Variant = "windpark"
var _seite := -1
## Links steht der Begleiter, dann geht der Fluegel rechts auf.
var links_zu := false
## Gemerkte Groesse je Bauwerk
var _groesse: Dictionary = {}
var _kat: Dictionary = {}
var _kacheln: Array[Baukachel] = []
var _fluegel := Control.new()
var _schiene := Groessenwahl.new()
var _zeile := ""
var _name := ""
var _preis := ""
var _preis_ton := Werte.TEXT
var _hin := Button.new()
var _zahlung: Wahlschiene
var _art: Wahlschiene
var _planen: Symbolknopf
var _angebot := ""
var _lager := ""


func _ready() -> void:
	for e: Array in KATEGORIEN:
		var b := Symbolknopf.neu(e[2], Texte.t("leiste." + e[0]), waehle_kategorie.bind(e[0]), Vector2(66, 58), 28.0)
		b.position = Vector2(float(e[1]) - 33.0, -59.0)
		add_child(b)
		_kat[e[0]] = b
	for i in PLAETZE.size():
		var k := Baukachel.new()
		k.pressed.connect(func() -> void: waehle(_eintrag(i)))
		Tipp.an(k, func() -> Variant: return _tipp(_eintrag(i)))
		add_child(k)
		_kacheln.append(k)
	_fluegel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fluegel.size = Vector2(BREIT, 300)
	_fluegel.draw.connect(_male_fluegel)
	add_child(_fluegel)
	_schiene.position = Vector2(12, 40)
	_schiene.size = Vector2(BREIT - 16.0, Groessenwahl.HOCH)
	_schiene.gewaehlt.connect(func(i: int) -> void:
		_groesse[_letzt] = i
		_nimm())
	_fluegel.add_child(_schiene)
	_zahlung = Wahlschiene.neu([[Texte.t("projekt.kasse"), "", true], [Texte.t("projekt.projekt"), "", true]], func(i: int) -> void:
		bed.bauen.zahlen = "projekt" if i == 1 else "kasse"
		bed.bauen.platz = Vector2.INF
		_beschreibe(), true, 34.0)
	_fluegel.add_child(_zahlung)
	_zahlung.size = Vector2(BREIT - 20.0, 34)
	_art = Wahlschiene.neu([], func(i: int) -> void:
		bed.bauen.wie = Leitungsart.moeglich(int(_letzt))[i]
		_beschreibe(), false, 34.0)
	_fluegel.add_child(_art)
	_art.position = Vector2(12, 74)
	_planen = Symbolknopf.neu("planen", func() -> Variant: return Texte.t("planen.aus" if Spiel.planung.an else "planen.an"), func() -> void: Spiel.planung.an = not Spiel.planung.an, Vector2(66, 58), 28.0)
	_planen.position = Vector2(PLANEN - 33.0, -59.0)
	add_child(_planen)
	Spiel.planung.neu.connect(func() -> void:
		_planen.gewaehlt = Spiel.planung.an
		_planen.marke = "." if not Spiel.planung.leer() else ""
		if Spiel.planung.an and Bauen.ist_park(bed.bauen.werkzeug):
			lege_weg())
	_hin.theme_type_variation = "KnopfFlach"
	_hin.focus_mode = Control.FOCUS_NONE
	_hin.text = Texte.t("leiste.freischalten")
	_hin.pressed.connect(func() -> void: leiste.oeffne("entwicklung"))
	_fluegel.add_child(_hin)
	frische_auf()


func _eintrag(i: int) -> Variant:
	var l: Array = INHALT[kategorie]
	var e: Variant = l[i] if i < l.size() else null
	## Was es im gewaehlten Regelwerk nicht gibt oder in der Einfuehrung noch nicht dran ist, bleibt weg.
	return null if e is String and _groessen(e).is_empty() or e != null and not Begleiter.frei(e) else e


func _ist(e: Variant) -> bool:
	return typeof(e) == typeof(wahl) and e == wahl


## Bauart zur gemerkten Groesse
func bauart(e: Variant) -> String:
	if not e is String:
		return ""
	var g := _groessen(e)
	return g[clampi(int(_groesse.get(e, 0)), 0, g.size() - 1)]


static func _groessen(e: String) -> Array[String]:
	var erlaubt: Array[String] = Spiel.R.bauarten(Spiel.s)
	return (Spiel.R.groessen_fuer(e) as Array[String]).filter(func(k: String) -> bool: return erlaubt.has(k))


## Jedes Bauwerk einmal, in der Reihenfolge der Leiste.
static func alle() -> Array[String]:
	var l: Array[String] = []
	for k: String in INHALT:
		for e: Variant in INHALT[k]:
			if e is String and not _groessen(e).is_empty() and Begleiter.frei(e):
				l.append(e)
	return l


static func gesperrt(e: Variant) -> bool:
	return not faehigkeit(e).is_empty()


## Fehlende Faehigkeit, leer wenn alles da ist.
static func faehigkeit(e: Variant) -> String:
	var t: Dictionary = Spiel.spannungen[e] if e is int else Spiel.arten[e]
	return t.skill if t.has("skill") and not Spiel.hat(t.skill) else ""


static func titel(e: Variant) -> String:
	return Texte.t("spannung.%d" % e) if e is int else Texte.t("art." + str(e))


func _tipp(e: Variant) -> Variant:
	## Was schon im Fluegel steht, braucht kein Schild.
	if e == null or _ist(e):
		return ""
	var z: Array = [[titel(e), "Fett"]]
	if gesperrt(e):
		z.append([Texte.t("bauen.lernen", [Texte.koennen(faehigkeit(e))]), "Klein"])
	return z


## Kachel dieses Bauwerks, oder die Kategorie, in der es liegt
func stelle_von(k: String) -> Rect2:
	for i in _kacheln.size():
		var e: Variant = _eintrag(i)
		if e is String and e == k and _kacheln[i].visible:
			return _kacheln[i].get_global_rect()
	for n: String in INHALT:
		if (INHALT[n] as Array).has(k):
			return (_kat[n] as Control).get_global_rect()
	return Rect2()


# ---------- Waehlen ----------
func waehle_kategorie(k: String) -> void:
	if k == kategorie:
		return
	lege_weg()
	kategorie = k
	frische_auf()


func waehle(e: Variant) -> void:
	if e == null:
		return
	if _ist(e):
		lege_weg()
		return
	wahl = e
	_letzt = e
	_seite = -1 if (INHALT[kategorie] as Array).find(e) < 4 else 1
	_nimm()


## Von aussen: passende Kategorie oeffnen und das Bauwerk nehmen.
func nimm(k: String) -> void:
	var basis: String = Spiel.arten[k].modell
	for kat: String in INHALT:
		if (INHALT[kat] as Array).has(basis):
			kategorie = kat
			_groesse[basis] = maxi(0, _groessen(basis).find(k))
			wahl = null
			waehle(basis)
			return


func _nimm() -> void:
	bed.brich_ab()
	if wahl is int:
		if not gesperrt(wahl):
			bed.bauen.wunsch = wahl
			if not Leitungsart.moeglich(wahl).has(bed.bauen.wie):
				bed.bauen.wie = Leitungsart.EINFACH
	elif Spiel.planung.an and Bauen.ist_park(bauart(wahl)):
		bed.meldung.emit(Texte.t("planen.kein_park"), Werte.WARN)
		wahl = null
	elif not gesperrt(bauart(wahl)):
		bed.waehle("", "")
		bed.kamera.plan_an = false
		bed.bauen.nimm(bauart(wahl))
	frische_auf()


func lege_weg() -> void:
	wahl = null
	bed.bauen.wie = Leitungsart.EINFACH
	bed.brich_ab()
	frische_auf()


## Eine Stufe zurueck: erst das Bauwerk aus der Hand.
func zurueck() -> bool:
	if wahl == null:
		return false
	lege_weg()
	return true


## -1 links, 1 rechts, 0 keiner
func fluegel() -> int:
	return 0 if wahl == null else 1 if links_zu else _seite


func fluegel_hoch() -> float:
	return _grund_hoch() + (0.0 if not _zahlung.visible else 96.0 if _zahlung.wahl == 1 else 48.0)


func _grund_hoch() -> float:
	return 206.0 if _schiene.visible else 124.0 if _art.visible else 80.0


# ---------- Anzeige ----------
func frische_auf() -> void:
	if _kacheln.is_empty():
		return
	for n: String in _kat:
		_kat[n].gewaehlt = n == kategorie
		(_kat[n] as Symbolknopf).visible = (INHALT[n] as Array).any(func(e: Variant) -> bool: return e != null and Begleiter.frei(e))
	for i in _kacheln.size():
		var e: Variant = _eintrag(i)
		var k := _kacheln[i]
		k.visible = e != null
		if e == null:
			continue
		k.bild = Modellbilder.bild(e if e is String else "leitung_%d" % e)
		k.gesperrt = gesperrt(e)
		k.gewaehlt = _ist(e)
	_planen.visible = Ideen.an("planungsmodus") and Begleiter.frei()
	_beschreibe()


func _beschreibe() -> void:
	## Windparks gibt es in Staenden mit den alten Regeln noch nicht.
	if _letzt is String and _groessen(_letzt).is_empty():
		_letzt = alle()[0] if not alle().is_empty() else 0
	var e: Variant = _letzt
	_name = titel(e)
	_preis_ton = Werte.TEXT
	var fehlt := ""
	var g: Array[String] = []
	var arten: Array[int] = []
	if e is int:
		var sp: Dictionary = Spiel.spannungen[e]
		fehlt = faehigkeit(e)
		arten = Leitungsart.moeglich(e)
		if not arten.has(bed.bauen.wie):
			bed.bauen.wie = Leitungsart.EINFACH
		var wie := Leitungsart.werte(bed.bauen.wie)
		_preis = Texte.t("leiste.je_km", [Texte.geld((RegelnBauen.leitungskosten(101.0, e, Spiel.s, wie) - RegelnBauen.leitungskosten(1.0, e, Spiel.s, wie)) / 100.0)])
		_zeile = Texte.t("leiste.kabel" if wie.kabel else "leiste.leitung", [Texte.mw_rund(float(sp.cap) * wie.sys), int(sp.max)])
	else:
		g = _groessen(e)
		var k := bauart(e)
		fehlt = faehigkeit(k)
		var c := Spiel.kosten(k)
		_preis = Texte.geld(c)
		if Bauen.ist_park(k):
			c = RegelnParks.kosten_je_anlage(Spiel.s, k)
			_preis = Texte.t("park.preis_" + k, [Texte.geld(c)])
		elif Groessen.ist_staumauer(k):
			var st: Array = (Spiel.R.wasserstellen(Spiel.s) as Array).filter(func(w: Dictionary) -> bool: return w.frei)
			if not st.is_empty():
				c = st.map(func(w: Dictionary) -> float: return float(w.kosten)).min()
				_preis = Texte.t("leiste.ab", [Texte.geld(c)])
		if fehlt.is_empty() and Spiel.zahlbar(c):
			_preis_ton = Werte.ROT
		_zeile = kennzahlen(k)
	if fehlt:
		_zeile = Texte.t("bauen.lernen", [Texte.koennen(fehlt)])
	_hin.visible = not fehlt.is_empty()
	_art.visible = arten.size() > 1 and fehlt.is_empty()
	if _art.visible:
		_art.eintraege = arten.map(func(i: int) -> Array: return [Texte.t("leitungsart.%d" % i), "", true, Texte.t("leitungsart.%d_tipp" % i)])
		_art.wahl = arten.find(bed.bauen.wie)
		_art.size = Vector2(BREIT - 20.0, 34)
	_zahlung.visible = e is String and fehlt.is_empty() and not Bauen.ist_park(e) and Bauen.projektfaehig(bauart(e))
	_zahlung.wahl = 1 if bed.bauen.zahlen == "projekt" else 0
	_schiene.visible = g.size() > 1
	if g.size() > 1:
		_preis = ""
		var l: Array = []
		for i in g.size():
			var s := faehigkeit(g[i])
			var c := Spiel.kosten(g[i])
			l.append({bild = Modellbilder.bild(g[i]), mass = Modellbilder.verhaeltnis(g[i], g[-1]), mw = Texte.t("leiste.gwh", [Texte.zahl(float(Spiel.arten[g[i]].kap) / 1000.0, 0)]) if Brennstoff.ist_lager(g[i]) else Texte.t("einheit.mw", [Texte.zahl(Spiel.arten[g[i]].get("mw", 0.0), 0)]), preis = Texte.geld(c), ton = Werte.ROT if s.is_empty() and Spiel.zahlbar(c) else Werte.LEISE,
				geht = s.is_empty(), tipp = [[Texte.t("leiste." + (NAME[i] if g.size() > 2 or i == 0 else NAME[2])), "Fett"]] + ([[Texte.t("bauen.lernen", [Texte.koennen(s)]), "Klein"]] if s else [])})
		_schiene.eintraege = l
		_schiene.wahl = clampi(int(_groesse.get(e, 0)), 0, g.size() - 1)
	_fluegel.queue_redraw()


## Eine Zeile dazu, was das Bauwerk leistet.
static func kennzahlen(k: String) -> String:
	var t: Dictionary = Spiel.arten[k]
	if t.has("tr"):
		return Texte.t("leiste.trafo", [Texte.t("spannung.%d" % int(t.lv[0])).trim_suffix(" kV"), Texte.t("spannung.%d" % int(t.lv[1])), Texte.mw_rund(Spiel.trafo_kapazitaet({k = k}))])
	if k == "sp":
		return Texte.t("leiste.schaltpunkt")
	if t.t == "r" and not Bauen.ist_park(k):
		return rohstoffzeile(k)
	if Bauen.ist_park(k):
		var w := RegelnParks.park_werte(Spiel.s, k)
		return Texte.t("park.kennzahl_tagebau", [int(w.max_zellen)]) if k == "tagebau" else Texte.t("park.kennzahl", [Texte.mw(w.mw), int(w.max_zellen)])
	if Groessen.ist_staumauer(k):
		var frei := (Spiel.R.wasserstellen(Spiel.s) as Array).filter(func(w: Dictionary) -> bool: return w.frei).size()
		if not (Spiel.R.wasserstellen(Spiel.s) as Array).is_empty():
			return Texte.t("leiste.stellen_1" if frei == 1 else "leiste.stellen", [frei])
	if t.get("src", "") in ["bat", "psw"]:
		return Texte.t("leiste.speicher_abend", [Texte.mw_rund(t.mw)])
	var vorher := Spiel.bilanz()
	var nachher := Spiel.vorschau({art = "bauen", k = k})
	var mittel: float = nachher.mittel - vorher.mittel
	var sicher: float = nachher.sicher - vorher.sicher
	if sicher >= mittel - 0.05:
		return Texte.t("leiste.immer", [Texte.mw_rund(sicher)])
	return Texte.t("leiste.schnitt", [Texte.mw_rund(mittel), Texte.mw_rund(sicher)]) if sicher > 0.05 else Texte.t("leiste.schnitt_nacht" if t.get("src", "") == "solar" else "leiste.schnitt_nie", [Texte.mw_rund(mittel)])


## Foerdermenge, Lager oder Hafen in einer Zeile. Mit o fuer eine bestimmte Anlage oder Stelle: {q, roh}
static func rohstoffzeile(k: String, o: Dictionary = {}) -> String:
	var t: Dictionary = Spiel.arten[k]
	if k == "kohlehafen":
		return Texte.t("leiste.hafen", [Texte.tausend(t.kap)])
	if t.has("kap"):
		return Texte.t("leiste.lager", [Texte.tausend(t.kap)])
	return Texte.t("leiste.foerdert" if o.has("q") else "leiste.foerdert_max", [Texte.tausend(float(t.foerd) * float(o.get("q", 1.0))), Texte.t("rohstoff." + str(o.get("roh", t.roh)))])


## Was das Lager an der Stelle unter der Maus bringt
func lagerzeile(k: String) -> String:
	var v := boegen.bauvorschau()
	if v.is_empty():
		return rohstoffzeile(k)
	var n: int = (v.get("ziele", []) as Array).size()
	if n == 0:
		return Texte.t("leiste.lager_niemand")
	return Texte.t("leiste.lager_beliefert_1" if n == 1 else "leiste.lager_beliefert", [n, Brennstoff.reicht_text(float(v.reicht_monate))])


func _male_fluegel() -> void:
	var b := BREIT - 6.0
	Stil.schreibe(_fluegel, _name, Vector2(14, 28), Werte.GROSS, Werte.FETT)
	Stil.schreibe(_fluegel, _preis, Vector2(b, 28), Werte.GROSS, Werte.FETT, _preis_ton, 1.0)
	Stil.schreibe(_fluegel, _zeile, Vector2(14, 183.0 if _schiene.visible else 55.0), Werte.FLUEGEL, Werte.MITTEL, Werte.LEISE)
	if not _zahlung.visible or _zahlung.wahl == 0:
		return
	var y := _grund_hoch() + 52.0
	var a := bed.bauen.angebot
	if a.is_empty():
		Stil.schreibe(_fluegel, Texte.t("projekt.vorab"), Vector2(14, y), Werte.FLUEGEL, Werte.MITTEL, Werte.LEISE)
	elif not a.moeglich:
		Stil.schreibe(_fluegel, Stil.kuerze(Texte.grund(a.grund), b - 14.0, Werte.FLUEGEL), Vector2(14, y), Werte.FLUEGEL, Werte.MITTEL, Werte.ROT)
	else:
		var x := 14.0
		## Die Bank rechnet mit einem schwachen Wetterjahr, darum stehen beide Ertraege da.
		var beide: bool = a.get("p90_aktiv", false) and absf(float(a.ertrag_normal) - float(a.ertrag_schwach)) >= 1.0
		for i in 4 if beide else 3:
			var k: String = ["eigen", "monatsrate", "normal" if beide else "ertrag", "schwach"][i]
			var w := float(a[["eigenanteil", "rate", "ertrag_normal" if beide else "ertrag", "ertrag_schwach"][i]])
			Stil.schreibe(_fluegel, Texte.geld(w), Vector2(x, y), Werte.FLUEGEL, Werte.FETT, Werte.TEXT if i < 2 else Werte.GUT if w >= float(a.rate) else Werte.WARN)
			Stil.schreibe(_fluegel, Texte.t("projekt." + k), Vector2(x, y + 20.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
			x += 96.0 if beide else 122.0


func stelle(da: Dictionary) -> void:
	var t: float = da.bauen
	var rechts := _seite > 0 or links_zu
	modulate.a = t
	visible = t > 0.02
	for i in _kacheln.size():
		_kacheln[i].position = Vector2(PLAETZE[i], -(66.0 + 20.0 * (t - 1.0)) - 78.0)
	var l: float = da.fluegel_l if not rechts else da.fluegel_r
	_fluegel.modulate.a = clampf(l * 1.6 - 0.6, 0.0, 1.0)
	_fluegel.visible = l > 0.35
	_fluegel.position = Vector2(-494.0 if not rechts else 116.0, -146.0 - fluegel_hoch())
	_zahlung.position = Vector2(12, _grund_hoch() - 6.0)
	_hin.position = Vector2(BREIT - 6.0 - _hin.size.x, 164.0 if _schiene.visible else 36.0)


func _process(_dt: float) -> void:
	if _zahlung.visible and str(bed.bauen.angebot) != _angebot:
		_angebot = str(bed.bauen.angebot)
		_fluegel.queue_redraw()
	if wahl is String and Brennstoff.ist_lager(wahl) and Brennstoff.da() and str(bed.bauen.platz) != _lager:
		_lager = str(bed.bauen.platz)
		_zeile = lagerzeile(bauart(wahl))
		_fluegel.queue_redraw()
	## Aus der Hand gelegt, zum Beispiel weil gebaut wurde.
	if wahl is String and not gesperrt(bauart(wahl)) and bed.bauen.werkzeug.is_empty():
		wahl = null
		frische_auf()
