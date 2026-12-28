class_name Brennstoff
extends RefCounted
## Brennstoff und Lager. Fragt die Regeln nach der Schnittstelle aus Runde 7 (docs/auftraege/runde7-absprache.md).
## Fragt jede Antwort nur einmal je Stand, denn die Regeln rechnen dafuer einen ganzen Monat durch.

## Quelle der Erzeugung, Symbol, Schluessel des Festpreises
const ART := {steinkohle = ["kohle", "kohle", "kohle"], braunkohle = ["braun", "kohle", ""], gas = ["gas", "flamme", "gas"], oel = ["oel", "tropfen", ""]}
## Ab so vielen Monaten gilt ein Vorrat nicht mehr als knapp.
const KNAPP := 2.0
## Weiter rechnen die Regeln nicht voraus.
const LANGE := 12.0

static var _nr := -1
static var _merk: Dictionary = {}


static func da() -> bool:
	return Spiel.r2()


## Einmal je Rechnung fragen, die Boegen auf der Karte wollen es in jedem Bild wissen.
## Solange die Rechnung zu einer Aenderung noch laeuft, gilt die letzte Antwort. Neu zu rechnen haelt das Bild an.
static func _frage(k: String, tat: Callable) -> Variant:
	if _nr != Spiel.rechnung_nummer():
		vergiss()
	if not _merk.has(k):
		_merk[k] = tat.call()
	return _merk[k]


static func vergiss() -> void:
	_nr = Spiel.rechnung_nummer()
	_merk.clear()


# ---------- Fragen ----------
static func lager() -> Array:
	return _frage("lager", _lager) if da() else []


## reicht_monate kommt hier aus dem Verlauf der naechsten zwoelf Monate. Er kennt Jahreszeit, Vertraege und Einkaufsmonate,
## die Zahl der Regeln teilt nur den Vorrat durch den Verbrauch.
static func _lager() -> Array:
	var l := Regeln.lager(Spiel.s)
	for x: Dictionary in l:
		var leer := int(Regeln.vorrat_verlauf(Spiel.s, x.roh, x.id).leer_im)
		x.reicht_monate = LANGE if leer < 0 else float(leer - int(Spiel.s.m))
		## Der Verlauf nennt den naechsten Monat, in dem es leer wird. Fehlt schon jetzt etwas, reicht es gar nicht.
		if (x.ziele as Array).any(func(z: Dictionary) -> bool: return float(_faktoren().get(z.id, 1.0)) < 0.95):
			x.reicht_monate = 0.0
	return l


static func _faktoren() -> Dictionary:
	return _frage("faktoren", func() -> Dictionary: return RegelnRohstoffe.kraftwerk_faktoren(Spiel.s))


static func eines(id: String) -> Dictionary:
	for l: Dictionary in lager():
		if l.id == id:
			return l
	return {}


## Woher ein Kraftwerk beliefert wird: {lager: [id], reicht_monate, faktor}. reicht_monate ist die Zeit, bis das Lager leer ist,
## mit allen anderen Kraftwerken, die daran haengen. faktor unter 1 heisst, dass Brennstoff fehlt.
static func versorgung(id: String) -> Dictionary:
	if not da():
		return {}
	var l := lager().filter(func(x: Dictionary) -> bool: return (x.ziele as Array).any(func(z: Dictionary) -> bool: return z.id == id))
	var f := _faktoren()
	var monate := 0.0
	for x: Dictionary in l:
		monate = maxf(monate, float(x.reicht_monate))
	return {lager = l.map(func(x: Dictionary) -> String: return x.id), reicht_monate = monate, faktor = float(f.get(id, 1.0))}


static func vorschau(k: String, p: Vector2) -> Dictionary:
	return Regeln.lager_vorschau(Spiel.s, k, p.x, p.y) if da() else {}


static func verlauf(roh: String, id: String = "") -> Dictionary:
	return _frage("k %s %s" % [roh, id], _verlauf.bind(roh, id)) if da() else {}


## Vor dem Bau des ersten Lagers steht 0 im Verlauf. Das ist eine Luecke, kein leeres Lager.
static func _verlauf(roh: String, id: String) -> Dictionary:
	var v: Dictionary = Regeln.vorrat_verlauf(Spiel.s, roh, id)
	var war: Array = Array(v.gewesen)
	for i in war.size():
		if float(war[i]) > 0.05:
			break
		war[i] = NAN
	var jetzt := 0.0
	for l: Dictionary in lager():
		if l.roh == roh and (id.is_empty() or l.id == id):
			jetzt += float(l.stand)
	war[-1] = jetzt
	v.gewesen = war
	return v


static func lieferanten(roh: String) -> Array:
	return _frage("l " + roh, func() -> Array: return Regeln.lieferanten(Spiel.s, roh)) if da() else []


## Was ein Jahr mit diesem Vertrag, zum Tagespreis und in einer Krise kostet
static func vertrag_vorschau(lieferant: String, roh: String, menge: float, jahre: int) -> Dictionary:
	return Regeln.vertrag_vorschau(Spiel.s, lieferant, roh, menge, jahre)


# ---------- Aendern, gibt den Grund, wenn es nicht geht ----------
static func setze(id: String, werte: Dictionary) -> String:
	var g := Regeln.setze_lager(Spiel.s, id, werte)
	if g.is_empty():
		## Bis die neue Rechnung da ist, schon einmal das Eingestellte zeigen.
		var l := eines(id)
		for k: String in werte:
			if k != "ziele":
				l[k] = werte[k]
				continue
			var alt: Array = l.ziele
			l.ziele = (werte.ziele as Array).map(func(z: String) -> Dictionary:
				for x: Dictionary in alt:
					if x.id == z:
						return x
				var a := Spiel.ort(id)
				var b := Spiel.ort(z)
				return {id = z, menge = 0.0, km = Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))})
	return _fertig(g)


static func schliesse_vertrag(lieferant: String, roh: String, menge: float, jahre: int, verlaengern: bool) -> String:
	return _fertig(Regeln.schliesse_liefervertrag(Spiel.s, lieferant, roh, menge, jahre, verlaengern), "vertrag")


static func setze_vertrag(id: String, werte: Dictionary) -> String:
	return _fertig(Regeln.setze_vertrag(Spiel.s, id, werte))


static func kuendige_vertrag(id: String) -> String:
	return _fertig(Regeln.kuendige_liefervertrag(Spiel.s, id))


static func _fertig(grund: String, klang: String = "") -> String:
	if grund.is_empty():
		Spiel.stand_geaendert(klang)
	return grund


# ---------- Nachschlagen ----------
## Brennstoff eines Kraftwerks, leer bei Wind, Sonne und Wasser
static func brennstoff(k: String) -> String:
	return str(RegelnRohstoffe.QUELLE_ZU_ROH.get(str(Spiel.arten.get(k, {}).get("src", "")), ""))


static func farbe(roh: String) -> Color:
	return Werte.QUELLE.get(ART[roh][0], Werte.LEISE) if ART.has(roh) else Werte.LEISE


static func ist_lager(k: String) -> bool:
	return k.begins_with("lager_")


## Eigene Kraftwerke, die diesen Brennstoff verbrennen
## Steht gerade ein Kraftwerk still oder gedrosselt, weil Brennstoff fehlt?
static func fehlt() -> bool:
	return da() and _faktoren().values().any(func(x: float) -> bool: return x < 0.95)


## Leistung, die der Reserve fehlt, weil es gerade weder genug Vorrat noch genug zu kaufen gibt
static func ungesichert() -> float:
	if not da():
		return 0.0
	return _frage("ungesichert", func() -> float:
		var f: Dictionary = RegelnRohstoffe.reserve_faktoren(Spiel.s)
		var mw := 0.0
		for r: String in ART:
			for id in werke(r):
				mw += Spiel.hoechstleistung(Spiel.ort(id)) * (1.0 - float(f.get(id, 1.0)))
		return mw)


## Trifft uns der Ausfall eines Lieferanten? Mit Vertrag direkt, ohne Lager, weil der Tagesmarkt dann weniger hergibt.
static func trifft_uns(lieferant: String, roh: String) -> bool:
	return (Spiel.s.get("liefervertraege", []) as Array).any(func(v: Dictionary) -> bool: return v.lieferant == lieferant) or werke(roh).any(func(id: String) -> bool: return (versorgung(id).get("lager", []) as Array).is_empty())


## Gaskraftwerke, die in einer Krise Vorrat brauchen. Das alte Dorfkraftwerk zaehlt nicht dazu.
static func gaswerke() -> bool:
	return da() and werke("gas").any(func(id: String) -> bool: return str(Spiel.ort(id).k) != "alt")


## Das kleine Lager fuer diesen Brennstoff
static func lagerart(roh: String) -> String:
	return "lager_g" if roh == "gas" else "lager_o" if roh == "oel" else "lager_k"


static func werke(roh: String) -> Array[String]:
	var l: Array[String] = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "g" and w.st in ["ok", "umbau"] and Spiel.meins(w) and brennstoff(w.k) == roh:
			l.append(id)
	return l


## Ziele koennen als Kennung oder als Eintrag mit id kommen.
static func id_von(x: Variant) -> String:
	return str(x.id) if x is Dictionary else str(x)


## „4 Monate“, wenn er zwoelf Monate reicht „über 1 Jahr“
static func reicht_text(monate: float) -> String:
	if monate >= LANGE:
		return Texte.t("vorrat.lange")
	return Texte.monate(int(monate)) if monate >= 1.0 else Texte.t("vorrat.kein_monat")


static func reicht_satz(monate: float) -> String:
	return Texte.t("vorrat.reicht_kaum") if monate < 1.0 else Texte.t("vorrat.reicht_noch", [reicht_text(monate)])


## Nie rot: Ist ein Lager leer, kauft das Kraftwerk direkt ein.
static func reicht_ton(monate: float) -> Color:
	return Werte.WARN if monate < KNAPP else Werte.GUT


static func leer(l: Dictionary) -> bool:
	return float(l.stand) < 0.01 * float(l.kap)


## Alle Brennstoffe, die im Spiel gerade eine Rolle spielen, der wichtigste zuerst
static func wichtig() -> Array[String]:
	var l: Array[String] = []
	for r: String in ART:
		if not werke(r).is_empty() or lager().any(func(x: Dictionary) -> bool: return x.roh == r) or not foerderung(r).is_empty():
			l.append(r)
	l.sort_custom(func(a: String, b: String) -> bool: return werke(a).size() > werke(b).size())
	return l


## Eigene Anlagen, die diesen Brennstoff foerdern
static func foerderung(roh: String) -> Array[String]:
	var l: Array[String] = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var t := Spiel.art(w)
		if t.t == "r" and t.has("foerd") and w.st == "ok" and str(w.get("roh", t.get("roh", ""))) == roh:
			l.append(id)
	return l


## Vorrat der letzten und naechsten zwoelf Monate mit den Strichen fuer heute und „reicht bis“
static func stapel_bild(roh: String, id: String = "", hoch: float = 236.0) -> Graph:
	var v := verlauf(roh, id)
	var g := Graph.neu(hoch)
	var war: Array = v.gewesen
	var wird: Array = v.voraus
	var n := war.size()
	var leer: Array = []
	leer.resize(maxi(0, n - 1))
	leer.fill(NAN)
	g.reihen = [{name = Texte.t("vorrat.bisher"), werte = war, ton = farbe(roh), art = "flaeche"}, {name = Texte.t("vorrat.voraus"), werte = leer + war.slice(-1) + wird, ton = farbe(roh), art = "linie", strich = true}]
	g.mindestens = float(v.kap)
	var m0 := int(Spiel.s.m) - n + 1
	g.x_text = func(i: int) -> String: return Texte.monat(posmod(m0 + i, 12)).left(3) if (i - n + 1) % 3 == 0 else ""
	g.x_lang = func(i: int) -> String: return Texte.monat(posmod(m0 + i, 12))
	g.y_text = func(x: float) -> String: return Texte.punkte(x)
	g.marken = [{stelle = float(n - 1), text = Texte.t("vorrat.heute"), ton = Werte.LEISE}]
	var ende := int(v.get("leer_im", -1))
	## Bei leerem Lager gibt es nichts, was bis dahin reicht.
	if ende >= 0 and ende - m0 < n + wird.size() and n > 0 and float(v.gewesen[-1]) > 0.02 * float(v.kap):
		g.marken.append({stelle = float(ende - m0 + 1), text = Texte.t("vorrat.reicht_bis", [Texte.monat(ende % 12)]), ton = Werte.WARN if ende - int(Spiel.s.m) > 2 else Werte.ROT})
	return g
