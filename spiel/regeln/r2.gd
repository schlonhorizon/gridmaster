# Regelwerk 2: Groessen, Ausbauen, Schwierigkeiten, Zeit, CO2, Alterung, Entwicklung, Finanzierung, Sturmvorsorge.
# Alle Mechaniken hier sind nur aktiv, wenn s["regelwerk"] >= 2.
class_name RegelnR2
extends RefCounted

const SCHWIERIGKEITEN: Dictionary = {
	"entspannt": {
		"n": "Entspannt",
		"d": "Mehr Startgeld, faire Preise, milde Zinsen und längere Fristen.",
		"start_cash": 4800.0,
		"preis_fak": 1.08,
		"zins_fak": 0.75,
		"ausfall_strafe": 120.0,
		"frist": 13,
		"inf_bau": 0.030,
		"inf_up": 0.025,
		"inf_preis": 0.020,
		"co2_start": 15.0,
		"co2_schritt": 7.0,
		"alter_ausfall_fak": 0.6,
	},
	"normal": {
		"n": "Normal",
		"d": "Fordernde Wirtschaft mit spürbarem Kostendruck, CO₂-Preis und Alterung.",
		"start_cash": 3400.0,
		"preis_fak": 0.94,
		"zins_fak": 1.00,
		"ausfall_strafe": 240.0,
		"frist": 10,
		"inf_bau": 0.045,
		"inf_up": 0.040,
		"inf_preis": 0.015,
		"co2_start": 25.0,
		"co2_schritt": 10.0,
		"alter_ausfall_fak": 1.0,
	},
	"hart": {
		"n": "Hart",
		"d": "Knappes Kapital, hohe Zinsen, strenge Ausfallstrafen und kurze Fristen.",
		"start_cash": 2400.0,
		"preis_fak": 0.84,
		"zins_fak": 1.35,
		"ausfall_strafe": 360.0,
		"frist": 7,
		"inf_bau": 0.060,
		"inf_up": 0.055,
		"inf_preis": 0.010,
		"co2_start": 35.0,
		"co2_schritt": 14.0,
		"alter_ausfall_fak": 1.4,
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

static func baukosten_faktor(s: Dictionary) -> float:
	if not ist_r2(s):
		return 1.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr: float = float(s.get("m", 0)) / 12.0
	var fak: float = pow(1.0 + float(sd["inf_bau"]), jahr)
	if RegelnDaten.hat_faehigkeit(s, "bauplanung"):
		fak *= 0.90
	return fak


static func unterhalt_faktor(s: Dictionary) -> float:
	if not ist_r2(s):
		return 1.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr: float = float(s.get("m", 0)) / 12.0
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
	return float(RegelnLand.js_round(basis * fak / 10.0) * 10)


static func co2_preis(s: Dictionary) -> float:
	if not ist_r2(s):
		return 0.0
	var sd: Dictionary = schwierigkeit_daten(s)
	var jahr_idx: int = int(int(s.get("m", 0)) / 12)
	return float(sd["co2_start"]) + float(jahr_idx) * float(sd["co2_schritt"])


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

	var ausfall_risiko: float = 0.0
	if wert < 0.45:
		var sd: Dictionary = schwierigkeit_daten(s)
		var roh_risiko: float = RegelnLand.lerp64(0.24, 0.02, RegelnLand.clamp64((wert - 0.15) / 0.30, 0.0, 1.0))
		ausfall_risiko = RegelnLand.clamp64(roh_risiko * float(sd["alter_ausfall_fak"]), 0.0, 0.45)

	return {
		"alter": alter,
		"leben": leben,
		"wert": wert,
		"max_wert": max_wert,
		"leistung_fak": leistung_fak,
		"unterhalt_fak": unterhalt_fak,
		"ausfall_risiko": ausfall_risiko,
		"mod": mod,
	}


static func modernisierungskosten(s: Dictionary, o: Dictionary) -> float:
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
	var erg: Array[String] = []
	for k: String in RegelnDaten.ARTEN:
		var t: Dictionary = RegelnDaten.ARTEN[k]
		if t.has("b") and int(t.get("rw", 1)) <= rw:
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
	var roh: float = maxf(100.0, c_neu - c_alt * 0.72)
	if RegelnDaten.hat_faehigkeit(s, "umbau"):
		roh *= 0.85
	return float(RegelnLand.js_round(roh / 10.0) * 10)


static func ausbauzeit(s: Dictionary, o: Dictionary) -> int:
	var t_alt: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var ziel_k: String = String(t_alt.get("naechste", ""))
	if ziel_k.is_empty():
		return 1
	var t_neu: Dictionary = RegelnDaten.ARTEN[ziel_k]
	var mon: int = maxi(1, int(t_neu["mon"]) - 1)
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
	(s["proj"] as Array).append({
		"t": "ausbau",
		"id": String(o["id"]),
		"ziel": ziel_k,
		"left": dauer,
		"of": dauer,
		"c": kosten,
		"m": int(s["m"]),
	})
	return true
