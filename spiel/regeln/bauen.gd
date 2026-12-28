# Bauen, Leitungsplanung, Felder, Firma, Kredite, Vertraege und Anfragen.
class_name RegelnBauen
extends RefCounted

const KURZNAME: Dictionary = {
	"uw": "Umspannwerk",
	"uw3": "Großumspannwerk",
	"sp": "Schaltpunkt",
	"abzw": "Abzweig",
	"wind": "Windpark",
	"solar": "Solarpark",
	"windpark": "Windpark",
	"solarpark": "Solarpark",
	"seepark": "Seewindpark",
	"pw": "Windpark (fremd)",
	"ps": "Solarpark (fremd)",
	"off": "Seewind",
	"bat": "Speicher",
}


static func bauzeit(s: Dictionary, monate: int) -> int:
	var m: int = monate
	if RegelnDaten.hat_faehigkeit(s, "fertig") and m > 1:
		m -= 1
	return RegelnBaufirmen.bauzeit_anpassen(s, m)


static func darf_zahlen(s: Dictionary, kosten: float) -> String:
	if bool(s.get("over", 0)):
		return "grund.spiel_beendet"
	var geld: float = float(s["cash"])
	if geld < kosten:
		return "grund.kein_geld|%d" % int(ceil(kosten - geld))
	return ""


static func wasserstellen(s: Dictionary) -> Array:
	var erg: Array = []
	var sites: Dictionary = s.get("sites", {})
	var own: Array = s.get("own", [])
	for ws_v: Variant in RegelnLand.wasserstellen_karte():
		if not (ws_v is Dictionary):
			continue
		var ws: Dictionary = ws_v
		var wid: String = String(ws.get("id", ""))
		var wx: float = float(ws["x"])
		var wz: float = float(ws["z"])
		var groesse: String = String(ws.get("groesse", "wasser"))
		if not RegelnDaten.ARTEN.has(groesse):
			groesse = "wasser"
		var t: Dictionary = RegelnDaten.ARTEN[groesse]
		var belegt: bool = false
		for sid: String in sites:
			var o: Dictionary = sites[sid]
			if String(o.get("wasserstelle", "")) == wid:
				belegt = true
				break
			if String(RegelnDaten.ARTEN[o["k"]].get("modell", "")) == "wasser" and RegelnLand.hypot(float(o["x"]) - wx, float(o["z"]) - wz) < 5.0:
				belegt = true
				break
		var f_ws: Variant = RegelnLand.feld_bei(wx, wz)
		var feld_ok: bool = (f_ws is String) and own.has(f_ws)
		erg.append({
			"id": wid,
			"x": wx,
			"z": wz,
			"winkel": float(ws.get("winkel", 0.0)),
			"groesse": groesse,
			"frei": (not belegt) and feld_ok,
			"hoechst_mw": float(t.get("mw", 10.0)),
			"kosten": RegelnR2.baukosten_fuer(s, groesse),
		})
	return erg


static func darf_bauen(s: Dictionary, k: String, x: float, z: float, fuer: String = "", ignorier_ort: String = "") -> String:
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var r2: bool = RegelnR2.ist_r2(s)
	if int(t.get("rw", 1)) > int(s.get("regelwerk", 1)):
		return "grund.nur_regelwerk2"
	if fuer.is_empty() and ignorier_ort.is_empty():
		var bf_grund: String = RegelnBaufirmen.darf_bauen_mit_firma(s, k)
		if not bf_grund.is_empty():
			return bf_grund
	var own: Array = s["own"]
	var ist_wasser: bool = k == "wasser" or String(t.get("modell", "")) == "wasser"
	var ws_list: Array = RegelnLand.wasserstellen_karte() if r2 else []
	if r2 and ist_wasser and not ws_list.is_empty():
		var ws: Dictionary = RegelnLand.finde_wasserstelle(x, z, 4.5)
		if ws.is_empty():
			return "grund.nur_wasserstelle"
		var f_ws: Variant = RegelnLand.feld_bei(float(ws["x"]), float(ws["z"]))
		if not (f_ws is String) or not own.has(f_ws):
			return "grund.feld_fremd"
		var wid: String = String(ws.get("id", ""))
		var sites_ws: Dictionary = s["sites"]
		for sid: String in sites_ws:
			if sid == ignorier_ort:
				continue
			var o_ws: Dictionary = sites_ws[sid]
			if String(o_ws.get("wasserstelle", "")) == wid:
				return "grund.zu_nah|%s" % String(o_ws["n"])
			if String(RegelnDaten.ARTEN[o_ws["k"]].get("modell", "")) == "wasser" and RegelnLand.hypot(float(o_ws["x"]) - float(ws["x"]), float(o_ws["z"]) - float(ws["z"])) < 5.0:
				return "grund.zu_nah|%s" % String(o_ws["n"])
		return ""
	var f: Variant = RegelnLand.feld_bei(x, z)
	if not (f is String) or not own.has(f):
		return "grund.feld_fremd"
	var f_id: String = f
	var felder: Dictionary = RegelnLand.karte()["felder"]
	var feld_typ: String = String(felder[f_id]["t"])
	var y: float = RegelnLand.hoehe(x, z)
	var meer: bool = y < -1.4
	if k == "off" or String(t.get("modell", "")) == "off" or bool(t.get("meer", 0)):
		if not meer:
			return "grund.nur_meer"
	elif ist_wasser:
		if r2:
			return "grund.nur_wasserstelle"
		var fd_val: float = RegelnLand.fluss_abstand(x, z)
		if fd_val > 8.0 or fd_val < 3.4:
			return "grund.nur_fluss"
		if feld_typ != "G" and feld_typ != "S":
			return "grund.nur_fluss_berg"
	else:
		if meer:
			return "grund.nicht_wasser"
		if not bool(t.get("kueste", 0)) and RegelnLand.fluss_abstand(x, z) < 4.2 + float(t["r"]) * 0.5:
			return "grund.zu_nah_fluss"
	if bool(t.get("kueste", 0)) and not RegelnLand.ist_kueste(x, z):
		return "grund.nur_kueste"
	if t.has("feld") and feld_typ != String(t["feld"]):
		return "grund.nur_hochtal" if String(t["feld"]) == "G" else "grund.nur_kohle"
	if t.has("vork"):
		var vk_name: String = String(t["vork"])
		var vk: Dictionary = RegelnLand.vorkommen(x, z)
		if vk_name == "gas_oel":
			if maxf(float(vk["gas"]), float(vk["oel"])) < 0.30:
				return "grund.kein_vorkommen|%s" % vk_name
		elif float(vk.get(vk_name, 0.0)) < 0.30:
			return "grund.kein_vorkommen|%s" % vk_name
	if bool(t.get("ww", 0)) and not RegelnLand.hat_wasser(x, z):
		return "grund.braucht_wasser"
	var r_neu: float = float(t["r"])
	var r2_kompakt: bool = RegelnR2.ist_r2(s) and (k == "uw" or k == "uw3" or k == "sp" or k == "abzw")
	var abst_fak: float = 0.70 if r2_kompakt else 0.94
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		if id == ignorier_ort:
			continue
		var o: Dictionary = sites[id]
		var r_ort: float = float(RegelnDaten.ARTEN[o["k"]]["r"])
		if RegelnLand.hypot(float(o["x"]) - x, float(o["z"]) - z) < (r_neu + r_ort) * abst_fak:
			return "grund.zu_nah|%s" % String(o["n"])
	for q: Dictionary in s["ask"]:
		if String(q["id"]) == fuer:
			continue
		var r_anf: float = float(RegelnDaten.ARTEN[q["k"]]["r"])
		for p: Dictionary in q["spots"]:
			if RegelnLand.hypot(float(p["x"]) - x, float(p["z"]) - z) < (r_neu + r_anf) * abst_fak:
				return "grund.reserviert|%s" % String(q["n"])
	var trasse_grund: String = RegelnTrasse.darf_auf_trasse(s, x, z, r_neu * (0.70 if r2_kompakt else 1.0), ignorier_ort)
	if not trasse_grund.is_empty():
		return trasse_grund
	if r2:
		var park_grund: String = RegelnParks.kollidiert_mit_parkzelle(s, x, z, r_neu, ignorier_ort)
		if not park_grund.is_empty():
			return park_grund
	return ""


static func name_fuer(s: Dictionary, k: String, f: String) -> String:
	var felder: Dictionary = RegelnLand.karte()["felder"]
	var art_name: String = String(KURZNAME[k]) if KURZNAME.has(k) else String(RegelnDaten.ARTEN[k]["art"])
	var basis: String = "%s %s" % [String(felder[f]["n"]), art_name]
	var sites: Dictionary = s["sites"]
	if RegelnR2.ist_r2(s):
		var vorhanden: Dictionary = {}
		for id: String in sites:
			vorhanden[String(sites[id].get("n", ""))] = true
		if not vorhanden.has(basis):
			return basis
		var nr: int = 2
		while vorhanden.has("%s %d" % [basis, nr]):
			nr += 1
		return "%s %d" % [basis, nr]
	var n: int = 0
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["k"]) == k and String(o["f"]) == f:
			n += 1
	return "%s %d" % [basis, n + 1] if n > 0 else basis


static func ort_setzen(s: Dictionary, k: String, x: float, z: float, extra: Dictionary = {}) -> Dictionary:
	var f: String = String(RegelnLand.feld_bei(x, z))
	var nl: int = int(s["nl"])
	s["nl"] = nl + 1
	var id: String = "b%d" % nl
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var o: Dictionary = {
		"id": id,
		"k": k,
		"f": f,
		"n": String(extra["n"]) if extra.has("n") else name_fuer(s, k, f),
		"x": x,
		"z": z,
		"st": "ok",
		"m": int(s["m"]),
	}
	for schluessel: String in extra:
		o[schluessel] = extra[schluessel]
	var src: String = String(t.get("src", ""))
	if src == "wind":
		o["q"] = RegelnLand.runde_stellen(RegelnLand.wind(x, z), 2)
	elif src == "solar":
		o["q"] = RegelnLand.runde_stellen(RegelnLand.sonne(x, z), 2)
	elif src == "geo":
		o["q"] = float(RegelnLand.vorkommen(x, z)["waerme"])
	elif src == "bio":
		for sid_d: String in s["sites"]:
			var od: Dictionary = s["sites"][sid_d]
			var odk: String = String(od["k"])
			if (odk == "dorf" or odk == "kstadt") and RegelnLand.hypot(float(od["x"]) - x, float(od["z"]) - z) <= 18.0:
				o["dorf_nah"] = 1
				break
	if String(t["t"]) == "r" and t.has("vork"):
		var vk_o: Dictionary = RegelnLand.vorkommen(x, z)
		var vkn: String = String(t["vork"])
		if vkn == "gas_oel":
			if float(vk_o["oel"]) > float(vk_o["gas"]):
				o["roh"] = "oel"
				o["q"] = float(vk_o["oel"])
			else:
				o["roh"] = "gas"
				o["q"] = float(vk_o["gas"])
		else:
			o["roh"] = String(t.get("roh", vkn))
			o["q"] = float(vk_o.get(vkn, 0.5))
	if RegelnR2.ist_r2(s):
		o["stufe"] = int(t.get("stufe", 1))
		if String(t["t"]) == "g" and not bool(t.get("priv", 0)):
			o["alter"] = 0.0
			o["mod"] = 0
		if RegelnRohstoffe.ist_lager(k):
			RegelnRohstoffe.initialisiere_lager(s, o)
	s["sites"][id] = o
	return o


static func baue(s: Dictionary, k: String, x: float, z: float, opt: Dictionary = {}) -> Dictionary:
	var r2: bool = RegelnR2.ist_r2(s)
	var eff_k: String = k
	var rx: float
	var rz: float
	var extra_bau: Dictionary = {"st": "bau"}
	var ist_wasser: bool = k == "wasser" or String(RegelnDaten.ARTEN[k].get("modell", "")) == "wasser"
	if r2 and ist_wasser and not RegelnLand.wasserstellen_karte().is_empty():
		var ws: Dictionary = RegelnLand.finde_wasserstelle(x, z, 4.5)
		if ws.is_empty():
			return {}
		rx = float(ws["x"])
		rz = float(ws["z"])
		eff_k = String(ws.get("groesse", "wasser"))
		if not RegelnDaten.ARTEN.has(eff_k):
			eff_k = "wasser"
		extra_bau["wasserstelle"] = String(ws.get("id", ""))
		extra_bau["winkel"] = float(ws.get("winkel", 0.0))
	elif bool(RegelnDaten.ARTEN[k].get("kueste", 0)):
		var kp: Dictionary = RegelnLand.kohlehafen_platz(x, z, 16.0)
		if not bool(kp.get("ok", false)):
			return {}
		rx = float(kp["x"])
		rz = float(kp["z"])
		extra_bau["winkel"] = float(kp.get("winkel", 0.0))
	else:
		var pos: Array = RegelnLand.einrasten(x, z)
		rx = float(pos[0])
		rz = float(pos[1])
	var t: Dictionary = RegelnDaten.ARTEN[eff_k]
	var braucht_skill: bool = t.has("skill") and not (r2 and (eff_k == "bat" or ist_wasser))
	if braucht_skill and not RegelnDaten.hat_faehigkeit(s, String(t["skill"])):
		return {}
	if not darf_bauen(s, eff_k, rx, rz).is_empty():
		return {}
	var bezahlen: String = String(opt.get("bezahlen", "kasse"))
	if bezahlen == "projekt":
		var ang: Dictionary = RegelnFinanz.projektangebot(s, eff_k, rx, rz)
		if not bool(ang.get("moeglich", false)):
			return {}
		var eigenanteil: float = float(ang["eigenanteil"])
		if not darf_zahlen(s, eigenanteil).is_empty():
			return {}
		var o_p: Dictionary = ort_setzen(s, eff_k, rx, rz, extra_bau)
		var n_p: int = bauzeit(s, int(t["mon"])) + 1
		s["cash"] = float(s["cash"]) - eigenanteil
		RegelnFinanz.projektkredit_anlegen(s, String(o_p["id"]), ang)
		var p_proj: Dictionary = {
			"t": "site",
			"id": o_p["id"],
			"left": n_p,
			"of": n_p,
			"c": eigenanteil,
			"m": int(s["m"]),
			"projekt": 1,
		}
		RegelnBaufirmen.markiere_projekt(s, p_proj)
		(s["proj"] as Array).append(p_proj)
		return o_p
	var kosten: float = RegelnR2.baukosten_fuer(s, eff_k)
	if not darf_zahlen(s, kosten).is_empty():
		return {}
	var o: Dictionary = ort_setzen(s, eff_k, rx, rz, extra_bau)
	var n: int = bauzeit(s, int(t["mon"]))
	s["cash"] = float(s["cash"]) - kosten
	var p_site: Dictionary = {
		"t": "site",
		"id": o["id"],
		"left": n,
		"of": n,
		"c": kosten,
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_site)
	(s["proj"] as Array).append(p_site)
	return o


static func gleiche_spannungen(a: Dictionary, b: Dictionary) -> Array[int]:
	var lva: Array = [int(a["v"])] if (String(a.get("k", "")) == "abzw" and a.has("v")) else RegelnDaten.ARTEN[a["k"]]["lv"]
	var lvb: Array = [int(b["v"])] if (String(b.get("k", "")) == "abzw" and b.has("v")) else RegelnDaten.ARTEN[b["k"]]["lv"]
	var erg: Array[int] = []
	for v: int in lva:
		if lvb.has(v):
			erg.append(v)
	return erg


static func leitungskosten(d: float, v: int, s: Dictionary = {}, opt: Dictionary = {}) -> float:
	var lv: Dictionary = RegelnDaten.spannungen_fuer(s)[v]
	var roh: float = d * float(lv["c"]) + 15.0
	if not s.is_empty() and RegelnR2.ist_r2(s):
		if bool(opt.get("kabel", 0)):
			roh *= 3.0
		elif int(opt.get("sys", 1)) >= 2:
			roh *= 1.65
		roh *= RegelnR2.baukosten_faktor(s) * RegelnBaufirmen.preisfaktor(s, "", true)
	return float(RegelnLand.js_round(roh / 5.0) * 5)


static func leitungsmonate(s: Dictionary, d: float, v: int) -> int:
	var lv: Dictionary = RegelnDaten.spannungen_fuer(s)[v]
	return bauzeit(s, maxi(1, int(ceil(d / float(lv["mon"])))))


static func ist_leitung_umgestuerzt(s: Dictionary, l: Dictionary) -> bool:
	if String(l.get("st", "")) == "aus":
		return true
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		var ids: Array = (hit as Dictionary).get("ids", [])
		var lid: int = int(l.get("id", -1))
		for hid: Variant in ids:
			if int(hid) == lid:
				return true
	return false


static func plane_leitung(s: Dictionary, a_id: String, b_id: String, wunsch: int = -1, opt: Dictionary = {}) -> Dictionary:
	var sites: Dictionary = s["sites"]
	if not sites.has(a_id) or not sites.has(b_id) or a_id == b_id:
		return {"e": "grund.anderer_ort"}
	var a: Dictionary = sites[a_id]
	var b: Dictionary = sites[b_id]
	var own: Array = s["own"]
	if not own.has(a["f"]) or not own.has(b["f"]):
		return {"e": "grund.feld_fremd"}
	var v: Array[int] = gleiche_spannungen(a, b)
	var r2: bool = RegelnR2.ist_r2(s)
	var sys: int = clampi(int(opt.get("sys", 1)), 1, 2)
	var kabel: int = 1 if bool(opt.get("kabel", 0)) else 0
	if sys >= 2:
		if not r2:
			return {"e": "grund.nur_regelwerk2"}
		if not RegelnIdeen.aktiv("doppel_stromkreis"):
			return {"e": "grund.idee_aus"}
	if kabel == 1:
		if not r2:
			return {"e": "grund.nur_regelwerk2"}
		if not RegelnIdeen.aktiv("erdkabel"):
			return {"e": "grund.idee_aus"}
		if sys >= 2:
			return {"e": "grund.kabel_ein_system"}
	var weg: Array = RegelnTrasse.berechne_weg(s, a_id, b_id) if r2 else []
	var d: float = RegelnTrasse.laenge_weg(float(a["x"]), float(a["z"]), float(b["x"]), float(b["z"]), weg) if (r2 and not weg.is_empty()) else RegelnLand.abstand(a, b)
	if v.is_empty():
		return {"e": "grund.spannung_ungleich"}
	var sp_tab: Array = RegelnDaten.spannungen_fuer(s)
	var ok: Array[int] = []
	for k: int in v:
		var lv: Dictionary = sp_tab[k]
		if not lv.has("skill") or RegelnDaten.hat_faehigkeit(s, String(lv["skill"])):
			ok.append(k)
	if ok.is_empty():
		return {"e": "grund.braucht_hv"}
	var reach: Array[int] = []
	for k: int in ok:
		if d <= float(sp_tab[k]["max"]):
			reach.append(k)
	if reach.is_empty():
		var k_max: int = ok[ok.size() - 1]
		var lv_max: Dictionary = sp_tab[k_max]
		return {
			"e": "grund.zu_weit|%s|%d|%d" % [
				String(lv_max["n"]),
				int(floor(float(lv_max["max"]))),
				RegelnLand.js_round(d),
			]
		}
	var k: int = wunsch if reach.has(wunsch) else reach[reach.size() - 1]
	if kabel == 1:
		if k != 0:
			if reach.has(0) and wunsch < 0:
				k = 0
			else:
				return {"e": "grund.kabel_nur_20kv"}
		if d > 15.0:
			return {"e": "grund.kabel_zu_weit|15|%d" % RegelnLand.js_round(d)}
	var n: int = 0
	var umgestuerzt_id: int = -1
	for l: Dictionary in s["lines"]:
		var la: String = String(l["a"])
		var lb: String = String(l["b"])
		var gleiches_paar: bool = (la == a_id and lb == b_id) or (la == b_id and lb == a_id)
		if gleiches_paar:
			if r2 and umgestuerzt_id < 0 and ist_leitung_umgestuerzt(s, l):
				umgestuerzt_id = int(l["id"])
			if int(l["v"]) == k:
				n += 1
	var c: float = leitungskosten(d, k, s, {"sys": sys, "kabel": kabel})
	var erg: Dictionary = {
		"v": k,
		"d": d,
		"c": c,
		"mon": leitungsmonate(s, d, k),
		"opts": reach,
		"n": n,
	}
	if r2:
		erg["weg"] = weg
		erg["sys"] = sys
		erg["kabel"] = kabel
	if r2 and umgestuerzt_id >= 0:
		erg["umgestuerzt_id"] = umgestuerzt_id
		erg["e"] = "grund.leitung_umgestuerzt"
	else:
		erg["e"] = "grund.max_leitungen" if n > 1 else darf_zahlen(s, c)
	return erg


static func darf_leitung(s: Dictionary, a_id: String, b_id: String, wunsch: int = -1, opt: Dictionary = {}) -> String:
	return String(plane_leitung(s, a_id, b_id, wunsch, opt).get("e", ""))


static func baue_leitung(s: Dictionary, a_id: String, b_id: String, wunsch: int = -1, opt: Dictionary = {}) -> Dictionary:
	var p: Dictionary = plane_leitung(s, a_id, b_id, wunsch, opt)
	if not String(p.get("e", "")).is_empty():
		return {}
	var nl: int = int(s["nl"])
	s["nl"] = nl + 1
	var l: Dictionary = {
		"id": nl,
		"a": a_id,
		"b": b_id,
		"v": int(p["v"]),
		"d": RegelnLand.runde_stellen(float(p["d"]), 1),
		"st": "bau",
		"n": int(p["n"]),
	}
	if RegelnR2.ist_r2(s):
		l["sys"] = int(p.get("sys", 1))
		if int(p.get("kabel", 0)) == 1:
			l["kabel"] = 1
		l["alter"] = 0.0
		l["ueberlast_monate"] = 0.0
	if p.has("weg") and not (p["weg"] as Array).is_empty():
		l["weg"] = (p["weg"] as Array).duplicate(true)
	s["cash"] = float(s["cash"]) - float(p["c"])
	(s["lines"] as Array).append(l)
	var p_line: Dictionary = {
		"t": "line",
		"id": nl,
		"left": int(p["mon"]),
		"of": int(p["mon"]),
		"c": float(p["c"]),
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_line)
	(s["proj"] as Array).append(p_line)
	return l


static func reparaturkosten(l: Dictionary, s: Dictionary = {}) -> float:
	var lv: Dictionary = RegelnDaten.spannungen_fuer(s)[int(l["v"])]
	var basis: float = (float(l["d"]) * float(lv["c"]) + 15.0) * 0.2
	if not s.is_empty() and RegelnR2.ist_r2(s):
		basis *= RegelnR2.unterhalt_faktor(s)
	return float(RegelnLand.js_round(basis / 5.0) * 5)


static func darf_reparieren(s: Dictionary, l: Dictionary) -> String:
	var lid: int = int(l["id"])
	for p: Dictionary in s["proj"]:
		if String(p["t"]) == "fix" and int(p["id"]) == lid:
			return "grund.reparatur_laeuft"
	if RegelnR2.ist_r2(s):
		if not ist_leitung_umgestuerzt(s, l):
			return "grund.nicht_umgestuerzt"
		if bool(s.get("over", 0)):
			return "grund.spiel_beendet"
		var kosten_r: float = reparaturkosten(l, s)
		var spielraum: float = float(s["cash"]) - (RegelnR2.pleite_grenze(s) + 150.0)
		if spielraum < kosten_r:
			return "grund.kein_geld|%d" % int(ceil(kosten_r - spielraum))
		return ""
	return darf_zahlen(s, reparaturkosten(l, s))


static func repariere(s: Dictionary, l: Dictionary) -> bool:
	if not darf_reparieren(s, l).is_empty():
		return false
	var kosten: float = reparaturkosten(l, s)
	s["cash"] = float(s["cash"]) - kosten
	(s["proj"] as Array).push_front({
		"t": "fix",
		"id": int(l["id"]),
		"left": 1,
		"of": 1,
		"c": kosten,
		"m": int(s["m"]),
	})
	return true


static func _erstattung_projekt(s: Dictionary, p: Dictionary) -> float:
	# Im selben Monat 100 % zurueck, danach anteilig nach verbleibender Bauzeit.
	var c: float = float(p.get("c", 0.0))
	if c <= 0.0:
		return 0.0
	if int(p.get("m", -1)) == int(s["m"]):
		return c
	var of_m: float = float(maxi(1, int(p.get("of", 1))))
	var left_m: float = clampf(float(p.get("left", 0)), 0.0, of_m)
	return float(RegelnLand.js_round(c * (left_m / of_m) / 5.0) * 5)


static func nimm_zurueck(s: Dictionary, p: Dictionary) -> bool:
	var r2: bool = RegelnR2.ist_r2(s)
	if not r2 and int(p["m"]) != int(s["m"]):
		return false
	var pt: String = String(p["t"])
	if not r2 and pt == "site" and not RegelnDaten.leitungen_von(s, String(p["id"])).is_empty():
		return false
	var erst: float = _erstattung_projekt(s, p) if r2 else float(p["c"])
	s["cash"] = float(s["cash"]) + erst
	var proj_neu: Array = []
	var entfernt: bool = false
	for x: Dictionary in s["proj"]:
		if not entfernt and (is_same(x, p) or (String(x["t"]) == pt and str(x["id"]) == str(p["id"]))):
			entfernt = true
			continue
		proj_neu.append(x)
	s["proj"] = proj_neu
	if pt == "line":
		var lid: int = int(p["id"])
		var lines_neu: Array = []
		for l: Dictionary in s["lines"]:
			if int(l["id"]) != lid:
				lines_neu.append(l)
		s["lines"] = lines_neu
	elif pt == "site":
		var sid: String = String(p["id"])
		if r2:
			for l: Dictionary in RegelnDaten.leitungen_von(s, sid):
				reisse_ab(s, l)
			RegelnFinanz.haftung_bei_abriss(s, sid)
		(s["sites"] as Dictionary).erase(sid)
	elif r2 and (pt == "ausbau" or pt == "mod"):
		var sid: String = String(p["id"])
		if (s["sites"] as Dictionary).has(sid):
			s["sites"][sid]["st"] = "ok"
	elif r2 and pt == "park_bau":
		var sid: String = String(p["id"])
		if (s["sites"] as Dictionary).has(sid):
			var o_pb: Dictionary = s["sites"][sid]
			if o_pb.has("zellen"):
				var zset: Dictionary = {}
				for zid: Variant in p.get("zellen", []):
					zset[String(zid)] = true
				for zc: Dictionary in o_pb["zellen"]:
					if zset.has(String(zc["id"])) and String(zc.get("st", "")) == "bau":
						zc["st"] = "frei"
	return true


static func _behalten_spannung(s: Dictionary, oid: String) -> int:
	# Prueft, ob ein Kraftwerk in R2 mindestens 2 Leitungen derselben Spannung hat,
	# die beim Abriss ueber einen Schaltpunkt (abzw) erhalten bleiben koennen.
	if not RegelnR2.ist_r2(s):
		return -1
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(oid):
		return -1
	var o: Dictionary = sites[oid]
	var t: Dictionary = RegelnDaten.ARTEN.get(String(o.get("k", "")), {})
	if String(t.get("t", "")) != "g":
		return -1
	var zaehler: Dictionary = {}
	for l: Dictionary in RegelnDaten.leitungen_von(s, oid):
		var v: int = int(l.get("v", 0))
		zaehler[v] = int(zaehler.get(v, 0)) + 1
	var best_v: int = -1
	var best_n: int = 1
	for v_k: int in zaehler:
		var n_v: int = int(zaehler[v_k])
		if n_v > best_n or (n_v == best_n and n_v >= 2 and v_k > best_v):
			best_n = n_v
			best_v = v_k
	return best_v if best_n >= 2 else -1


static func reisse_ab(s: Dictionary, o: Dictionary, behalten: bool = false) -> void:
	var r2: bool = RegelnR2.ist_r2(s)
	if o.has("a"):
		var lid: int = int(o["id"])
		var lines_neu: Array = []
		for x: Dictionary in s["lines"]:
			if int(x["id"]) != lid:
				lines_neu.append(x)
		s["lines"] = lines_neu
		var proj_neu: Array = []
		for p: Dictionary in s["proj"]:
			var pt: String = String(p["t"])
			if (pt == "line" or pt == "fix" or pt == "line_sys2") and int(p["id"]) == lid:
				if r2:
					s["cash"] = float(s["cash"]) + _erstattung_projekt(s, p)
				continue
			proj_neu.append(p)
		s["proj"] = proj_neu
		return
	var oid: String = String(o["id"])
	var v_beh: int = _behalten_spannung(s, oid) if (r2 and behalten) else -1
	if v_beh >= 0:
		# Schaltpunkt (abzw) an derselben Stelle setzen und alle Leitungen dieser Spannung uebernehmen
		var nl_a: int = int(s["nl"])
		s["nl"] = nl_a + 1
		var abzw_id: String = "b%d" % nl_a
		var f_id: String = String(o.get("f", ""))
		s["sites"][abzw_id] = {
			"id": abzw_id,
			"k": "abzw",
			"f": f_id,
			"n": name_fuer(s, "abzw", f_id),
			"x": float(o["x"]),
			"z": float(o["z"]),
			"v": v_beh,
			"st": "ok",
			"m": int(s["m"]),
			"stufe": 1,
		}
		var abzw_kosten: float = RegelnR2.baukosten_fuer(s, "abzw")
		s["cash"] = float(s["cash"]) - abzw_kosten
		for l: Dictionary in RegelnDaten.leitungen_von(s, oid):
			if int(l.get("v", 0)) == v_beh:
				if String(l["a"]) == oid:
					l["a"] = abzw_id
				elif String(l["b"]) == oid:
					l["b"] = abzw_id
			else:
				reisse_ab(s, l)
	else:
		for l: Dictionary in RegelnDaten.leitungen_von(s, oid):
			reisse_ab(s, l)
	if r2:
		RegelnFinanz.haftung_bei_abriss(s, oid)
	var hat_proj: bool = false
	var proj_neu2: Array = []
	for p: Dictionary in s["proj"]:
		var pt: String = String(p["t"])
		if (pt == "site" or pt == "ausbau" or pt == "mod" or pt == "park_bau") and String(p["id"]) == oid:
			hat_proj = true
			if r2:
				s["cash"] = float(s["cash"]) + _erstattung_projekt(s, p)
			continue
		proj_neu2.append(p)
	s["proj"] = proj_neu2
	if r2 and not hat_proj and String(o.get("k", "")) == "abzw" and int(o.get("m", -1)) == int(s["m"]):
		s["cash"] = float(s["cash"]) + RegelnR2.baukosten_fuer(s, "abzw")
	(s["sites"] as Dictionary).erase(oid)


static func abriss_vorschau(s: Dictionary, ort_id: String, behalten: bool = false) -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	var res_vor: Dictionary = RegelnStromdaten.reserve(s)
	var r_vor: float = float(res_vor.get("reserve", 0.0))
	var i_vor: float = float(res_vor.get("import_ankommend", 0.0))
	if not sites.has(ort_id):
		return {
			"reserve_vor": r_vor,
			"reserve_nach": r_vor,
			"import_vor": i_vor,
			"import_nach": i_vor,
			"ohne_strom": [] as Array[String],
			"kosten": 0.0,
			"kann_behalten": false,
		}
	var kann_beh: bool = _behalten_spannung(s, ort_id) >= 0
	var beh_eff: bool = behalten and kann_beh
	var kosten: float = RegelnR2.baukosten_fuer(s, "abzw") if beh_eff else 0.0

	var s_nach: Dictionary = s.duplicate(true)
	reisse_ab(s_nach, s_nach["sites"][ort_id], beh_eff)
	var res_nach: Dictionary = RegelnStromdaten.reserve(s_nach)
	var r_nach: float = float(res_nach.get("reserve", 0.0))
	var i_nach: float = float(res_nach.get("import_ankommend", 0.0))

	# Pruefen, welche bisher versorgten aktiven Kunden nach dem Abriss vom Netz abgeschnitten waeren
	var err_vor: Dictionary = RegelnStromdaten._erreichbare_orte(RegelnStromdaten._heiler_zustand(s), {}, true)
	var err_nach: Dictionary = RegelnStromdaten._erreichbare_orte(RegelnStromdaten._heiler_zustand(s_nach), {}, true)
	var ohne_strom: Array[String] = []
	for sid: String in s_nach.get("sites", {}):
		var o_c: Dictionary = s_nach["sites"][sid]
		var t_c: Dictionary = RegelnDaten.ARTEN[o_c["k"]]
		if String(t_c["t"]) == "c" and bool(o_c.get("on", 0)):
			if err_vor.has(sid) and not err_nach.has(sid):
				ohne_strom.append(sid)
	ohne_strom.sort()

	return {
		"reserve_vor": RegelnLand.runde_stellen(r_vor, 2),
		"reserve_nach": RegelnLand.runde_stellen(r_nach, 2),
		"import_vor": RegelnLand.runde_stellen(i_vor, 2),
		"import_nach": RegelnLand.runde_stellen(i_nach, 2),
		"ohne_strom": ohne_strom,
		"kosten": RegelnLand.runde_stellen(kosten, 1),
		"kann_behalten": kann_beh,
	}


static func plane_umhaengen(s: Dictionary, leitung_id: int, von_ort: String, zu_ort: String) -> Dictionary:
	if not RegelnR2.ist_r2(s):
		return {"e": "grund.nur_regelwerk2", "c": 0.0, "km": 0.0, "v": 0, "monate": 0}
	var l_gef: Dictionary = {}
	for l_v: Variant in s.get("lines", []):
		if l_v is Dictionary and int((l_v as Dictionary).get("id", -1)) == leitung_id:
			l_gef = l_v
			break
	if l_gef.is_empty():
		return {"e": "grund.unbekannte_leitung", "c": 0.0, "km": 0.0, "v": 0, "monate": 0}
	if String(l_gef.get("st", "")) == "bau":
		return {"e": "grund.leitung_im_bau", "c": 0.0, "km": 0.0, "v": int(l_gef.get("v", 0)), "monate": 0}
	var la: String = String(l_gef["a"])
	var lb: String = String(l_gef["b"])
	if von_ort != la and von_ort != lb:
		return {"e": "grund.anderer_ort", "c": 0.0, "km": 0.0, "v": int(l_gef.get("v", 0)), "monate": 0}
	var fest_ort: String = lb if von_ort == la else la
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(zu_ort) or zu_ort == fest_ort or zu_ort == von_ort:
		return {"e": "grund.anderer_ort", "c": 0.0, "km": 0.0, "v": int(l_gef.get("v", 0)), "monate": 0}
	var sys_l: int = clampi(int(l_gef.get("sys", 1)), 1, 2)
	var kabel_l: int = 1 if bool(l_gef.get("kabel", 0)) else 0
	var v_alt: int = int(l_gef.get("v", 0))
	var plan: Dictionary = plane_leitung(s, fest_ort, zu_ort, v_alt, {"sys": sys_l, "kabel": kabel_l})
	var err: String = String(plan.get("e", ""))
	if not err.is_empty():
		var d_f: float = float(plan.get("d", RegelnLand.abstand(sites[fest_ort], sites[zu_ort])))
		return {
			"e": err,
			"c": float(plan.get("c", 0.0)),
			"km": RegelnLand.runde_stellen(d_f, 1),
			"v": int(plan.get("v", v_alt)),
			"monate": int(plan.get("mon", 0)),
		}
	return {
		"e": "",
		"c": float(plan["c"]),
		"km": RegelnLand.runde_stellen(float(plan["d"]), 1),
		"v": int(plan["v"]),
		"monate": int(plan["mon"]),
		"sys": sys_l,
		"kabel": kabel_l,
		"fest_ort": fest_ort,
	}


static func haenge_um(s: Dictionary, leitung_id: int, von_ort: String, zu_ort: String) -> String:
	var plan: Dictionary = plane_umhaengen(s, leitung_id, von_ort, zu_ort)
	var err: String = String(plan.get("e", ""))
	if not err.is_empty():
		return err
	var fest_ort: String = String(plan["fest_ort"])
	var opt: Dictionary = {"sys": int(plan["sys"]), "kabel": int(plan["kabel"])}
	var neu_l: Dictionary = baue_leitung(s, fest_ort, zu_ort, int(plan["v"]), opt)
	if neu_l.is_empty():
		return "grund.bau_fehlgeschlagen"
	var neu_id: int = int(neu_l["id"])
	# Das Projekt merkt sich die alte Leitung: sie bleibt in Betrieb, bis die neue fertig ist.
	# Bei Abbruch des Neubaus wird das Projekt entfernt und die alte Leitung bleibt unangetastet.
	for p: Dictionary in s.get("proj", []):
		if String(p.get("t", "")) == "line" and int(p.get("id", -1)) == neu_id:
			p["ersetzt_leitung"] = leitung_id
			break
	return ""


static func kreditsumme(s: Dictionary) -> float:
	return 3000.0 if RegelnDaten.hat_faehigkeit(s, "bank") else 1500.0


static func kredit(s: Dictionary) -> bool:
	if RegelnR2.ist_r2(s):
		return RegelnFinanz.kredit_aufnehmen(s, "bank")
	var max_kredite: int = 4 if RegelnDaten.hat_faehigkeit(s, "bank") else 2
	var loans: Array = s["loans"]
	if loans.size() >= max_kredite:
		return false
	var summe: float = kreditsumme(s)
	loans.append({"c": summe / 20.0, "n": 24})
	s["cash"] = float(s["cash"]) + summe
	return true


static func vertrag(s: Dictionary, k: String) -> bool:
	if not RegelnDaten.hat_faehigkeit(s, "vertrag"):
		return false
	var vt: Dictionary = s["vt"]
	if vt.has(k):
		return false
	vt[k] = {"p": RegelnLand.js_round(float(s["px"][k]) * 1.06), "n": 12}
	return true


static func bedingung_wert(s: Dictionary, cond: Dictionary) -> float:
	var st: Dictionary = s["st"]
	match String(cond["k"]):
		"orte":
			return float(st["orte"])
		"mw":
			return float(st["mw"])
		"uw":
			var n: int = 0
			for o: Dictionary in RegelnDaten.alle_orte(s, "k"):
				if String(o["k"]) == "uw":
					n += 1
			return float(n)
		"ruhe":
			return float(st["best"])
		"felder":
			return float((s["own"] as Array).size())
		_:
			return 0.0


static func feld_kauf_abstand(s: Dictionary) -> int:
	var schw: String = String(s.get("schwierigkeit", "normal"))
	if schw == "entspannt":
		return 8
	if schw == "hart":
		return 12
	return 10


static func darf_feld(s: Dictionary, f: String) -> String:
	var own: Array = s["own"]
	if own.has(f):
		return "grund.feld_eigen"
	var grenzt: bool = false
	for o_f: String in own:
		if RegelnLand.nachbar(o_f, f):
			grenzt = true
			break
	if not grenzt:
		return "grund.kein_nachbar"
	var feld: Dictionary = RegelnLand.karte()["felder"][f]
	var cond: Dictionary = feld["cond"]
	if bedingung_wert(s, cond) < float(cond["v"]):
		return "grund.bedingung_offen"
	if RegelnR2.ist_r2(s):
		var m_jetzt: int = int(s["m"])
		if own.size() <= 1 and m_jetzt < 12:
			return "grund.feld_erstes_jahr|%d" % (12 - m_jetzt)
		if own.size() >= 2 and s.has("letzter_feldkauf"):
			var abstand: int = feld_kauf_abstand(s)
			var seit: int = m_jetzt - int(s["letzter_feldkauf"])
			if seit < abstand:
				return "grund.feld_abstand|%d" % (abstand - seit)
	return darf_zahlen(s, float(feld["preis"]))


static func kaufe_feld(s: Dictionary, f: String) -> bool:
	if not darf_feld(s, f).is_empty():
		return false
	var feld: Dictionary = RegelnLand.karte()["felder"][f]
	s["cash"] = float(s["cash"]) - float(feld["preis"])
	(s["own"] as Array).append(f)
	if RegelnR2.ist_r2(s):
		s["letzter_feldkauf"] = int(s["m"])
	RegelnAuftraege.staffele_feld_kunden(s, f)
	return true


static func darf_lernen(s: Dictionary, k: String) -> String:
	if RegelnR2.ist_r2(s):
		return RegelnEntwicklung.darf_lernen_r2(s, k)
	var x: Dictionary = RegelnDaten.faehigkeit(k)
	if RegelnDaten.hat_faehigkeit(s, k):
		return "grund.schon_gelernt"
	var prev: String = String(x.get("prev", ""))
	if not prev.is_empty() and not RegelnDaten.hat_faehigkeit(s, prev):
		var vorg: Dictionary = RegelnDaten.faehigkeit(prev)
		return "grund.erst_faehigkeit|%s" % String(vorg["n"])
	var kosten: int = int(x["c"])
	if int(s["pt"]) < kosten:
		return "grund.punkte_noetig|%d" % kosten
	return ""


static func lerne(s: Dictionary, k: String) -> bool:
	if RegelnR2.ist_r2(s):
		return RegelnEntwicklung.lerne_r2(s, k)
	if not darf_lernen(s, k).is_empty():
		return false
	var x: Dictionary = RegelnDaten.faehigkeit(k)
	s["pt"] = int(s["pt"]) - int(x["c"])
	(s["sk"] as Dictionary)[k] = 1
	return true


static func anfrage_erzeugen(s: Dictionary) -> Dictionary:
	var mw_aktuell: float = float(s["st"]["mw"])
	var r2: bool = RegelnR2.ist_r2(s)
	var hat_inv: bool = RegelnDaten.hat_faehigkeit(s, "investoren")
	var passend: Array = []
	var vorlagen: Array = RegelnDaten.ANFRAGEN_VORLAGEN_R2 if r2 else RegelnDaten.ANFRAGEN_VORLAGEN
	for eintrag: Dictionary in vorlagen:
		var ek: String = String(eintrag["k"])
		if r2 and not hat_inv and (ek == "pw" or ek == "ps"):
			continue
		if mw_aktuell >= float(eintrag["ab"]):
			passend.append(eintrag)
	if passend.is_empty():
		return {}
	var q: Dictionary = passend[int(floor(RegelnLand.zufall(s) * float(passend.size())))]
	var qk: String = String(q["k"])
	var t: Dictionary = RegelnDaten.ARTEN[qk]
	var t_lv: Array = t["lv"]
	var felder: Dictionary = RegelnLand.karte()["felder"]
	var own: Array = s["own"]
	var sites: Dictionary = s["sites"]
	var kf: float = RegelnLand.karten_faktor() if r2 else 1.0
	var free: Array = []
	for _i: int in range(140):
		if free.size() >= 3:
			break
		var f: String = String(own[int(floor(RegelnLand.zufall(s) * float(own.size())))])
		if String(felder[f]["t"]) == "M":
			RegelnLand.zufall(s)
			RegelnLand.zufall(s)
			continue
		var feld: Dictionary = felder[f]
		var rx: float = float(feld["x"]) + (RegelnLand.zufall(s) - 0.5) * 46.0 * kf
		var rz: float = float(feld["z"]) + (RegelnLand.zufall(s) - 0.5) * 50.0 * kf
		var pos: Array = RegelnLand.einrasten(rx, rz)
		var x: float = float(pos[0])
		var z: float = float(pos[1])
		var fb: Variant = RegelnLand.feld_bei(x, z)
		if not (fb is String) or fb != f:
			continue
		if not darf_bauen(s, qk, x, z).is_empty() or RegelnLand.hoehe(x, z) > 9.0:
			continue
		var zu_nah_platz: bool = false
		for o_p: Dictionary in free:
			if RegelnLand.hypot(float(o_p["x"]) - x, float(o_p["z"]) - z) < 16.0:
				zu_nah_platz = true
				break
		if zu_nah_platz:
			continue
		if not free.is_empty() and RegelnLand.hypot(float(free[0]["x"]) - x, float(free[0]["z"]) - z) > 75.0 * kf:
			continue
		var d: float = 1e9
		for id: String in sites:
			var o: Dictionary = sites[id]
			var ot: Dictionary = RegelnDaten.ARTEN[o["k"]]
			if String(o["st"]) == "ok" and String(ot["t"]) == "k":
				var passt_lv: bool = false
				for lv_val: int in ot["lv"]:
					if t_lv.has(lv_val):
						passt_lv = true
						break
				if passt_lv:
					var dist_o: float = RegelnLand.hypot(float(o["x"]) - x, float(o["z"]) - z)
					if dist_o < d:
						d = dist_o
		var src: String = String(t.get("src", ""))
		var q_wert: float = 0.0
		if src == "wind":
			q_wert = RegelnLand.runde_stellen(RegelnLand.wind(x, z), 2)
		elif src == "solar":
			q_wert = RegelnLand.runde_stellen(RegelnLand.sonne(x, z), 2)
		free.append({"x": x, "z": z, "f": f, "d": RegelnLand.js_round(d), "q": q_wert})
	if free.is_empty():
		return {}
	var r_one: float = RegelnLand.zufall(s)
	var one: bool = r_one < 0.3 and String(t["t"]) == "c"
	var sp: Array = free.slice(0, 1) if one else free
	var nl: int = int(s["nl"])
	s["nl"] = nl + 1
	var namen: Array = q["n"]
	var gew_name: String = String(namen[int(floor(RegelnLand.zufall(s) * float(namen.size())))])
	if r2:
		var vorhanden: Dictionary = {}
		for sid: String in sites:
			vorhanden[String(sites[sid].get("n", ""))] = true
		for qx: Dictionary in s["ask"]:
			vorhanden[String(qx.get("n", ""))] = true
		if vorhanden.has(gew_name):
			# Zuerst einen noch nicht vergebenen echten Namen aus derselben Vorlage waehlen (keine Kopien "Name 2")
			var frei_namen: Array[String] = []
			for cand: Variant in namen:
				var cs: String = String(cand)
				if not vorhanden.has(cs):
					frei_namen.append(cs)
			if not frei_namen.is_empty():
				gew_name = frei_namen[int(floor(RegelnLand.zufall(s) * float(frei_namen.size())))]
			else:
				var nr: int = 2
				while vorhanden.has("%s %d" % [gew_name, nr]):
					nr += 1
				gew_name = "%s %d" % [gew_name, nr]
	var mw_wert: float
	if t.has("mw") and float(t["mw"]) != 0.0:
		mw_wert = float(t["mw"])
	else:
		var qmw: Array = q["mw"]
		mw_wert = RegelnLand.runde_stellen(float(qmw[0]) + RegelnLand.zufall(s) * (float(qmw[1]) - float(qmw[0])), 1)
	var anfrage: Dictionary = {
		"id": "q%d" % nl,
		"k": qk,
		"n": gew_name,
		"mw": mw_wert,
		"until": int(s["m"]) + RegelnAuftraege.bauplatz_frist(s),
		"spots": sp,
	}
	if r2:
		anfrage["modell"] = String(q.get("modell", qk))
	if String(t["t"]) == "c":
		for p: Dictionary in sp:
			var pd: float = float(p["d"])
			var far: float = RegelnLand.clamp64((60.0 * kf if pd == 1e9 else pd) / (40.0 * kf), 0.0, 1.0)
			p["pr"] = RegelnLand.js_round(float(t["pr"]) * (0.94 + 0.2 * far + RegelnLand.zufall(s) * 0.06))
			p["b"] = RegelnLand.js_round(mw_wert * (90.0 + 140.0 * far + RegelnLand.zufall(s) * 40.0) / 10.0) * 10
	(s["ask"] as Array).append(anfrage)
	return anfrage


static func antworte(s: Dictionary, id: String, platz: int) -> Dictionary:
	var ask: Array = s["ask"]
	var q: Dictionary = {}
	var idx: int = -1
	for i: int in range(ask.size()):
		if String(ask[i]["id"]) == id:
			q = ask[i]
			idx = i
			break
	if idx < 0:
		return {}
	if platz < 0:
		ask.remove_at(idx)
		return {}
	var spots: Array = q["spots"]
	if platz >= spots.size():
		return {}
	var p: Dictionary = spots[platz]
	var qk: String = String(q["k"])
	if not darf_bauen(s, qk, float(p["x"]), float(p["z"]), id).is_empty():
		return {}
	ask.remove_at(idx)
	var frist: int = RegelnAuftraege.anschluss_frist(s) if RegelnR2.ist_r2(s) else 10
	var extra: Dictionary = {
		"n": String(q["n"]),
		"mw": float(q["mw"]),
		"due": int(s["m"]) + frist,
		"req": 1,
	}
	if q.has("modell"):
		extra["modell"] = String(q["modell"])
	if p.has("pr") and float(p["pr"]) != 0.0:
		extra["pr"] = float(p["pr"])
		extra["b"] = float(p["b"])
	return ort_setzen(s, qk, float(p["x"]), float(p["z"]), extra)
