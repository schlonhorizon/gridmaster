# Runde 4 Abschnitt 4: Leitungen abzweigen (plane_abzweig, baue_abzweig) und Knoten umwandeln (darf_umwandeln, wandle_um).
# Reine 64-Bit-float-Geometrie, nur Regelwerk 2.
class_name RegelnAbzweig
extends RefCounted

const UMWANDELBAR: Dictionary = {
	"abzw": ["sp", "uw", "uw3"],
	"sp": ["uw", "uw3"],
	"uw": ["uw3"],
}


static func _finde_leitung(s: Dictionary, lid: int) -> Dictionary:
	for l: Dictionary in s.get("lines", []):
		if int(l["id"]) == lid:
			return l
	return {}


static func _projiziere_auf_leitung(s: Dictionary, l: Dictionary, x: float, z: float) -> Dictionary:
	var pts: Array = RegelnTrasse.punkte_von_leitung(s, l)
	if pts.size() < 2:
		return {}
	var best_d: float = 1e18
	var best_x: float = x
	var best_z: float = z
	var best_seg: int = 0
	for i: int in range(pts.size() - 1):
		var ax: float = float((pts[i] as Array)[0])
		var az: float = float((pts[i] as Array)[1])
		var bx: float = float((pts[i + 1] as Array)[0])
		var bz: float = float((pts[i + 1] as Array)[1])
		var dx: float = bx - ax
		var dz: float = bz - az
		var len2: float = dx * dx + dz * dz
		var t: float = RegelnLand.clamp64(((x - ax) * dx + (z - az) * dz) / len2, 0.0, 1.0) if len2 > 1e-12 else 0.0
		var cx: float = ax + dx * t
		var cz: float = az + dz * t
		var dist: float = RegelnLand.hypot(x - cx, z - cz)
		if dist < best_d:
			best_d = dist
			best_x = cx
			best_z = cz
			best_seg = i
	var weg_vor: Array = []
	for i: int in range(1, best_seg + 1):
		weg_vor.append([float((pts[i] as Array)[0]), float((pts[i] as Array)[1])])
	var weg_nach: Array = []
	for i: int in range(best_seg + 1, pts.size() - 1):
		weg_nach.append([float((pts[i] as Array)[0]), float((pts[i] as Array)[1])])
	return {
		"x": RegelnLand.runde_stellen(best_x, 2),
		"z": RegelnLand.runde_stellen(best_z, 2),
		"weg_vor": weg_vor,
		"weg_nach": weg_nach,
	}


static func plane_abzweig(s: Dictionary, leitung_id: int, x: float, z: float, nach: String) -> Dictionary:
	if not RegelnR2.ist_r2(s):
		return {"e": "grund.nur_regelwerk2"}
	var l: Dictionary = _finde_leitung(s, leitung_id)
	if l.is_empty() or String(l.get("st", "")) != "ok":
		return {"e": "grund.leitung_nicht_bereit"}
	var sites: Dictionary = s["sites"]
	if not sites.has(nach) or nach == String(l["a"]) or nach == String(l["b"]):
		return {"e": "grund.anderer_ort"}

	var proj: Dictionary = _projiziere_auf_leitung(s, l, x, z)
	if proj.is_empty():
		return {"e": "grund.leitung_nicht_bereit"}
	var px: float = float(proj["x"])
	var pz: float = float(proj["z"])

	var own: Array = s["own"]
	var f_abzw: Variant = RegelnLand.feld_bei(px, pz)
	var b_ort: Dictionary = sites[nach]
	if not (f_abzw is String) or not own.has(f_abzw) or not own.has(b_ort["f"]):
		return {"e": "grund.feld_fremd"}
	if RegelnLand.hoehe(px, pz) < -1.4:
		return {"e": "grund.nicht_wasser"}

	var v: int = int(l["v"])
	var lv_nach: Array = RegelnDaten.ARTEN[b_ort["k"]]["lv"]
	if not lv_nach.has(v):
		return {"e": "grund.spannung_ungleich"}

	var a_ort: Dictionary = sites[String(l["a"])]
	var e_ort: Dictionary = sites[String(l["b"])]
	var d_vor: float = RegelnTrasse.laenge_weg(float(a_ort["x"]), float(a_ort["z"]), px, pz, proj["weg_vor"])
	var d_nach_seg: float = RegelnTrasse.laenge_weg(px, pz, float(e_ort["x"]), float(e_ort["z"]), proj["weg_nach"])
	if d_vor < 1.8 or d_nach_seg < 1.8:
		return {"e": "grund.zu_nah|%s" % String(a_ort["n"] if d_vor < 1.8 else e_ort["n"])}

	# Abstand des Abzweigs zu anderen Orten pruefen (kompakter Knoten r=1.2)
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		var r_o: float = float(RegelnDaten.ARTEN[o["k"]]["r"])
		if RegelnLand.hypot(float(o["x"]) - px, float(o["z"]) - pz) < (1.2 + r_o) * 0.72:
			return {"e": "grund.zu_nah|%s" % String(o["n"])}

	# Zweigleitung vom virtuellen Knoten (px, pz) nach `nach` routen
	var tmp_id: String = "__abzw_tmp__"
	var sites_tmp: Dictionary = sites.duplicate(false)
	sites_tmp[tmp_id] = {"id": tmp_id, "k": "abzw", "x": px, "z": pz, "st": "ok"}
	var s_tmp: Dictionary = s.duplicate(false)
	s_tmp["sites"] = sites_tmp
	var weg: Array = RegelnTrasse.berechne_weg(s_tmp, tmp_id, nach)
	var d_zweig: float = RegelnTrasse.laenge_weg(px, pz, float(b_ort["x"]), float(b_ort["z"]), weg)
	var lv_info: Dictionary = RegelnDaten.spannungen_fuer(s)[v]
	if d_zweig > float(lv_info["max"]):
		return {
			"e": "grund.zu_weit|%s|%d|%d" % [
				String(lv_info["n"]),
				int(floor(float(lv_info["max"]))),
				RegelnLand.js_round(d_zweig),
			]
		}

	var c_knoten: float = RegelnR2.baukosten_fuer(s, "abzw")
	var c_leitung: float = RegelnBauen.leitungskosten(d_zweig, v, s)
	var c_ges: float = c_knoten + c_leitung
	var mon: int = RegelnBauen.leitungsmonate(s, d_zweig, v)
	return {
		"v": v,
		"d": d_zweig,
		"c": c_ges,
		"mon": mon,
		"opts": [v],
		"n": 0,
		"weg": weg,
		"x": px,
		"z": pz,
		"d_vor": d_vor,
		"d_nach_seg": d_nach_seg,
		"weg_vor": proj["weg_vor"],
		"weg_nach": proj["weg_nach"],
		"e": RegelnBauen.darf_zahlen(s, c_ges),
	}


static func baue_abzweig(s: Dictionary, leitung_id: int, x: float, z: float, nach: String) -> Dictionary:
	var plan: Dictionary = plane_abzweig(s, leitung_id, x, z, nach)
	if not String(plan.get("e", "")).is_empty():
		return {}
	var l_orig: Dictionary = _finde_leitung(s, leitung_id)
	if l_orig.is_empty():
		return {}

	var px: float = float(plan["x"])
	var pz: float = float(plan["z"])
	var v: int = int(plan["v"])
	var orig_b: String = String(l_orig["b"])

	# 1. Abzweig-Knoten setzen (sofort betriebsbereit, an Spannung v gebunden)
	var abzw: Dictionary = RegelnBauen.ort_setzen(s, "abzw", px, pz, {"st": "ok", "v": v})
	var abzw_id: String = String(abzw["id"])

	# 2. Bestehende Leitung teilen: l_orig wird a -> abzw, neue l_rest wird abzw -> orig_b
	l_orig["b"] = abzw_id
	l_orig["d"] = RegelnLand.runde_stellen(float(plan["d_vor"]), 1)
	var w_vor: Array = plan.get("weg_vor", [])
	if w_vor.is_empty():
		l_orig.erase("weg")
	else:
		l_orig["weg"] = w_vor.duplicate(true)

	var nl_rest: int = int(s["nl"])
	s["nl"] = nl_rest + 1
	var l_rest: Dictionary = {
		"id": nl_rest,
		"a": abzw_id,
		"b": orig_b,
		"v": v,
		"d": RegelnLand.runde_stellen(float(plan["d_nach_seg"]), 1),
		"st": "ok",
		"n": int(l_orig.get("n", 0)),
	}
	if bool(l_orig.get("verstaerkt", 0)):
		l_rest["verstaerkt"] = 1
	var w_nach: Array = plan.get("weg_nach", [])
	if not w_nach.is_empty():
		l_rest["weg"] = w_nach.duplicate(true)
	(s["lines"] as Array).append(l_rest)

	# 3. Neue Zweigleitung abzw -> nach im Bau anlegen
	var nl_zweig: int = int(s["nl"])
	s["nl"] = nl_zweig + 1
	var l_zweig: Dictionary = {
		"id": nl_zweig,
		"a": abzw_id,
		"b": nach,
		"v": v,
		"d": RegelnLand.runde_stellen(float(plan["d"]), 1),
		"st": "bau",
		"n": 0,
	}
	var w_zweig: Array = plan.get("weg", [])
	if not w_zweig.is_empty():
		l_zweig["weg"] = w_zweig.duplicate(true)
	(s["lines"] as Array).append(l_zweig)

	var c_ges: float = float(plan["c"])
	s["cash"] = float(s["cash"]) - c_ges
	var p_line: Dictionary = {
		"t": "line",
		"id": nl_zweig,
		"left": int(plan["mon"]),
		"of": int(plan["mon"]),
		"c": c_ges,
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_line)
	(s["proj"] as Array).append(p_line)
	return {"ort": abzw, "leitung": l_zweig, "id": nl_zweig}


# --- Knoten umwandeln: Abzweig -> Schaltpunkt -> Umspannwerk ---

static func umwandlungskosten(s: Dictionary, o: Dictionary, ziel: String) -> float:
	var c_neu: float = RegelnR2.baukosten_fuer(s, ziel)
	var c_alt: float = RegelnR2.baukosten_fuer(s, String(o["k"]))
	var roh: float = maxf(60.0, (c_neu - c_alt) * 0.96)
	if RegelnDaten.hat_faehigkeit(s, "umbau"):
		roh *= 0.85
	return float(RegelnLand.js_round(roh / 10.0) * 10)


static func darf_umwandeln(s: Dictionary, ort_id: String, ziel: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return "grund.anderer_ort"
	var o: Dictionary = sites[ort_id]
	if String(o.get("st", "")) != "ok":
		return "grund.ort_nicht_bereit"
	var k_alt: String = String(o["k"])
	if not UMWANDELBAR.has(k_alt) or not (UMWANDELBAR[k_alt] as Array).has(ziel):
		return "grund.kein_ausbau"
	var t_neu: Dictionary = RegelnDaten.ARTEN[ziel]
	if t_neu.has("skill") and not RegelnDaten.hat_faehigkeit(s, String(t_neu["skill"])):
		return "grund.braucht_faehigkeit|%s" % String(t_neu["skill"])
	# Alle bestehenden Leitungen muessen zur neuen Spannung passen
	var neu_lv: Array = t_neu["lv"]
	for l: Dictionary in RegelnDaten.leitungen_von(s, ort_id):
		if not neu_lv.has(int(l["v"])):
			return "grund.spannung_passt_nicht"
	# Platzpruefung am selben Ort (eigener Knoten & angeschlossene Leitungen werden ignoriert)
	var platz_grund: String = RegelnBauen.darf_bauen(s, ziel, float(o["x"]), float(o["z"]), "", ort_id)
	if not platz_grund.is_empty():
		return platz_grund
	return RegelnBauen.darf_zahlen(s, umwandlungskosten(s, o, ziel))


static func wandle_um(s: Dictionary, ort_id: String, ziel: String) -> bool:
	if not darf_umwandeln(s, ort_id, ziel).is_empty():
		return false
	var o: Dictionary = s["sites"][ort_id]
	var kosten: float = umwandlungskosten(s, o, ziel)
	var dauer: int = maxi(1, RegelnBauen.bauzeit(s, int(RegelnDaten.ARTEN[ziel]["mon"])))
	s["cash"] = float(s["cash"]) - kosten
	o["st"] = "umbau"
	var p_umw: Dictionary = {
		"t": "ausbau",
		"id": ort_id,
		"ziel": ziel,
		"left": dauer,
		"of": dauer,
		"c": kosten,
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_umw)
	(s["proj"] as Array).append(p_umw)
	return true
