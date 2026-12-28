# Oeffentliche Schnittstelle der Spielregeln gemaess docs/SCHNITTSTELLEN.md.
# Nur statische Funktionen, keine Nodes, keine Grafik.
class_name Regeln
extends RefCounted


static func lade_karte(id: String) -> void:
	RegelnLand.lade_karte(id)


static func karte() -> Dictionary:
	return RegelnLand.karte()


static func neues_spiel(seed_wert: int = 1, regelwerk: int = 1, schwierigkeit: String = "normal") -> Dictionary:
	return RegelnAblauf.neues_spiel(seed_wert, regelwerk, schwierigkeit)


static func monat_weiter(s: Dictionary) -> Array:
	return RegelnAblauf.monat_weiter(s)


static func heute(s: Dictionary) -> Dictionary:
	return RegelnNetz.heute(s)


static func ausblick(s: Dictionary) -> Dictionary:
	return RegelnNetz.ausblick(s)


static func kritisch(s: Dictionary, nur: Array = []) -> Dictionary:
	return RegelnNetz.kritisch(s, nur)


static func ergebnis(s: Dictionary, d: Dictionary) -> float:
	return RegelnNetz.ergebnis(s, d)


static func hoehe(x: float, z: float) -> float:
	return RegelnLand.hoehe(x, z)


static func feld_bei(x: float, z: float) -> Variant:
	return RegelnLand.feld_bei(x, z)


static func fluss_abstand(x: float, z: float) -> float:
	return RegelnLand.fluss_abstand(x, z)


static func gelaende(x: float, z: float) -> Dictionary:
	return RegelnLand.gelaende(x, z)


static func wind(x: float, z: float) -> float:
	return RegelnLand.wind(x, z)


static func sonne(x: float, z: float) -> float:
	return RegelnLand.sonne(x, z)


static func einrasten(x: float, z: float) -> Array:
	return RegelnLand.einrasten(x, z)


static func vorkommen(x: float, z: float) -> Dictionary:
	return RegelnLand.vorkommen(x, z)


static func umwelt(s: Dictionary) -> Dictionary:
	return RegelnUmwelt.berechne(s)


static func szenarien() -> Array:
	return RegelnUmwelt.szenarien()


static func baufirmen(s: Dictionary) -> Array:
	return RegelnBaufirmen.angebote(s)


static func schliesse_bauvertrag(s: Dictionary, id: String) -> bool:
	return RegelnBaufirmen.schliesse_bauvertrag(s, id)


static func kuendige_bauvertrag(s: Dictionary) -> bool:
	return RegelnBaufirmen.kuendige_bauvertrag(s)


# --- Runde 4: Geldlage, GuV, Vermoegen, Auftraege, Oekostrom, Abzweige, Projektkredit, Spannweite ---

static func geld_lage(s: Dictionary) -> Dictionary:
	return RegelnFinanzlage.geld_lage(s)


static func guv(s: Dictionary, monate: int = 1) -> Dictionary:
	return RegelnFinanzlage.guv(s, monate)


static func vermoegen(s: Dictionary) -> Dictionary:
	return RegelnFinanzlage.vermoegen(s)


static func auftraege(s: Dictionary) -> Array[Dictionary]:
	return RegelnAuftraege.auftraege(s)


static func nimm_an(s: Dictionary, id: String) -> bool:
	return RegelnAuftraege.nimm_an(s, id)


static func lehne_ab(s: Dictionary, id: String) -> bool:
	return RegelnAuftraege.lehne_ab(s, id)


static func setze_tarif(s: Dictionary, ort_id: String, tarif: String) -> bool:
	return RegelnOekostrom.setze_tarif(s, ort_id, tarif)


static func gruenstrom(s: Dictionary) -> Dictionary:
	return RegelnOekostrom.berechne(s)


static func plane_abzweig(s: Dictionary, leitung_id: int, x: float, z: float, nach: String) -> Dictionary:
	return RegelnAbzweig.plane_abzweig(s, leitung_id, x, z, nach)


static func baue_abzweig(s: Dictionary, leitung_id: int, x: float, z: float, nach: String) -> Dictionary:
	return RegelnAbzweig.baue_abzweig(s, leitung_id, x, z, nach)


static func darf_umwandeln(s: Dictionary, ort_id: String, ziel: String) -> String:
	return RegelnAbzweig.darf_umwandeln(s, ort_id, ziel)


static func wandle_um(s: Dictionary, ort_id: String, ziel: String) -> bool:
	return RegelnAbzweig.wandle_um(s, ort_id, ziel)


static func netzanschluss(s: Dictionary) -> Dictionary:
	return RegelnHandel.netzanschluss(s)


static func importvertraege(s: Dictionary) -> Array[Dictionary]:
	return RegelnHandel.importvertraege(s)


static func schliesse_importvertrag(s: Dictionary, id: String) -> bool:
	return RegelnHandel.schliesse_importvertrag(s, id)


static func setze_abregelung(s: Dictionary, ort_id: String, rang: String) -> bool:
	return RegelnHandel.setze_abregelung(s, ort_id, rang)


static func netze(s: Dictionary) -> Array[Dictionary]:
	return RegelnStromdaten.netze(s)


static func strom_jetzt(s: Dictionary, h: float, netz_id: int = -1) -> Dictionary:
	return RegelnStromdaten.strom_jetzt(s, h, netz_id)


static func typtage(s: Dictionary, mit: Dictionary = {}, netz_id: int = -1) -> Dictionary:
	return RegelnStromdaten.typtage(s, mit, netz_id)


static func reserve(s: Dictionary, mit: Dictionary = {}, netz_id: int = -1) -> Dictionary:
	return RegelnStromdaten.reserve(s, mit, netz_id)


static func anschlussvorschau(s: Dictionary, ort_id: String, netz_id: int = -1) -> Dictionary:
	return RegelnStromdaten.anschlussvorschau(s, ort_id, netz_id)


static func aussenhandel(s: Dictionary, netz_id: int = -1) -> Array[Dictionary]:
	return RegelnStromdaten.aussenhandel(s, netz_id)


static func ortsdaten(s: Dictionary, ort_id: String, h: float = 12.0) -> Dictionary:
	return RegelnStromdaten.ortsdaten(s, ort_id, h)


static func firmenkosten_netto(s: Dictionary, d: Dictionary) -> float:
	return RegelnR2.firmenkosten_netto(s, d)


static func notfall_pruefen(s: Dictionary) -> Variant:
	return RegelnNotfall.pruefe(s)


static func notfall_optionen(s: Dictionary) -> Dictionary:
	return RegelnNotfall.optionen(s)


static func notfall_entscheide(s: Dictionary, wahl: String, orte: Array = []) -> bool:
	return RegelnNotfall.entscheide(s, wahl, orte)


static func ereignisinfo(s: Dictionary, id: String) -> Dictionary:
	return RegelnNotfall.ereignisinfo(s, id)


static func setze_vorsorge(s: Dictionary, werte: Dictionary) -> Dictionary:
	return RegelnNotfall.setze_vorsorge(s, werte)


static func mangel(s: Dictionary) -> Array:
	return RegelnNotfall.mangel(s)


static func darf_abschaltvertrag(s: Dictionary, ort_id: String) -> String:
	return RegelnNotfall.darf_abschaltvertrag(s, ort_id)


static func abschaltvertrag(s: Dictionary, ort_id: String, an: bool) -> bool:
	return RegelnNotfall.abschaltvertrag(s, ort_id, an)


static func spannweite(s: Dictionary) -> Dictionary:
	return RegelnBilanz.spannweite(s)


static func projektangebot(s: Dictionary, k: String, x: float, z: float) -> Dictionary:
	return RegelnFinanz.projektangebot(s, k, x, z)


static func darf_bauen(s: Dictionary, k: String, x: float, z: float, fuer: String = "") -> String:
	return RegelnBauen.darf_bauen(s, k, x, z, fuer)


static func baue(s: Dictionary, k: String, x: float, z: float, opt: Dictionary = {}) -> Dictionary:
	return RegelnBauen.baue(s, k, x, z, opt)


static func plane_leitung(s: Dictionary, a: String, b: String, wunsch: int = -1, opt: Dictionary = {}) -> Dictionary:
	return RegelnBauen.plane_leitung(s, a, b, wunsch, opt)


static func darf_leitung(s: Dictionary, a: String, b: String, wunsch: int = -1, opt: Dictionary = {}) -> String:
	return RegelnBauen.darf_leitung(s, a, b, wunsch, opt)


static func baue_leitung(s: Dictionary, a: String, b: String, wunsch: int = -1, opt: Dictionary = {}) -> Dictionary:
	return RegelnBauen.baue_leitung(s, a, b, wunsch, opt)


static func zweites_system(s: Dictionary, l: Dictionary) -> String:
	return RegelnNetzwerk.zweites_system(s, l)


static func entlastung(s: Dictionary, l: Dictionary) -> Array:
	return RegelnNetzwerk.entlastung(s, l)


static func netzansicht(s: Dictionary, art: String) -> Dictionary:
	return RegelnNetzwerk.netzansicht(s, art)


static func plan_vorschau(s: Dictionary) -> Dictionary:
	return RegelnNetzwerk.plan_vorschau(s)


static func plan_starte(s: Dictionary) -> String:
	return RegelnNetzwerk.plan_starte(s)


static func plan_verwirf(s: Dictionary) -> void:
	RegelnNetzwerk.plan_verwirf(s)


static func darf_tarif(s: Dictionary, ort_id: String, tarif: String) -> String:
	return RegelnOekostrom.darf_tarif(s, ort_id, tarif)


static func setze_gruppen(s: Dictionary, liste: Array) -> Array:
	return RegelnStromdaten.setze_gruppen(s, liste)


static func gruppenbild(s: Dictionary, ids: Array, tag: String = "wib") -> Dictionary:
	return RegelnStromdaten.gruppenbild(s, ids, tag)


static func darf_reparieren(s: Dictionary, l: Dictionary) -> String:
	return RegelnBauen.darf_reparieren(s, l)


static func repariere(s: Dictionary, l: Dictionary) -> bool:
	return RegelnBauen.repariere(s, l)


static func nimm_zurueck(s: Dictionary, p: Dictionary) -> bool:
	return RegelnBauen.nimm_zurueck(s, p)


static func reisse_ab(s: Dictionary, o: Dictionary, behalten: bool = false) -> void:
	RegelnBauen.reisse_ab(s, o, behalten)


static func abriss_vorschau(s: Dictionary, ort_id: String, behalten: bool = false) -> Dictionary:
	return RegelnBauen.abriss_vorschau(s, ort_id, behalten)


static func plane_umhaengen(s: Dictionary, leitung_id: int, von_ort: String, zu_ort: String) -> Dictionary:
	return RegelnBauen.plane_umhaengen(s, leitung_id, von_ort, zu_ort)


static func haenge_um(s: Dictionary, leitung_id: int, von_ort: String, zu_ort: String) -> String:
	return RegelnBauen.haenge_um(s, leitung_id, von_ort, zu_ort)


static func darf_feld(s: Dictionary, f: String) -> String:
	return RegelnBauen.darf_feld(s, f)


static func kaufe_feld(s: Dictionary, f: String) -> bool:
	return RegelnBauen.kaufe_feld(s, f)


static func antworte(s: Dictionary, id: String, platz: int) -> Dictionary:
	return RegelnBauen.antworte(s, id, platz)


static func darf_lernen(s: Dictionary, k: String) -> String:
	return RegelnBauen.darf_lernen(s, k)


static func lerne(s: Dictionary, k: String) -> bool:
	return RegelnBauen.lerne(s, k)


static func kredit(s: Dictionary) -> bool:
	return RegelnBauen.kredit(s)


static func vertrag(s: Dictionary, k: String) -> bool:
	return RegelnBauen.vertrag(s, k)


static func sturm(s: Dictionary, h: float) -> Array:
	return RegelnAblauf.sturm(s, h)


static func arten() -> Dictionary:
	return RegelnDaten.ARTEN


static func spannungen(s: Dictionary = {}) -> Array:
	return RegelnDaten.spannungen_fuer(s)


static func wasserstellen(s: Dictionary) -> Array:
	return RegelnBauen.wasserstellen(s)


static func parkzellen(s: Dictionary, k: String, x: float, z: float, umkreis: float) -> Array:
	return RegelnParks.parkzellen(s, k, x, z, umkreis)


static func park_vorschau(s: Dictionary, k: String, ids: Array) -> Dictionary:
	return RegelnParks.park_vorschau(s, k, ids)


static func lege_park_an(s: Dictionary, k: String, ids: Array) -> Dictionary:
	return RegelnParks.lege_park_an(s, k, ids)


static func erweitere_park(s: Dictionary, ort_id: String, ids: Array) -> String:
	return RegelnParks.erweitere_park(s, ort_id, ids)


static func baue_anlagen(s: Dictionary, ort_id: String, anzahl: int) -> String:
	return RegelnParks.baue_anlagen(s, ort_id, anzahl)


static func firma(s: Dictionary = {}) -> Dictionary:
	if not s.is_empty() and RegelnR2.ist_r2(s):
		return RegelnEntwicklung.gruppiert()
	return RegelnDaten.FIRMA


static func entwicklung() -> Array:
	return RegelnEntwicklung.BAUM


static func meilensteine(s: Dictionary = {}) -> Array:
	if not s.is_empty() and RegelnR2.ist_r2(s):
		return RegelnEntwicklung.meilensteine_fuer_karte(RegelnLand.feld_ids().size())
	return RegelnDaten.MEILENSTEINE


static func bautrupps(s: Dictionary) -> int:
	return RegelnDaten.bautrupps(s)


static func spitze(o: Dictionary) -> float:
	return RegelnDaten.spitze(o)


static func kosten_je_mwh(s: Dictionary, o: Dictionary) -> float:
	return RegelnDaten.kosten_je_mwh(s, o)


static func bilanz(s: Dictionary, h: float = 12.0, mit_netz: bool = true) -> Dictionary:
	return RegelnBilanz.bilanz(s, h, mit_netz)


static func vorschau(s: Dictionary, aktion: Dictionary, h: float = 12.0) -> Dictionary:
	return RegelnBilanz.vorschau(s, aktion, h)


# --- Regelwerk 2 ---

static func bauarten(s: Dictionary) -> Array[String]:
	return RegelnR2.bauarten(s)


static func groessen_fuer(basis: String) -> Array[String]:
	return RegelnR2.groessen_fuer(basis)


static func ausbaukosten(s: Dictionary, o: Dictionary) -> float:
	return RegelnR2.ausbaukosten(s, o)


static func darf_ausbauen(s: Dictionary, o: Dictionary) -> String:
	return RegelnR2.darf_ausbauen(s, o)


static func baue_aus(s: Dictionary, o: Dictionary) -> bool:
	return RegelnR2.baue_aus(s, o)


static func co2_preis(s: Dictionary) -> float:
	return RegelnR2.co2_preis(s)


static func baukosten_fuer(s: Dictionary, k: String) -> float:
	return RegelnR2.baukosten_fuer(s, k)


static func zustand(s: Dictionary, o: Dictionary) -> Dictionary:
	return RegelnR2.zustand(s, o)


static func modernisierungskosten(s: Dictionary, o: Dictionary) -> float:
	return RegelnR2.modernisierungskosten(s, o)


static func darf_modernisieren(s: Dictionary, o: Dictionary) -> String:
	return RegelnR2.darf_modernisieren(s, o)


static func modernisiere(s: Dictionary, o: Dictionary) -> bool:
	return RegelnR2.modernisiere(s, o)


static func altern(s: Dictionary) -> Array:
	return RegelnR2.altern(s)


static func plane_modernisierung(s: Dictionary, ort_id: String, monat: int) -> String:
	return RegelnR2.plane_modernisierung(s, ort_id, monat)


static func finanzierungsarten() -> Array:
	return RegelnFinanz.ARTEN


static func bonitaet(s: Dictionary) -> Dictionary:
	return RegelnFinanz.bonitaet(s)


static func kredit_angebot(s: Dictionary, art: String, ziel_id: String = "") -> Dictionary:
	return RegelnFinanz.angebot(s, art, ziel_id)


static func darf_kredit(s: Dictionary, art: String, ziel_id: String = "") -> String:
	return RegelnFinanz.darf_kredit(s, art, ziel_id)


static func kredit_aufnehmen(s: Dictionary, art: String, ziel_id: String = "") -> bool:
	return RegelnFinanz.kredit_aufnehmen(s, art, ziel_id)


static func darf_sondertilgung(s: Dictionary, idx: int, betrag: float = -1.0) -> String:
	return RegelnFinanz.darf_sondertilgung(s, idx, betrag)


static func sondertilgung(s: Dictionary, idx: int, betrag: float = -1.0) -> bool:
	return RegelnFinanz.sondertilgung(s, idx, betrag)


static func ertrag(s: Dictionary, o: Dictionary, d: Dictionary = {}) -> Dictionary:
	return RegelnR2.ertrag(s, o, d)


static func sturm_vorlauf(s: Dictionary) -> Dictionary:
	return RegelnR2.sturm_vorlauf(s)


static func gefaehrdet(s: Dictionary) -> Array:
	return RegelnR2.gefaehrdet(s)


static func verstaerken_kosten(s: Dictionary, l: Dictionary) -> float:
	return RegelnR2.verstaerken_kosten(s, l)


static func darf_verstaerken(s: Dictionary, l: Dictionary) -> String:
	return RegelnR2.darf_verstaerken(s, l)


static func verstaerke_leitung(s: Dictionary, l: Dictionary) -> bool:
	return RegelnR2.verstaerke_leitung(s, l)


static func sturm_bereitschaft(s: Dictionary, anzahl: int) -> bool:
	return RegelnR2.sturm_bereitschaft(s, anzahl)


# --- Eigene Ideen (ueber spiel/daten/ideen.json einzeln abschaltbar) ---

static func idee_aktiv(name: String) -> bool:
	return RegelnIdeen.aktiv(name)


static func wetterbericht(s: Dictionary) -> Array:
	return RegelnIdeen.wetterbericht(s)


static func grosskunden_angebote(s: Dictionary) -> Array:
	return RegelnIdeen.grosskunden_angebote(s)


static func darf_grosskunden_vertrag(s: Dictionary, id: String) -> String:
	return RegelnIdeen.darf_grosskunden_vertrag(s, id)


static func schliesse_grosskunden_vertrag(s: Dictionary, id: String) -> bool:
	return RegelnIdeen.schliesse_grosskunden_vertrag(s, id)


static func buergermeister_wunsch(s: Dictionary) -> Dictionary:
	return RegelnIdeen.buergermeister_wunsch(s)


# --- Runde 3: Anzeige-Daten, Rohstoffe, Umwelt, Baufirmen ---

static func lage_jetzt(s: Dictionary, h: float) -> Dictionary:
	return RegelnBilanz.lage_jetzt(s, h)


static func lage_schlimmste(s: Dictionary) -> Dictionary:
	return RegelnBilanz.lage_schlimmste(s)


static func stromhandel(s: Dictionary) -> Dictionary:
	return RegelnBilanz.stromhandel(s)


static func rohstoffe(s: Dictionary) -> Dictionary:
	return RegelnRohstoffe.uebersicht(s)


static func setze_rohstoffhandel(s: Dictionary, rohstoff: String, regel: String) -> bool:
	return RegelnRohstoffe.setze_rohstoffhandel(s, rohstoff, regel)


# --- Runde 7: Brennstoff und Lager ---

static func lager(s: Dictionary) -> Array:
	return RegelnRohstoffe.lager(s)


static func setze_lager(s: Dictionary, id: String, werte: Dictionary) -> String:
	return RegelnRohstoffe.setze_lager(s, id, werte)


static func lager_vorschau(s: Dictionary, k: String, x: float, z: float) -> Dictionary:
	return RegelnRohstoffe.lager_vorschau(s, k, x, z)


static func versorgung(s: Dictionary, kraftwerk_id: String) -> Dictionary:
	return RegelnRohstoffe.versorgung(s, kraftwerk_id)


static func vorrat_verlauf(s: Dictionary, roh: String, id: String = "") -> Dictionary:
	return RegelnRohstoffe.vorrat_verlauf(s, roh, id)


static func lieferanten(s: Dictionary, roh: String) -> Array:
	return RegelnRohstoffe.lieferanten(s, roh)


static func schliesse_liefervertrag(s: Dictionary, lieferant: String, roh: String, menge: float, jahre: int = 1, verlaengern: bool = true) -> String:
	return RegelnRohstoffe.schliesse_liefervertrag(s, lieferant, roh, menge, jahre, verlaengern)


static func kuendige_liefervertrag(s: Dictionary, id: String) -> String:
	return RegelnRohstoffe.kuendige_liefervertrag(s, id)


# --- Runde 9: Schaden, Krisenreserve, Liefervertraege & Kohlehafen ---

static func schaden(s: Dictionary, netz_id: int = -1) -> Dictionary:
	return RegelnStromdaten.schaden(s, netz_id)


static func krisenreserve(s: Dictionary, netz_id: int = -1) -> Dictionary:
	return RegelnStromdaten.krisenreserve(s, netz_id)


static func setze_vertrag(s: Dictionary, id: String, werte: Dictionary) -> String:
	return RegelnRohstoffe.setze_vertrag(s, id, werte)


static func vertrag_vorschau(s: Dictionary, lieferant: String, roh: String, menge: float, jahre: int = 1) -> Dictionary:
	return RegelnRohstoffe.vertrag_vorschau(s, lieferant, roh, menge, jahre)


static func kuendigungskosten(s: Dictionary, id: String) -> float:
	return RegelnRohstoffe.kuendigungskosten(s, id)


static func kohlehafen_platz(x: float, z: float, radius: float = 16.0) -> Dictionary:
	return RegelnLand.kohlehafen_platz(x, z, radius)


# --- Runde 7: Lokales Spielprotokoll (abschaltbar ueber ideen.json -> spielprotokoll) ---

static func protokoll_starte(karte: String, schwierigkeit: String, einfuehrung: bool, version: String = "0.8") -> String:
	return RegelnProtokoll.starte_partie(karte, schwierigkeit, einfuehrung, version)


static func protokoll_fortsetzen(dateiname: String, karte: String, schwierigkeit: String, einfuehrung: bool, version: String = "0.8") -> String:
	return RegelnProtokoll.fortsetzen_oder_starte(dateiname, karte, schwierigkeit, einfuehrung, version)


static func protokoll_begleiter(art: String, id: String, monat: int, dauer_offen_sek: float = 0.0) -> void:
	RegelnProtokoll.notiere_begleiter(art, id, monat, dauer_offen_sek)


static func protokoll_fehler(bereich: String, meldung: String, monat: int = -1) -> void:
	RegelnProtokoll.notiere_fehler(bereich, meldung, monat)


static func protokoll_speichere() -> String:
	return RegelnProtokoll.speichere()


static func protokoll_oeffne() -> bool:
	return RegelnProtokoll.oeffne_protokoll()


static func protokoll_daten() -> Dictionary:
	return RegelnProtokoll.daten()
