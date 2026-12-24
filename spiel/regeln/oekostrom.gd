# Runde 4 Abschnitt 3: Oekostrom zuteilen ueber Herkunftsnachweise (setze_tarif, gruenstrom).
# Jede erneuerbar erzeugte MWh zaehlt genau einmal: erst "gruen"-Orte, Rest anteilig an "normal"-Orte.
class_name RegelnOekostrom
extends RefCounted

const GRUEN_AUFSCHLAG: float = 0.08
const GRUEN_MALUS: float = 0.08


static func _kunde_bedarf_jahr(s: Dictionary, o: Dictionary) -> float:
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var mw_c: float = float(o.get("mw", 0.0))
	if mw_c <= 0.0:
		return 0.0
	var w: float = float(t["w"])
	var prof: Array = RegelnDaten.PROFILE[t["p"]]
	var hat_smart: bool = RegelnR2.ist_r2(s) and RegelnDaten.hat_faehigkeit(s, "smartgrid")
	var saison_f: Array[float] = [
		1.0 + (w - 1.0) * 0.35,
		1.0 - (w - 1.0) * 0.35,
		1.0 + (w - 1.0) * 0.35,
		w,
	]
	var sum_96: float = 0.0
	for qi: int in range(4):
		var sf: float = saison_f[qi]
		for hi: int in range(24):
			var v: float = mw_c * float(prof[hi]) * sf
			if hat_smart and hi >= 17 and hi <= 21:
				v *= 0.94
			sum_96 += v
	return (sum_96 / 96.0) * 8760.0


static func jahres_bilanz(s: Dictionary) -> Dictionary:
	# Wie viel Oekostrom uebers Jahr wirklich erzeugt wird und wie viel noch frei ist (MWh/Jahr).
	var hat_leitung: Dictionary = {}
	for l: Dictionary in s.get("lines", []):
		if String(l.get("st", "")) != "bau":
			hat_leitung[String(l["a"])] = true
			hat_leitung[String(l["b"])] = true

	var sites: Dictionary = s.get("sites", {})
	var erzeugt_jahr: float = 0.0
	var vergeben_jahr: float = 0.0
	var kunden_jahr: Dictionary = {}
	var r2: bool = RegelnR2.ist_r2(s)
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var k: String = String(o["k"])
		var t: Dictionary = RegelnDaten.ARTEN[k]
		var tt: String = String(t["t"])
		if tt == "g" and hat_leitung.has(id):
			var src: String = String(t.get("src", ""))
			if src == "solar" or src == "wind" or src == "wasser" or src == "bio" or src == "geo":
				var mw_o: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t.get("mw", 0.0))
				var q_o: float = float(o["q"]) if (o.has("q") and float(o["q"]) != 0.0) else 0.0
				var z_fak: float = float(RegelnR2.zustand(s, o)["leistung_fak"]) if r2 else 1.0
				var b: Array[float] = RegelnBilanz._erzeugung_beitrag(s, k, mw_o, q_o)
				var mittel_mw: float = b[1] * z_fak
				if src == "wasser" and r2:
					var wf_sum: float = 0.0
					for wv: float in RegelnDaten.WASSER_FAKTOR:
						wf_sum += wv
					mittel_mw = mw_o * (wf_sum * 0.25) * z_fak
				erzeugt_jahr += maxf(0.0, mittel_mw) * 8760.0
		elif tt == "c" and bool(o.get("on", 0)):
			var bj: float = _kunde_bedarf_jahr(s, o)
			kunden_jahr[id] = bj
			if tarif_von(o) == "gruen":
				vergeben_jahr += bj

	return {
		"erzeugt_jahr": RegelnLand.runde_stellen(erzeugt_jahr, 1),
		"vergeben_jahr": RegelnLand.runde_stellen(vergeben_jahr, 1),
		"frei_jahr": RegelnLand.runde_stellen(maxf(0.0, erzeugt_jahr - vergeben_jahr), 1),
		"ueberbucht_jahr": RegelnLand.runde_stellen(maxf(0.0, vergeben_jahr - erzeugt_jahr), 1),
		"kunden_jahr": kunden_jahr,
	}


static func darf_tarif(s: Dictionary, ort_id: String, tarif: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if tarif != "normal" and tarif != "gruen":
		return "grund.unbekannter_tarif"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return "grund.ort_fehlt"
	var o: Dictionary = sites[ort_id]
	if String(RegelnDaten.ARTEN[o["k"]]["t"]) != "c":
		return "grund.kein_kunde"
	if tarif == "gruen" and tarif_von(o) != "gruen":
		var jb: Dictionary = jahres_bilanz(s)
		var braucht_j: float = _kunde_bedarf_jahr(s, o)
		var frei_j: float = float(jb["frei_jahr"])
		if braucht_j > 1.0 and frei_j + 1e-3 < braucht_j * 0.95:
			return "grund.oekostrom_nicht_genug"
	return ""


static func setze_tarif(s: Dictionary, ort_id: String, tarif: String) -> bool:
	if not darf_tarif(s, ort_id, tarif).is_empty():
		return false
	s["sites"][ort_id]["tarif"] = tarif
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

	var jb: Dictionary = jahres_bilanz(s)
	return {
		"erzeugt": RegelnLand.runde_stellen(erzeugt, 1),
		"vergeben": RegelnLand.runde_stellen(vergeben, 1),
		"uebrig": RegelnLand.runde_stellen(uebrig, 1),
		"erzeugt_jahr": float(jb["erzeugt_jahr"]),
		"vergeben_jahr": float(jb["vergeben_jahr"]),
		"frei_jahr": float(jb["frei_jahr"]),
		"frei": float(jb["frei_jahr"]),
		"ueberbucht_jahr": float(jb["ueberbucht_jahr"]),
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


static func buche_monat(s: Dictionary, d_mix: Dictionary, ev: Array = []) -> void:
	# Speichert rollierende 12-Monats-Oekostromanteile je Ort (fuer Jahresmittel bei Wuenschen)
	# und ahndet zu viel versprochenen Oekostrom mit deutlichem Vertrauensverlust.
	if not RegelnR2.ist_r2(s):
		return
	var g: Dictionary = berechne(s, d_mix)
	var orte: Dictionary = g["orte"]
	var sites: Dictionary = s.get("sites", {})
	var unterdeckt: bool = false
	var min_deck: float = 1.0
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
			min_deck = minf(min_deck, ant)
	var ueberbucht_j: float = float(g.get("ueberbucht_jahr", 0.0))
	if unterdeckt or ueberbucht_j > 1.0:
		var abzug: float = 6.0 if ueberbucht_j > 1.0 else 4.0
		var st: Dictionary = s["st"]
		st["ansehen"] = RegelnLand.runde_stellen(RegelnLand.clamp64(float(st.get("ansehen", 100.0)) - abzug, 0.0, 100.0), 1)
		ev.append({"t": "oekostrom_knapp", "deck": RegelnLand.runde_stellen(min_deck, 2), "abzug": abzug})
