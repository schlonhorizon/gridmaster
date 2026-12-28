# Regelwerk 2: Finanzierung (4 Arten), Bonitaet (A-E) und Sondertilgung.
class_name RegelnFinanz
extends RefCounted

const ARTEN: Array = [
	{"id": "bank", "n": "Bankkredit", "d": "Ist sofort verfügbar und läuft über 24 Monate, wobei die gesamte Firma haftet.", "laufzeit": 24, "basis_zins": 0.10, "endfaellig": false, "braucht_ziel": false},
	{"id": "projekt", "n": "Projektkredit", "d": "Finanziert ein neues Kraftwerk über 60 Monate bei 25 bis 35 % Eigenanteil, und nur das Kraftwerk haftet.", "laufzeit": 60, "basis_zins": 0.095, "endfaellig": false, "braucht_ziel": true},
	{"id": "anleihe", "n": "Anleihe", "d": "Bringt 6.000 Tsd. € für 60 Monate, während der Laufzeit fallen nur Zinsen an und am Ende wird alles zurückgezahlt.", "laufzeit": 60, "basis_zins": 0.06, "endfaellig": true, "braucht_ziel": false},
	{"id": "foerderung", "n": "Förderkredit", "d": "Für Erneuerbare und Speicher über 48 Monate mit 2 % Basiszins und 10 % Tilgungszuschuss.", "laufzeit": 48, "basis_zins": 0.02, "endfaellig": false, "braucht_ziel": true},
]

const PROJEKT_LAUFZEIT: int = 60
const PROJEKT_MIN_DECKUNG: float = 1.30
const PROJEKT_GEBUEHR_SATZ: float = 0.02
const PROJEKT_RUECKSTAND_LIMIT: int = 6


static func _annuitaet(rest: float, zins_pa: float, monate: int) -> float:
	if monate <= 0 or rest <= 0.0:
		return 0.0
	var r: float = zins_pa / 12.0
	if r <= 1e-9:
		return rest / float(monate)
	var f: float = pow(1.0 + r, float(monate))
	return rest * r * f / (f - 1.0)


static func anlagenwert(s: Dictionary) -> float:
	var summe: float = 0.0
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var c_val: float = float(t.get("c", 0.0))
		if c_val > 0.0:
			var z: float = float(RegelnR2.zustand(s, o)["wert"]) if RegelnR2.ist_r2(s) else 1.0
			summe += c_val * maxf(0.25, z)
	return summe


static func restschuld(s: Dictionary) -> float:
	var summe: float = 0.0
	for x: Dictionary in s["loans"]:
		if x.has("rest"):
			summe += float(x["rest"])
		else:
			summe += float(x["c"]) * float(x["n"])
	return summe


static func bonitaet(s: Dictionary) -> Dictionary:
	var schulden: float = restschuld(s)
	var eigen_basis: float = maxf(2500.0, maxf(0.0, float(s["cash"])) + anlagenwert(s))
	var quote: float = schulden / eigen_basis
	var punkte: float = 70.0

	if quote < 0.25:
		punkte += 15.0
	elif quote < 0.50:
		punkte += 5.0
	elif quote > 1.20:
		punkte -= 35.0
	elif quote > 0.80:
		punkte -= 20.0

	var hist: Array = s.get("hist", [])
	if not hist.is_empty():
		var cnt: int = mini(3, hist.size())
		var pf_sum: float = 0.0
		for i: int in range(hist.size() - cnt, hist.size()):
			pf_sum += float(hist[i]["pf"])
		var pf_avg: float = pf_sum / float(cnt)
		if pf_avg > 500.0:
			punkte += 15.0
		elif pf_avg > 0.0:
			punkte += 6.0
		elif pf_avg < -400.0:
			punkte -= 28.0
		else:
			punkte -= 15.0

		var letzter_u: float = float(hist[hist.size() - 1]["U"])
		if letzter_u > 0.5:
			punkte -= 15.0
		elif letzter_u > 0.05:
			punkte -= 8.0

	var ruhe: int = int((s.get("st", {}) as Dictionary).get("ruhe", 0))
	if ruhe >= 6:
		punkte += 10.0
	elif ruhe >= 2:
		punkte += 5.0

	if RegelnDaten.hat_faehigkeit(s, "bank"):
		punkte += 10.0

	var ansehen: float = float((s.get("st", {}) as Dictionary).get("ansehen", 100.0))
	if ansehen < 70.0:
		punkte -= (70.0 - ansehen) * 0.20

	punkte = RegelnLand.clamp64(punkte, 0.0, 100.0)
	var note: String
	var aufschlag: float
	if punkte >= 82.0:
		note = "A"
		aufschlag = -0.015
	elif punkte >= 66.0:
		note = "B"
		aufschlag = 0.0
	elif punkte >= 48.0:
		note = "C"
		aufschlag = 0.020
	elif punkte >= 30.0:
		note = "D"
		aufschlag = 0.045
	else:
		note = "E"
		aufschlag = 0.080

	return {
		"note": note,
		"punkte": int(RegelnLand.js_round(punkte)),
		"zins_aufschlag": aufschlag,
		"schulden": schulden,
		"quote": quote,
	}


static func _ist_verpfaendet(s: Dictionary, ziel_id: String) -> bool:
	for x: Dictionary in s["loans"]:
		if String(x.get("ziel", "")) == ziel_id:
			return true
	return false


static func _zaehle_art(s: Dictionary, art: String) -> int:
	var n: int = 0
	for x: Dictionary in s["loans"]:
		if String(x.get("art", "bank")) == art:
			n += 1
	return n


static func angebot(s: Dictionary, art: String, ziel_id: String = "") -> Dictionary:
	var bon: Dictionary = bonitaet(s)
	var sd: Dictionary = RegelnR2.schwierigkeit_daten(s)
	var zins_fak: float = float(sd["zins_fak"])
	var aufschlag: float = float(bon["zins_aufschlag"])
	match art:
		"bank":
			var betrag: float = 3000.0 if RegelnDaten.hat_faehigkeit(s, "bank") else 1500.0
			var zins: float = maxf(0.025, 0.10 * zins_fak + aufschlag)
			var rate: float = _annuitaet(betrag, zins, 24)
			return {"art": "bank", "betrag": betrag, "rest": betrag, "zuschuss": 0.0, "zins": zins, "laufzeit": 24, "rate": rate, "endfaellig": false, "ziel": ""}
		"projekt":
			var sites: Dictionary = s["sites"]
			if not sites.has(ziel_id):
				return {}
			var o: Dictionary = sites[ziel_id]
			var betrag: float = maxf(500.0, float(RegelnLand.js_round(RegelnR2.baukosten_fuer(s, String(o["k"])) * 0.75 / 10.0) * 10))
			var zins: float = maxf(0.015, 0.05 * zins_fak + aufschlag)
			var rate: float = _annuitaet(betrag, zins, 48)
			return {"art": "projekt", "betrag": betrag, "rest": betrag, "zuschuss": 0.0, "zins": zins, "laufzeit": 48, "rate": rate, "endfaellig": false, "ziel": ziel_id}
		"anleihe":
			var betrag: float = 6000.0
			var zins: float = maxf(0.020, 0.06 * zins_fak + aufschlag)
			var rate: float = betrag * zins / 12.0
			return {"art": "anleihe", "betrag": betrag, "rest": betrag, "zuschuss": 0.0, "zins": zins, "laufzeit": 60, "rate": rate, "endfaellig": true, "ziel": ""}
		"foerderung":
			var sites: Dictionary = s["sites"]
			if not sites.has(ziel_id):
				return {}
			var o: Dictionary = sites[ziel_id]
			var betrag: float = maxf(400.0, float(RegelnLand.js_round(RegelnR2.baukosten_fuer(s, String(o["k"])) * 0.70 / 10.0) * 10))
			var zuschuss: float = float(RegelnLand.js_round(betrag * 0.10 / 10.0) * 10)
			var rest: float = betrag - zuschuss
			var zins: float = maxf(0.010, 0.02 * zins_fak + maxf(0.0, aufschlag * 0.5))
			var rate: float = _annuitaet(rest, zins, 48)
			return {"art": "foerderung", "betrag": betrag, "rest": rest, "zuschuss": zuschuss, "zins": zins, "laufzeit": 48, "rate": rate, "endfaellig": false, "ziel": ziel_id}
		_:
			return {}


static func darf_kredit(s: Dictionary, art: String, ziel_id: String = "") -> String:
	if bool(s.get("over", 0)):
		return "grund.spiel_beendet"
	if not RegelnR2.ist_r2(s):
		if art != "bank":
			return "grund.nur_regelwerk2"
		var max_r1: int = 4 if RegelnDaten.hat_faehigkeit(s, "bank") else 2
		return "grund.kredit_limit" if (s["loans"] as Array).size() >= max_r1 else ""
	var bon: Dictionary = bonitaet(s)
	match art:
		"bank":
			var max_b: int = 4 if RegelnDaten.hat_faehigkeit(s, "bank") else 2
			if _zaehle_art(s, "bank") >= max_b:
				return "grund.kredit_limit"
			return ""
		"projekt":
			var sites: Dictionary = s["sites"]
			if not sites.has(ziel_id):
				return "grund.ziel_fehlt"
			var o: Dictionary = sites[ziel_id]
			var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
			if String(t["t"]) != "g" or bool(t.get("priv", 0)) or float(t.get("c", 0.0)) <= 0.0:
				return "grund.kein_kredit_ziel"
			if _ist_verpfaendet(s, ziel_id):
				return "grund.bereits_verpfaendet"
			if _zaehle_art(s, "projekt") >= 4:
				return "grund.kredit_limit"
			return ""
		"anleihe":
			if not RegelnDaten.hat_faehigkeit(s, "anleihe_sk"):
				return "grund.braucht_faehigkeit|anleihe_sk"
			if float(s["st"]["mw"]) < 20.0:
				return "grund.anleihe_zu_klein"
			var note: String = String(bon["note"])
			if note == "D" or note == "E":
				return "grund.bonitaet_zu_schlecht"
			if _zaehle_art(s, "anleihe") >= 2:
				return "grund.kredit_limit"
			return ""
		"foerderung":
			if not RegelnDaten.hat_faehigkeit(s, "foerderung_sk"):
				return "grund.braucht_faehigkeit|foerderung_sk"
			var sites: Dictionary = s["sites"]
			if not sites.has(ziel_id):
				return "grund.ziel_fehlt"
			var o: Dictionary = sites[ziel_id]
			var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
			if String(t.get("b", "")) != "Erneuerbar":
				return "grund.nur_erneuerbar"
			if _ist_verpfaendet(s, ziel_id):
				return "grund.bereits_verpfaendet"
			if _zaehle_art(s, "foerderung") >= 2:
				return "grund.kredit_limit"
			return ""
		_:
			return "grund.unbekannte_finanzierung"


static func kredit_aufnehmen(s: Dictionary, art: String, ziel_id: String = "") -> bool:
	if not darf_kredit(s, art, ziel_id).is_empty():
		return false
	if not RegelnR2.ist_r2(s):
		return RegelnBauen.kredit(s)
	var ang: Dictionary = angebot(s, art, ziel_id)
	if ang.is_empty():
		return false
	var nl: int = int(s["nl"])
	s["nl"] = nl + 1
	var eintrag: Dictionary = {
		"id": nl,
		"art": art,
		"c": float(ang["rate"]),
		"n": int(ang["laufzeit"]),
		"rest": float(ang["rest"]),
		"zins": float(ang["zins"]),
		"endfaellig": bool(ang["endfaellig"]),
		"ziel": ziel_id,
		"start": float(ang["betrag"]),
		"zuschuss": float(ang["zuschuss"]),
	}
	(s["loans"] as Array).append(eintrag)
	s["cash"] = float(s["cash"]) + float(ang["betrag"])
	return true


static func monatsrate_details(x: Dictionary) -> Dictionary:
	if not x.has("rest"):
		var r1_c: float = float(x["c"])
		return {"zins": 0.0, "tilgung": r1_c, "gesamt": r1_c}
	var rest: float = float(x["rest"])
	var zins_pa: float = float(x.get("zins", 0.08))
	var n_rest: int = int(x["n"])
	var zins_m: float = rest * zins_pa / 12.0
	var tilg_m: float
	if bool(x.get("endfaellig", false)):
		tilg_m = rest if n_rest <= 1 else 0.0
	else:
		if n_rest <= 1:
			tilg_m = rest
		else:
			tilg_m = minf(rest, maxf(0.0, float(x["c"]) - zins_m))
	return {"zins": zins_m, "tilgung": tilg_m, "gesamt": zins_m + tilg_m}


static func monatsrate_summe(s: Dictionary) -> float:
	var summe: float = 0.0
	for x: Dictionary in s["loans"]:
		summe += float(monatsrate_details(x)["gesamt"])
	return summe


static func _projekt_leer(grund: String, zins: float = 0.095, ertrag: float = 0.0, ertrag_normal: float = 0.0, ertrag_schwach: float = 0.0) -> Dictionary:
	return {
		"moeglich": false,
		"grund": grund,
		"eigenanteil": 0.0,
		"betrag": 0.0,
		"zins": zins,
		"laufzeit": PROJEKT_LAUFZEIT,
		"rate": 0.0,
		"ertrag": RegelnLand.runde_stellen(ertrag, 1),
		"ertrag_normal": RegelnLand.runde_stellen(ertrag_normal if ertrag_normal > 0.0 else ertrag, 1),
		"ertrag_schwach": RegelnLand.runde_stellen(ertrag_schwach if ertrag_schwach > 0.0 else ertrag, 1),
		"p90_aktiv": RegelnIdeen.aktiv("projektkredit_p90"),
		"deckung": 0.0,
		"gebuehr": 0.0,
	}


static func projektangebot(s: Dictionary, k: String, x: float, z: float) -> Dictionary:
	if bool(s.get("over", 0)):
		return _projekt_leer("grund.spiel_beendet")
	if not RegelnR2.ist_r2(s):
		return _projekt_leer("grund.nur_regelwerk2")
	if not RegelnDaten.ARTEN.has(k):
		return _projekt_leer("grund.kein_kredit_ziel")
	var t: Dictionary = RegelnDaten.ARTEN[k]
	if String(t["t"]) != "g" or bool(t.get("priv", 0)) or t.has("mwh") or float(t.get("c", 0.0)) < 500.0:
		return _projekt_leer("grund.kein_kredit_ziel")
	if t.has("skill") and not RegelnDaten.hat_faehigkeit(s, String(t["skill"])):
		return _projekt_leer("grund.braucht_faehigkeit|%s" % String(t["skill"]))
	if _zaehle_art(s, "projekt") >= 4:
		return _projekt_leer("grund.kredit_limit")

	var ist_wasser: bool = k == "wasser" or String(t.get("modell", "")) == "wasser"
	var eff_k: String = k
	var rx: float
	var rz: float
	if ist_wasser and not RegelnLand.wasserstellen_karte().is_empty():
		var ws: Dictionary = RegelnLand.finde_wasserstelle(x, z, 4.5)
		if ws.is_empty():
			return _projekt_leer("grund.nur_wasserstelle")
		rx = float(ws["x"])
		rz = float(ws["z"])
		eff_k = String(ws.get("groesse", "wasser"))
		if RegelnDaten.ARTEN.has(eff_k):
			t = RegelnDaten.ARTEN[eff_k]
	else:
		var pos: Array = RegelnLand.einrasten(x, z)
		rx = float(pos[0])
		rz = float(pos[1])
	var bau_grund: String = RegelnBauen.darf_bauen(s, eff_k, rx, rz)
	if not bau_grund.is_empty():
		return _projekt_leer(bau_grund)

	var baukosten: float = RegelnR2.baukosten_fuer(s, eff_k)
	var bon: Dictionary = bonitaet(s)
	var sd: Dictionary = RegelnR2.schwierigkeit_daten(s)
	var zins_fak: float = float(sd["zins_fak"])
	var aufschlag: float = float(bon["zins_aufschlag"])
	# Etwas hoeherer Zins als ein Bankkredit bei guter Bonitaet (A: Bank 8,5 %, Projekt 9,5 %).
	var zins: float = maxf(0.04, 0.095 * zins_fak + maxf(0.0, aufschlag * 0.40))

	var src: String = String(t.get("src", ""))
	var mw: float = float(t.get("mw", 0.0))
	var vt: Dictionary = s.get("vt", {})
	var k_preis_fak: float = RegelnR2.kundenpreis_faktor(s)
	var up_fak: float = RegelnR2.unterhalt_faktor(s)
	var kw_up_fak: float = float(sd.get("kw_up_fak", 1.0))
	var off_fak: float = 2.0 if (String(t.get("modell", "")) == "off" and int(t.get("stufe", 1)) == 1) else 1.0
	var up_monat: float = float(t.get("up", 0.0)) * kw_up_fak * off_fak * up_fak

	var q_standort: float = 1.0
	if src == "wind":
		q_standort = RegelnLand.wind(rx, rz)
	elif src == "solar":
		q_standort = RegelnLand.sonne(rx, rz)
	elif src == "geo":
		q_standort = float(RegelnLand.vorkommen(rx, rz)["waerme"])

	var probe: Dictionary = {"k": k, "q": q_standort, "alter": 0.0, "mod": 0}
	var brenn_mc: float = RegelnDaten.brennstoff_kosten_je_mwh(s, probe)
	var co2_mc: float = RegelnR2.co2_kosten_je_mwh(s, probe)

	var max_ltv: float = 0.70
	var erloes_mwh: float = 140.0 * k_preis_fak
	var cf_bank: float = 0.50
	var var_mc_bank: float = brenn_mc + co2_mc

	if src == "wasser":
		max_ltv = 0.75
		erloes_mwh = 132.0 * k_preis_fak
		cf_bank = 0.62
	elif src == "geo" or src == "bio" or src == "atom":
		max_ltv = 0.75
		erloes_mwh = 136.0 * k_preis_fak
		cf_bank = 0.66 * (q_standort if src == "geo" else 1.0)
	elif src == "gas":
		var hat_vertrag: bool = vt.has("gas")
		max_ltv = 0.75 if hat_vertrag else 0.68
		erloes_mwh = 148.0 * k_preis_fak
		cf_bank = 0.48 if hat_vertrag else 0.34
		if not hat_vertrag:
			# Ohne Liefervertrag rechnet die Bank einen Risikoaufschlag auf den Gaspreis ein.
			var_mc_bank = brenn_mc * 1.22 + co2_mc
	elif src == "kohle" or src == "braun":
		var hat_kv: bool = (src == "kohle" and vt.has("kohle"))
		max_ltv = 0.72 if hat_kv else 0.68
		erloes_mwh = 138.0 * k_preis_fak
		cf_bank = 0.56 if hat_kv else 0.48
		if not hat_kv and src == "kohle":
			var_mc_bank = brenn_mc * 1.12 + co2_mc
	elif src == "oel":
		max_ltv = 0.65
		erloes_mwh = 162.0 * k_preis_fak
		cf_bank = 0.28
		var_mc_bank = brenn_mc * 1.12 + co2_mc
	var p90_aktiv: bool = RegelnIdeen.aktiv("projektkredit_p90")
	var cf_normal: float = cf_bank
	var cf_schwach: float = cf_bank * 0.94
	if src == "wind":
		max_ltv = 0.65
		erloes_mwh = 84.0 * k_preis_fak
		var w_mit: float = 0.52 if String(t.get("modell", "")) == "off" else 0.42
		cf_normal = RegelnDaten.wind_faktor(w_mit, q_standort) * 0.84
		# P90 (90 % Ueberschreitungswahrscheinlichkeit / schwaches Windjahr): ca. 16 % weniger Windgeschwindigkeit
		cf_schwach = RegelnDaten.wind_faktor(w_mit * 0.84, q_standort) * 0.84
		cf_bank = cf_schwach if p90_aktiv else cf_normal
	elif src == "solar":
		max_ltv = 0.65
		erloes_mwh = 88.0 * k_preis_fak
		cf_normal = 0.22 * q_standort * 0.90
		cf_schwach = 0.22 * q_standort * 0.78
		cf_bank = cf_schwach if p90_aktiv else cf_normal
	elif src == "wasser":
		cf_normal = cf_bank
		cf_schwach = cf_bank * 0.88

	var deckungsbeitrag: float = maxf(0.0, erloes_mwh - var_mc_bank)
	var ertrag_normal: float = maxf(0.0, (mw * 720.0 * cf_normal * deckungsbeitrag) / 1000.0 - up_monat)
	var ertrag_schwach: float = maxf(0.0, (mw * 720.0 * cf_schwach * deckungsbeitrag) / 1000.0 - up_monat)
	var mwh_monat: float = mw * 720.0 * cf_bank
	var ertrag: float = maxf(0.0, (mwh_monat * deckungsbeitrag) / 1000.0 - up_monat)

	var max_betrag_ltv: float = float(RegelnLand.js_round(baukosten * max_ltv / 10.0) * 10)
	var ann_je_1: float = _annuitaet(1.0, zins, PROJEKT_LAUFZEIT)
	var max_rate_dscr: float = ertrag / PROJEKT_MIN_DECKUNG
	var max_betrag_dscr: float = floor((max_rate_dscr / ann_je_1) / 10.0) * 10.0 if ann_je_1 > 1e-9 else 0.0
	var betrag: float = minf(max_betrag_ltv, maxf(0.0, max_betrag_dscr))

	if betrag < baukosten * 0.30 or betrag < 250.0:
		return _projekt_leer("grund.deckung_zu_niedrig", zins, ertrag, ertrag_normal, ertrag_schwach)

	var rate: float = _annuitaet(betrag, zins, PROJEKT_LAUFZEIT)
	var deckung: float = ertrag / rate if rate > 1e-9 else 0.0
	if deckung < PROJEKT_MIN_DECKUNG - 0.001:
		return _projekt_leer("grund.deckung_zu_niedrig", zins, ertrag, ertrag_normal, ertrag_schwach)

	var gebuehr: float = maxf(10.0, float(RegelnLand.js_round(betrag * PROJEKT_GEBUEHR_SATZ / 10.0) * 10))
	var eigenanteil: float = maxf(0.0, baukosten - betrag) + gebuehr
	return {
		"moeglich": true,
		"grund": "",
		"eigenanteil": eigenanteil,
		"betrag": betrag,
		"zins": zins,
		"laufzeit": PROJEKT_LAUFZEIT,
		"rate": RegelnLand.runde_stellen(rate, 2),
		"ertrag": RegelnLand.runde_stellen(ertrag, 1),
		"ertrag_normal": RegelnLand.runde_stellen(ertrag_normal, 1),
		"ertrag_schwach": RegelnLand.runde_stellen(ertrag_schwach, 1),
		"p90_aktiv": p90_aktiv,
		"deckung": RegelnLand.runde_stellen(deckung, 2),
		"gebuehr": gebuehr,
	}


static func projektkredit_anlegen(s: Dictionary, ort_id: String, ang: Dictionary) -> Dictionary:
	var nl: int = int(s["nl"])
	s["nl"] = nl + 1
	var eintrag: Dictionary = {
		"id": nl,
		"art": "projekt",
		"projekt_neu": 1,
		"c": float(ang["rate"]),
		"n": int(ang["laufzeit"]),
		"rest": float(ang["betrag"]),
		"zins": float(ang["zins"]),
		"endfaellig": false,
		"ziel": ort_id,
		"start": float(ang["betrag"]),
		"zuschuss": 0.0,
		"gebuehr": float(ang.get("gebuehr", 0.0)),
		"rueckstand": 0,
		"ertrag_plan": float(ang.get("ertrag", 0.0)),
	}
	(s["loans"] as Array).append(eintrag)
	return eintrag


static func buche_monat(s: Dictionary, d_monat: Dictionary = {}, ev: Array = []) -> Dictionary:
	var z_sum: float = 0.0
	var t_sum: float = 0.0
	var neu: Array = []
	var verwertungen: Array[Dictionary] = []
	var sites: Dictionary = s["sites"]
	for x: Dictionary in s["loans"]:
		var ist_neu_proj: bool = bool(x.get("projekt_neu", 0))
		var ziel_id: String = String(x.get("ziel", ""))
		if ist_neu_proj and not sites.has(ziel_id):
			continue
		var det: Dictionary = monatsrate_details(x)
		var gesamt_rate: float = float(det["gesamt"])
		z_sum += float(det["zins"])
		t_sum += float(det["tilgung"])
		if x.has("rest"):
			x["rest"] = maxf(0.0, float(x["rest"]) - float(det["tilgung"]))
		var n_rest: int = int(x["n"]) - 1
		x["n"] = n_rest

		var verwertet: bool = false
		if ist_neu_proj and n_rest > 0 and float(x.get("rest", 0.0)) > 0.01:
			var o: Dictionary = sites[ziel_id]
			if String(o.get("st", "")) == "ok":
				var ert: Dictionary = RegelnR2.ertrag(s, o, d_monat)
				# R5: ertrag() weist Kraftwerken 0 EUR Einnahmen zu (keine Doppelzaehlung);
				# fuer die Projektkredit-Tragfaehigkeit zaehlt der reale Stromwert der erzeugten MWh minus Kosten.
				var mwh_m: float = float(ert.get("mwh_monat", 0.0))
				var wert_mwh: float = 115.0 * RegelnR2.kundenpreis_faktor(s)
				var e_tag: float = float(d_monat.get("E", 0.0)) + float(d_monat.get("expm", 0.0))
				if e_tag > 0.1:
					var erloes_tag: float = (float(d_monat.get("rev", 0.0)) + float(d_monat.get("expr", 0.0))) * 1000.0 / 30.0
					wert_mwh = clampf(erloes_tag / e_tag, 55.0, 210.0)
				var proj_netto: float = mwh_m * wert_mwh * 0.001 - float(ert.get("ausgaben", 0.0))
				if proj_netto < gesamt_rate * 0.85:
					x["rueckstand"] = int(x.get("rueckstand", 0)) + 1
				else:
					x["rueckstand"] = maxi(0, int(x.get("rueckstand", 0)) - 1)
				if int(x.get("rueckstand", 0)) >= PROJEKT_RUECKSTAND_LIMIT:
					verwertet = true
					verwertungen.append({"id": ziel_id, "n": String(o.get("n", "")), "rest": float(x.get("rest", 0.0))})
		if not verwertet and n_rest > 0 and (not x.has("rest") or float(x["rest"]) > 0.01):
			neu.append(x)
	s["loans"] = neu
	for v: Dictionary in verwertungen:
		var vid: String = String(v["id"])
		if sites.has(vid):
			# Bank verwertet das Kraftwerk ohne Nachschusspflicht der Firma (Non-Recourse).
			RegelnBauen.reisse_ab(s, sites[vid])
		ev.append({"t": "projekt_verwertet", "id": vid, "n": String(v["n"]), "rest": RegelnLand.runde_stellen(float(v["rest"]), 1)})
	return {"zinsen": z_sum, "tilgung": t_sum}


static func haftung_bei_abriss(s: Dictionary, ort_id: String) -> float:
	var abgezogen: float = 0.0
	var neu: Array = []
	for x: Dictionary in s["loans"]:
		if String(x.get("ziel", "")) == ort_id:
			if not bool(x.get("projekt_neu", 0)):
				var rest: float = float(x.get("rest", 0.0))
				s["cash"] = float(s["cash"]) - rest
				abgezogen += rest
		else:
			neu.append(x)
	s["loans"] = neu
	return abgezogen


static func darf_sondertilgung(s: Dictionary, idx: int, betrag: float = -1.0) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	var loans: Array = s["loans"]
	if idx < 0 or idx >= loans.size():
		return "grund.kredit_ungueltig"
	var x: Dictionary = loans[idx]
	var rest: float = float(x.get("rest", float(x["c"]) * float(x["n"])))
	var tilg: float = rest if betrag <= 0.0 else minf(betrag, rest)
	var gebuehr: float = tilg * 0.02 if String(x.get("art", "")) == "anleihe" else 0.0
	return RegelnBauen.darf_zahlen(s, tilg + gebuehr)


static func sondertilgung(s: Dictionary, idx: int, betrag: float = -1.0) -> bool:
	if not darf_sondertilgung(s, idx, betrag).is_empty():
		return false
	var loans: Array = s["loans"]
	var x: Dictionary = loans[idx]
	var rest: float = float(x.get("rest", float(x["c"]) * float(x["n"])))
	var tilg: float = rest if betrag <= 0.0 else minf(betrag, rest)
	var gebuehr: float = tilg * 0.02 if String(x.get("art", "")) == "anleihe" else 0.0
	s["cash"] = float(s["cash"]) - (tilg + gebuehr)
	var neu_rest: float = maxf(0.0, rest - tilg)
	if neu_rest <= 0.01:
		loans.remove_at(idx)
	else:
		x["rest"] = neu_rest
		if bool(x.get("endfaellig", false)):
			x["c"] = neu_rest * float(x["zins"]) / 12.0
		else:
			x["c"] = _annuitaet(neu_rest, float(x["zins"]), int(x["n"]))
	return true
