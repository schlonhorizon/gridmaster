# Umwelt, CO2-Grenzwerte, Luftqualitaet, Ansehen und Szenarien (Abschnitt 5).
class_name RegelnUmwelt
extends RefCounted

const FOERD_CO2_MONAT: Dictionary = {
	"tagebau": 180.0,
	"bergwerk": 95.0,
	"gasfeld": 70.0,
	"bohrinsel": 110.0,
}

const FOERD_LUFT_MALUS: Dictionary = {
	"tagebau": 7.0,
	"bergwerk": 4.0,
	"gasfeld": 2.5,
	"bohrinsel": 2.0,
	"oel": 3.5,
	"oel_g": 5.0,
}

static var _szenarien_cache: Array = []


static func szenarien() -> Array:
	if not _szenarien_cache.is_empty():
		return _szenarien_cache.duplicate(true)
	var pfad: String = "res://regeln/szenarien.json"
	if not FileAccess.file_exists(pfad):
		return []
	var txt: String = FileAccess.get_file_as_string(pfad)
	if txt.is_empty():
		return []
	var json: JSON = JSON.new()
	if json.parse(txt) == OK and json.data is Array:
		_szenarien_cache = json.data
		return _szenarien_cache.duplicate(true)
	return []


static func grenzwert(s: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 0.0
	var schw: String = String(s.get("schwierigkeit", "normal"))
	if schw == "entspannt":
		return 0.0
	var m: float = float(int(s.get("m", 0)))
	if schw == "hart":
		return RegelnLand.runde_stellen(maxf(0.18, 0.48 - m * (0.0325 / 12.0)), 3)
	return RegelnLand.runde_stellen(maxf(0.30, 0.68 - m * (0.040 / 12.0)), 3)


static func zielwert(s: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 0.0
	var schw: String = String(s.get("schwierigkeit", "normal"))
	if schw == "entspannt":
		return 0.0
	if schw == "hart":
		return 0.18
	return 0.25


static func berechne(s: Dictionary, d_tag: Dictionary = {}) -> Dictionary:
	var d: Dictionary = d_tag if not d_tag.is_empty() else RegelnBilanz._heute_gecached(s)
	var sites: Dictionary = s.get("sites", {})
	var gen_dict: Dictionary = d.get("gen", {})

	var co2_monat: float = 0.0
	var ges_mwh: float = 0.0
	for sk: String in RegelnDaten.QUELLEN:
		if sk == "bat" or sk == "psw":
			continue
		if d.has(sk):
			for v: float in d[sk]:
				ges_mwh += v * 30.0

	for id: String in gen_dict:
		if not sites.has(id):
			continue
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var co2_f: float = float(t.get("co2", 0.0))
		if co2_f <= 0.0:
			continue
		var sum_tag: float = 0.0
		for v: float in gen_dict[id]:
			if v > 0.0:
				sum_tag += v
		co2_monat += sum_tag * 30.0 * co2_f

	# Importierter Strom traegt maessigen europaeischen Mix-Anteil (0.28 t/MWh)
	if d.has("imp"):
		var imp_tag: float = 0.0
		for v: float in d["imp"]:
			imp_tag += v
		co2_monat += imp_tag * 30.0 * 0.28

	# Rohstoff-Foerderung und Oelkraftwerke belasten Umwelt & Luft
	var luft_malus: float = 0.0
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var ok: String = String(o["k"])
		if FOERD_CO2_MONAT.has(ok):
			co2_monat += float(FOERD_CO2_MONAT[ok])
		if FOERD_LUFT_MALUS.has(ok):
			luft_malus += float(FOERD_LUFT_MALUS[ok])

	var co2_je_mwh: float = co2_monat / ges_mwh if ges_mwh > 1e-6 else 0.0
	var gruen_mwh: float = float(d.get("green", 0.0)) * 30.0
	var anteil_ern: float = RegelnLand.clamp64(gruen_mwh / ges_mwh, 0.0, 1.0) if ges_mwh > 1e-6 else 0.0
	var luft: float = RegelnLand.clamp64(100.0 - co2_je_mwh * 65.0 - luft_malus, 10.0, 100.0)

	var gw: float = grenzwert(s)
	var zl: float = zielwert(s)
	var strafe: float = 0.0
	if gw > 0.0 and ges_mwh > 10.0 and co2_je_mwh > gw:
		var ueberschuss_t: float = (co2_je_mwh - gw) * ges_mwh
		var satz: float = 0.045 if String(s.get("schwierigkeit", "normal")) == "hart" else 0.025
		strafe = ueberschuss_t * satz

	var st: Dictionary = s.get("st", {})
	var ansehen: float = float(st.get("ansehen", 100.0))

	return {
		"co2_monat": RegelnLand.runde_stellen(co2_monat, 1),
		"co2_je_mwh": RegelnLand.runde_stellen(co2_je_mwh, 3),
		"anteil_erneuerbar": RegelnLand.runde_stellen(anteil_ern, 3),
		"luft": RegelnLand.runde_stellen(luft, 1),
		"grenzwert": gw,
		"ziel": zl,
		"strafe": RegelnLand.runde_stellen(strafe, 2),
		"ansehen": RegelnLand.runde_stellen(ansehen, 1),
	}


static func buche_monat(s: Dictionary, d: Dictionary, ev: Array) -> Dictionary:
	var u: Dictionary = berechne(s, d)
	if not RegelnR2.ist_r2(s):
		return u
	var st: Dictionary = s["st"]
	var ans: float = float(st.get("ansehen", 100.0))
	var strafe: float = float(u["strafe"])
	if strafe > 0.01:
		var malus: float = 10.0 if String(s.get("schwierigkeit", "normal")) == "hart" else 6.0
		ans = RegelnLand.clamp64(ans - malus, 0.0, 100.0)
		st["umwelt_verstoesse"] = int(st.get("umwelt_verstoesse", 0)) + 1
		ev.append({"t": "umwelt_strafe", "c": strafe, "co2_je_mwh": float(u["co2_je_mwh"]), "grenzwert": float(u["grenzwert"])})
	elif float(u["anteil_erneuerbar"]) >= 0.55 or (float(u["ziel"]) > 0.0 and float(u["co2_je_mwh"]) <= float(u["ziel"])):
		ans = RegelnLand.clamp64(ans + 2.0, 0.0, 100.0)
	st["ansehen"] = RegelnLand.runde_stellen(ans, 1)
	u["ansehen"] = st["ansehen"]
	return u
