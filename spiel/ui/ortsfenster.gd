class_name Ortsfenster
extends PanelContainer
## Das grosse Fenster zu einem Ort, am Rand gegenueber. Fuer alle gleich aufgebaut: Name und Groesse, grosse Tageskurve,
## darunter die Zahlen, zuletzt was man tun kann. Vor einem Anschluss oder Bau zeigt eine Tafel sechs Tage, ob der Strom reicht.

## Zur Seite Rohstoffe der Leitwarte
signal lieferanten_auf(roh: String)

const BREIT := 640.0
const INNEN := 596.0
const KURVE := 270.0
const RAND := 16.0

var bed: Bedienung
var inhalt := Stil.stapel(6)
## So weit reicht die Liste links
## Was am rechten Rand schon belegt ist
var rechts := 0.0
var links := 0.0
var _auf := 0.0
var _alt := false
var _rechts := true
var _wer := ""
var _tag := ""
var _tag_selbst := false
var _tafel: Sechstage
var _kurve: Tageskurve
var _werte: VBoxContainer
## Womit gerade gefragt wird: {mit, nr}
var _frage: Dictionary = {}
var _antwort: Dictionary = {}
var _anschluss: Dictionary = {}
var _anschluss_fuer := ""
## Gewaehlte Zahl beim Nachbauen in einem Park, und fuer welchen
var _nachbau := 1
var _nachbau_fuer := ""


func _ready() -> void:
	theme_type_variation = "Ortsfenster"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = BREIT
	add_child(inhalt)
	visible = false
	bed.auswahl_neu.connect(baue)
	Spiel.stand_neu.connect(_veraltet)
	Spiel.rechnung_neu.connect(_veraltet)
	Spiel.auskunft_neu.connect(_antwort_da)


## Zeigt dieses Fenster die Auswahl, oder die kleine Karte?
static func zustaendig(a: Dictionary) -> bool:
	return not a.is_empty() and a.art == "ort" and not Spiel.ort(a.id).is_empty() and Spiel.meins(Spiel.ort(a.id))


## Was das Fenster gerade zeigen soll: [Art, Kennung]. Ziehen und Bauen gehen vor.
func _soll() -> Array:
	var b := bed.bauen
	if not b.zug.is_empty():
		var k := _zug_kunde()
		return ["zug", k] if k else ["", ""]
	if b.werkzeug:
		var t: Dictionary = Spiel.arten[b.werkzeug]
		return ["bau", b.gezeigt] if t.t == "g" and b.platz != Vector2.INF and b.grund.get_slice("|", 0) in ["", "grund.kein_geld"] else ["", ""]
	return ["ort", bed.auswahl.id] if zustaendig(bed.auswahl) else ["", ""]


## Der neue Kunde an einem Ende der gezogenen Leitung
func _zug_kunde() -> String:
	var z := bed.bauen.zug
	if (z.plan as Dictionary).is_empty() or not str(z.plan.get("e", "")) in ["", "grund.kein_geld"]:
		return ""
	for id: String in [z.nach, z.von]:
		if id and Spiel.art(Spiel.ort(id)).t == "c" and not Spiel.ort(id).get("on", 0) and Spiel.leitungen_von(id).is_empty():
			return id
	return ""


## Nicht zwischen Druecken und Loslassen neu bauen, sonst geht der Klick verloren.
func _veraltet() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and visible and bed.auswahl_da():
		_alt = true
	else:
		baue()


func folge(dt: float) -> void:
	var s := _soll()
	if str(s) != _wer or _alt and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_alt = false
		baue()
	elif s[0] in ["zug", "bau"]:
		_frage_nach(s)
	if not visible:
		return
	_auf = lerpf(_auf, 1.0, Stil.weich(dt)) if _auf < 0.997 else 1.0
	modulate.a = _auf
	size = Vector2(BREIT, get_combined_minimum_size().y)
	## Beim Bauen weicht das Fenster der Maus aus.
	if s[0] in ["zug", "bau"] and get_rect().grow(30.0).has_point(bed.maus):
		_rechts = not _rechts
	var ganz := get_viewport_rect().size
	position = Vector2(ganz.x - rechts - BREIT - RAND if _rechts else links + RAND, Kopfleiste.HOCH + 14.0 + (1.0 - _auf) * 10.0).round()


func baue() -> void:
	var s := _soll()
	var neu := str(s) != _wer
	visible = s[0] != ""
	if neu:
		_wer = str(s)
		_auf = 0.0 if Stil.bewegt else 1.0
		_tag = ""
		_tag_selbst = false
		_antwort = {}
		_frage = {}
	Stil.leere(inhalt)
	_tafel = null
	_kurve = null
	_werte = null
	if not visible:
		return
	match str(s[0]):
		"zug":
			var w := Spiel.ort(s[1])
			if neu:
				_rechts = _seite(w)
			_kopf(w.n, _groesse(w), false)
			_vorschau(false)
			_frage_nach(s)
		"bau":
			if neu:
				_rechts = bed.maus.x < get_viewport_rect().size.x * 0.5
			_kopf(Texte.t("art." + str(s[1])), Texte.t("fenster.neuer_speicher" if str(RegelnDaten.ARTEN[str(s[1])].get("src", "")) in Strombild.SPEICHER else "fenster.neues_kraftwerk"), false)
			_vorschau(true)
			_frage_nach(s)
		_:
			var w := Spiel.ort(s[1])
			if neu:
				_rechts = _seite(w)
			_ort(w)


## Gegenueber vom Ort, wahr = rechts
func _seite(w: Dictionary) -> bool:
	return bed.ort_im_bild(w).x < get_viewport_rect().size.x * 0.5


# ---------- Bausteine ----------
func _kopf(titel: String, unter: String, kreuz: bool = true) -> void:
	var h := Stil.reihe(12)
	var v := Stil.stapel(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Stil.text(titel, "Name"))
	v.add_child(Stil.text(unter, "Leise"))
	h.add_child(v)
	if kreuz:
		var x := Symbolknopf.neu("kreuz", "", func() -> void: bed.waehle("", ""), Vector2(36, 32), 20.0)
		x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(x)
	inhalt.add_child(h)


func _satz(t: String, art: String = "Leise", ton: Color = Color.TRANSPARENT) -> Label:
	var l := Stil.text(t, art, ton, INNEN)
	inhalt.add_child(l)
	return l


func _zeile(k: String, w: Variant, ton: Color = Werte.TEXT, tipp: Variant = "") -> void:
	inhalt.add_child(Zeile.neu(Texte.t(k), w, ton, tipp))


func _strich() -> void:
	inhalt.add_child(Stil.strich())


func _knopf(t: String, grund: String, tat: Callable, haupt: bool = false) -> Button:
	var b := Stil.knopf(t, tat, "KnopfHaupt" if haupt else "")
	b.disabled = not grund.is_empty()
	if grund:
		Tipp.an(b, Texte.grund(grund))
	inhalt.add_child(b)
	return b


static func _groesse(w: Dictionary) -> String:
	var g: Dictionary = Spiel.R.ortsdaten(Spiel.s, w.id)
	return Texte.t("ort." + str(g.groesse_art), [Texte.punkte(g.groesse)])


## Kurve eines einzelnen Orts von heute mit dem Strich fuer jetzt
func _tageskurve(reihen: Array, marken: Array = [], linien: Array = []) -> void:
	_kurve = Tageskurve.neu(INNEN, KURVE)
	_kurve.stapel = reihen
	_kurve.linien = linien
	_kurve.marken = marken
	_kurve.mit_jetzt = true
	_kurve.fertig()
	inhalt.add_child(_kurve)


# ---------- Was ein Anschluss oder Bau ausloest ----------
## Tafel, Kurve und Vorher-Nachher. Fuellt sich, sobald die Rechnung da ist.
func _vorschau(mit_kurve: bool) -> void:
	_tafel = Sechstage.neu(INNEN, _antwort.get("tage", Spiel.strom.tage), _tag)
	_tafel.gewaehlt.connect(func(t: String) -> void:
		_tag = t
		_tag_selbst = true
		_fuelle())
	inhalt.add_child(_tafel)
	if mit_kurve:
		_kurve = Tageskurve.neu(INNEN, KURVE)
		inhalt.add_child(_kurve)
	_werte = Stil.stapel(6)
	inhalt.add_child(_werte)
	_fuelle()


func _frage_nach(s: Array) -> void:
	var b := bed.bauen
	if s[0] == "zug":
		var von: String = b.zug.von if s[1] == b.zug.nach else b.zug.nach
		_stelle_frage({ort = s[1], von = von, v = int(b.zug.plan.get("v", 0))})
	elif s[0] == "bau":
		_stelle_frage({bau = b.gezeigt, x = snappedf(b.platz.x, 6.0), z = snappedf(b.platz.y, 6.0), q = snappedf(b.guete, 0.05) if b.guete > 0.0 else 1.0})


func _stelle_frage(mit: Dictionary) -> void:
	if _frage.get("mit", {}) == mit and not _antwort.is_empty() and _frage.get("nr", -1) == Spiel.stand_nummer():
		return
	var gleich: bool = _frage.get("mit", {}) == mit and _frage.get("nr", -1) == Spiel.stand_nummer()
	_frage = {mit = mit, nr = Spiel.stand_nummer()}
	if gleich:
		return
	_antwort_da()


func _antwort_da() -> void:
	if not visible or _frage.is_empty() or _tafel == null:
		return
	var a := Spiel.auskunft(_frage.mit)
	if a.is_empty():
		return
	_antwort = a
	if not _tag_selbst:
		_tag = Sechstage.schlimmster(a.tage)
		## Reicht es ueberall, zeigt ein Wind- oder Solarpark besser, was er bringt.
		if _frage.mit.has("bau") and a.tage[_tag].status != "fehlt" and str(Spiel.arten[_frage.mit.bau].src) in Werte.GESTREIFT:
			_tag = "wib" if Spiel.arten[_frage.mit.bau].src == "wind" else "sob"
	_fuelle()


func _fuelle() -> void:
	var da := not _antwort.is_empty()
	var tage: Dictionary = _antwort.tage if da else Spiel.strom.tage
	if _tag.is_empty():
		_tag = Sechstage.schlimmster(tage)
	_tafel.tage = tage
	_tafel.wahl = _tag
	if _kurve:
		_kurve.zeige_tag(tage[_tag], _antwort.reserve if da else Spiel.strom.reserve, Spiel.strom.tage[_tag] if da and _frage.mit.has("ort") else {})
	Stil.leere(_werte)
	var kunde: bool = _frage.get("mit", {}).has("ort")
	var warte := "…"
	if kunde and _kurve and da and (_antwort.einzel as Dictionary).has(_tag):
		var last: Array = _antwort.einzel[_tag]
		_werte.add_child(Zeile.neu(Texte.t("ort.verbrauch_von", [Spiel.ort(_frage.mit.ort).n]), Texte.t("ort.von_bis", [Texte.zahl(last.min()), Texte.mw(last.max())])))
	var alt := float(Spiel.strom.reserve.reserve)
	var neu := float(_antwort.reserve.reserve) if da else alt
	_werte.add_child(Zeile.wechsel(Texte.t("ort.z_reserve"), _mw(alt), _mw(neu) if da else warte, Kopfleiste.reserveton(neu) if da else Werte.LEISE))
	if da:
		var i := [Strombild.summe(Spiel.strom.tage[_tag].import), Strombild.summe(tage[_tag].import)]
		if i[0] > 0.5 or i[1] > 0.5 or float(Spiel.strom.netz.import_max) > 0.0:
			_werte.add_child(Zeile.wechsel(Texte.t("ort.z_import"), Texte.punkte(i[0]), Texte.tausend(i[1])))
		var ohne := Strombild.stunden(tage[_tag].fehlt)
		_werte.add_child(Zeile.neu(Texte.t("ort.ohne_strom"), stundentext(ohne), Werte.ROT if not ohne.is_empty() else Werte.GUT))
		_werte.add_child(Zeile.wechsel(Texte.t("ort.ergebnis_monat"), Texte.geld_vz(float(Spiel.geld.get("erwartet", Spiel.ergebnis))), Texte.geld_vz(_antwort.ergebnis), Werte.GUT if float(_antwort.ergebnis) >= 0.0 else Werte.ROT))
		if float(_antwort.get("kosten_mwh", 0.0)) > 0.0:
			_werte.add_child(Zeile.neu(Texte.t("ort.k_neu"), Texte.t("lw.je_mwh", [roundi(_antwort.kosten_mwh)])))


static func _mw(v: float) -> String:
	return ("−" if v < -0.05 else "") + Texte.mw(absf(v))


## „18 bis 21 Uhr“, bei mehreren Luecken die erste und letzte Stunde
static func stundentext(h: Array) -> String:
	if h.is_empty():
		return Texte.t("ort.nie")
	if h.size() >= 24:
		return Texte.t("ort.ganzer_tag")
	var teile: PackedStringArray = []
	var von: int = h[0]
	for i in h.size():
		if i + 1 >= h.size() or int(h[i + 1]) != int(h[i]) + 1:
			teile.append(Texte.t("ort.uhr_von_bis", [von, int(h[i]) + 1]))
			if i + 1 < h.size():
				von = h[i + 1]
	return Texte.t("ort.uhr_wort", [", ".join(teile)])


# ---------- Ort ----------
func _ort(w: Dictionary) -> void:
	var t := Spiel.art(w)
	var bau := Ortskarte.auftrag_an(w.id)
	if w.st == "bau" and not bau.is_empty():
		_kopf(w.n, Texte.t("art." + str(w.k)))
		_im_bau(bau, Spiel.leitungen_von(w.id).is_empty())
		if Ortskarte.abreissbar(w):
			_fuss(w)
		return
	match str(t.t):
		"c":
			if w.get("on", 0):
				_kunde(w)
			else:
				_neuer_kunde(w, t)
		"g":
			_erzeuger(w, t)
		"n":
			_grenze(w)
		"r":
			_rohstoff(w, t)
		_:
			_netz(w, t)
	_wunsch(w.id)
	for u: Dictionary in Spiel.umwandlungen(w.id):
		_knopf(Texte.t("ort.umwandeln", [Texte.t("art." + u.ziel), Texte.geld(u.preis)]), u.grund, func() -> void: Spiel.wandle_um(w.id, u.ziel))
	if not bau.is_empty():
		_im_bau(bau, true)
	elif (t.t in ["g", "k", "n"] or Brennstoff.da() and Brennstoff.ist_lager(w.k)) and w.st == "ok":
		_ausbauen(w)
	if Ortskarte.abreissbar(w):
		_fuss(w)


func _im_bau(p: Dictionary, zurueck: bool) -> void:
	if p.t != "park_bau":
		_satz(Ortskarte.bau_satz(p))
	if zurueck and int(p.m) == int(Spiel.s.m):
		_knopf(Texte.t("knopf.zurueck"), "", func() -> void:
			bed.waehle("", "")
			Spiel.nimm_zurueck(p))


## Unten rechts: abreissen. Was sich dadurch aendert, steht im Fenster danach.
func _fuss(w: Dictionary) -> void:
	var h := Stil.reihe(4)
	h.alignment = BoxContainer.ALIGNMENT_END
	if Ortskarte.ausgedient(w):
		h.add_child(Stil.text(Texte.t("ort.ausgedient"), "", Color.TRANSPARENT, INNEN - 130.0))
		h.add_child(Stil.luft())
		h.add_child(Stil.knopf(Texte.t("knopf.abreissen"), func() -> void: bed.abriss.emit(w), "KnopfHaupt"))
	else:
		h.add_child(Symbolknopf.neu("abriss", Texte.t("knopf.abreissen"), func() -> void: bed.abriss.emit(w), Vector2(34, 34), 20.0))
	inhalt.add_child(h)


## Will der Buergermeister hier etwas, steht es unter den Zahlen.
func _wunsch(id: String) -> void:
	var wu: Dictionary = Spiel.R.buergermeister_wunsch(Spiel.s)
	if wu.is_empty() or str(wu.ort) != id:
		return
	_strich()
	_satz(Texte.t("wunsch.titel") + ": " + Texte.t("wunsch." + str(wu.art), [int(wu.ziel)]), "Fett", Werte.STROM)
	if int(wu.ziel) > 1:
		_zeile("wunsch.z_stand", Texte.t("wunsch.stand_prozent" if wu.art == "gruen_anteil" else "wunsch.stand", [int(Auftragsblatt.erreicht({k = wu.art, ort = wu.ort, fortschritt = wu.fortschritt})), int(wu.ziel)]))
	_zeile("wunsch.z_praemie", Texte.geld(wu.belohnung), Werte.GUT)
	_zeile("wunsch.z_frist", Texte.monate(maxi(0, int(wu.bis) - int(Spiel.s.m))))


# ---------- Kunden ----------
func _neuer_kunde(w: Dictionary, t: Dictionary) -> void:
	var id: String = w.id
	_kopf(w.n, _groesse(w))
	var im_bau := Auftragsblatt.im_bau(id)
	var steht := not Spiel.leitungen_von(id).is_empty()
	if w.get("gekuendigt", 0) or not Spiel.wartet(w) and not steht:
		_satz(Texte.t("ort.gekuendigt" if w.get("gekuendigt", 0) else "ort.spaeter"))
		_zeile("ort.braucht", Texte.mw_rund(Spiel.R.spitze(w)))
		return
	var n: Dictionary = {}
	if not steht:
		var schluessel := "%s|%d" % [id, Spiel.stand_nummer()]
		if _anschluss_fuer != schluessel:
			_anschluss_fuer = schluessel
			_anschluss = Auftragsblatt.anschluss(id)
		n = _anschluss
	_vorschau(true)
	_stelle_frage({ort = id, von = n.get("von", ""), v = int(n.get("v", 0))})
	_strich()
	_zeile("ort.strompreis", Texte.t("lw.je_mwh", [roundi(Spiel.R.ortsdaten(Spiel.s, id).preis)]))
	if float(w.get("b", 0.0)) > 0.0:
		_zeile("ort.praemie", Texte.geld(Spiel.praemie(w)), Werte.GUT)
	if int(w.get("due", 0)) > 0:
		var r := maxi(0, int(w.due) - int(Spiel.s.m))
		_zeile("ort.frist", Texte.monate(r), Werte.ROT if r < 4 else Werte.TEXT)
	if im_bau or steht:
		_satz(Auftragsblatt.unter({art = "anschluss", ort = id, k = w.k, status = "laeuft"}), "Fett")
	elif n.is_empty():
		_satz(Texte.t("ort.kein_netz"), "Leise", Werte.WARN)
	else:
		_zeile("auftrag.leitung_ab", Spiel.ort(n.von).n)
		_knopf(Texte.t("ort.leitung_bauen", [Texte.geld(n.preis)]), n.grund, func() -> void: bed.verbinde(n.von, id, int(n.v)), true)


func _kunde(w: Dictionary) -> void:
	var id: String = w.id
	_kopf(w.n, _groesse(w))
	if not Spiel.d.cust.has(id):
		_satz(Texte.t("ort.ohne_leitung"), "Fett", Werte.WARN)
		return
	var q: Dictionary = Spiel.d.cust[id]
	var x: Dictionary = Spiel.R.ortsdaten(Spiel.s, id)
	var wohnt: bool = Spiel.art(w).g == "Wohnen"
	var da: Array = []
	var fehlt: Array = []
	for h in 24:
		da.append(minf(q.l[h], q.s[h]))
		fehlt.append(maxf(0.0, float(q.l[h]) - float(q.s[h])))
	var knapp: bool = fehlt.max() > Strombild.NICHTS
	var reihen: Array = [{art = "", name = Texte.t("kurve.versorgt" if knapp else "ecke.verbrauch"), werte = da, farbe = Werte.STAEDTE if wohnt else Werte.INDUSTRIE}]
	if knapp:
		reihen.append({art = "fehlt", name = Texte.t("kurve.ohne_strom"), werte = fehlt, farbe = Werte.OHNE})
	_tageskurve(reihen)
	_zeile("ort.verbrauch_jetzt", func() -> Variant:
		var l := Spiel.jetzt("last", id)
		return [Texte.t("ort.nur_von", [Texte.zahl(Spiel.jetzt("kommt", id)), Texte.mw(l)]), Werte.ROT] if Spiel.fehlt_strom(id) else [Texte.mw(l), Werte.TEXT])
	_zeile("ort.meiste_last", Texte.t("ort.um_uhr", [Texte.mw(x.spitze), int(x.spitze_stunde)]))
	_zeile("ort.verbrauch_monat", Texte.tausend(x.mwh_monat))
	_zeile("ort.strompreis", Texte.t("lw.je_mwh", [roundi(x.preis)]))
	_zeile("ort.zahlt", Texte.geld(x.zahlt), Werte.GUT)
	var e := Spiel.ertrag(w)
	if knapp:
		_satz(Texte.t("ort.knapp", [int(float(e.get("auslastung", 1.0)) * 100.0)]), "Fett", Werte.ROT)
	for m: Dictionary in Spiel.mangel:
		if m.ort == id and Problemliste.mangel_seit(m) > 0:
			_satz(Texte.t("mangel.seit", [Texte.monaten(Problemliste.mangel_seit(m))]) + ", " + Problemliste.mangel_dann(m), "Klein", Werte.ROT)
	if Spiel.leitungen_von(id).size() == 1 and int(Spiel.s.m) >= 5:
		_zeile("ort.z_leitungen", Texte.t("ort.eine_leitung"), Werte.WARN)
	_oekostrom(id)
	_vertrag(id)


## Tarif des Orts und wie viel Oekostrom er bekommt
func _oekostrom(id: String) -> void:
	var o: Dictionary = (Spiel.oeko.get("orte", {}) as Dictionary).get(id, {})
	if not Spiel.r2() or o.is_empty() or float(Spiel.oeko.erzeugt) <= 0.0 and o.tarif != "gruen":
		return
	var gruen: bool = o.tarif == "gruen"
	var reicht := float(o.anteil) >= 0.95
	_strich()
	_zeile("oeko.titel", Texte.t("brett.prozent", [roundi(float(o.anteil) * 100.0)]), Werte.WARN if gruen and not reicht else Werte.GUT if float(o.anteil) >= 0.5 else Werte.TEXT)
	var w := SeiteUmwelt.tarifwahl(id, gruen, true)
	inhalt.add_child(w)
	_satz(SeiteUmwelt.frei_text(), "Klein", Werte.WARN if float(Spiel.oeko.ueberbucht_jahr) > 0.5 else Werte.LEISE)
	if gruen:
		_satz(Texte.t("oeko.reicht" if reicht else "oeko.reicht_nicht"), "Klein", Werte.GUT if reicht else Werte.WARN)


## Liefervertrag mit einem Grosskunden: laeuft er, wie lange noch, sonst abschliessen
func _vertrag(id: String) -> void:
	var rest := Spiel.vertrag_rest(id)
	if rest > 0:
		_zeile("ort.vertrag", Texte.t("ort.vertrag_bis", [Texte.monate(rest)]), Werte.GUT, Texte.t("ort.vertrag_tipp"))
	elif (Spiel.R.darf_grosskunden_vertrag(Spiel.s, id) as String).is_empty():
		Tipp.an(_knopf(Texte.t("ort.vertrag_ab"), "", func() -> void: Spiel.grosskunde(id)), Texte.t("ort.vertrag_tipp"))
	var w := Spiel.ort(id)
	var an: bool = w.get("abschaltbar", 0)
	if an or Spiel.kann_abschaltvertrag(w):
		inhalt.add_child(Schaltzeile.neu(Texte.t("vorsorge.abschalt"), Texte.t("vorsorge.genutzt", [int(w.get("abschalt_jahr", 0)), RegelnNotfall.ABSCHALT_FREI_JAHR]) if an else "", Texte.t("vorsorge.abschalt_kurz", [roundi(RegelnNotfall.ABSCHALT_RABATT * 100.0)]), Werte.LEISE, an, func() -> void: Spiel.abschaltvertrag(id, not an)))


# ---------- Kraftwerke und Speicher ----------
static func _rolle(src: String) -> String:
	return Texte.t("rolle." + src) if Texte.gibt_es("rolle." + src) else Texte.t("rolle.immer")


func _erzeuger(w: Dictionary, t: Dictionary) -> void:
	var id: String = w.id
	var src := str(t.get("src", ""))
	var speicher := src in Strombild.SPEICHER
	_kopf(w.n, _rolle(src))
	if w.st == "defekt":
		_satz(Texte.t("ort.defekt"), "Fett", Werte.ROT)
		return
	if w.has("zellen") and float(w.get("mw", 0.0)) <= 0.0:
		if Spiel.leitungen_von(id).is_empty():
			_satz(Texte.t("ort.ohne_leitung"), "Fett", Werte.WARN)
		_park(w)
		return
	var hoechst := Spiel.hoechstleistung(w)
	if not Spiel.d.gen.has(id):
		if Ortskarte.auftrag_an(id).is_empty():
			_satz(Texte.t("ort.ohne_leitung") if Spiel.leitungen_von(id).is_empty() else Texte.t("ort.leitung_im_bau"), "Fett", Werte.WARN)
		_zeile("ort.leistung", Texte.mw_rund(hoechst))
		_park(w)
		return
	if w.has("zellen") and not Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "ok"):
		_satz(Texte.t("ort.ohne_leitung" if Spiel.leitungen_von(id).is_empty() else "ort.leitung_im_bau"), "Fett", Werte.WARN)
	elif src == "wind" and Spiel.s.wx.get("calm", 0):
		_satz(Texte.t("ort.flaute"), "Fett", Werte.WARN)
	var g: Array = Spiel.d.gen[id]
	var raus := g.map(func(v: float) -> float: return maxf(0.0, v))
	var rein := g.map(func(v: float) -> float: return maxf(0.0, -v))
	var reihen: Array = [{art = src, name = Texte.t("kurve.liefert" if speicher else "ecke.erzeugung"), werte = raus, farbe = Werte.QUELLE.get(src, Werte.LEISE)}]
	if speicher:
		reihen.append({art = "", name = Texte.t("ort.laedt_wort"), werte = rein, farbe = Werte.INDUSTRIE})
	_tageskurve(reihen, [{wert = hoechst, text = Texte.t("kurve.hoechstens", [Texte.mw(hoechst)]), farbe = Werte.TEXT, strich = true}])
	## Bei Wind, Sonne, Wasser und Speichern haengt es vom Wetter oder vom Ladestand ab, was gerade geht.
	var wechselt := speicher or src in ["wind", "solar", "wasser"]
	_zeile("ort.speichert_jetzt" if speicher else "ort.erzeugt_jetzt", func() -> String:
		var v := Spiel.leistung(id)
		return Texte.t("ort.laedt", [Texte.mw(-v)]) if v < -0.05 else Texte.mw(maxf(0.0, v)) if wechselt else Texte.t("begriff.von_mw", [Texte.zahl(maxf(0.0, v)), Texte.mw_rund(hoechst)]))
	if wechselt:
		_zeile("begriff.moeglich", func() -> String: return Texte.mw(Spiel.moeglich(id).moeglich))
		_zeile("begriff.installiert", Texte.mw_rund(hoechst))
		var weg := _satz("", "Fett", Werte.WARN)
		Ortskarte.laufend(weg, func() -> String:
			var m := Spiel.moeglich(id)
			weg.visible = float(m.abgeregelt) > 0.05
			return Begriffe.abgeregelt(m.abgeregelt, m.grund))
	var x: Dictionary = Spiel.R.ortsdaten(Spiel.s, id)
	if speicher:
		_zeile("ort.geladen", func() -> String: return Texte.t("ort.geladen_wert", [roundi(Spiel.jetzt("soc") * 100.0), Texte.tausend(t.mwh)]))
	else:
		_zeile("ort.erzeugt_monat", Texte.tausend(x.mwh_monat))
		if x.has("kosten_mwh") and float(x.mwh_monat) > 0.5:
			var k: Dictionary = x.kosten_mwh
			var s := float(k.summe)
			var imp := Strombild.summe(Spiel.strom.preise.import) / 24.0
			_strich()
			if float(k.brennstoff) + float(k.co2) > 0.5:
				_zeile("ort.k_brennstoff", Texte.t("lw.je_mwh", [roundi(float(k.brennstoff) + float(k.co2))]))
			_zeile("ort.k_betrieb", Texte.t("lw.je_mwh", [roundi(maxf(0.0, s - float(k.brennstoff) - float(k.co2)))]))
			_zeile("ort.k_summe", Texte.t("lw.je_mwh", [roundi(s)]), Werte.GUT if s < imp or float(Spiel.strom.netz.import_max) <= 0.0 else Werte.WARN)
			if float(Spiel.strom.netz.import_max) > 0.0:
				_zeile("ort.k_import", Texte.t("lw.je_mwh", [roundi(imp)]))
	_brennstoff(id)
	_park(w)
	_abregeln(id)
	_kredit(id)
	if Spiel.r2() and not t.get("priv", 0):
		_strich()
		var z: Dictionary = Spiel.R.zustand(Spiel.s, w)
		_zeile("ort.zustand", Texte.t("ort.zustand_%d" % zustand_stufe(z.wert)), [Werte.ROT, Werte.WARN, Werte.TEXT, Werte.GUT][zustand_stufe(z.wert)], Texte.t("ort.alter", [int(float(z.alter) / 12.0), int(float(z.leben) / 12.0)]))
		var e := Spiel.ertrag(w)
		if w.has("mod_geplant"):
			_satz(Texte.t("alter.geplant", [Texte.datum(int(w.mod_geplant))]), "Klein", Werte.GUT)
		if str(e.get("empfehlung", "ok")) != "ok" and (Spiel.R.darf_modernisieren(Spiel.s, w) as String).get_slice("|", 0) in ["", "grund.kein_geld"]:
			_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.modernisieren"), Texte.geld(Spiel.R.modernisierungskosten(Spiel.s, w))]), Spiel.R.darf_modernisieren(Spiel.s, w), func() -> void: Spiel.modernisiere(w), true)


## Flaeche eines Parks: was steht, was noch frei ist, nachbauen und erweitern
func _park(w: Dictionary) -> void:
	if not w.has("zellen"):
		return
	var id: String = w.id
	var k: String = w.k
	_strich()
	var steht := RegelnParks.zaehle_zellen(w, "ok")
	var frei := RegelnParks.zaehle_zellen(w, "frei")
	var baut := RegelnParks.zaehle_zellen(w, "bau")
	var alle_ := RegelnParks.zaehle_zellen(w)
	_zeile("park.anlagen_" + k, Texte.t("begriff.von_mw", [steht, alle_]))
	if baut > 0:
		var p := Spiel.auftrag("park_bau", id)
		_zeile("park.im_bau", str(baut) if p.is_empty() else Texte.t("park.im_bau_noch", [baut, Texte.monate(int(p.left))]), Werte.STROM)
	if k == "tagebau" and RegelnParks.zaehle_zellen(w, "leer") > 0:
		_zeile("park.leer", str(RegelnParks.zaehle_zellen(w, "leer")))
	_zeile("park.pacht", Texte.t("ecke.geld_monat", [Texte.geld(Spiel.R.park_vorschau(Spiel.s, k, (w.zellen as Array).map(func(z: Dictionary) -> String: return z.id)).pacht_monat)]))
	if frei > 0:
		var je := RegelnParks.kosten_je_anlage(Spiel.s, k)
		var n := clampi(_nachbau if _nachbau_fuer == id else floori(float(Spiel.s.cash) / maxf(je, 1.0)), 1, frei)
		var b := Stil.knopf("", Callable())
		var schreibe := func(x: int) -> void:
			_nachbau = x
			_nachbau_fuer = id
			b.text = Texte.t("knopf.mit_preis", [Parktafel.anlage(k, x) + " " + Texte.t("park.bauen_wort"), Texte.geld(je * x)])
			var g := Spiel.zahlbar(je * x)
			b.disabled = not g.is_empty()
			Tipp.an(b, Texte.grund(g) if g else "")
		inhalt.add_child(Zaehler.neu(Texte.t("park.nachbauen"), 1, frei, n, schreibe))
		schreibe.call(n)
		b.pressed.connect(func() -> void:
			var g := Spiel.baue_anlagen(id, _nachbau)
			if g:
				bed.meldung.emit(Texte.grund(g), Werte.ROT))
		inhalt.add_child(b)
	if alle_ < int(RegelnParks.park_werte(Spiel.s, k).max_zellen):
		_knopf(Texte.t("park.erweitern"), "", func() -> void: bed.bauen.erweitere(id))


## Wer bei zu viel Strom zuerst heruntergefahren wird
func _abregeln(id: String) -> void:
	var folge_: Array = Spiel.strom.abregeln
	var i := folge_.find(id)
	if i < 0 or folge_.size() < 2:
		return
	_strich()
	_zeile("ort.z_abregeln", Texte.t("ort.platz", [i + 1, folge_.size()]))
	var stufen := ["zuerst", "normal", "zuletzt"]
	var w := Wahlschiene.neu(stufen.map(func(k: String) -> Array: return [Texte.t("abregeln." + k), "", true]), func(n: int) -> void: Spiel.setze_abregelung(id, stufen[n]), true, 32.0)
	w.wahl = maxi(0, stufen.find(Spiel.ort(id).get("abregeln", "normal")))
	w._wo = w.wahl
	inhalt.add_child(w)


## Laeuft ein Projektkredit auf dieses Kraftwerk, stehen Rate und Rest dabei.
func _kredit(id: String) -> void:
	var x := Spiel.projektkredit(id)
	if x.is_empty():
		return
	_zeile("kredit.projekt", Texte.t("projekt.noch", [Texte.geld(x.c), Texte.monate(int(x.n))]))
	if int(x.get("rueckstand", 0)) > 0:
		_satz(Texte.t("projekt.rueckstand", [int(x.rueckstand)]), "Fett", Werte.WARN)


## 3 gut, 0 schlecht
static func zustand_stufe(wert: float) -> int:
	return 3 if wert > 0.85 else 2 if wert > 0.65 else 1 if wert > 0.45 else 0


func _ausbauen(w: Dictionary) -> void:
	if not Spiel.r2():
		return
	var naechste := naechste_groesse(w.k)
	if naechste.is_empty():
		return
	var g: String = Spiel.R.darf_ausbauen(Spiel.s, w)
	## Was man noch nicht kann, steht in der Entwicklung, nicht hier.
	if g.get_slice("|", 0) in ["grund.braucht_faehigkeit", "grund.kein_ausbau"]:
		return
	_knopf(Texte.t("ort.ausbauen", [Texte.tausend(Spiel.arten[naechste].kap) if Brennstoff.ist_lager(naechste) else Texte.mw_rund(Spiel.arten[naechste].get("mw", 0.0)), Texte.geld(Spiel.R.ausbaukosten(Spiel.s, w))]), g, func() -> void: Spiel.baue_aus(w))


static func naechste_groesse(k: String) -> String:
	var g: Array = Spiel.R.groessen_fuer(k.trim_suffix("_m").trim_suffix("_g"))
	var i := g.find(k)
	return g[i + 1] if i >= 0 and i + 1 < g.size() else ""


# ---------- Netz ----------
func _netz(w: Dictionary, t: Dictionary) -> void:
	var id: String = w.id
	_kopf(w.n, Texte.t("rolle.umspannwerk", [Texte.t("spannung.%d" % int(t.lv[0])), Texte.t("spannung.%d" % int(t.lv[1]))]) if t.has("tr") else Texte.t("tipp.leitungen", [Spiel.leitungen_von(id).size()]))
	var aus: float = Spiel.ertrag(w).get("ausgaben", 0.0)
	if t.has("tr"):
		var voll := Spiel.trafo_kapazitaet(w)
		if not Spiel.d.tr.has(id):
			if Ortskarte.auftrag_an(id).is_empty():
				_satz(Texte.t("ort.ohne_leitung"), "Fett", Werte.WARN)
			_zeile("ort.schafft", Texte.mw_rund(voll))
			return
		var r: Array = (Spiel.d.tr[id] as Array).map(func(v: float) -> float: return absf(v))
		_tageskurve([{art = "", name = Texte.t("kurve.durch"), werte = r, farbe = Werte.INDUSTRIE}], [{wert = voll, text = Texte.t("kurve.hoechstens", [Texte.mw(voll)]), farbe = Werte.TEXT, strich = true}])
		_zeile("ort.durch_jetzt", func() -> String: return Texte.t("begriff.von_mw", [Texte.zahl(absf(Spiel.jetzt("tr", id))), Texte.mw_rund(voll)]))
		var hoch: float = r.max()
		_zeile("ort.meiste_last", Texte.t("ort.um_uhr", [Texte.mw(hoch), r.find(hoch)]), Werte.ROT if hoch > voll * 0.98 else Werte.WARN if hoch > voll * 0.8 else Werte.TEXT)
	if aus > 0.5:
		_zeile("lw.unterhalt", Texte.t("ecke.geld_monat", [Texte.geld(aus)]))


func _grenze(w: Dictionary) -> void:
	var id: String = w.id
	_kopf(w.n, Texte.t("begriff.handel"))
	if not Spiel.d.gen.has(id):
		inhalt.add_child(Erklaertext.neu(Texte.t("begriff.netzanschluss.ohne"), INNEN, Werte.NORMAL))
		if not (Spiel.art(w).lv as Array).any(func(v: Variant) -> bool: return int(v) == 0):
			_zeile("lw.grenze_braucht", Texte.t("lw.grenze_110"))
		_verbinden(id)
		return
	var g: Array = Spiel.d.gen[id]
	var n: Dictionary = {import_max = 0.0, export_max = 0.0}
	for w_: Dictionary in Spiel.strom.netz.wege:
		if w_.id == id:
			n = {import_max = w_.import, export_max = w_.export}
	_tageskurve([{art = "imp", name = Texte.t("quelle.imp"), werte = g.map(func(v: float) -> float: return maxf(0.0, v)), farbe = Werte.QUELLE.imp}, {art = "", name = Texte.t("abnehmer.export"), werte = g.map(func(v: float) -> float: return maxf(0.0, -v)), farbe = Werte.EXPORT}],
		[{wert = n.import_max, text = Texte.t("kurve.hoechstens", [Texte.mw_rund(n.import_max)]), farbe = Werte.TEXT, strich = true}])
	_zeile("ort.gerade", func() -> Variant:
		var v := Spiel.leistung(id)
		return Texte.t("kopf.ausgeglichen") if absf(v) < 0.05 else [Texte.t("kopf.import", [Texte.mw(v)]), Werte.IMPORT] if v > 0.0 else [Texte.t("kopf.export", [Texte.mw(-v)]), Werte.GUT])
	_zeile("ort.z_import_max", Texte.mw_rund(n.import_max))
	_zeile("ort.z_export_max", Texte.mw_rund(n.export_max))
	_zeile("begriff.import_kostet", func() -> String: return Texte.t("lw.je_mwh", [roundi(Spiel.strom.preise.import[clampi(int(Spiel.zeit), 0, 23)])]))
	_zeile("begriff.export_bringt", func() -> String: return Texte.t("lw.je_mwh", [roundi(Spiel.strom.preise.export[clampi(int(Spiel.zeit), 0, 23)])]))
	_verbinden(id)


## Nimmt eine Leitung in die Hand, auf der Karte leuchten die Orte in Reichweite.
func _verbinden(id: String) -> void:
	if Begleiter.fuehrt() or not Spiel.meins(Spiel.ort(id)):
		return
	_knopf(Texte.t("knopf.verbinden"), "", func() -> void:
		bed.waehle("", "")
		bed.bauen.fass_an(id))


## Foerderanlage, Lager oder Hafen: was herauskommt und was sie kostet
func _rohstoff(w: Dictionary, t: Dictionary) -> void:
	if Brennstoff.da() and not Brennstoff.eines(w.id).is_empty():
		_lager(w, Brennstoff.eines(w.id))
		return
	_kopf(w.n, Texte.t("art." + str(w.k)))
	var alle: Dictionary = RegelnRohstoffe.uebersicht(Spiel.s, Spiel.d)
	if w.k == "kohlehafen":
		_zeile("ort.hafen", Texte.t("ort.hafen_wert"), Werte.GUT)
	elif t.has("kap"):
		var drin := 0.0
		for r: String in ["braunkohle", "steinkohle"] if w.k == "lager_k" else ["gas"]:
			drin += float(alle[r].vorrat)
		_zeile("ort.lagert", Texte.t("ort.lagert_wert", [Texte.punkte(drin), Texte.tausend(t.kap)]))
	else:
		_zeile("ort.foerdert", Texte.t("rohstoff." + str(w.get("roh", t.roh))))
		_zeile("lw.foerderung", Texte.t("ort.foerdert_wert", [Texte.tausend(float(t.foerd) * float(w.get("q", 1.0)))]))
	if w.has("zellen"):
		_park(w)
		return
	_zeile("lw.unterhalt", Texte.t("ecke.geld_monat", [Texte.geld(float(t.up))]))


# ---------- Brennstoff ----------
## Woher ein Kraftwerk seinen Brennstoff bekommt und wie lange der reicht
func _brennstoff(id: String) -> void:
	if not Brennstoff.da() or Brennstoff.brennstoff(Spiel.ort(id).k).is_empty():
		return
	var v := Brennstoff.versorgung(id)
	if v.is_empty():
		return
	_strich()
	if float(v.faktor) < 0.95:
		_satz(Texte.t("vorrat.fehlt" if float(v.faktor) < 0.05 else "vorrat.zu_wenig"), "Fett", Werte.ROT)
	var l: Array = v.lager
	if l.is_empty():
		_zeile("vorrat.kommt_aus", Texte.t("vorrat.direkteinkauf"), Werte.TEXT, Texte.t("vorrat.direkt_tipp"))
		if float(v.faktor) < 0.95:
			_satz(Texte.t("vorrat.hilft_lager"))
		return
	for x: String in l:
		inhalt.add_child(Klickzeile.neu(Texte.t("vorrat.kommt_aus"), Spiel.ort(x).get("n", ""), bed.zeige.bind("ort", x)))
	if l.all(func(x: String) -> bool: return Brennstoff.leer(Brennstoff.eines(x))):
		_satz(Texte.t("vorrat.leer_1"))
		return
	_zeile("vorrat.reicht", Brennstoff.reicht_text(float(v.reicht_monate)), Brennstoff.reicht_ton(float(v.reicht_monate)))


## Lager: Fuellstand, wen es beliefert, woher es kommt und bis wohin es gefuellt wird
func _lager(w: Dictionary, l: Dictionary) -> void:
	var id: String = w.id
	var roh: String = l.roh
	_kopf(w.n, Texte.t("vorrat.lager_fuer", [Texte.t("rohstoff." + roh)]))
	var v := Brennstoff.stapel_bild(roh, id)
	v.add_to_group("lager_stand")
	inhalt.add_child(v)
	_zeile("vorrat.stand", Texte.t("ort.lagert_wert", [Texte.punkte(l.stand), Texte.tausend(l.kap)]))
	var werke_: int = (l.ziele as Array).size()
	if Brennstoff.leer(l) and werke_ > 0:
		_satz(Texte.t("vorrat.leer_1" if werke_ == 1 else "vorrat.leer_n"), "Fett", Werte.WARN)
		if float(l.get("direkt_aufschlag_tsd", 0.0)) > 0.05:
			_zeile("vorrat.aufschlag", Texte.t("ecke.geld_monat", [Texte.geld(l.direkt_aufschlag_tsd)]), Werte.WARN)
	else:
		_zeile("vorrat.reicht", Brennstoff.reicht_text(float(l.reicht_monate)) if float(l.abgang) > 0.5 else "–", Brennstoff.reicht_ton(float(l.reicht_monate)) if float(l.abgang) > 0.5 else Werte.TEXT)
	_zeile("vorrat.fluss", Texte.t("vorrat.fluss_wert", [Texte.punkte(l.zugang), Texte.tausend(l.abgang)]))
	var arten := RegelnRohstoffe.lager_roh_erlaubt(w.k)
	if arten.size() > 1:
		var s := Wahlschiene.neu(arten.map(func(r: String) -> Array: return [Texte.t("rohstoff." + r), "", true]), func(i: int) -> void: _stelle_lager(id, {roh = arten[i]}), true, 34.0)
		s.wahl = arten.find(roh)
		s._wo = s.wahl
		inhalt.add_child(s)
	_strich()
	_ziele(id, l)
	_strich()
	_bezug(id, l)


func _stelle_lager(id: String, werte: Dictionary) -> void:
	var g := Brennstoff.setze(id, werte)
	if g:
		bed.meldung.emit(Texte.grund(g), Werte.ROT)


func _ziele(id: String, l: Dictionary) -> void:
	var v := Stil.stapel(4)
	v.add_to_group("lager_ziele")
	var h := Stil.reihe(12)
	h.add_child(Stil.text(Texte.t("vorrat.beliefert"), "Fett"))
	h.add_child(Stil.luft())
	var waehlt := bed.ordnet == id
	h.add_child(Stil.knopf(Texte.t("vorrat.fertig" if waehlt else "vorrat.auswaehlen"), func() -> void:
		bed.ordnet = "" if waehlt else id
		baue(), "KnopfHaupt" if waehlt else ""))
	v.add_child(h)
	if waehlt:
		v.add_child(Stil.text(Texte.t("vorrat.auswaehlen_satz"), "Klein", Werte.STROM, INNEN))
	var z: Array = l.ziele
	if z.is_empty():
		v.add_child(Stil.text(Texte.t("vorrat.niemand"), "Leise", Werte.WARN, INNEN))
	else:
		var liste := Ziehliste.bau(z.filter(func(x: Dictionary) -> bool: return not Spiel.ort(x.id).is_empty()).map(func(x: Dictionary) -> Dictionary:
			return {id = x.id, text = Spiel.ort(x.id).n, dazu = Texte.km(x.km), rechts = Texte.tausend(x.menge), bild = Modellbilder.bild(Groessen.form(Spiel.ort(x.id))), weg = true}),
			z.size() > 1, func(ids: Array) -> void: _stelle_lager(id, {ziele = ids}))
		liste.raus.connect(func(x: String) -> void: bed.ordne_zu(id, x))
		if z.size() > 4:
			var r := ScrollContainer.new()
			r.custom_minimum_size.y = Ziehliste.HOCH * 4.0
			r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			r.add_child(liste)
			v.add_child(r)
		else:
			v.add_child(liste)
	inhalt.add_child(v)


## Foerderung in Reichweite und Vertraege verteilen die Regeln selbst. Einstellbar ist, wie viel zum Tagespreis dazukommt.
func _bezug(id: String, l: Dictionary) -> void:
	var v := Stil.stapel(4)
	v.add_to_group("lager_bezug")
	v.add_child(Stil.text(Texte.t("vorrat.bezug"), "Fett"))
	var fest: Array = []
	for x in Brennstoff.foerderung(l.roh):
		if Boegen.in_reichweite(l, x):
			fest.append({art = "foerderung", id = x, anteil = 1.0})
			v.add_child(Klickzeile.neu(Spiel.ort(x).n, Texte.tausend(RegelnRohstoffe.foerderung_ort(Spiel.s, Spiel.ort(x))), bed.zeige.bind("ort", x)))
	for x: Dictionary in Brennstoff.lieferanten(l.roh):
		if x.vertrag:
			fest.append({art = "vertrag", id = x.vertrag.id, anteil = 1.0})
			v.add_child(Klickzeile.neu(x.name, Texte.tausend(x.vertrag.menge), func() -> void: lieferanten_auf.emit(str(l.roh))))
	var kauf := 0
	for q: Dictionary in l.bezug:
		if q.art == "tagespreis":
			kauf = roundi(float(q.anteil) * 4.0)
	v.add_child(Zaehler.neu(Texte.t("vorrat.zum_tagespreis"), 0, 4, kauf, func(neu: int) -> void:
		_stelle_lager(id, {bezug = fest + ([{art = "tagespreis", id = "", anteil = neu / 4.0}] if neu > 0 else [])}), func(x: int) -> String: return Texte.t("vorrat.kauf_%d" % x), 90.0))
	v.add_child(Klickzeile.neu(Texte.t("vorrat.lieferanten"), Texte.t("vorrat.ansehen"), func() -> void: lieferanten_auf.emit(str(l.roh)), Werte.STROM))
	inhalt.add_child(v)
	_strich()
	var f: Dictionary = l.fuellen
	var setze := func(was: String, wert: Variant) -> void:
		var n: Dictionary = f.duplicate()
		n[was] = wert
		_stelle_lager(id, {fuellen = n})
	inhalt.add_child(Zaehler.neu(Texte.t("vorrat.fuellen_bis"), 0, 10, roundi(float(f.ziel) * 10.0), func(n: int) -> void: setze.call("ziel", n / 10.0), func(n: int) -> String: return Texte.t("brett.prozent", [n * 10]), 90.0))
	var not_ := Zaehler.neu(Texte.t("vorrat.notvorrat"), 0, 20, roundi(float(f.get("not", 0.25)) * 20.0), func(n: int) -> void: setze.call("not", n / 20.0), func(n: int) -> String: return Texte.t("brett.prozent", [n * 5]), 90.0)
	not_.wort.mouse_filter = Control.MOUSE_FILTER_PASS
	Tipp.an(not_.wort, [[Texte.t("vorrat.notvorrat"), "Fett"], [Texte.t("vorrat.notvorrat_tipp"), "Klein"]])
	inhalt.add_child(not_)
	## 1 ist hier der Januar, das Spiel zaehlt seine Monate ab Maerz.
	for e: Array in [["ab", "vorrat.einkauf_ab"], ["bis", "vorrat.einkauf_bis"]]:
		inhalt.add_child(Zaehler.neu(Texte.t(e[1]), 1, 12, int(f[e[0]]), func(n: int) -> void: setze.call(e[0], n), func(n: int) -> String: return Texte.monat(n + 9), 90.0))
