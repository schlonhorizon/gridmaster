# Runde 4 Abschnitt 3: Oekostrom zuteilen ueber Herkunftsnachweise (setze_tarif, gruenstrom).
# Jede erneuerbar erzeugte MWh zaehlt genau einmal: erst "gruen"-Orte, Rest anteilig an "normal"-Orte.
class_name RegelnOekostrom
extends RefCounted

const GRUEN_AUFSCHLAG: float = 0.08
const GRUEN_MALUS: float = 0.05


static func setze_tarif(s: Dictionary, ort_id: String, tarif: String) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	if tarif != "normal" and tarif != "gruen":
		return false
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return false
	var o: Dictionary = sites[ort_id]
	if String(RegelnDaten.ARTEN[o["k"]]["t"]) != "c":
		return false
	o["tarif"] = tarif
	return true


static func tarif_von(o: Dictionary) -> String:
	var t: String = String(o.get("tarif", "normal"))
	return "gruen" if t == "gruen" else "normal"


static func _kunden_mwh_monat(s: Dictionary, d: Dictionary) -> Dictionary:
	var erg: Dictionary = {}
	var sites: Dictionary = s.get("sites", {})
	var cust: Dictionary = d.get("cust", {})
	var sm: int = int(s.get("m", 0))
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok" or not bool(o.get("on", 0)):
			continue
		if String(RegelnDaten.ARTEN[o["k"]]["t"]) != "c":
			continue
		var mwh_tag: float = 0.0
		if cust.has(id):
			for v: float in cust[id]["s"]:
				mwh_tag += v
		else:
			# Bei Mix-Dictionary ohne Einzelkunden-Array aus Bedarf schaetzen
			for h: int in range(24):
				mwh_tag += RegelnDaten.bedarf(s, o, sm, h, 1.0)
		erg[id] = mwh_tag * 30.0
	return erg


static func berechne(s: Dictionary, d_vorgabe: Dictionary = {}) -> Dictionary:
	var d: Dictionary = d_vorgabe if not d_vorgabe.is_empty() else RegelnBilanz._heute_gecached(s)
	var erzeugt: float = maxf(0.0, float(d.get("green", 0.0)) * 30.0)
	var k_mwh: Dictionary = _kunden_mwh_monat(s, d)
	var sites: Dictionary = s.get("sites", {})

	var gruen_ids: Array[String] = []
	var norm_ids: Array[String] = []
	var gruen_bedarf: float = 0.0
	var norm_bedarf: float = 0.0

	for id: String in k_mwh:
		var mwh: float = float(k_mwh[id])
		if tarif_von(sites[id]) == "gruen":
			gruen_ids.append(id)
			gruen_bedarf += mwh
		else:
			norm_ids.append(id)
			norm_bedarf += mwh

	var orte: Dictionary = {}
	var vergeben: float = 0.0
	var uebrig: float = erzeugt

	# 1. Zuerst alle Orte mit Tarif "gruen" aus dem Topf bedienen
	if gruen_bedarf > 1e-6:
		var deck_g: float = minf(1.0, erzeugt / gruen_bedarf)
		vergeben = gruen_bedarf * deck_g
		uebrig = maxf(0.0, erzeugt - vergeben)
		for id: String in gruen_ids:
			var br: float = float(k_mwh[id])
			var bek: float = br * deck_g
			orte[id] = {
				"anteil": RegelnLand.runde_stellen(deck_g, 3),
				"bekommt": RegelnLand.runde_stellen(bek, 1),
				"braucht": RegelnLand.runde_stellen(br, 1),
				"tarif": "gruen",
			}

	# 2. Uebrige erneuerbare MWh anteilig auf "normal"-Orte verteilen
	var deck_n: float = minf(1.0, uebrig / norm_bedarf) if norm_bedarf > 1e-6 else 0.0
	for id: String in norm_ids:
		var br: float = float(k_mwh[id])
		var bek: float = br * deck_n
		orte[id] = {
			"anteil": RegelnLand.runde_stellen(deck_n, 3),
			"bekommt": RegelnLand.runde_stellen(bek, 1),
			"braucht": RegelnLand.runde_stellen(br, 1),
			"tarif": "normal",
		}

	return {
		"erzeugt": RegelnLand.runde_stellen(erzeugt, 1),
		"vergeben": RegelnLand.runde_stellen(vergeben, 1),
		"uebrig": RegelnLand.runde_stellen(uebrig, 1),
		"orte": orte,
	}


static func tarif_netto_tsd(s: Dictionary, d_mix: Dictionary) -> Dictionary:
	# Liefert {"delta": float (Tsd. EUR), "unterdeckt": bool} fuer Oekostrom-Tarife.
	if not RegelnR2.ist_r2(s):
		return {"delta": 0.0, "unterdeckt": false}
	var g: Dictionary = berechne(s, d_mix)
	var orte: Dictionary = g["orte"]
	var sites: Dictionary = s.get("sites", {})
	var preis_fak: float = RegelnR2.kundenpreis_faktor(s)
	var delta_eur: float = 0.0
	var unterdeckt: bool = false

	for id: String in orte:
		var o: Dictionary = sites[id]
		if tarif_von(o) != "gruen":
			continue
		var info: Dictionary = orte[id]
		var braucht: float = float(info["braucht"])
		if braucht <= 1e-6:
			continue
		var ant: float = float(info["anteil"])
		var basis_pr: float = float(o["pr"]) if (o.has("pr") and float(o["pr"]) != 0.0) else float(RegelnDaten.ARTEN[o["k"]]["pr"])
		var pr_eff: float = basis_pr * preis_fak
		if ant >= 0.95:
			delta_eur += braucht * pr_eff * GRUEN_AUFSCHLAG
		else:
			unterdeckt = true
			delta_eur -= braucht * pr_eff * GRUEN_MALUS

	return {"delta": delta_eur * 0.001, "unterdeckt": unterdeckt}


static func buche_monat(s: Dictionary, d_mix: Dictionary) -> void:
	# Speichert rollierende 12-Monats-Oekostromanteile je Ort (fuer Jahresmittel bei Wuenschen)
	# und prueft Zufriedenheit bei unterdeckten Oekostrom-Tarifen.
	if not RegelnR2.ist_r2(s):
		return
	var g: Dictionary = berechne(s, d_mix)
	var orte: Dictionary = g["orte"]
	var sites: Dictionary = s.get("sites", {})
	var unterdeckt: bool = false
	for id: String in orte:
		if not sites.has(id):
			continue
		var o: Dictionary = sites[id]
		var ant: float = float((orte[id] as Dictionary)["anteil"])
		if not o.has("gruen_hist") or not (o["gruen_hist"] is Array):
			o["gruen_hist"] = []
		var gh: Array = o["gruen_hist"]
		gh.append(ant)
		while gh.size() > 12:
			gh.remove_at(0)
		if tarif_von(o) == "gruen" and ant < 0.95:
			unterdeckt = true
	if unterdeckt:
		var st: Dictionary = s["st"]
		st["ansehen"] = RegelnLand.runde_stellen(RegelnLand.clamp64(float(st.get("ansehen", 100.0)) - 2.0, 0.0, 100.0), 1)
