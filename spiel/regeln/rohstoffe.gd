# Rohstoffe (Abschnitt 4): Foerderung, Lager, Transportkosten, Rohstoffhandel & Kohlehafen.
# Reihenfolge: eigene Foerderung -> Vorrat -> Einkauf; Ueberschuss nach Regel verkaufen.
# Verkaufspreis liegt immer strikt unter effektivem Einkaufspreis (kein Arbitrage-Gewinn).
class_name RegelnRohstoffe
extends RefCounted

const LISTE: Array[String] = ["braunkohle", "steinkohle", "gas", "oel"]
const REGELN: Array[String] = ["nichts", "ueberschuss", "alles"]
const QUELLE_ZU_ROH: Dictionary = {
	"braun": "braunkohle",
	"kohle": "steinkohle",
	"gas": "gas",
	"oel": "oel",
}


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


static func hafen_kapazitaet(s: Dictionary) -> float:
	var kap: float = 0.0
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) == "ok" and String(o["k"]) == "kohlehafen":
			kap += float(RegelnDaten.ARTEN["kohlehafen"]["kap"])
	return kap


static func lager_kapazitaet(s: Dictionary, rohstoff: String) -> float:
	var ziel_k: String = "lager_k" if (rohstoff == "braunkohle" or rohstoff == "steinkohle") else "lager_g"
	var kap: float = 0.0
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) == "ok" and String(o["k"]) == ziel_k:
			kap += float(RegelnDaten.ARTEN[ziel_k]["kap"])
	return kap


static func marktpreis(s: Dictionary, rohstoff: String) -> float:
	var px: Dictionary = s.get("px", {"gas": 98, "kohle": 68})
	match rohstoff:
		"braunkohle":
			return 46.0
		"steinkohle":
			return float(px.get("kohle", 68))
		"gas":
			return float(px.get("gas", 98))
		"oel":
			return float(px.get("oel", 132))
		_:
			return 0.0


static func einkaufspreis(s: Dictionary, rohstoff: String, mit_hafen: bool = false) -> float:
	var vt: Dictionary = s.get("vt", {})
	var basis: float = marktpreis(s, rohstoff)
	if rohstoff == "steinkohle" and vt.has("kohle"):
		basis = float(vt["kohle"]["p"])
	elif rohstoff == "gas" and vt.has("gas"):
		basis = float(vt["gas"]["p"])
	if mit_hafen and rohstoff == "steinkohle":
		basis *= 0.85
	return RegelnLand.runde_stellen(basis, 1)


static func verkaufspreis(s: Dictionary, rohstoff: String, mit_hafen: bool = false) -> float:
	# Verkaufspreis folgt Marktpreis, liegt aber IMMER strikt unter jedem moeglichen Einkaufspreis (auch mit Vertrag/Hafen).
	var m_p: float = marktpreis(s, rohstoff)
	var min_einkauf: float = minf(einkaufspreis(s, rohstoff, false), einkaufspreis(s, rohstoff, true))
	var roh_v: float = m_p * (0.78 if (mit_hafen and rohstoff == "steinkohle") else 0.68)
	return RegelnLand.runde_stellen(minf(roh_v, min_einkauf * 0.92), 1)


static func foerderung_map(s: Dictionary) -> Dictionary:
	var erg: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) != "r" or not t.has("foerd"):
			continue
		var roh: String = String(o.get("roh", t.get("roh", "")))
		if not erg.has(roh):
			continue
		if String(o["k"]) == "tagebau" and RegelnParks.ist_park(o):
			erg["braunkohle"] = float(erg["braunkohle"]) + RegelnParks.tagebau_foerderung_ort(s, o, false)
			continue
		var q_val: float = clampf(float(o.get("q", 0.75)), 0.30, 1.0)
		erg[roh] = float(erg[roh]) + float(t["foerd"]) * q_val
	return erg


static func dorf_zufriedenheit_faktor(s: Dictionary, kunde: Dictionary) -> float:
	# Tagebau, Bergwerk und Gasfoerderung machen Doerfer/Kleinstaedte in < 20 km unzufrieden (-5 %).
	var kk: String = String(kunde["k"])
	if kk != "dorf" and kk != "kstadt":
		return 1.0
	var kx: float = float(kunde["x"])
	var kz: float = float(kunde["z"])
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if bool(t.get("unzufrieden", 0)):
			if RegelnLand.hypot(float(o["x"]) - kx, float(o["z"]) - kz) < 20.0:
				return 0.95
	return 1.0


static func transportkosten(s: Dictionary, d: Dictionary) -> float:
	# Entfernung zwischen Foerderanlage (oder Hafen/Grenze) und Kraftwerk kostet Transport (in Tsd. EUR/Monat).
	if not RegelnR2.ist_r2(s):
		return 0.0
	var sites: Dictionary = s.get("sites", {})
	var quellen_je_roh: Dictionary = {"braunkohle": [], "steinkohle": [], "gas": [], "oel": []}
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) == "r" and t.has("foerd"):
			var roh: String = String(o.get("roh", t.get("roh", "")))
			if quellen_je_roh.has(roh):
				(quellen_je_roh[roh] as Array).append(o)
		elif String(o["k"]) == "kohlehafen":
			(quellen_je_roh["steinkohle"] as Array).append(o)

	var gen_dict: Dictionary = d.get("gen", {})
	var kosten_eur: float = 0.0
	for id: String in gen_dict:
		if not sites.has(id):
			continue
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var src: String = String(t.get("src", ""))
		if not QUELLE_ZU_ROH.has(src):
			continue
		var roh: String = String(QUELLE_ZU_ROH[src])
		var q_liste: Array = quellen_je_roh[roh]
		if q_liste.is_empty():
			continue
		var mwh_tag: float = 0.0
		for v: float in gen_dict[id]:
			mwh_tag += v
		if mwh_tag <= 1e-6:
			continue
		var min_d: float = 1e9
		for qo: Dictionary in q_liste:
			var dist: float = RegelnLand.abstand(o, qo)
			if dist < min_d:
				min_d = dist
		var eur_mwh: float = minf(12.0, min_d * 0.14)
		kosten_eur += mwh_tag * 30.0 * eur_mwh
	return kosten_eur * 0.001


static func berechne_monat(s: Dictionary, d: Dictionary, buchen: bool = false) -> Dictionary:
	# Berechnet (und bucht optional) Foerderung, Vorrat, Einkauf, Verkauf, Ersparnis & Transport in Tsd. EUR.
	var foerd_map: Dictionary = foerderung_map(s)
	if buchen:
		for sid_tb: String in s.get("sites", {}):
			var o_tb: Dictionary = s["sites"][sid_tb]
			if String(o_tb.get("st", "")) == "ok" and String(o_tb.get("k", "")) == "tagebau" and RegelnParks.ist_park(o_tb):
				RegelnParks.tagebau_foerderung_ort(s, o_tb, true)
	var vorrat: Dictionary = (s.get("vorrat", {}) as Dictionary).duplicate() if not buchen else (s["vorrat"] if s.has("vorrat") and s["vorrat"] is Dictionary else {})
	if buchen and not s.has("vorrat"):
		s["vorrat"] = vorrat

	var hafen_rest: float = hafen_kapazitaet(s)
	var hat_hafen: bool = hafen_rest > 0.0
	var verbrauch_map: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var fuel_kosten_map: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var d_fuel: Dictionary = d.get("fuel", {})
	for qk: String in QUELLE_ZU_ROH:
		var r_ziel: String = String(QUELLE_ZU_ROH[qk])
		if d.has(qk):
			var sum_h: float = 0.0
			for v: float in d[qk]:
				sum_h += v
			verbrauch_map[r_ziel] = sum_h * 30.0
		if d_fuel.has(qk):
			fuel_kosten_map[r_ziel] = float(d_fuel[qk])

	var ersparnis_tsd: float = 0.0
	var verkauf_tsd: float = 0.0
	var details: Dictionary = {}

	for r: String in LISTE:
		var foerd: float = float(foerd_map[r])
		var verb: float = float(verbrauch_map[r])
		var vorr: float = float(vorrat.get(r, 0.0))
		var kap: float = lager_kapazitaet(s, r)
		var regel: String = standard_regel(s, r)
		var p_markt: float = einkaufspreis(s, r, false)
		var p_hafen: float = einkaufspreis(s, r, true)
		var p_verk_in: float = verkaufspreis(s, r, false)
		var p_verk_ex: float = verkaufspreis(s, r, true)
		var eff_fuel_p: float = minf(p_markt, (float(fuel_kosten_map[r]) * 1000.0) / verb) if verb > 1e-6 else p_markt
		var ist_teuer: bool = (
			int(s.get("kris", 0)) > 0
			or (r == "gas" and p_markt > 108.0)
			or (r == "steinkohle" and p_markt > 74.0)
			or (r == "oel" and p_markt > 142.0)
		)
		var ist_guenstig: bool = (
			int(s.get("kris", 0)) <= 0
			and (
				(r == "gas" and p_markt <= 102.0)
				or (r == "steinkohle" and p_markt <= 70.0)
				or (r == "oel" and p_markt <= 135.0)
			)
		)

		var aus_foerd: float = 0.0
		var aus_vorr: float = 0.0
		var einkauf: float = 0.0
		var verkauf: float = 0.0

		if regel == "alles":
			# Alles eigene verkaufen, Verbrauch komplett einkaufen (mit Hafenrabatt falls Steinkohle)
			verkauf = foerd
			einkauf = verb
		else:
			# 1. Eigene Foerderung deckt eigenen Verbrauch (spart bereits in d.fuels gebuchten Brennstoff)
			aus_foerd = minf(foerd, verb)
			var rest_verb: float = verb - aus_foerd
			var ueberschuss: float = foerd - aus_foerd

			# 2. Vorrat deckt verbleibenden Verbrauch (bei eigener Foerderung immer, sonst in teuren Monaten/Krise)
			if rest_verb > 0.0 and vorr > 0.0 and (foerd > 0.0 or ist_teuer):
				aus_vorr = minf(vorr, rest_verb)
				vorr -= aus_vorr
				rest_verb -= aus_vorr
			einkauf = rest_verb

			# 3. Ueberschuss: erst Lager fuellen, Rest nach Regel verkaufen
			if ueberschuss > 0.0:
				if kap > vorr:
					var einlagern: float = minf(ueberschuss, kap - vorr)
					vorr += einlagern
					ueberschuss -= einlagern
				if regel == "ueberschuss" and ueberschuss > 0.0:
					verkauf = ueberschuss

			# 4. Lager bei guenstigen Marktpreisen automatisch nachfuellen (als Schutz fuer Krisen/teure Monate)
			if kap > vorr and ist_guenstig and (verb > 0.0 or regel == "nichts"):
				var nachkauf: float = minf(kap - vorr, kap * 0.25)
				vorr += nachkauf
				einkauf += nachkauf
				ersparnis_tsd -= nachkauf * p_markt * 0.001

		# Brennstoffersparnis durch eigene Foerderung & Lagerentnahme (gegen tatsaechliche Brennstoffkosten in d.fuels)
		ersparnis_tsd += (aus_foerd + aus_vorr) * eff_fuel_p * 0.001

		# Kohlehafen-Rabatt beim Einkauf (begrenzt durch Hafenkapazitaet)
		if r == "steinkohle" and hat_hafen and einkauf > 0.0 and hafen_rest > 0.0:
			var h_ein: float = minf(einkauf, hafen_rest)
			hafen_rest -= h_ein
			ersparnis_tsd += h_ein * (p_markt - p_hafen) * 0.001

		# Verkaufserloese (Steinkohle ueber Hafen zu besserem Exportpreis bis Kapazitaet)
		if verkauf > 0.0:
			if r == "steinkohle" and hat_hafen and hafen_rest > 0.0:
				var h_aus: float = minf(verkauf, hafen_rest)
				hafen_rest -= h_aus
				verkauf_tsd += h_aus * p_verk_ex * 0.001 + (verkauf - h_aus) * p_verk_in * 0.001
			else:
				verkauf_tsd += verkauf * p_verk_in * 0.001

		vorrat[r] = minf(vorr, kap) if kap > 0.0 else 0.0
		var reicht: float = (float(vorrat[r]) / verb) if verb > 1e-6 else (99.0 if float(vorrat[r]) > 0.0 else 0.0)
		details[r] = {
			"foerderung": RegelnLand.runde_stellen(foerd, 1),
			"verbrauch": RegelnLand.runde_stellen(verb, 1),
			"vorrat": RegelnLand.runde_stellen(float(vorrat[r]), 1),
			"reicht_monate": RegelnLand.runde_stellen(reicht, 1),
			"preis": p_hafen if (r == "steinkohle" and hat_hafen) else p_markt,
			"einkauf": RegelnLand.runde_stellen(einkauf, 1),
			"verkauf": RegelnLand.runde_stellen(verkauf, 1),
			"verkaufspreis": p_verk_ex if (r == "steinkohle" and hat_hafen) else p_verk_in,
			"regel": regel,
		}

	var transp: float = transportkosten(s, d)
	return {
		"details": details,
		"ersparnis": ersparnis_tsd,
		"verkauf_erloes": verkauf_tsd,
		"transport": transp,
		"netto": ersparnis_tsd + verkauf_tsd - transp,
	}


static func uebersicht(s: Dictionary, d_tag: Dictionary = {}) -> Dictionary:
	var d: Dictionary = d_tag if not d_tag.is_empty() else RegelnBilanz._heute_gecached(s)
	return berechne_monat(s, d, false)["details"]
