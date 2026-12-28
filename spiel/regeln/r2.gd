# Regelwerk 2: Groessen, Ausbauen, Schwierigkeiten, Zeit, CO2, Alterung, Entwicklung, Finanzierung, Sturmvorsorge.
# Alle Mechaniken hier sind nur aktiv, wenn s["regelwerk"] >= 2.
class_name RegelnR2
extends RefCounted

const SCHWIERIGKEITEN: Dictionary = {
	"entspannt": {
		"n": "Entspannt",
		"d": "Du startest mit mehr Geld, zahlst niedrigere Zinsen und hast keinen CO₂-Grenzwert.",
		"start_cash": 6200.0,
		"preis_fak": 1.10,
		"zins_fak": 0.65,
		"ausfall_strafe": 40.0,
		"frist": 13,
		"netz_mw_kosten": 6.2,
		"kw_up_fak": 0.90,
		"inf_bau": 0.036,
		"inf_up": 0.036,
		"inf_preis": 0.025,
		"co2_start": 15.0,
		"co2_schritt": 7.0,
		"alter_ausfall_fak": 0.45,
	},
	"normal": {
		"n": "Normal",
		"d": "Die Kosten steigen mit den Jahren, Kraftwerke altern und der CO₂-Grenzwert wird strenger.",
		"start_cash": 5200.0,
		"preis_fak": 1.00,
		"zins_fak": 0.92,
		"ausfall_strafe": 95.0,
		"frist": 10,
		"netz_mw_kosten": 7.8,
		"kw_up_fak": 0.94,
		"inf_bau": 0.048,
		"inf_up": 0.044,
		"inf_preis": 0.022,
		"co2_start": 20.0,
		"co2_schritt": 8.2,
		"alter_ausfall_fak": 0.80,
	},
	"hart": {
		"n": "Hart",
		"d": "Du beginnst mit knappem Geld, höheren Zinsen, strengen Ausfallstrafen und kurzen Fristen.",
		"start_cash": 4200.0,
		"preis_fak": 0.94,
		"zins_fak": 1.15,
		"ausfall_strafe": 210.0,
		"frist": 7,
		"netz_mw_kosten": 9.8,
		"kw_up_fak": 1.10,
		"inf_bau": 0.060,
		"inf_up": 0.064,
		"inf_preis": 0.010,
		"co2_start": 24.0,
		"co2_schritt": 11.0,
		"alter_ausfall_fak": 1.05,
	},
}


static func ist_r2(s: Dictionary) -> bool:
	return int(s.get("regelwerk", 1)) >= 2


static func schwierigkeit_daten(s: Dictionary) -> Dictionary:
	var key: String = String(s.get("schwierigkeit", "normal"))
	if SCHWIERIGKEITEN.has(key):
		return SCHWIERIGKEITEN[key]
	return SCHWIERIGKEITEN["normal"]


# --- Zeit, Inflation und CO2 (B2) ---

static func _inflation_jahr(s: Dictionary) -> float:
	var jahr: float = float(s.get("m", 0)) / 12.0
	if jahr <= 12.0:
		return jahr
	# Ab Jahr 13 (lange Nordland-Partien bis Jahr 20) flacht die Teuerung sanft ab,
	# damit spaete Jahre spielbar bleiben ohne die Jahre 1-12 zu veraendern.
	return 12.0 + (jahr - 12.0) * 0.45


static func baukosten_faktor(s: Dictionary) -> float:
	if not ist_r2(s):
		return 1.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr: float = _inflation_jahr(s)
	var fak: float = pow(1.0 + float(sd["inf_bau"]), jahr)
	if RegelnDaten.hat_faehigkeit(s, "bauplanung"):
		fak *= 0.90
	return fak


static func unterhalt_faktor(s: Dictionary) -> float:
	if not ist_r2(s):
		return 1.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr: float = _inflation_jahr(s)
	return pow(1.0 + float(sd["inf_up"]), jahr)


static func kundenpreis_faktor(s: Dictionary) -> float:
	if not ist_r2(s):
		return 1.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr: float = float(s.get("m", 0)) / 12.0
	return float(sd["preis_fak"]) * pow(1.0 + float(sd["inf_preis"]), jahr)


static func baukosten_fuer(s: Dictionary, k: String) -> float:
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var basis: float = float(t.get("c", 0.0))
	if not ist_r2(s):
		return basis
	var fak: float = baukosten_faktor(s)
	if String(t.get("b", "")) == "Erneuerbar" and RegelnDaten.hat_faehigkeit(s, "foerderung_sk"):
		fak *= 0.85
	fak *= RegelnBaufirmen.preisfaktor(s, k, false)
	return float(RegelnLand.js_round(basis * fak / 10.0) * 10)


static func co2_preis(s: Dictionary) -> float:
	if not ist_r2(s):
		return 0.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr_idx: int = int(int(s.get("m", 0)) / 12)
	var eff_idx: float = float(jahr_idx) if jahr_idx <= 12 else 12.0 + float(jahr_idx - 12) * 0.5
	return float(sd["co2_start"]) + eff_idx * float(sd["co2_schritt"])


static func co2_je_mwh(s: Dictionary, o: Dictionary) -> float:
	if not ist_r2(s):
		return 0.0
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var basis: float = float(t.get("co2", 0.0))
	if basis <= 0.0:
		return 0.0
	var src: String = String(t.get("src", ""))
	if src == "gas" and RegelnDaten.hat_faehigkeit(s, "gasturbine2"):
		basis *= 0.82
	if RegelnDaten.hat_faehigkeit(s, "abscheidung"):
		basis *= 0.60
	return basis


static func co2_kosten_je_mwh(s: Dictionary, o: Dictionary) -> float:
	return co2_je_mwh(s, o) * co2_preis(s)


static func reserve_abgabe(s: Dictionary) -> float:
	# Runde 6 Abschnitt 6: Dauerhaft negative Reserve kostet Regelenergie-Umlage (Tsd. EUR/Monat),
	# damit chronischer Mangel keine Rekordgewinne mehr abwirft (ab 3. Mangelmonat, >2,5 MW Defizit).
	# Wer bereits aktiv ein regelbares Kraftwerk oder einen Speicher baut, zahlt waehrend der Bauzeit nur die Haelfte.
	if not ist_r2(s):
		return 0.0
	var st: Dictionary = s.get("st", {})
	var mon: int = int(st.get("reserve_mangel_monate", 0))
	var def_mw: float = float(st.get("reserve_defizit_mw", 0.0))
	if mon < 3 or def_mw <= 2.5:
		return 0.0
	var schw: String = String(s.get("schwierigkeit", "normal"))
	var basis_abg: float = 0.0
	var max_dauer: float = 1.45
	if schw == "entspannt":
		var eff_e: float = maxf(0.0, def_mw - 12.0)
		basis_abg = eff_e * 1.5
		max_dauer = 1.2
	elif schw == "hart":
		basis_abg = def_mw * 16.0
		max_dauer = 1.8
	else:
		# Gestaffelt auf Normal: milde Warnung bei kleinem/mittlerem Defizit (6-16 MW), klare Bremse bei grossem Dauer-Defizit (>16 MW).
		var eff_n: float = maxf(0.0, def_mw - 6.0)
		basis_abg = minf(eff_n, 10.0) * 2.8 + maxf(0.0, eff_n - 10.0) * 19.5
		max_dauer = 1.25
	if basis_abg <= 0.01:
		return 0.0
	var dauer_fak: float = minf(max_dauer, 0.60 + float(mon - 2) * 0.20)
	var bau_rabatt: float = 1.0
	var sites: Dictionary = s.get("sites", {})
	for p: Dictionary in s.get("proj", []):
		var pt: String = String(p.get("t", ""))
		if pt == "site" or pt == "ausbau":
			var pid: String = String(p.get("id", ""))
			if sites.has(pid):
				var tp_r: Dictionary = RegelnDaten.ARTEN[sites[pid]["k"]]
				var src_p: String = String(tp_r.get("src", ""))
				if bool(tp_r.get("lager", 0)) or src_p == "gas" or src_p == "oel" or src_p == "kohle" or src_p == "braun" or src_p == "wasser" or src_p == "bio" or src_p == "geo" or src_p == "atom" or src_p == "bat" or src_p == "psw":
					bau_rabatt = 0.5
					break
	var erg_abg: float = basis_abg * dauer_fak * bau_rabatt * unterhalt_faktor(s)
	if schw == "entspannt":
		return minf(erg_abg, 120.0)
	if schw == "normal":
		return minf(erg_abg, 340.0)
	return erg_abg


static func aktualisiere_reserve_mangel(s: Dictionary, ev: Array = []) -> void:
	if not ist_r2(s):
		return
	var st: Dictionary = s.get("st", {})
	var sm: int = int(s.get("m", 0))
	if sm < 12 or RegelnDaten.kunden(s).is_empty():
		st["reserve_mangel_monate"] = 0
		st["reserve_defizit_mw"] = 0.0
		return
	var res_d: Dictionary = RegelnStromdaten.reserve(s)
	var res_mw: float = float(res_d.get("reserve", 0.0))
	if res_mw < -2.5:
		var mon_neu: int = int(st.get("reserve_mangel_monate", 0)) + 1
		var def_mw: float = RegelnLand.runde_stellen(absf(res_mw), 2)
		st["reserve_mangel_monate"] = mon_neu
		st["reserve_defizit_mw"] = def_mw
		if mon_neu == 2 or mon_neu == 3 or mon_neu % 6 == 0:
			ev.append({
				"t": "reserve_knapp",
				"defizit": def_mw,
				"monate": mon_neu,
				"abgabe": RegelnLand.runde_stellen(reserve_abgabe(s), 1),
			})
	else:
		var mon_alt: int = int(st.get("reserve_mangel_monate", 0))
		var mon_neu: int = maxi(0, mon_alt - 2)
		st["reserve_mangel_monate"] = mon_neu
		if mon_neu == 0:
			st["reserve_defizit_mw"] = 0.0


static func pleite_grenze(s: Dictionary) -> float:
	if not ist_r2(s):
		return -1500.0
	var schw: String = String(s.get("schwierigkeit", "normal"))
	if schw == "hart":
		return -1500.0
	var aw: float = RegelnFinanz.anlagenwert(s)
	if schw == "entspannt":
		return -minf(12000.0, maxf(3500.0, aw * 0.22))
	return -minf(7000.0, maxf(2600.0, aw * 0.14))


static func gewinnsteuer(s: Dictionary, pf_vor_steuer: float) -> float:
	# Progressive Unternehmenssteuer/Regulierungsabgabe ab 120 Tsd. EUR Monatsgewinn (gleich fuer alle Schwierigkeiten).
	if not ist_r2(s) or pf_vor_steuer <= 120.0:
		return 0.0
	var stufe1: float = minf(pf_vor_steuer - 120.0, 220.0) * 0.35
	var stufe2: float = clampf(pf_vor_steuer - 340.0, 0.0, 360.0) * 0.72
	var stufe3: float = maxf(0.0, pf_vor_steuer - 700.0) * 0.88
	return stufe1 + stufe2 + stufe3


# --- Alterung und Modernisieren (B3) ---

static func zustand(s: Dictionary, o: Dictionary) -> Dictionary:
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	if not ist_r2(s) or String(t["t"]) != "g" or bool(t.get("priv", 0)):
		return {
			"alter": 0.0,
			"leben": 0.0,
			"wert": 1.0,
			"max_wert": 1.0,
			"leistung_fak": 1.0,
			"unterhalt_fak": 1.0,
			"ausfall_risiko": 0.0,
			"mod": 0,
		}
	var leben: float = float(t.get("leben", 168))
	var alter: float = float(o.get("alter", 0.0))
	var mod: int = int(o.get("mod", 0))
	var max_wert: float = maxf(0.76, 1.0 - float(mod) * 0.08)
	var anteil: float = alter / leben if leben > 0.0 else 0.0
	var wert: float
	if anteil <= 0.25:
		wert = max_wert
	else:
		wert = RegelnLand.clamp64(max_wert - (anteil - 0.25) * (max_wert - 0.15), 0.15, max_wert)

	var leistung_fak: float = 1.0
	if wert < 0.65:
		leistung_fak = RegelnLand.lerp64(0.62, 1.0, RegelnLand.clamp64((wert - 0.15) / 0.50, 0.0, 1.0))

	var unterhalt_fak: float = 1.0
	if wert < 0.70:
		unterhalt_fak = RegelnLand.lerp64(2.2, 1.0, RegelnLand.clamp64((wert - 0.15) / 0.55, 0.0, 1.0))

	var monate_rest: float = maxf(0.0, leben - alter)
	var ausfall_risiko: float = 0.0
	# Runde 6: Niemand faellt wegen Alters aus, bevor die 24-Monate-Warnung kam und die Laufzeit abgelaufen ist.
	if alter >= leben and bool(o.get("alter_gewarnt", 0)):
		var sd: Dictionary = schwierigkeit_daten(s)
		var roh_risiko: float = RegelnLand.lerp64(0.24, 0.04, RegelnLand.clamp64((wert - 0.15) / 0.30, 0.0, 1.0))
		ausfall_risiko = RegelnLand.clamp64(roh_risiko * float(sd["alter_ausfall_fak"]), 0.0, 0.45)

	return {
		"alter": alter,
		"leben": leben,
		"monate_rest": int(ceil(monate_rest)),
		"wert": wert,
		"max_wert": max_wert,
		"leistung_fak": leistung_fak,
		"unterhalt_fak": unterhalt_fak,
		"ausfall_risiko": ausfall_risiko,
		"mod": mod,
	}


static func altern(s: Dictionary) -> Array:
	var erg: Array = []
	if not ist_r2(s):
		return erg
	var sites: Dictionary = s.get("sites", {})
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		var st_s: String = String(o.get("st", ""))
		if st_s == "bau":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) != "g" or bool(t.get("priv", 0)):
			continue
		if RegelnParks.ist_park(o) and RegelnParks.zaehle_zellen(o, "ok") <= 0:
			continue
		var z: Dictionary = zustand(s, o)
		var rest: int = int(z.get("monate_rest", 999))
		if rest <= 24:
			erg.append({
				"id": sid,
				"monate_rest": rest,
				"kosten": modernisierungskosten(s, o),
				"geplant": int(o.get("mod_geplant", -1)),
			})
	erg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["monate_rest"]) != int(b["monate_rest"]):
			return int(a["monate_rest"]) < int(b["monate_rest"])
		return String(a["id"]) < String(b["id"])
	)
	return erg


static func plane_modernisierung(s: Dictionary, ort_id: String, monat: int) -> String:
	if not ist_r2(s):
		return "grund.nur_regelwerk2"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return "grund.anderer_ort"
	var o: Dictionary = sites[ort_id]
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	if String(t["t"]) != "g" or bool(t.get("priv", 0)):
		return "grund.nicht_modernisierbar"
	if monat < 0:
		o.erase("mod_geplant")
		return ""
	var z: Dictionary = zustand(s, o)
	if int(z["mod"]) >= 2:
		return "grund.max_modernisiert"
	var sm: int = int(s.get("m", 0))
	if monat < sm:
		return "grund.monat_vergangen"
	if monat == sm:
		var g_mod: String = darf_modernisieren(s, o)
		if not g_mod.is_empty():
			return g_mod
		modernisiere(s, o)
		o.erase("mod_geplant")
		return ""
	o["mod_geplant"] = monat
	return ""


static func modernisierungskosten(s: Dictionary, o: Dictionary) -> float:
	if RegelnParks.ist_park(o):
		return RegelnParks.modernisierungskosten(s, o)
	var k: String = String(o["k"])
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var basis_c: float = baukosten_fuer(s, k)
	if basis_c <= 0.0:
		# Altes Start-Gaskraftwerk hat keinen c-Wert -> 700 Tsd. EUR Basis
		basis_c = 700.0 * baukosten_faktor(s)
	var roh: float = basis_c * 0.45
	if RegelnDaten.hat_faehigkeit(s, "umbau"):
		roh *= 0.85
	var _t_unused: Dictionary = t
	return float(RegelnLand.js_round(roh / 10.0) * 10)


static func modernisierungszeit(s: Dictionary, o: Dictionary) -> int:
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var mon: int = maxi(1, int(ceil(float(t.get("mon", 2)) * 0.5)))
	if RegelnDaten.hat_faehigkeit(s, "umbau") and mon > 1:
		mon -= 1
	return mon


static func darf_modernisieren(s: Dictionary, o: Dictionary) -> String:
	if not ist_r2(s):
		return "grund.nur_regelwerk2"
	if String(o.get("st", "")) != "ok":
		return "grund.ort_nicht_bereit"
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	if String(t["t"]) != "g" or bool(t.get("priv", 0)):
		return "grund.nicht_modernisierbar"
	var z: Dictionary = zustand(s, o)
	if int(z["mod"]) >= 2:
		return "grund.max_modernisiert"
	if float(z["wert"]) >= 0.85 and float(z["alter"]) < 24.0:
		return "grund.noch_neu"
	return RegelnBauen.darf_zahlen(s, modernisierungskosten(s, o))


static func modernisiere(s: Dictionary, o: Dictionary) -> bool:
	if not darf_modernisieren(s, o).is_empty():
		return false
	var kosten: float = modernisierungskosten(s, o)
	var dauer: int = modernisierungszeit(s, o)
	s["cash"] = float(s["cash"]) - kosten
	o["st"] = "umbau"
	(s["proj"] as Array).append({
		"t": "mod",
		"id": String(o["id"]),
		"left": dauer,
		"of": dauer,
		"c": kosten,
		"m": int(s["m"]),
	})
	return true


# --- Groessen und Ausbauen (B1) ---

static func bauarten(s: Dictionary) -> Array[String]:
	var rw: int = int(s.get("regelwerk", 1))
	const VERALTET_R2: Array[String] = ["wind", "wind_m", "wind_g", "solar", "solar_m", "solar_g", "off", "off_g", "wasser_m", "wasser_g"]
	var erg: Array[String] = []
	for k: String in RegelnDaten.ARTEN:
		var t: Dictionary = RegelnDaten.ARTEN[k]
		if t.has("b") and int(t.get("rw", 1)) <= rw:
			if rw >= 2 and VERALTET_R2.has(k):
				continue
			erg.append(k)
	return erg


static func groessen_fuer(basis: String) -> Array[String]:
	var eintraege: Array = []
	for k: String in RegelnDaten.ARTEN:
		var t: Dictionary = RegelnDaten.ARTEN[k]
		if t.has("b") and String(t.get("modell", "")) == basis:
			eintraege.append({"k": k, "stufe": int(t.get("stufe", 1))})
	eintraege.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["stufe"]) < int(b["stufe"]))
	var erg: Array[String] = []
	for e: Dictionary in eintraege:
		erg.append(String(e["k"]))
	return erg


static func ausbaukosten(s: Dictionary, o: Dictionary) -> float:
	var t_alt: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var ziel_k: String = String(t_alt.get("naechste", ""))
	if ziel_k.is_empty():
		return 0.0
	var c_neu: float = baukosten_fuer(s, ziel_k)
	var c_alt: float = baukosten_fuer(s, String(o["k"]))
	# Ausbau spart Netzanschluss, Gruendung und Flaeche (guenstiger als Neubau der Differenz).
	var roh: float = maxf(100.0, (c_neu - c_alt) * 0.96)
	if RegelnDaten.hat_faehigkeit(s, "umbau"):
		roh *= 0.85
	return float(RegelnLand.js_round(roh / 10.0) * 10)


static func ausbauzeit(s: Dictionary, o: Dictionary) -> int:
	var t_alt: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var ziel_k: String = String(t_alt.get("naechste", ""))
	if ziel_k.is_empty():
		return 1
	var t_neu: Dictionary = RegelnDaten.ARTEN[ziel_k]
	var mon: int = maxi(1, int(t_neu["mon"]) - 2)
	mon = RegelnBauen.bauzeit(s, mon)
	if RegelnDaten.hat_faehigkeit(s, "umbau") and mon > 1:
		mon -= 1
	return mon


static func darf_ausbauen(s: Dictionary, o: Dictionary) -> String:
	if not ist_r2(s):
		return "grund.nur_regelwerk2"
	if String(o.get("st", "")) != "ok":
		return "grund.ort_nicht_bereit"
	var t_alt: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var ziel_k: String = String(t_alt.get("naechste", ""))
	if ziel_k.is_empty():
		return "grund.kein_ausbau"
	var t_neu: Dictionary = RegelnDaten.ARTEN[ziel_k]
	if t_neu.has("skill") and not RegelnDaten.hat_faehigkeit(s, String(t_neu["skill"])):
		return "grund.braucht_faehigkeit|%s" % String(t_neu["skill"])
	var platz_grund: String = RegelnBauen.darf_bauen(s, ziel_k, float(o["x"]), float(o["z"]), "", String(o["id"]))
	if not platz_grund.is_empty():
		return platz_grund
	var neu_lv: Array = t_neu["lv"]
	for l: Dictionary in RegelnDaten.leitungen_von(s, String(o["id"])):
		if not neu_lv.has(int(l["v"])):
			return "grund.spannung_passt_nicht"
	return RegelnBauen.darf_zahlen(s, ausbaukosten(s, o))


static func baue_aus(s: Dictionary, o: Dictionary) -> bool:
	if not darf_ausbauen(s, o).is_empty():
		return false
	var t_alt: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var ziel_k: String = String(t_alt["naechste"])
	var kosten: float = ausbaukosten(s, o)
	var dauer: int = ausbauzeit(s, o)
	s["cash"] = float(s["cash"]) - kosten
	o["st"] = "umbau"
	var p_aus: Dictionary = {
		"t": "ausbau",
		"id": String(o["id"]),
		"ziel": ziel_k,
		"left": dauer,
		"of": dauer,
		"c": kosten,
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_aus)
	(s["proj"] as Array).append(p_aus)
	return true


# --- Preise, Verlauf und Ertrag je Ort/Kraftwerk (B6) ---

static func monatsverlauf_details(s: Dictionary, d: Dictionary, zinsen: float, tilgung: float, roh_monat: Dictionary = {}, umw_monat: Dictionary = {}) -> Dictionary:
	var srv_sum: float = 0.0
	var imp_sum: float = 0.0
	var exp_sum: float = 0.0
	if d.has("srv_sum_mix"):
		srv_sum = float(d["srv_sum_mix"])
		imp_sum = float(d["imp_sum_mix"])
		exp_sum = float(d["exp_sum_mix"])
	else:
		var srv_arr: Array = d["srv"]
		var imp_arr: Array = d["imp"]
		var exp_arr: Array = d["exp"]
		for h: int in range(24):
			srv_sum += float(srv_arr[h])
			imp_sum += float(imp_arr[h])
			exp_sum += float(exp_arr[h])

	var eigen_mwh: float = 0.0
	for src_k: String in ["solar", "wind", "wasser", "bio", "geo", "atom", "braun", "kohle", "gas", "oel"]:
		if d.has(src_k):
			var arr: Array = d[src_k]
			for h: int in range(24):
				eigen_mwh += float(arr[h])

	var rev: float = float(d["rev"]) + float(RegelnOekostrom.tarif_netto_tsd(s, d)["delta"])
	var expr: float = float(d["expr"])
	var fuels: float = float(d["fuels"])
	var co2c: float = float(d.get("co2c", 0.0))
	var impc: float = float(d["impc"])
	var ppa: float = float(d["ppa"])
	var comp: float = float(d["comp"])
	var lossc: float = float(d["lossc"])
	var fix_ges: float = RegelnDaten.fixkosten(s)
	var unterhalt: float = maxf(0.0, fix_ges - zinsen - tilgung)
	var roh_verk: float = float(roh_monat.get("verkauf_erloes", 0.0))
	var roh_ersp: float = float(roh_monat.get("ersparnis", 0.0))
	var roh_transp: float = float(roh_monat.get("transport", 0.0))
	var umw_strafe: float = float(umw_monat.get("strafe", 0.0))
	var res_abg: float = reserve_abgabe(s)
	var pf_vor: float = rev + expr + roh_verk + roh_ersp - fuels - co2c - impc - ppa - comp - lossc - roh_transp - umw_strafe - res_abg - fix_ges
	var steuer: float = gewinnsteuer(s, pf_vor + float(roh_monat.get("steuer_korrektur", 0.0)))

	var kw_up: float = 0.0
	var up_fak: float = unterhalt_faktor(s)
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) == "g" and String(o["st"]) == "ok":
			kw_up += float(t.get("up", 0.0)) * up_fak * float(zustand(s, o)["unterhalt_fak"])

	var kunde_avg: float = rev / (srv_sum * 0.03) if srv_sum > 1e-6 else 0.0
	var einkauf_avg: float = impc / (imp_sum * 0.03) if imp_sum > 1e-6 else 0.0
	var verkauf_avg: float = expr / (exp_sum * 0.03) if exp_sum > 1e-6 else 0.0
	var eigen_avg: float = (fuels + co2c + ppa + kw_up) / (eigen_mwh * 0.03) if eigen_mwh > 1e-6 else 0.0

	var bil: Dictionary = RegelnBilanz.bilanz(s, 12.0, false)
	var bmax: float = float(bil["bedarf_max"])
	var reserve: float = float(bil["sicher"]) - bmax

	return {
		"einnahmen": {
			"strom": RegelnLand.runde_stellen(rev, 2),
			"export": RegelnLand.runde_stellen(expr, 2),
			"rohstoffe": RegelnLand.runde_stellen(roh_verk, 2),
		},
		"ausgaben": {
			"brennstoff": RegelnLand.runde_stellen(maxf(0.0, fuels - roh_ersp), 2),
			"co2": RegelnLand.runde_stellen(co2c, 2),
			"import": RegelnLand.runde_stellen(impc, 2),
			"ppa": RegelnLand.runde_stellen(ppa, 2),
			"ausfall": RegelnLand.runde_stellen(comp, 2),
			"verlust": RegelnLand.runde_stellen(lossc, 2),
			"transport": RegelnLand.runde_stellen(roh_transp, 2),
			"umwelt": RegelnLand.runde_stellen(umw_strafe, 2),
			"reserve": RegelnLand.runde_stellen(res_abg, 2),
			"unterhalt": RegelnLand.runde_stellen(unterhalt, 2),
			"zinsen": RegelnLand.runde_stellen(zinsen, 2),
			"tilgung": RegelnLand.runde_stellen(tilgung, 2),
			"steuer": RegelnLand.runde_stellen(steuer, 2),
		},
		"rohstoffe": roh_monat.get("details", {}),
		"umwelt": {
			"co2_monat": float(umw_monat.get("co2_monat", 0.0)),
			"co2_je_mwh": float(umw_monat.get("co2_je_mwh", 0.0)),
			"anteil_erneuerbar": float(umw_monat.get("anteil_erneuerbar", 0.0)),
			"luft": float(umw_monat.get("luft", 100.0)),
			"grenzwert": float(umw_monat.get("grenzwert", 0.0)),
		},
		"preise": {
			"kunde_avg": RegelnLand.runde_stellen(kunde_avg, 1),
			"einkauf_avg": RegelnLand.runde_stellen(einkauf_avg, 1),
			"verkauf_avg": RegelnLand.runde_stellen(verkauf_avg, 1),
			"eigen_avg": RegelnLand.runde_stellen(eigen_avg, 1),
			"gas": int(s["px"]["gas"]),
			"kohle": int(s["px"]["kohle"]),
			"co2": RegelnLand.runde_stellen(co2_preis(s), 1),
		},
		"bedarf_max": RegelnLand.runde_stellen(bmax, 2),
		"reserve": RegelnLand.runde_stellen(reserve, 2),
		"imp_mwh": RegelnLand.runde_stellen(imp_sum * 30.0, 1),
		"exp_mwh": RegelnLand.runde_stellen(exp_sum * 30.0, 1),
	}


static func ertrag(s: Dictionary, o: Dictionary, d_vorgabe: Dictionary = {}) -> Dictionary:
	var d: Dictionary = RegelnNetz.heute(s) if d_vorgabe.is_empty() else d_vorgabe
	var id: String = String(o["id"])
	var k: String = String(o["k"])
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var tt: String = String(t["t"])
	var r2: bool = ist_r2(s)
	var up_fak: float = unterhalt_faktor(s) if r2 else 1.0

	if tt == "c":
		var l_sum: float = 0.0
		var s_sum: float = 0.0
		var u_sum: float = 0.0
		if d.has("cust_mix") and (d["cust_mix"] as Dictionary).has(id):
			var cm: Dictionary = d["cust_mix"][id]
			l_sum = float(cm["l"])
			s_sum = float(cm["s"])
			u_sum = float(cm["u"])
		else:
			var cust: Dictionary = d.get("cust", {})
			if cust.has(id):
				var la: Array = cust[id]["l"]
				var sa: Array = cust[id]["s"]
				for h: int in range(24):
					var lv: float = float(la[h])
					var sv: float = float(sa[h])
					l_sum += lv
					s_sum += sv
					if lv - sv > 0.01:
						u_sum += lv - sv
		var basis_pr: float = float(o["pr"]) if (o.has("pr") and float(o["pr"]) != 0.0) else float(t["pr"])
		var gv: Dictionary = RegelnIdeen.vertrag_fuer_kunde(s, id) if r2 else {}
		var zuf_fak: float = RegelnRohstoffe.dorf_zufriedenheit_faktor(s, o) if r2 else 1.0
		var nf_preis_fak: float = RegelnNotfall.kunde_preis_faktor(s, o) if r2 else 1.0
		var pr_eff: float = basis_pr * (kundenpreis_faktor(s) if r2 else 1.0) * (1.0 + float(gv.get("bonus", 0.0))) * zuf_fak * nf_preis_fak
		var strafe: float = (float(schwierigkeit_daten(s)["ausfall_strafe"]) if r2 else 150.0) * float(gv.get("strafe_fak", 1.0))
		var ein: float = s_sum * pr_eff * 0.03
		if r2 and bool(o.get("on", 0)) and RegelnOekostrom.tarif_von(o) == "gruen":
			var gr_b: Dictionary = RegelnOekostrom.berechne(s, d)
			var gr_orte: Dictionary = gr_b.get("orte", {})
			if gr_orte.has(id):
				var gr_i: Dictionary = gr_orte[id]
				var br_mwh: float = float(gr_i["braucht"])
				var pr_oeko: float = basis_pr * kundenpreis_faktor(s)
				if float(gr_i["anteil"]) >= 0.95:
					ein += br_mwh * pr_oeko * RegelnOekostrom.GRUEN_AUFSCHLAG * 0.001
				else:
					ein -= br_mwh * pr_oeko * RegelnOekostrom.GRUEN_MALUS * 0.001
		var netz_mw: float = float(schwierigkeit_daten(s).get("netz_mw_kosten", 4.0)) if r2 else 4.0
		var aus_up: float = float(o["mw"]) * netz_mw * up_fak if bool(o.get("on", 0)) else 0.0
		var aus_comp: float = u_sum * strafe * 0.03
		return {
			"id": id,
			"art": "kunde",
			"einnahmen": ein,
			"ausgaben": aus_up + aus_comp,
			"unterhalt": aus_up,
			"ausfall": aus_comp,
			"netto": ein - aus_up - aus_comp,
			"mwh_monat": s_sum * 30.0,
			"auslastung": s_sum / l_sum if l_sum > 1e-6 else 0.0,
		}

	if tt == "g":
		# Runde 5: Kraftwerke haben KEINE eigenen Einnahmen (keine Doppelzaehlung mit Kunden).
		var gen_dict: Dictionary = d.get("gen", {})
		var mwh_tag: float = 0.0
		if gen_dict.has(id):
			for v: float in gen_dict[id]:
				mwh_tag += v
		var mw_nenn: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t["mw"])
		var z: Dictionary = zustand(s, o)
		var f_mc: float = RegelnDaten.brennstoff_kosten_je_mwh(s, o)
		var c_mc: float = co2_kosten_je_mwh(s, o) if r2 else 0.0
		var brenn: float = 0.0
		var ppa_k: float = 0.0
		if bool(t.get("priv", 0)):
			ppa_k = mwh_tag * f_mc * 0.03
		else:
			brenn = mwh_tag * f_mc * 0.03
		var co2_k: float = mwh_tag * c_mc * 0.03
		var basis_up_g: float = RegelnParks.unterhalt_basis(s, o) if (r2 and RegelnParks.ist_park(o)) else float(t.get("up", 0.0))
		var kw_up_fak: float = float(schwierigkeit_daten(s).get("kw_up_fak", 1.0)) if r2 else 1.0
		var off_fak: float = 2.0 if (r2 and String(t.get("modell", "")) == "off" and int(t.get("stufe", 1)) == 1) else 1.0
		var up_k: float = basis_up_g * kw_up_fak * off_fak * up_fak * float(z["unterhalt_fak"]) if String(o["st"]) == "ok" else 0.0
		var ausgaben: float = brenn + ppa_k + co2_k + up_k
		var mwh_monat: float = mwh_tag * 30.0
		var kosten_mwh: float = (ausgaben * 1000.0) / mwh_monat if mwh_monat > 1e-6 else 0.0

		var up_frisch: float = basis_up_g * kw_up_fak * off_fak * up_fak
		var ersparnis_mod: float = maxf(0.0, up_k - up_frisch)
		var empfehlung: String = "ok"
		if r2 and not bool(t.get("priv", 0)):
			if int(z["mod"]) >= 2 and float(z["wert"]) < 0.55:
				empfehlung = "ersetzen"
			elif float(z["wert"]) < 0.60:
				empfehlung = "modernisieren"

		return {
			"id": id,
			"art": "erzeuger",
			"einnahmen": 0.0,
			"ausgaben": ausgaben,
			"brennstoff": brenn,
			"ppa": ppa_k,
			"co2": co2_k,
			"unterhalt": up_k,
			"netto": -ausgaben,
			"mwh_monat": mwh_monat,
			"kosten_je_mwh": kosten_mwh,
			"auslastung": mwh_tag / (24.0 * mw_nenn) if mw_nenn > 0.0 else 0.0,
			"zustand": float(z["wert"]),
			"ersparnis_mod": ersparnis_mod,
			"empfehlung": empfehlung,
		}

	if tt == "n":
		var gen_dict: Dictionary = d.get("gen", {})
		var imp_tag: float = 0.0
		var exp_tag: float = 0.0
		if gen_dict.has(id):
			for v: float in gen_dict[id]:
				if v > 0.0:
					imp_tag += v
				elif v < 0.0:
					exp_tag += -v
		# Import/Export sauber auf alle aktiven Netzanschluesse aufteilen (keine Doppelzaehlung bei mehreren)
		var imp_ges: float = 0.0
		var exp_ges: float = 0.0
		var aktive_n: int = 0
		var sites: Dictionary = s.get("sites", {})
		for nid: String in sites:
			var no: Dictionary = sites[nid]
			if String(RegelnDaten.ARTEN[no["k"]]["t"]) == "n" and String(no.get("st", "")) == "ok":
				aktive_n += 1
				if gen_dict.has(nid):
					for nv: float in gen_dict[nid]:
						if nv > 0.0:
							imp_ges += nv
						elif nv < 0.0:
							exp_ges += -nv
		var imp_ant: float = imp_tag / imp_ges if imp_ges > 1e-6 else (1.0 / float(aktive_n) if aktive_n > 0 else 0.0)
		var exp_ant: float = exp_tag / exp_ges if exp_ges > 1e-6 else (1.0 / float(aktive_n) if aktive_n > 0 else 0.0)
		var ein_exp: float = float(d["expr"]) * exp_ant
		var aus_imp: float = float(d["impc"]) * imp_ant
		var z_n: Dictionary = zustand(s, o) if r2 else {"unterhalt_fak": 1.0}
		var up_n_node: float = float(t.get("up", 0.0)) * up_fak * float(z_n["unterhalt_fak"]) if String(o["st"]) == "ok" else 0.0
		return {
			"id": id,
			"art": "grenze",
			"einnahmen": ein_exp,
			"ausgaben": aus_imp + up_n_node,
			"unterhalt": up_n_node,
			"netto": ein_exp - aus_imp - up_n_node,
			"mwh_monat": (imp_tag + exp_tag) * 30.0,
			"auslastung": (imp_tag + exp_tag) / (24.0 * float(t["mw"])) if float(t["mw"]) > 0.0 else 0.0,
		}

	var z_k: Dictionary = zustand(s, o) if r2 else {"unterhalt_fak": 1.0}
	var basis_up_n: float = RegelnParks.unterhalt_basis(s, o) if (r2 and RegelnParks.ist_park(o)) else float(t.get("up", 0.0))
	var up_n: float = basis_up_n * up_fak * float(z_k["unterhalt_fak"]) if String(o["st"]) == "ok" else 0.0
	var ausl_tr: float = 0.0
	if t.has("tr") and (d.get("tr", {}) as Dictionary).has(id):
		var cap_tr: float = float(t["tr"]) * (1.5 if RegelnDaten.hat_faehigkeit(s, "trafo") else 1.0)
		var max_tr: float = 0.0
		for v: float in d["tr"][id]:
			if v > max_tr:
				max_tr = v
		ausl_tr = max_tr / cap_tr if cap_tr > 0.0 else 0.0
	return {
		"id": id,
		"art": "netz",
		"einnahmen": 0.0,
		"ausgaben": up_n,
		"unterhalt": up_n,
		"netto": -up_n,
		"auslastung": ausl_tr,
	}


static func firmenkosten_netto(s: Dictionary, d: Dictionary) -> float:
	# Alle Firmenposten, die nicht zu einem einzelnen Ort gehoeren:
	# Verwaltung/Felder, Leitungsunterhalt, Netzverluste, Importvertrags-Grundgebuehr,
	# Kreditraten, Rohstoff-Netto, Umweltstrafe und Gewinnsteuer.
	# Summe(ertrag(s, o, d).netto fuer alle Orte) + firmenkosten_netto(s, d) == Monatsergebnis.
	var r2: bool = ist_r2(s)
	var up_fak: float = unterhalt_faktor(s) if r2 else 1.0
	var verwaltung: float = (34.0 + float((s["own"] as Array).size()) * 8.0) * up_fak
	var leitungen_up: float = 0.0
	for l: Dictionary in s.get("lines", []):
		if String(l["st"]) == "ok":
			leitungen_up += RegelnDaten.leitung_unterhalt_wert(s, l, up_fak)
	var kredite: float = RegelnFinanz.monatsrate_summe(s) if r2 else 0.0
	if not r2:
		for x: Dictionary in s.get("loans", []):
			kredite += float(x["c"])
	var vertrag_gb: float = RegelnHandel.vertrag_grundgebuehr(s) if r2 else 0.0
	var verlust_k: float = float(d.get("lossc", 0.0))
	var netto: float = -(verwaltung + leitungen_up + kredite + vertrag_gb + verlust_k)
	if r2:
		var roh_res: Dictionary = RegelnRohstoffe.berechne_monat(s, d, false)
		var umw_res: Dictionary = RegelnUmwelt.berechne(s, d)
		var oeko_res: Dictionary = RegelnOekostrom.tarif_netto_tsd(s, d)
		var res_abg: float = reserve_abgabe(s)
		var vor_steuer: float = (
			float(d["rev"]) + float(d["expr"])
			- float(d["fuels"]) - float(d.get("co2c", 0.0))
			- float(d["impc"]) - float(d["ppa"])
			- float(d["comp"]) - float(d["lossc"])
			- RegelnDaten.fixkosten(s)
			+ float(roh_res["netto"]) - float(umw_res["strafe"]) + float(oeko_res["delta"]) - res_abg
		)
		var steuer: float = gewinnsteuer(s, vor_steuer + float(roh_res.get("steuer_korrektur", 0.0)))
		netto += float(roh_res["netto"]) - float(umw_res["strafe"]) - res_abg - steuer
	return netto


# --- Sturmvorsorge (B7) ---

static func sturm_vorlauf(s: Dictionary) -> Dictionary:
	var sm: int = int(s["m"])
	var rest: int
	if ist_r2(s):
		var naechster: int = int(s.get("naechster_sturm", 31))
		rest = maxi(0, naechster - sm)
	else:
		var m_mod: int = sm % 12
		rest = (7 - m_mod + 12) % 12
	var aktiv: bool = rest <= 2 and (s["lines"] as Array).size() >= 2
	return {
		"aktiv": aktiv,
		"monate": rest,
		"sturm_jetzt": rest == 0 and aktiv,
		"bereitschaft": int(s.get("bereitschaft", 0)),
		"kosten_je_trupp": 40.0,
	}


static func sturm_gewicht_leitung(s: Dictionary, l: Dictionary) -> float:
	if bool(l.get("kabel", 0)):
		return 0.0
	var base: float = float(l["d"]) * RegelnDaten.STURM_GEWICHT[int(l["v"])]
	if not ist_r2(s):
		return base
	var sites: Dictionary = s["sites"]
	var a: Dictionary = sites[l["a"]]
	var b: Dictionary = sites[l["b"]]
	var mx: float = (float(a["x"]) + float(b["x"])) * 0.5
	var mz: float = (float(a["z"]) + float(b["z"])) * 0.5
	var wind_fak: float = RegelnLand.wind(mx, mz)
	var verst_fak: float = 0.25 if bool(l.get("verstaerkt", 0)) else 1.0
	# Runde 6: Alte und lange ueberlastete Leitungen sind deutlich sturmgefaehrdeter.
	var alter_m: float = float(l.get("alter", 0.0))
	var alter_fak: float = 1.0 + RegelnLand.clamp64((alter_m - 36.0) / 84.0, 0.0, 1.6)
	var ueber_m: float = float(l.get("ueberlast_monate", 0.0))
	var ueber_fak: float = 1.0 + RegelnLand.clamp64(ueber_m * 0.35, 0.0, 2.2)
	return base * wind_fak * verst_fak * alter_fak * ueber_fak


static func verstaerken_kosten(s: Dictionary, l: Dictionary) -> float:
	var roh: float = RegelnBauen.leitungskosten(float(l["d"]), int(l["v"]), s) * 0.35
	return maxf(25.0, float(RegelnLand.js_round(roh / 5.0) * 5))


static func darf_verstaerken(s: Dictionary, l: Dictionary) -> String:
	if not ist_r2(s):
		return "grund.nur_regelwerk2"
	if String(l.get("st", "")) != "ok":
		return "grund.leitung_nicht_bereit"
	if bool(l.get("verstaerkt", 0)):
		return "grund.schon_verstaerkt"
	return RegelnBauen.darf_zahlen(s, verstaerken_kosten(s, l))


static func verstaerke_leitung(s: Dictionary, l: Dictionary) -> bool:
	if not darf_verstaerken(s, l).is_empty():
		return false
	s["cash"] = float(s["cash"]) - verstaerken_kosten(s, l)
	l["verstaerkt"] = 1
	return true


static func sturm_bereitschaft(s: Dictionary, anzahl: int) -> bool:
	if not ist_r2(s):
		return false
	var max_t: int = RegelnDaten.bautrupps(s)
	s["bereitschaft"] = clampi(anzahl, 0, max_t)
	return true


static func gefaehrdet(s: Dictionary) -> Array:
	var aktive: Array = []
	for l: Dictionary in s["lines"]:
		if String(l["st"]) == "ok":
			aktive.append(l)
	if aktive.is_empty():
		return []
	var fak: float = 0.5 if RegelnDaten.hat_faehigkeit(s, "sturm") else 1.0
	var treffer_erw: int = maxi(1, RegelnLand.js_round((1.0 + float(aktive.size()) / 14.0) * fak))
	if ist_r2(s):
		treffer_erw = mini(2 if RegelnDaten.hat_faehigkeit(s, "sturm") else 3, treffer_erw)
	var gewichte: PackedFloat64Array = PackedFloat64Array()
	gewichte.resize(aktive.size())
	var summe: float = 0.0
	for i: int in range(aktive.size()):
		var w: float = sturm_gewicht_leitung(s, aktive[i])
		gewichte[i] = w
		summe += w

	var erg: Array = []
	for i: int in range(aktive.size()):
		var l: Dictionary = aktive[i]
		var anteil: float = gewichte[i] / summe if summe > 0.0 else 0.0
		var risiko: float = 1.0 - pow(maxf(0.0, 1.0 - anteil), float(treffer_erw))
		erg.append({
			"id": int(l["id"]),
			"a": String(l["a"]),
			"b": String(l["b"]),
			"v": int(l["v"]),
			"d": float(l["d"]),
			"risiko": RegelnLand.runde_stellen(risiko, 3),
			"verstaerkt": bool(l.get("verstaerkt", 0)),
			"kosten_verstaerken": verstaerken_kosten(s, l),
		})
	erg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["risiko"]) > float(b["risiko"]))
	return erg

