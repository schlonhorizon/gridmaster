# Rohstoff-Schnittstelle (Abschnitt 7 sofort bereit, volle Foerderung/Lager/Handel in Abschnitt 4).
# Alle Namen und Felder gemaess docs/auftraege/runde3-absprache.md.
class_name RegelnRohstoffe
extends RefCounted

const LISTE: Array[String] = ["braunkohle", "steinkohle", "gas", "oel"]
const REGELN: Array[String] = ["nichts", "ueberschuss", "alles"]


static func standard_regel(s: Dictionary, rohstoff: String) -> String:
	var regeln: Dictionary = s.get("roh_regel", {})
	var r: String = String(regeln.get(rohstoff, "ueberschuss"))
	return r if REGELN.has(r) else "ueberschuss"


static func setze_rohstoffhandel(s: Dictionary, rohstoff: String, regel: String) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	if not LISTE.has(rohstoff) or not REGELN.has(regel):
		return false
	if not s.has("roh_regel") or not (s["roh_regel"] is Dictionary):
		s["roh_regel"] = {}
	(s["roh_regel"] as Dictionary)[rohstoff] = regel
	return true


static func einkaufspreis(s: Dictionary, rohstoff: String) -> float:
	var px: Dictionary = s.get("px", {"gas": 98, "kohle": 68})
	match rohstoff:
		"braunkohle":
			return 46.0
		"steinkohle":
			var vt: Dictionary = s.get("vt", {})
			return float(vt["kohle"]["p"]) if vt.has("kohle") else float(px.get("kohle", 68))
		"gas":
			var vt: Dictionary = s.get("vt", {})
			return float(vt["gas"]["p"]) if vt.has("gas") else float(px.get("gas", 98))
		"oel":
			return float(px.get("oel", 132))
		_:
			return 0.0


static func verkaufspreis(s: Dictionary, rohstoff: String, mit_hafen: bool = false) -> float:
	var basis: float = einkaufspreis(s, rohstoff)
	# Verkaufspreis liegt immer strikt unter Einkaufspreis (kein gewinnbringendes Kaufen & sofort Verkaufen).
	var abschlag: float = 0.84 if (mit_hafen and rohstoff == "steinkohle") else 0.72
	return RegelnLand.runde_stellen(basis * abschlag, 1)


static func uebersicht(s: Dictionary, d_tag: Dictionary = {}) -> Dictionary:
	var d: Dictionary = d_tag if not d_tag.is_empty() else RegelnNetz.heute(s)
	var vorraete: Dictionary = s.get("vorrat", {})
	var letzter_roh: Dictionary = {}
	var hist: Array = s.get("hist", [])
	if not hist.is_empty():
		var h_last: Dictionary = hist[hist.size() - 1]
		if h_last.has("rohstoffe") and h_last["rohstoffe"] is Dictionary:
			letzter_roh = h_last["rohstoffe"]

	# Verbrauch aus aktuellem Tageslauf ableiten (MWh/Monat)
	var quelle_zu_roh: Dictionary = {
		"braun": "braunkohle",
		"kohle": "steinkohle",
		"gas": "gas",
		"oel": "oel",
	}
	var verbrauch_map: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	for qk: String in quelle_zu_roh:
		if d.has(qk):
			var sum_h: float = 0.0
			for v: float in d[qk]:
				sum_h += v
			verbrauch_map[quelle_zu_roh[qk]] = sum_h * 30.0

	var erg: Dictionary = {}
	for r: String in LISTE:
		var vorr: float = float(vorraete.get(r, 0.0))
		var verb: float = float(verbrauch_map.get(r, 0.0))
		var alt: Dictionary = letzter_roh.get(r, {}) if letzter_roh.has(r) else {}
		var foerd: float = float(alt.get("foerderung", 0.0))
		var eink: float = float(alt.get("einkauf", maxf(0.0, verb - foerd)))
		var verk: float = float(alt.get("verkauf", 0.0))
		var reicht: float = (vorr / verb) if verb > 1e-6 else (99.0 if vorr > 0.0 else 0.0)
		erg[r] = {
			"foerderung": RegelnLand.runde_stellen(foerd, 1),
			"verbrauch": RegelnLand.runde_stellen(verb, 1),
			"vorrat": RegelnLand.runde_stellen(vorr, 1),
			"reicht_monate": RegelnLand.runde_stellen(reicht, 1),
			"preis": RegelnLand.runde_stellen(einkaufspreis(s, r), 1),
			"einkauf": RegelnLand.runde_stellen(eink, 1),
			"verkauf": RegelnLand.runde_stellen(verk, 1),
			"verkaufspreis": verkaufspreis(s, r, false),
			"regel": standard_regel(s, r),
		}
	return erg
