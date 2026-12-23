# Regelwerk 2: Groessen, Ausbauen, Schwierigkeiten, Zeit, Alterung, Entwicklung, Finanzierung, Sturmvorsorge.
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
	var t_neu: Dictionary = RegelnDaten.ARTEN[ziel_k]
	var roh: float = maxf(100.0, float(t_neu["c"]) - float(t_alt["c"]) * 0.72)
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
	# Bestehende Leitungen muessen zur neuen Spannungsebene passen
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
