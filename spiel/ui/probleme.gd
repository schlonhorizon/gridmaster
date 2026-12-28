class_name Problemliste
extends Node
## Was gerade schieflaeuft, nach Ursache zusammengefasst, das Schlimmste zuerst.
## Je Eintrag: schluessel, symbol, ton, kopf, text, mehr = [[links, rechts, Farbe]], hin = Tat,
## loesung = [Text, Tat, geht], kurz = Preis fuer den kleinen Knopf

signal kraftwerk_bauen
signal bauen(k: String)
signal seite_auf(seite: String, auswahl: Variant)
signal neu

## So viele Zeilen stehen hoechstens in den Einzelheiten.
const ZEILEN := 6

var bed: Bedienung
var liste: Array = []


func _ready() -> void:
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	frische_auf()


func _summe(ids: Array) -> float:
	var k := 0.0
	for i: int in ids:
		k += RegelnBauen.reparaturkosten(Spiel.leitung(i), Spiel.s)
	return k


## Zeilen fuers Aufklappen, was nicht passt, wird gezaehlt.
static func _kuerze(l: Array) -> Array:
	if l.size() <= ZEILEN:
		return l
	return l.slice(0, ZEILEN - 1) + [[Texte.t("problem.weitere", [l.size() - ZEILEN + 1]), "", Werte.LEISE]]


func _fehlende(a: Array) -> Array:
	return _kuerze(a.map(func(p: Dictionary) -> Array: return [Spiel.ort(p.ort).n, Texte.t("problem.fehlt", [Texte.mw(float(p.get("fehlt", 0.0)))]), Werte.ROT]))


## Hoechster Wert des Tages: "nicht_an" oder "fehlt", siehe Strombild.heute
static func _hoechstens(was: String) -> float:
	var w := 0.0
	for h in 24:
		var weg := maxf(0.0, float(Spiel.d.load[h]) - float(Spiel.d.srv[h]))
		var n := minf(weg, float(Spiel.strom.nicht_an[h]))
		w = maxf(w, n if was == "nicht_an" else weg - n)
	return w if w > Strombild.NICHTS else 0.0


## In welchem Monat eine Leitung wieder steht, -1 ohne laufende Reparatur
static func _fertig_im(id: int) -> int:
	for x: Dictionary in Spiel.strom.schaden.leitungen:
		if int(x.id) == id:
			return int(x.fertig_im)
	return -1


## „Kühlhaus Reifberg ohne Strom, fertig im März“, ohne dunkle Orte die Strecke
static func _folge(orte: Array, liegen: Array) -> String:
	var spaetestens := -1
	for i: int in liegen:
		spaetestens = maxi(spaetestens, _fertig_im(i))
	var was := Merkzettel.name_linie(Spiel.leitung(liegen[0])) if orte.is_empty() else Texte.t("problem.ohne_strom", [Spiel.ort(orte[0]).n]) if orte.size() == 1 else Texte.t("problem.dunkel_n", [orte.size()])
	var wann := Texte.t("problem.fertig_im", [Texte.monat(spaetestens)]) if spaetestens >= 0 else Texte.t("problem.wird_repariert") if liegen.all(func(i: int) -> bool: return Spiel.reparatur(Spiel.leitung(i)).laeuft) else ""
	return "%s, %s" % [was, wann] if wann else was


func _orte(n: int, was: String) -> String:
	return Texte.t(was + ("_1" if n == 1 else "_n"), [n])


func frische_auf() -> void:
	if Spiel.s.is_empty():
		return
	var l: Array = []
	var liegen: Array = []
	var offen: Array = []
	for x: Dictionary in Spiel.s.lines:
		if Spiel.liegt(x):
			liegen.append(int(x.id))
			if not Spiel.reparatur(x).laeuft:
				offen.append(int(x.id))
	## Traegt der zweite Stromkreis weiter, liegt der Mangel woanders.
	var ganz := liegen.any(func(i: int) -> bool: return not Spiel.halb(Spiel.leitung(i)))
	## Was fehlt, nach Ursache zusammengefasst
	var nach: Dictionary = {}
	for p: Dictionary in Spiel.probleme:
		var k := str(p.grund)
		if k == "umgestuerzt" and not ganz:
			k = "erzeugung"
		elif k == "leitung_voll":
			k += ":%d" % int(p.leitung)
		elif k == "trafo_voll":
			k += ":" + str(p.trafo)
		if not nach.has(k):
			nach[k] = []
		nach[k].append(p)
	var sch: Dictionary = Spiel.strom.get("schaden", {})
	## Ein abgeschnittenes Kraftwerk fehlt der Erzeugung, das steht als eigener Eintrag da.
	var werke: Array = sch.get("werke", [])
	var wenig := _hoechstens("fehlt")
	if not liegen.is_empty() and wenig > Strombild.NICHTS and not ["leitung_voll", "trafo_voll", "getrennt"].any(func(g: String) -> bool: return nach.keys().any(func(k: String) -> bool: return k.begins_with(g))):
		var a: Array = (Spiel.probleme as Array).filter(func(p: Dictionary) -> bool: return not p.ort in sch.get("abgeschnitten", []))
		nach.erzeugung = a if not a.is_empty() else Spiel.probleme
	if not liegen.is_empty():
		var ohne_: Array = (sch.get("orte", []) as Array).filter(func(id: String) -> bool: return not Spiel.ort(id).is_empty() and (werke.is_empty() or id in sch.abgeschnitten))
		var nicht_an := _hoechstens("nicht_an")
		var e := {schluessel = "liegt", symbol = "umgestuerzt", ton = Werte.ROT if ganz else Werte.WARN, kopf = Texte.t("problem.liegt" if ganz else "problem.halb") if liegen.size() == 1 else Texte.t("problem.liegen" if ganz else "problem.halbe", [liegen.size()]),
			text = _folge(ohne_, liegen), hin = func() -> void: bed.zeige("linie", liegen[0])}
		if not offen.is_empty():
			var c := _summe(offen)
			var g := Spiel.zahlbar(c)
			e.kurz = Texte.geld(c)
			e.loesung = [Texte.t("knopf.mit_preis", [Texte.t("knopf.alle_reparieren" if offen.size() > 1 else "knopf.reparieren"), Texte.geld(c)]) if g.is_empty() else Texte.grund(g), func() -> void: Spiel.repariere(offen), g.is_empty()]
		else:
			e.ton = Werte.WARN
		e.mehr = _kuerze(liegen.map(func(i: int) -> Array:
			var x := Spiel.leitung(i)
			var r := Spiel.reparatur(x)
			var wann := _fertig_im(i)
			return [Merkzettel.name_linie(x), Texte.t("problem.fertig_im", [Texte.monat(wann)]) if wann >= 0 else Texte.t("problem.repariert_kurz") if r.laeuft else Texte.geld(r.preis), Werte.WARN if r.laeuft else Werte.TEXT]))
		if nicht_an > 0.0 and ohne_.size() != 1:
			(e.mehr as Array).append([Texte.t("begriff.nicht_an"), Texte.mw(nicht_an), Werte.WARN])
		if not ohne_.is_empty():
			var l_ := (Spiel.probleme as Array).filter(func(p: Dictionary) -> bool: return p.ort in ohne_)
			(e.mehr as Array).append_array(_fehlende(l_))
		l.append(e)
	nach.erase("umgestuerzt")
	_ohne_brennstoff(l)
	if nach.has("erzeugung"):
		var a: Array = nach.erzeugung
		var fehlt := wenig if not liegen.is_empty() else 0.0
		var ab := 24
		for p: Dictionary in a:
			fehlt += float(p.fehlt) if liegen.is_empty() else 0.0
			ab = mini(ab, int(p.ab))
		l.append({schluessel = "erzeugung", symbol = "strom", ton = Werte.ROT, kopf = Texte.t("problem.zu_wenig", [Texte.mw(fehlt)]), text = Texte.t("problem.ab", [_orte(a.size(), "problem.orte"), ab]),
			mehr = _fehlende(a), hin = func() -> void: bed.zeige("ort", a[0].ort), loesung = [Texte.t("knopf.kraftwerk"), func() -> void: kraftwerk_bauen.emit(), true]})
		## Steht das Kraftwerk nur ohne Leitung da, hilft die Reparatur und kein neues.
		if not werke.is_empty():
			var e: Dictionary = l[-1]
			e.text = Texte.t("problem.abgeschnitten", [Spiel.ort(werke[0]).n]) if werke.size() == 1 else Texte.t("problem.abgeschnittene", [werke.size()])
			e.hin = func() -> void: bed.zeige("ort", werke[0])
			e.erase("loesung")
	nach.erase("erzeugung")
	for p: Dictionary in nach.get("getrennt", []):
		var e := {schluessel = "getrennt:" + str(p.ort), symbol = "umspannwerke", ton = Werte.ROT, kopf = Texte.t("problem.getrennt", [Spiel.ort(p.ort).n, Texte.mw(float(p.fehlt))]),
			text = Texte.t("problem.nur_von", [Spiel.ort(p.quellen[0]).n]) if p.quellen.size() == 1 else Texte.t("problem.eigenes_netz"),
			mehr = [[Texte.t("problem.es_fehlt"), Texte.t("problem.uebergang" if p.uebergang else "problem.verbindung")]], hin = func() -> void: bed.zeige("ort", p.ort)}
		if p.uebergang:
			e.loesung = [Texte.t("auftrag.uw_bauen"), func() -> void:
				bed.zeige("ort", p.quellen[0])
				bauen.emit("uw"), true]
		l.append(e)
	nach.erase("getrennt")
	var genannt := {}
	for k: String in nach:
		var a: Array = nach[k]
		if a[0].has("leitung"):
			var id := int(a[0].leitung)
			genannt[id] = true
			var e := _volle_leitung(id, _orte(a.size(), "problem.knapp"), Werte.ROT)
			e.mehr = _kuerze((e.mehr as Array) + _fehlende(a))
			l.append(e)
		else:
			var tr: String = a[0].trafo
			l.append({schluessel = k, symbol = "umspannwerke", ton = Werte.ROT, kopf = Texte.t("problem.trafo_voll"), text = "%s, %s" % [Spiel.ort(tr).n, _orte(a.size(), "problem.knapp")], mehr = _fehlende(a), hin = func() -> void: bed.zeige("ort", tr)})
	var kaputt: Array = []
	for id: String in Spiel.s.sites:
		if str(Spiel.ort(id).st) == "defekt":
			kaputt.append(id)
	if not kaputt.is_empty():
		l.append({schluessel = "defekt", symbol = "werkzeug", ton = Werte.ROT, kopf = Texte.t("problem.defekt_1") if kaputt.size() == 1 else Texte.t("problem.defekt_n", [kaputt.size()]), text = Texte.t("problem.defekt_text", [Spiel.ort(kaputt[0]).n]) if kaputt.size() == 1 else "", mehr = _kuerze(kaputt.map(func(id: String) -> Array: return [Spiel.ort(id).n, ""])) if kaputt.size() > 1 else [], hin = func() -> void: bed.zeige("ort", kaputt[0])})
	## Haengt kein Netzanschluss mehr an etwas, gibt es weder Import noch Export.
	var grenzen: Array = Spiel.s.sites.keys().filter(func(id: String) -> bool: return Spiel.art(Spiel.ort(id)).t == "n" and Spiel.meins(Spiel.ort(id)))
	if not grenzen.is_empty() and not Begleiter.fuehrt() and grenzen.all(func(id: String) -> bool: return Spiel.leitungen_von(id).is_empty()):
		l.append({schluessel = "netzanschluss", symbol = "stecker", ton = Werte.WARN, kopf = Texte.t("problem.netz_ohne"), text = Texte.t("problem.netz_ohne_text"), hin = func() -> void: bed.zeige("ort", grenzen[0])})
	## Ein Kraftwerk ohne Leitung liefert nichts und kostet trotzdem Unterhalt.
	var ohne: Array = Spiel.s.sites.keys().filter(func(id: String) -> bool:
		var o := Spiel.ort(id)
		return o.st == "ok" and Spiel.meins(o) and Spiel.art(o).t == "g" and Spiel.art(o).has("b") and not Spiel.art(o).get("priv", 0) and Spiel.leitungen_von(id).is_empty())
	if not ohne.is_empty():
		l.append({schluessel = "ohne_leitung", symbol = "stecker", ton = Werte.WARN, kopf = Texte.t("problem.ohne_1") if ohne.size() == 1 else Texte.t("problem.ohne_n", [ohne.size()]), text = Spiel.ort(ohne[0]).n, mehr = _kuerze(ohne.map(func(id: String) -> Array: return [Spiel.ort(id).n, ""])) if ohne.size() > 1 else [], hin = func() -> void: bed.zeige("ort", ohne[0])})
	var voll: Array = []
	for x: Dictionary in Spiel.s.lines:
		if x.st == "ok" and not Spiel.liegt(x) and not genannt.has(int(x.id)) and not Spiel.wird_entlastet(x) and Spiel.spitze_linie(x) > Spiel.kapazitaet(x) * 0.985:
			voll.append(int(x.id))
	if voll.size() == 1:
		l.append(_volle_leitung(voll[0], "", Werte.WARN))
	elif voll.size() > 1:
		l.append({schluessel = "voll", symbol = "mast", ton = Werte.WARN, kopf = Texte.t("problem.volle", [voll.size()]), text = Merkzettel.name_linie(Spiel.leitung(voll[0])), mehr = _kuerze(voll.map(func(i: int) -> Array: return [Merkzettel.name_linie(Spiel.leitung(i)), _last(i)])), hin = func() -> void:
			var i := voll.find(bed.auswahl.get("id", -1) if bed.auswahl.get("art") == "linie" else -1)
			bed.zeige("linie", voll[(i + 1) % voll.size()])})
	_knapper_vorrat(l)
	_mangel(l)
	_notfall(l)
	_alter(l)
	_geldnot(l)
	liste = l
	neu.emit()


static func mangel_seit(m: Dictionary) -> int:
	return int(Spiel.s.m) - int(m.seit)


## Was als Naechstes kommt, wenn es so weitergeht
static func mangel_dann(m: Dictionary) -> String:
	return Texte.t("mangel.dann_" + str(m.naechste_folge), [Texte.monaten(int(m.in_monaten))])


## Wem schon laenger als einen Monat Strom fehlt, der zieht irgendwann Folgen daraus.
func _mangel(l: Array) -> void:
	var a: Array = Spiel.mangel.filter(func(m: Dictionary) -> bool: return mangel_seit(m) > 0 and not Spiel.ort(m.ort).is_empty())
	if a.is_empty():
		return
	var m: Dictionary = a[0]
	var mehr: Array = []
	if a.size() == 1:
		mehr = [[Texte.t("mangel.fehlt_seit"), Texte.monaten(mangel_seit(m))]]
		if m.folge:
			mehr.append([Texte.t("mangel.schon"), Texte.t("mangel.ist_" + str(m.folge)), Werte.WARN])
		mehr.append([Texte.t("mangel.ursache"), Texte.t("notfall.kurz." + str(m.ursache))])
	else:
		mehr = _kuerze(a.map(func(x: Dictionary) -> Array: return [Spiel.ort(x.ort).n, Texte.t("mangel.kurz_" + str(x.naechste_folge), [Texte.monaten(int(x.in_monaten))]), Werte.ROT if str(x.naechste_folge) == "kuendigung" else Werte.WARN]))
	var schlimm := str(m.naechste_folge) in ["warnung", "kuendigung"]
	l.push_front({schluessel = "mangel", symbol = "kunden", ton = Werte.ROT if schlimm else Werte.WARN, kopf = Texte.t("mangel.kopf_1", [Spiel.ort(m.ort).n]) if a.size() == 1 else Texte.t("mangel.kopf_n", [a.size()]),
		text = mangel_dann(m) if a.size() == 1 else "%s: %s" % [Spiel.ort(m.ort).n, Texte.t("mangel.kurz_" + str(m.naechste_folge), [Texte.monaten(int(m.in_monaten))])], mehr = mehr, hin = func() -> void: bed.zeige("ort", m.ort)})


const GELDNOT_AB := 6


## In wie vielen Monaten das Spiel verloren ist, wenn es so weitergeht. -1, wenn es nicht droht.
static func monate_bis_pleite() -> int:
	var e := float(Spiel.geld.get("erwartet", Spiel.ergebnis))
	if e >= 0.0 or Spiel.s.get("over", 0):
		return -1
	var n := floori((float(Spiel.s.cash) - RegelnR2.pleite_grenze(Spiel.s)) / -e) + 1
	return n if n <= GELDNOT_AB else -1


func _geldnot(l: Array) -> void:
	var n := monate_bis_pleite()
	if n < 0:
		return
	var e := float(Spiel.geld.get("erwartet", Spiel.ergebnis))
	l.push_front({schluessel = "geldnot", symbol = "geld", ton = Werte.ROT, kopf = Texte.t("problem.pleite", [Texte.monaten(n)]), text = Texte.t("ecke.geld_monat", [Texte.geld_vz(e)]),
		satz = Texte.t("problem.pleite_satz", [Texte.geld(-RegelnR2.pleite_grenze(Spiel.s))]), loesung = [Texte.t("knopf.ausgaben"), func() -> void: seite_auf.emit("geld", null), true]})


## Kraftwerke, denen Brennstoff fehlt. Steht vor dem fehlenden Strom, denn es ist oft die Ursache.
func _ohne_brennstoff(l: Array) -> void:
	if not Brennstoff.da():
		return
	var leer: Array = []
	var arten: Array[String] = []
	## Das erste Kraftwerk ohne Lager und sein Brennstoff, dafuer gibt es gleich den Knopf.
	var allein := ["", ""]
	for r: String in Brennstoff.ART:
		for id in Brennstoff.werke(r):
			if float(Brennstoff.versorgung(id).faktor) < 0.95:
				leer.append([Spiel.ort(id).n, Texte.t("rohstoff." + r), Werte.ROT, id])
				if allein[0].is_empty() and (Brennstoff.versorgung(id).lager as Array).is_empty():
					allein = [id, r]
				if not arten.has(Texte.t("rohstoff." + r)):
					arten.append(Texte.t("rohstoff." + r))
	if not leer.is_empty():
		var e := {schluessel = "brennstoff", symbol = "flamme", ton = Werte.ROT, kopf = Texte.t("problem.brennstoff_1") if leer.size() == 1 else Texte.t("problem.brennstoff_n", [leer.size()]), text = leer[0][0] if leer.size() == 1 else ", ".join(arten), mehr = _kuerze(leer) if leer.size() > 1 else [], hin = func() -> void: bed.zeige("ort", leer[0][3])}
		if allein[0]:
			e.satz = Texte.t("problem.brennstoff_satz")
			e.loesung = [Texte.t("knopf.lager_bauen"), func() -> void:
				bed.zeige("ort", allein[0])
				bauen.emit(Brennstoff.lagerart(allein[1])), true]
		else:
			var lager: String = Brennstoff.versorgung(leer[0][3]).lager[0]
			e.satz = Texte.t("problem.lager_leer", [Spiel.ort(lager).n])
			e.loesung = [Texte.t("knopf.lager_zeigen"), func() -> void: bed.zeige("ort", lager), true]
			_kaufe_sofort(e, lager, "problem.lager_kauft_nicht")
		l.append(e)


## Ausserhalb der Einkaufsmonate kommt gar nichts nach. Dann ist das ganze Jahr einkaufen die schnellste Hilfe.
func _kaufe_sofort(e: Dictionary, lager: String, satz: String) -> void:
	var f: Dictionary = Brennstoff.eines(lager).get("fuellen", {})
	if f.is_empty() or RegelnRohstoffe.ist_im_fuellfenster(RegelnRohstoffe.kalender_monat(int(Spiel.s.m)), int(f.ab), int(f.bis)):
		return
	e.satz = Texte.t(satz, [Spiel.ort(lager).n, Texte.monat(int(f.ab) + 9)])
	e.loesung = [Texte.t("knopf.sofort_einkaufen"), func() -> void:
		Brennstoff.setze(lager, {fuellen = f.merged({ab = 1, bis = 12}, true)})
		bed.zeige("ort", lager), true]


## Lager, die in den naechsten zwei Monaten leer sind
func _knapper_vorrat(l: Array) -> void:
	var knapp: Array = Brennstoff.lager().filter(func(x: Dictionary) -> bool: return float(x.abgang) > 0.5 and float(x.reicht_monate) < Brennstoff.KNAPP and not Brennstoff.leer(x))
	knapp.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.reicht_monate) < float(b.reicht_monate))
	if not knapp.is_empty():
		var x: Dictionary = knapp[0]
		var e := {schluessel = "vorrat", symbol = Brennstoff.ART[x.roh][1], ton = Brennstoff.reicht_ton(float(x.reicht_monate)), kopf = Texte.t("problem.vorrat_1", [x.name]) if knapp.size() == 1 else Texte.t("problem.vorrat_n", [knapp.size()]), text = Brennstoff.reicht_satz(float(x.reicht_monate)),
			mehr = _kuerze(knapp.map(func(y: Dictionary) -> Array: return [y.name, Brennstoff.reicht_text(float(y.reicht_monate)), Brennstoff.reicht_ton(float(y.reicht_monate))])) if knapp.size() > 1 else [], hin = func() -> void: bed.zeige("ort", x.id)}
		_kaufe_sofort(e, x.id, "problem.lager_kauft_spaeter")
		l.append(e)


## Kraftwerke, deren Laufzeit in den naechsten zwei Jahren endet, mit Preis und Termin
func _alter(l: Array) -> void:
	## Waehrend der Einfuehrung lenkt das nur ab.
	if Begleiter.fuehrt() and int(Spiel.s.m) < Begleiterlage.ALTER_AB:
		return
	var a: Array = Spiel.alter.filter(func(x: Dictionary) -> bool: return not Spiel.ort(x.id).is_empty() and Spiel.ort(x.id).st == "ok")
	var offen := a.filter(func(x: Dictionary) -> bool: return int(x.geplant) < 0)
	if a.is_empty():
		return
	if a.size() > 1:
		var alle := 0.0
		for x: Dictionary in offen:
			alle += float(x.kosten)
		l.append({schluessel = "alter", symbol = "werkzeug", ton = Werte.WARN if not offen.is_empty() else Werte.LEISE, kopf = Texte.t("alter.kopf_n", [a.size()]),
			text = Texte.t("alter.kosten", [Texte.geld(alle)]) if not offen.is_empty() else Texte.t("alter.alle_geplant"),
			mehr = _kuerze(a.map(func(x: Dictionary) -> Array: return [Spiel.ort(x.id).n, Texte.datum(int(x.geplant)) if int(x.geplant) >= 0 else "%s, %s" % [_rest(x), Texte.geld(x.kosten)], Werte.GUT if int(x.geplant) >= 0 else Werte.TEXT])),
			hin = func() -> void: seite_auf.emit("werke", (offen if not offen.is_empty() else a)[0].id)})
		return
	var x: Dictionary = a[0]
	var id: String = x.id
	var geplant := int(x.geplant)
	var e := {schluessel = "alter", symbol = "werkzeug", ton = Werte.WARN if geplant < 0 else Werte.LEISE, kopf = Texte.t("alter.kopf", [Spiel.ort(id).n]), text = "%s, %s" % [_rest(x), Texte.t("alter.kosten", [Texte.geld(x.kosten)])] if geplant < 0 else Texte.t("alter.geplant", [Texte.datum(geplant)]),
		mehr = [[Texte.t("alter.laufzeit"), _rest(x)], [Texte.t("knopf.modernisieren"), Texte.geld(x.kosten)]], hin = func() -> void: seite_auf.emit("werke", id)}
	if geplant < 0:
		var wann := int(Spiel.s.m) + maxi(1, int(x.monate_rest))
		if str(Spiel.R.darf_modernisieren(Spiel.s, Spiel.ort(id))).begins_with("grund.max_modernisiert"):
			e.mehr[1] = [Texte.t("knopf.modernisieren"), Texte.t("alter.geht_nicht")]
			e.text = Texte.t("ort.ausgedient")
			e.hin = func() -> void: bed.zeige("ort", id)
		else:
			e.loesung = [Texte.t("alter.planen_fuer", [Texte.datum(wann)]), func() -> void: Spiel.plane_modernisierung(id, wann), true]
	l.append(e)


static func _rest(x: Dictionary) -> String:
	return Texte.t("alter.noch", [Texte.monate(int(x.monate_rest))]) if int(x.monate_rest) > 0 else Texte.t("alter.vorbei")


## Nach einem Notfall bleibt der Grund stehen, bis er behoben ist.
func _notfall(l: Array) -> void:
	var lehre: Dictionary = Spiel.s.get("begleiter", {})
	var grund := str(lehre.get("notfall", ""))
	if grund.is_empty():
		return
	var jetzt := Spiel.notfall_entschieden(Spiel.s)
	var r := Spiel.reserve()
	if not jetzt:
		var da: bool = l.any(func(e: Dictionary) -> bool: return e.schluessel == "liegt") if grund in ["sturm", "leitung"] else l.any(func(e: Dictionary) -> bool: return str(e.schluessel).begins_with("voll") or e.ton == Werte.ROT) if grund == "engpass" else r < 0.0
		if not da:
			lehre.erase("notfall")
			return
		## Fuer Leitungen steht der Grund schon als eigener Eintrag da.
		if grund in ["sturm", "leitung", "engpass", "brennstoff", "ausfall"]:
			return
	var n: Dictionary = Spiel.s.notfall if jetzt else {}
	if jetzt and Notfallfenster.ursache(n) in ["sturm", "leitung"]:
		## Die Leitung steht schon in der Liste, dort kommt nur dazu, wie es bis zur Reparatur weitergeht.
		for x: Dictionary in l:
			if x.schluessel == "liegt":
				x.mehr = (x.mehr as Array) + ([[Texte.t("notfall.laeuft"), ""]] if n.wahl == "notstrom" else (n.abgeschaltet as Array).map(func(id: String) -> Array: return [Spiel.ort(id).n, Texte.t("notfall.aus")]))
				return
	var e := {schluessel = "notfall", symbol = "notfall", ton = Werte.ROT, kopf = Texte.t("notfall.kurz." + (Notfallfenster.ursache(n) if jetzt else grund)), mehr = [], text = Texte.t("notfall.reserve_fehlt", [Texte.mw(-r)]) if not jetzt else Texte.t("notfall.laeuft") if n.wahl == "notstrom" else _orte((n.abgeschaltet as Array).size(), "notfall.dunkel")}
	if jetzt:
		e.mehr = [[Texte.t("notfall.fehlt"), Texte.mw(n.fehlt_mw), Werte.ROT], [Texte.t("notfall.dauer"), Texte.t("notfall.von_bis", [int(n.von), int(n.bis)])]]
		for id: String in n.abgeschaltet:
			(e.mehr as Array).append([Spiel.ort(id).n, Texte.t("notfall.aus")])
		e.mehr = _kuerze(e.mehr)
		if not (n.abgeschaltet as Array).is_empty():
			e.hin = func() -> void: bed.zeige("ort", n.abgeschaltet[0])
	if grund not in ["sturm", "engpass", "leitung"] and not (jetzt and Notfallfenster.ursache(n) in ["sturm", "engpass", "leitung"]):
		if r < 0.0:
			(e.mehr as Array).append([Texte.t("begriff.reserve"), "−" + Texte.mw(-r), Werte.ROT])
		e.loesung = [Texte.t("knopf.kraftwerk"), func() -> void: kraftwerk_bauen.emit(), true]
		## Derselbe Mangel steht sonst doppelt da.
		for i in range(l.size() - 1, -1, -1):
			if l[i].schluessel == "erzeugung":
				l.remove_at(i)
	l.push_front(e)


func _last(id: int) -> String:
	var x := Spiel.leitung(id)
	return Texte.t("problem.last", [Texte.zahl(Spiel.spitze_linie(x)), Texte.mw_rund(Spiel.kapazitaet(x))])


func _volle_leitung(id: int, folge: String, ton: Color) -> Dictionary:
	var x := Spiel.leitung(id)
	var e := {schluessel = "voll:%d" % id, symbol = "mast", ton = ton, kopf = Texte.t("problem.voll"), text = Merkzettel.name_linie(x) + (", " + folge if folge else ""), mehr = [[Texte.t("problem.spitze"), _last(id)]], hin = func() -> void: bed.zeige("linie", id)}
	if Spiel.wird_entlastet(x):
		e.ton = Werte.WARN
		e.mehr.append([Texte.t("problem.hilfe"), Texte.t("problem.repariert_kurz"), Werte.WARN])
		return e
	var q := Spiel.plane(x.a, x.b, int(x.v))
	if ton == Werte.ROT and int(q.get("v", -1)) == int(x.v) and int(q.get("n", 9)) < 2:
		var g: String = q.e
		e.kurz = Texte.geld(q.c)
		e.loesung = [Texte.t("knopf.mit_preis", [Texte.t("knopf.zweite"), Texte.geld(q.c)]) if g.is_empty() else Texte.grund(g), func() -> void: bed.verbinde(x.a, x.b, int(x.v)), g.is_empty()]
	return e
