class_name Begleiterworte
extends RefCounted
## Setzt die Zahlen in die Texte aus begleiter.json ein. Ein neuer Platzhalter {name} ist hier eine neue Funktion w_name.

var lage: Begleiterlage
## Eintrag, zu dem der Text gehoert
var _e: Dictionary = {}
var _gefragt := ""


func setze(t: String, e: Dictionary) -> String:
	_e = e
	var w := {begleiter = Begleiterdatei.hole().name}
	for x in Begleiterdatei.worte(t):
		if has_method("w_" + x):
			w[x] = call("w_" + x)
	return t.format(w)


func _hat(b: String) -> bool:
	return Begleiterdatei.anlaesse(_e).any(func(x: String) -> bool: return x.begins_with(b))


static func eigenes_werk() -> String:
	if Spiel.s.sites.has("akw"):
		return "akw"
	for id: String in Spiel.s.sites:
		if Spiel.meins(Spiel.ort(id)) and Spiel.art(Spiel.ort(id)).t == "g":
			return id
	return ""


static func kosten(id: String) -> float:
	return float((Spiel.R.ortsdaten(Spiel.s, id).get("kosten_mwh", {}) as Dictionary).get("summe", 0.0)) if id else 0.0


static func preis(id: String) -> float:
	return float(Spiel.R.ortsdaten(Spiel.s, id).get("preis", 0.0)) if Spiel.s.sites.has(id) else 0.0


## Wird gerade importiert, gilt der Preis dieser Stunde. Er steht auch oben in der Leiste.
static func importpreis() -> float:
	var j := Spiel.strom_jetzt()
	if float(j.import) > 0.05:
		return float(j.preis_import)
	return Strombild.summe(Spiel.strom.preise.import) / 24.0


static func parkvergleich(parks: Array) -> Dictionary:
	return Strombild.vergleich(Spiel.s, parks)


func w_einwohner() -> String:
	return Texte.punkte(float(Spiel.R.ortsdaten(Spiel.s, "alt").get("groesse", 0.0)))


func w_preis() -> String:
	return str(roundi(preis("alt") if not _hat("ereignis:export") else Strombild.kundenpreis(Spiel.s)))


func w_kosten() -> String:
	return str(roundi(kosten(eigenes_werk())))


func w_import() -> String:
	return str(roundi(importpreis()))


func w_export() -> String:
	return str(roundi(Strombild.summe(Spiel.strom.preise.export) / 24.0))


func w_spitze() -> String:
	return Texte.mw(float(Spiel.R.ortsdaten(Spiel.s, "alt").spitze))


func w_uhrzeit() -> String:
	return Texte.t("ort.uhr_wort", [int(Spiel.R.ortsdaten(Spiel.s, "alt").spitze_stunde)])


func w_hoechst() -> String:
	return Texte.mw(float(Spiel.strom.reserve.eigen))


func w_vorher() -> String:
	return str(roundi(parkvergleich(lage.parks()).vorher.kosten))


func w_nachher() -> String:
	return str(roundi(parkvergleich(lage.parks()).nachher.kosten))


func w_belegt() -> String:
	return Texte.zahl(Spiel.spitze_linie(lage.vollste()))


func w_platz() -> String:
	return Texte.mw_rund(Spiel.kapazitaet(lage.vollste()))


func w_reserve() -> String:
	var r := Spiel.reserve()
	return ("−" if r < -0.05 else "") + Texte.mw(absf(r))


## Windraeder, die gerade eingestellt sind, oder umgestuerzte Leitungen
func w_anzahl() -> String:
	if _hat("ereignis:sturmschaden"):
		var n := lage.umgestuerzt().size()
		return Texte.t("begleiter.leitung_1" if n == 1 else "begleiter.leitung_n", [n])
	return str(maxi(1, lage.ui.park.anzahl))


func w_monate() -> String:
	return str(int(lage.z_mangel()))


func w_ort() -> String:
	return Spiel.ort(str(lage.mangel().get("ort", ""))).get("n", "")


func w_name() -> String:
	if _hat("ereignis:anfrage"):
		## Wer schon entschieden hat, liest trotzdem noch, um wen es ging.
		var n: String = lage.anfrage().get("name", "")
		if n:
			_gefragt = n
		return _gefragt
	if _hat("ereignis:alter"):
		return Spiel.ort(lage.altes()).get("n", "")
	if _hat("ereignis:lieferausfall"):
		return str(lage.gemeldet("lieferausfall").get("n", lage.gemeldet("lieferausfall").get("lieferant", "")))
	if _hat("moeglich:abschaltvertrag"):
		return Spiel.ort(lage.abschaltbar()).get("n", "")
	return ""


func w_lager() -> String:
	return str(lage.knappes_lager().get("name", ""))


func w_fuellstand() -> String:
	return Texte.t("auftrag.prozent", [roundi(float(lage.knappes_lager().get("anteil", 0.0)) * 100.0)])


func w_monat_leer() -> String:
	return Texte.monat(int(lage.knappes_lager().get("leer_im", int(Spiel.s.m))))


func w_stunden() -> String:
	var t: Dictionary = Spiel.arten.bat
	return str(roundi(float(t.mwh) / float(t.mw)))


func w_wirkung() -> String:
	return Texte.geld(absf(float(Spiel.R.ereignisinfo(Spiel.s, "krise").get("wirkung_monat", 0.0))))
