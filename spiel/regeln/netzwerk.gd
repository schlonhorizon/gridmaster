# Runde 6 Abschnitt 5: Doppel-Stromkreis nachruesten, Leitungs-Entlastung,
# 7 Netzplan-Ansichten (netzansicht) und Planungsmodus (plan_vorschau / plan_starte / plan_verwirf).
# Reine Regeln ohne Nodes und ohne Grafik.
class_name RegelnNetzwerk
extends RefCounted

const ANSICHTEN: Array[String] = ["auslastung", "winter", "ausfall", "fluss", "bilanz", "risiko", "spannung"]


static func leitungs_kapazitaet(s: Dictionary, l: Dictionary, mit_schaden: bool = true) -> float:
	var sp: Array = RegelnDaten.spannungen_fuer(s)
	var lv_idx: int = int(l["v"])
	var c_l: float = float(sp[lv_idx]["cap"])
	var sys: int = clampi(int(l.get("sys", 1)), 1, 2)
	if mit_schaden and String(l.get("st", "")) == "aus":
		sys = 1 if sys >= 2 else 0
	c_l *= float(sys)
	if RegelnR2.ist_r2(s):
		if lv_idx >= 1 and RegelnDaten.hat_faehigkeit(s, "leittechnik"):
			c_l *= 1.15
		if bool(l.get("verstaerkt", 0)) and RegelnDaten.hat_faehigkeit(s, "verstaerkung"):
			c_l *= 1.15
	return c_l


# --- Zweites System nachruesten (l.sys = 1 -> 2) ---

static func zweites_system_kosten(s: Dictionary, l: Dictionary) -> float:
	var basis: float = RegelnBauen.leitungskosten(float(l["d"]), int(l["v"]), s)
	return maxf(30.0, float(RegelnLand.js_round(basis * 0.75 / 5.0) * 5))


static func zweites_system(s: Dictionary, l: Dictionary) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if not RegelnIdeen.aktiv("doppel_stromkreis"):
		return "grund.idee_aus"
	if l.is_empty() or not l.has("id") or String(l.get("st", "")) != "ok":
		return "grund.leitung_nicht_bereit"
	if bool(l.get("kabel", 0)):
		return "grund.kabel_ein_system"
	if int(l.get("sys", 1)) >= 2:
		return "grund.schon_zwei_systeme"
	var lid: int = int(l["id"])
	for p: Dictionary in s.get("proj", []):
		if String(p.get("t", "")) == "line_sys2" and int(p.get("id", -1)) == lid:
			return "grund.umbau_laeuft"
	var kosten: float = zweites_system_kosten(s, l)
	var zahl_g: String = RegelnBauen.darf_zahlen(s, kosten)
	if not zahl_g.is_empty():
		return zahl_g
	var dauer: int = RegelnBauen.bauzeit(s, 1 if float(l["d"]) <= 50.0 else 2)
	s["cash"] = float(s["cash"]) - kosten
	var p_sys: Dictionary = {
		"t": "line_sys2",
		"id": lid,
		"left": dauer,
		"of": dauer,
		"c": kosten,
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_sys)
	(s["proj"] as Array).append(p_sys)
	return ""


# --- Entlastungsvorschlaege fuer volle Leitungen (max. 3 wirklich durchgerechnet) ---

static func _spitzen_auslastung_leitung(s: Dictionary, lid: int, stunden: Array = [7, 12, 18, 19]) -> float:
	var lines: Array = s.get("lines", [])
	var target_idx: int = -1
	var target_l: Dictionary = {}
	for li: int in range(lines.size()):
		if int((lines[li] as Dictionary)["id"]) == lid:
			target_idx = li
			target_l = lines[li]
			break
	if target_idx < 0:
		return 0.0
	var cap: float = leitungs_kapazitaet(s, target_l, true)
	if cap <= 1e-6:
		return 1.0
	var d: Dictionary = RegelnNetz.rechne_tag(s, int(s.get("m", 0)), s.get("wx", {}), {"hours": stunden, "soc": 0.4})
	var d_line: Array = d.get("line", [])
	if target_idx >= d_line.size():
		return 0.0
	var max_f: float = 0.0
	for h: int in stunden:
		max_f = maxf(max_f, absf(float((d_line[target_idx] as Array)[h])))
	return RegelnLand.clamp64(max_f / cap, 0.0, 1.0)


static func _komponente_20kv(s: Dictionary, start_a: String, start_b: String, max_tiefe: int = 3) -> Array[String]:
	var besucht: Dictionary = {start_a: 0, start_b: 0}
	var schlange: Array[String] = [start_a, start_b]
	var idx: int = 0
	var lines: Array = s.get("lines", [])
	while idx < schlange.size():
		var akt: String = schlange[idx]
		idx += 1
		var tiefe: int = int(besucht[akt])
		if tiefe >= max_tiefe:
			continue
		for l: Dictionary in lines:
			if String(l.get("st", "")) != "ok" or int(l.get("v", 0)) != 0:
				continue
			var na: String = String(l["a"])
			var nb: String = String(l["b"])
			var ziel: String = ""
			if na == akt:
				ziel = nb
			elif nb == akt:
				ziel = na
			if not ziel.is_empty() and not besucht.has(ziel):
				besucht[ziel] = tiefe + 1
				schlange.append(ziel)
	return schlange


static func _hat_spannung_leitung(s: Dictionary, oid: String, v_gesucht: int) -> bool:
	for l: Dictionary in s.get("lines", []):
		if String(l.get("st", "")) == "ok" and int(l.get("v", 0)) == v_gesucht:
			if String(l["a"]) == oid or String(l["b"]) == oid:
				return true
	return false


static func entlastung(s: Dictionary, l: Dictionary) -> Array:
	if not RegelnR2.ist_r2(s) or not RegelnIdeen.aktiv("entlastung"):
		return []
	if l.is_empty() or String(l.get("st", "")) != "ok":
		return []
	var lid: int = int(l["id"])
	var a_id: String = String(l["a"])
	var b_id: String = String(l["b"])
	var v_l: int = int(l["v"])
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(a_id) or not sites.has(b_id):
		return []
	var stunden: Array = [7, 12, 18, 19]
	var vorher: float = _spitzen_auslastung_leitung(s, lid, stunden)
	var vorschlaege: Array = []

	# 1. Altdorf-Fall: Volle 20-kV-Leitung, obwohl 110 kV in der Naehe liegt und 110-kV-faehige Betriebe/Orte nur am 20-kV-Ring haengen
	if v_l == 0:
		var ring_orte: Array[String] = _komponente_20kv(s, a_id, b_id, 3)
		var ring_110_kunden: Array[Dictionary] = []
		for oid: String in ring_orte:
			if not sites.has(oid):
				continue
			var o: Dictionary = sites[oid]
			var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
			if String(t["t"]) == "c" and bool(o.get("on", 0)) and (t["lv"] as Array).has(1) and not _hat_spannung_leitung(s, oid, 1):
				ring_110_kunden.append(o)
		ring_110_kunden.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return float(x.get("mw", 0.0)) > float(y.get("mw", 0.0))
		)
		# Naechstes 110-kV-Umspannwerk / 110-kV-Knoten suchen
		var sp_r2: Array = RegelnDaten.spannungen_fuer(s)
		var max_110: float = float(sp_r2[1]["max"])
		var knoten_110: Array[String] = []
		for sid: String in sites:
			var so: Dictionary = sites[sid]
			if String(so.get("st", "")) != "ok":
				continue
			var st_o: Dictionary = RegelnDaten.ARTEN[so["k"]]
			if (st_o["lv"] as Array).has(1) and (String(so["k"]) == "uw" or String(so["k"]) == "uw3" or _hat_spannung_leitung(s, sid, 1)):
				knoten_110.append(sid)

		if not ring_110_kunden.is_empty() and not knoten_110.is_empty():
			var ziel_k: Dictionary = ring_110_kunden[0]
			var zk_id: String = String(ziel_k["id"])
			var best_uw: String = ""
			var best_d: float = max_110
			for uid: String in knoten_110:
				if uid == zk_id:
					continue
				var dd: float = RegelnLand.abstand(ziel_k, sites[uid])
				if dd < best_d:
					best_d = dd
					best_uw = uid
			if not best_uw.is_empty():
				var s_sim: Dictionary = s.duplicate(true)
				var nl_sim: int = int(s_sim.get("nl", 9000)) + 100
				var kosten_110: float = 0.0
				# Wenn mehrere 110-kV-Betriebe am 20-kV-Ring haengen, pruefen wir die Umbindung des groessten (bzw. bis zu 3)
				var umgebunden: int = 0
				var leitungen_110: Array[Dictionary] = []
				for ki: int in range(mini(ring_110_kunden.size(), 3)):
					var ko: Dictionary = ring_110_kunden[ki]
					var koid: String = String(ko["id"])
					var d_k: float = RegelnLand.abstand(ko, sites[best_uw])
					if d_k <= max_110:
						(s_sim["lines"] as Array).append({
							"id": nl_sim + ki, "a": best_uw, "b": koid, "v": 1, "d": RegelnLand.runde_stellen(d_k, 1), "st": "ok", "n": 0, "sys": 1,
						})
						kosten_110 += RegelnBauen.leitungskosten(d_k, 1, s)
						leitungen_110.append({"a": best_uw, "b": koid, "v": 1, "d": RegelnLand.runde_stellen(d_k, 1)})
						umgebunden += 1
				var nachher_110: float = _spitzen_auslastung_leitung(s_sim, lid, stunden)
				if umgebunden > 0 and nachher_110 < vorher - 0.03:
					var txt_key: String = (
						"entlastung.ring_auf_110kv|%d|%s" % [ring_110_kunden.size(), String(sites[best_uw]["n"])]
						if ring_110_kunden.size() >= 2
						else "entlastung.auf_110kv|%s|%s" % [String(ziel_k["n"]), String(sites[best_uw]["n"])]
					)
					vorschlaege.append({
						"art": "hochspannung_anbinden",
						"text": txt_key,
						"kosten": kosten_110,
						"nachher": RegelnLand.runde_stellen(nachher_110, 3),
						"a": best_uw,
						"b": zk_id,
						"leitungen": leitungen_110,
						"_prio": 0,
					})

	# 2. Zweites System auf denselben Masten (l.sys = 2)
	if int(l.get("sys", 1)) == 1 and not bool(l.get("kabel", 0)) and RegelnIdeen.aktiv("doppel_stromkreis"):
		var s_sys: Dictionary = s.duplicate(true)
		for lx: Dictionary in s_sys["lines"]:
			if int(lx["id"]) == lid:
				lx["sys"] = 2
				break
		var nachher_sys: float = _spitzen_auslastung_leitung(s_sys, lid, stunden)
		if nachher_sys < vorher - 0.03:
			vorschlaege.append({
				"art": "zweites_system",
				"text": "entlastung.zweites_system|%s|%s" % [String(sites[a_id]["n"]), String(sites[b_id]["n"])],
				"kosten": zweites_system_kosten(s, l),
				"nachher": RegelnLand.runde_stellen(nachher_sys, 3),
				"a": a_id,
				"b": b_id,
				"_prio": 1,
			})

	# 3. Parallelleitung gleicher Spannung
	var pl_par: Dictionary = RegelnBauen.plane_leitung(s, a_id, b_id, v_l)
	var par_e: String = String(pl_par.get("e", ""))
	if par_e.is_empty() or par_e.begins_with("grund.kein_geld"):
		var s_par: Dictionary = s.duplicate(true)
		(s_par["lines"] as Array).append({
			"id": int(s_par.get("nl", 9000)) + 200, "a": a_id, "b": b_id, "v": v_l, "d": float(l["d"]), "st": "ok", "n": 1, "sys": 1,
		})
		var nachher_par: float = _spitzen_auslastung_leitung(s_par, lid, stunden)
		if nachher_par < vorher - 0.03:
			vorschlaege.append({
				"art": "parallel_leitung",
				"text": "entlastung.parallel_leitung|%s|%s" % [String(sites[a_id]["n"]), String(sites[b_id]["n"])],
				"kosten": float(pl_par.get("c", RegelnBauen.leitungskosten(float(l["d"]), v_l, s))),
				"nachher": RegelnLand.runde_stellen(nachher_par, 3),
				"a": a_id,
				"b": b_id,
				"_prio": 2,
			})

	# 4. Hoehere Spannung zwischen denselben Endpunkten (falls beide sie koennen)
	if v_l < 2:
		var v_hoch: int = v_l + 1
		var pl_h: Dictionary = RegelnBauen.plane_leitung(s, a_id, b_id, v_hoch)
		var ph_e: String = String(pl_h.get("e", ""))
		if (ph_e.is_empty() or ph_e.begins_with("grund.kein_geld")) and int(pl_h.get("v", -1)) == v_hoch:
			var s_h: Dictionary = s.duplicate(true)
			(s_h["lines"] as Array).append({
				"id": int(s_h.get("nl", 9000)) + 300, "a": a_id, "b": b_id, "v": v_hoch, "d": float(pl_h["d"]), "st": "ok", "n": 0, "sys": 1,
			})
			var nachher_h: float = _spitzen_auslastung_leitung(s_h, lid, stunden)
			if nachher_h < vorher - 0.03:
				var sp_name: String = String(RegelnDaten.spannungen_fuer(s)[v_hoch]["n"])
				vorschlaege.append({
					"art": "spannung_hoch",
					"text": "entlastung.spannung_hoch|%s|%s|%s" % [String(sites[a_id]["n"]), String(sites[b_id]["n"]), sp_name],
					"kosten": float(pl_h["c"]),
					"nachher": RegelnLand.runde_stellen(nachher_h, 3),
					"a": a_id,
					"b": b_id,
					"_prio": 1,
				})

	# 5. Leitungsverstaerkung (+15 % Kapazitaet mit Skill verstaerkung)
	if not bool(l.get("verstaerkt", 0)) and RegelnDaten.hat_faehigkeit(s, "verstaerkung"):
		var s_v: Dictionary = s.duplicate(true)
		for lx: Dictionary in s_v["lines"]:
			if int(lx["id"]) == lid:
				lx["verstaerkt"] = 1
				break
		var nachher_v: float = _spitzen_auslastung_leitung(s_v, lid, stunden)
		if nachher_v < vorher - 0.02:
			vorschlaege.append({
				"art": "verstaerken",
				"text": "entlastung.verstaerken|%s|%s" % [String(sites[a_id]["n"]), String(sites[b_id]["n"])],
				"kosten": RegelnR2.verstaerken_kosten(s, l),
				"nachher": RegelnLand.runde_stellen(nachher_v, 3),
				"a": a_id,
				"b": b_id,
				"_prio": 2,
			})

	vorschlaege.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var px: int = int(x.get("_prio", 2))
		var py: int = int(y.get("_prio", 2))
		if px != py and (px == 0 or py == 0):
			return px < py
		var nx: float = float(x["nachher"])
		var ny: float = float(y["nachher"])
		if absf(nx - ny) > 0.05:
			return nx < ny
		return float(x["kosten"]) < float(y["kosten"])
	)
	var erg: Array = []
	for i: int in range(mini(3, vorschlaege.size())):
		var e: Dictionary = (vorschlaege[i] as Dictionary).duplicate()
		e.erase("_prio")
		erg.append(e)
	return erg


# --- 7 Netzplan-Ansichten: netzansicht(s, art) ---

static func netzansicht(s: Dictionary, art: String) -> Dictionary:
	var linien_w: Dictionary = {}
	var orte_w: Dictionary = {}
	var felder_w: Dictionary = {}
	var sites: Dictionary = s.get("sites", {})
	var lines: Array = s.get("lines", [])
	var fids: Array[String] = RegelnLand.feld_ids()
	for fid: String in fids:
		felder_w[fid] = 0.0

	match art:
		"auslastung":
			var d: Dictionary = RegelnBilanz._heute_gecached(s)
			var d_line: Array = d.get("line", [])
			var d_tr: Dictionary = d.get("tr", {})
			for li: int in range(lines.size()):
				var l: Dictionary = lines[li]
				var lid: int = int(l["id"])
				var cap: float = leitungs_kapazitaet(s, l, true)
				var max_f: float = 0.0
				if li < d_line.size():
					for fv: float in d_line[li]:
						max_f = maxf(max_f, absf(fv))
				var val: float = RegelnLand.runde_stellen(RegelnLand.clamp64(max_f / cap if cap > 1e-6 else 0.0, 0.0, 1.0), 3)
				linien_w[lid] = val
				var fa: String = String(sites.get(String(l["a"]), {}).get("f", ""))
				if felder_w.has(fa):
					felder_w[fa] = maxf(float(felder_w[fa]), val)
			var trafo_fak: float = 1.5 if RegelnDaten.hat_faehigkeit(s, "trafo") else 1.0
			for oid: String in sites:
				var o: Dictionary = sites[oid]
				var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
				if t.has("tr") and d_tr.has(oid):
					var m_tr: float = 0.0
					for tv: float in d_tr[oid]:
						m_tr = maxf(m_tr, tv)
					orte_w[oid] = RegelnLand.runde_stellen(RegelnLand.clamp64(m_tr / (float(t["tr"]) * trafo_fak), 0.0, 1.0), 3)
				else:
					orte_w[oid] = 0.0

		"winter":
			var w_flau: Array[float] = []
			w_flau.resize(24)
			w_flau.fill(0.05)
			var wx_w: Dictionary = {"wind": w_flau, "sun": 0.4, "cold": 1.15, "calm": 1}
			var d_w: Dictionary = RegelnNetz.rechne_tag(s, 10, wx_w, {"hours": [18, 19], "soc": 0.3})
			var d_line: Array = d_w.get("line", [])
			for li: int in range(lines.size()):
				var l: Dictionary = lines[li]
				var lid: int = int(l["id"])
				var cap: float = leitungs_kapazitaet(s, l, true)
				var max_f: float = 0.0
				if li < d_line.size():
					for h: int in [18, 19]:
						max_f = maxf(max_f, absf(float((d_line[li] as Array)[h])))
				var val: float = RegelnLand.runde_stellen(RegelnLand.clamp64(max_f / cap if cap > 1e-6 else 0.0, 0.0, 1.0), 3)
				linien_w[lid] = val
				var fa: String = String(sites.get(String(l["a"]), {}).get("f", ""))
				if felder_w.has(fa):
					felder_w[fa] = maxf(float(felder_w[fa]), val)
			var cust_w: Dictionary = d_w.get("cust", {})
			for oid: String in sites:
				var o: Dictionary = sites[oid]
				var val_o: float = 0.0
				if cust_w.has(oid):
					var l19: float = float((cust_w[oid]["l"] as Array)[19])
					var s19: float = float((cust_w[oid]["s"] as Array)[19])
					if l19 > 1e-6:
						val_o = RegelnLand.clamp64((l19 - s19) / l19, 0.0, 1.0)
				orte_w[oid] = RegelnLand.runde_stellen(val_o, 3)
				var fo: String = String(o.get("f", ""))
				if felder_w.has(fo):
					felder_w[fo] = maxf(float(felder_w[fo]), val_o)

		"ausfall":
			var krit: Dictionary = RegelnNetz.kritisch(s)
			var ges_mw: float = 0.0
			for o: Dictionary in RegelnDaten.kunden(s):
				ges_mw += float(o.get("mw", 0.0))
			ges_mw = maxf(1.0, ges_mw)
			var verwundbar: Dictionary = {}
			for l: Dictionary in lines:
				var lid: int = int(l["id"])
				var dunkel: Array = krit.get(lid, [])
				var lost_mw: float = 0.0
				for cid: Variant in dunkel:
					var cs: String = String(cid)
					verwundbar[cs] = true
					if sites.has(cs):
						lost_mw += float(sites[cs].get("mw", 0.0))
				var val: float = 0.0 if dunkel.is_empty() else RegelnLand.clamp64(maxf(0.25, (lost_mw / ges_mw) * 2.5), 0.0, 1.0)
				linien_w[lid] = RegelnLand.runde_stellen(val, 3)
			var f_ges: Dictionary = {}
			var f_verw: Dictionary = {}
			for oid: String in sites:
				var o: Dictionary = sites[oid]
				var ist_v: float = 1.0 if verwundbar.has(oid) else 0.0
				orte_w[oid] = ist_v
				if String(RegelnDaten.ARTEN[o["k"]]["t"]) == "c" and bool(o.get("on", 0)):
					var fo: String = String(o.get("f", ""))
					f_ges[fo] = int(f_ges.get(fo, 0)) + 1
					if verwundbar.has(oid):
						f_verw[fo] = int(f_verw.get(fo, 0)) + 1
			for fid: String in fids:
				var g_f: int = int(f_ges.get(fid, 0))
				felder_w[fid] = RegelnLand.runde_stellen(float(f_verw.get(fid, 0)) / float(g_f), 3) if g_f > 0 else 0.0

		"fluss":
			var d: Dictionary = RegelnBilanz._heute_gecached(s)
			var h: int = clampi(int(s.get("h", 12)), 0, 23)
			var d_line: Array = d.get("line", [])
			for li: int in range(lines.size()):
				var l: Dictionary = lines[li]
				var lid: int = int(l["id"])
				var cap: float = leitungs_kapazitaet(s, l, true)
				var fl: float = float((d_line[li] as Array)[h]) if li < d_line.size() else 0.0
				var signed_v: float = RegelnLand.runde_stellen(RegelnLand.clamp64(fl / cap if cap > 1e-6 else 0.0, -1.0, 1.0), 3)
				linien_w[lid] = signed_v
				var fa: String = String(sites.get(String(l["a"]), {}).get("f", ""))
				if felder_w.has(fa):
					felder_w[fa] = maxf(float(felder_w[fa]), absf(signed_v))
			var d_gen: Dictionary = d.get("gen", {})
			for oid: String in sites:
				var val_o: float = 0.0
				if d_gen.has(oid):
					var g_h: float = float((d_gen[oid] as Array)[h])
					var o: Dictionary = sites[oid]
					var cap_o: float = maxf(1.0, float(o.get("mw", RegelnDaten.ARTEN[o["k"]].get("mw", 1.0))))
					val_o = RegelnLand.clamp64(absf(g_h) / cap_o, 0.0, 1.0)
				orte_w[oid] = RegelnLand.runde_stellen(val_o, 3)

		"bilanz":
			var d: Dictionary = RegelnBilanz._heute_gecached(s)
			var h: int = clampi(int(s.get("h", 12)), 0, 23)
			var d_gen: Dictionary = d.get("gen", {})
			var d_cust: Dictionary = d.get("cust", {})
			var f_gen: Dictionary = {}
			var f_last: Dictionary = {}
			for oid: String in sites:
				var o: Dictionary = sites[oid]
				var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
				var tt: String = String(t["t"])
				var fo: String = String(o.get("f", ""))
				if tt == "g" and String(o.get("st", "")) == "ok":
					var g_v: float = float((d_gen[oid] as Array)[h]) if d_gen.has(oid) else 0.0
					f_gen[fo] = float(f_gen.get(fo, 0.0)) + maxf(0.0, g_v)
					orte_w[oid] = 1.0 if g_v > 0.01 else 0.5
				elif tt == "c" and bool(o.get("on", 0)):
					var l_v: float = float((d_cust[oid]["l"] as Array)[h]) if d_cust.has(oid) else 0.0
					f_last[fo] = float(f_last.get(fo, 0.0)) + l_v
					orte_w[oid] = 0.0
				else:
					orte_w[oid] = 0.5
			for fid: String in fids:
				var fg: float = float(f_gen.get(fid, 0.0))
				var fl: float = float(f_last.get(fid, 0.0))
				var s_gl: float = fg + fl
				felder_w[fid] = RegelnLand.runde_stellen(0.5 + 0.5 * ((fg - fl) / s_gl), 3) if s_gl > 1e-6 else 0.5
			var d_line: Array = d.get("line", [])
			for li: int in range(lines.size()):
				var l: Dictionary = lines[li]
				var lid: int = int(l["id"])
				var cap: float = leitungs_kapazitaet(s, l, true)
				var fl: float = absf(float((d_line[li] as Array)[h])) if li < d_line.size() else 0.0
				linien_w[lid] = RegelnLand.runde_stellen(RegelnLand.clamp64(fl / cap if cap > 1e-6 else 0.0, 0.0, 1.0), 3)

		"risiko":
			var max_gew: float = 1.0
			var gew_map: Dictionary = {}
			for l: Dictionary in lines:
				var lid: int = int(l["id"])
				var gw: float = RegelnR2.sturm_gewicht_leitung(s, l)
				gew_map[lid] = gw
				if gw > max_gew:
					max_gew = gw
			for l: Dictionary in lines:
				var lid: int = int(l["id"])
				var val: float = 0.0
				if not bool(l.get("kabel", 0)):
					var gw: float = float(gew_map[lid])
					var alter_r: float = RegelnLand.clamp64(float(l.get("alter", 0.0)) / 180.0, 0.0, 1.0)
					var ueber_r: float = RegelnLand.clamp64(float(l.get("ueberlast_monate", 0.0)) / 6.0, 0.0, 1.0)
					var rel_w: float = RegelnLand.clamp64(gw / max_gew, 0.0, 1.0)
					val = RegelnLand.clamp64(maxf(rel_w * 0.65, alter_r * 0.45 + ueber_r * 0.55), 0.0, 1.0)
					if bool(l.get("verstaerkt", 0)):
						val *= 0.35
				linien_w[lid] = RegelnLand.runde_stellen(val, 3)
				var fa: String = String(sites.get(String(l["a"]), {}).get("f", ""))
				if felder_w.has(fa):
					felder_w[fa] = maxf(float(felder_w[fa]), val)
			for oid: String in sites:
				var o: Dictionary = sites[oid]
				var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
				var val_o: float = 0.0
				if String(t["t"]) == "g" and not bool(t.get("priv", 0)):
					var z: Dictionary = RegelnR2.zustand(s, o)
					var leb: float = float(z.get("leben", 240.0))
					val_o = RegelnLand.clamp64(float(z.get("alter", 0.0)) / leb if leb > 0.0 else 0.0, 0.0, 1.0)
				orte_w[oid] = RegelnLand.runde_stellen(val_o, 3)
				var fo: String = String(o.get("f", ""))
				if felder_w.has(fo):
					felder_w[fo] = maxf(float(felder_w[fo]), val_o)

		"spannung":
			const V_WERT: Array[float] = [0.25, 0.60, 1.0]
			for l: Dictionary in lines:
				var lid: int = int(l["id"])
				var vv: float = V_WERT[clampi(int(l.get("v", 0)), 0, 2)]
				linien_w[lid] = vv
				var fa: String = String(sites.get(String(l["a"]), {}).get("f", ""))
				var fb: String = String(sites.get(String(l["b"]), {}).get("f", ""))
				if felder_w.has(fa):
					felder_w[fa] = maxf(float(felder_w[fa]), vv)
				if felder_w.has(fb):
					felder_w[fb] = maxf(float(felder_w[fb]), vv)
			for oid: String in sites:
				var o: Dictionary = sites[oid]
				var lvs: Array = RegelnDaten.ARTEN[o["k"]].get("lv", [])
				var max_v: int = -1
				for lv_i: Variant in lvs:
					if int(lv_i) > max_v:
						max_v = int(lv_i)
				orte_w[oid] = V_WERT[clampi(max_v, 0, 2)] if max_v >= 0 else 0.0

		_:
			pass

	return {
		"linien": linien_w,
		"orte": orte_w,
		"felder": felder_w,
	}


# --- Planungsmodus (s.plan = {bau: [...], abriss: [leitungs_id]}) ---

static func _simuliere_dauer_monate(dauern: Array[int], trupps: int) -> int:
	if dauern.is_empty():
		return 0
	var slots: Array[int] = []
	slots.resize(maxi(1, trupps))
	slots.fill(0)
	for d_m: int in dauern:
		var min_i: int = 0
		for i: int in range(1, slots.size()):
			if slots[i] < slots[min_i]:
				min_i = i
		slots[min_i] += maxi(1, d_m)
	var max_m: int = 0
	for v: int in slots:
		if v > max_m:
			max_m = v
	return max_m


static func plan_vorschau(s: Dictionary) -> Dictionary:
	var res_vor: float = float(RegelnStromdaten.reserve(s)["reserve"])
	var leer: Dictionary = {"kosten": 0.0, "monate": 0, "reserve": [res_vor, res_vor], "grund": ""}
	if not RegelnR2.ist_r2(s):
		leer["grund"] = "grund.nur_regelwerk2"
		return leer
	if not RegelnIdeen.aktiv("planungsmodus"):
		leer["grund"] = "grund.idee_aus"
		return leer
	var plan_v: Variant = s.get("plan", null)
	if not (plan_v is Dictionary):
		leer["grund"] = "grund.plan_leer"
		return leer
	var plan: Dictionary = plan_v
	var bau_liste: Array = plan.get("bau", []) if plan.get("bau", null) is Array else []
	var abriss_liste: Array = plan.get("abriss", []) if plan.get("abriss", null) is Array else []
	if bau_liste.is_empty() and abriss_liste.is_empty():
		leer["grund"] = "grund.plan_leer"
		return leer

	var s_sim: Dictionary = s.duplicate(true)
	s_sim["cash"] = 1e9
	var kosten_ges: float = 0.0
	var dauern: Array[int] = []
	var grund: String = ""
	var id_map: Dictionary = {}

	# 1. Erst geplante Bauwerke pruefen und setzen
	for bi: int in range(bau_liste.size()):
		var item: Dictionary = bau_liste[bi]
		if not item.has("k"):
			continue
		var k: String = String(item["k"])
		var x: float = float(item["x"])
		var z: float = float(item["z"])
		var g_b: String = RegelnBauen.darf_bauen(s_sim, k, x, z)
		if not g_b.is_empty() and grund.is_empty():
			grund = g_b
			break
		var o_neu: Dictionary = RegelnBauen.baue(s_sim, k, x, z)
		if o_neu.is_empty():
			if grund.is_empty():
				grund = "grund.bau_fehlgeschlagen"
			break
		o_neu["st"] = "ok"
		if item.has("id"):
			id_map[String(item["id"])] = String(o_neu["id"])
		var p_last: Dictionary = (s_sim["proj"] as Array).back()
		kosten_ges += float(p_last.get("c", 0.0))
		dauern.append(int(p_last.get("of", 1)))

	# 2. Danach geplante Leitungen pruefen und setzen
	if grund.is_empty():
		for bi: int in range(bau_liste.size()):
			var item: Dictionary = bau_liste[bi]
			if item.has("k") or not (item.has("a") and item.has("b")):
				continue
			var a_id: String = String(id_map.get(String(item["a"]), String(item["a"])))
			var b_id: String = String(id_map.get(String(item["b"]), String(item["b"])))
			var v_w: int = int(item.get("v", -1))
			var l_opt: Dictionary = {"sys": int(item.get("sys", 1)), "kabel": int(item.get("kabel", 0))}
			var pl: Dictionary = RegelnBauen.plane_leitung(s_sim, a_id, b_id, v_w, l_opt)
			if not String(pl.get("e", "")).is_empty():
				grund = String(pl["e"])
				break
			var l_neu: Dictionary = RegelnBauen.baue_leitung(s_sim, a_id, b_id, v_w, l_opt)
			if l_neu.is_empty():
				grund = "grund.bau_fehlgeschlagen"
				break
			l_neu["st"] = "ok"
			kosten_ges += float(pl.get("c", 0.0))
			dauern.append(int(pl.get("mon", 1)))

	# 3. Geplante Abrisse simulieren (erst wenn Neues laeuft!)
	if grund.is_empty():
		for lid_v: Variant in abriss_liste:
			var lid: int = int(lid_v)
			for lx: Dictionary in (s_sim["lines"] as Array).duplicate():
				if int(lx["id"]) == lid:
					RegelnBauen.reisse_ab(s_sim, lx)
					break

	if grund.is_empty():
		grund = RegelnBauen.darf_zahlen(s, kosten_ges)

	var monate_ges: int = _simuliere_dauer_monate(dauern, RegelnDaten.bautrupps(s))
	var res_nach: float = float(RegelnStromdaten.reserve(s_sim)["reserve"]) if grund.is_empty() else res_vor
	return {
		"kosten": kosten_ges,
		"monate": monate_ges,
		"reserve": [res_vor, res_nach],
		"grund": grund,
	}


static func plan_starte(s: Dictionary) -> String:
	var vor: Dictionary = plan_vorschau(s)
	var grund: String = String(vor.get("grund", ""))
	if not grund.is_empty():
		return grund
	var plan: Dictionary = s["plan"]
	var bau_liste: Array = plan.get("bau", [])
	var abriss_liste: Array = plan.get("abriss", [])
	var batch_id: int = int(s.get("nl", 1))
	s["nl"] = batch_id + 1
	var id_map: Dictionary = {}
	var hat_bau: bool = false

	# 1. Bauwerke starten
	for item_v: Variant in bau_liste:
		var item: Dictionary = item_v
		if not item.has("k"):
			continue
		var o_neu: Dictionary = RegelnBauen.baue(s, String(item["k"]), float(item["x"]), float(item["z"]))
		if o_neu.is_empty():
			return "grund.bau_fehlgeschlagen"
		if item.has("id"):
			id_map[String(item["id"])] = String(o_neu["id"])
		var p_last: Dictionary = (s["proj"] as Array).back()
		p_last["plan_batch"] = batch_id
		hat_bau = true

	# 2. Leitungen starten
	for item_v: Variant in bau_liste:
		var item: Dictionary = item_v
		if item.has("k") or not (item.has("a") and item.has("b")):
			continue
		var a_id: String = String(id_map.get(String(item["a"]), String(item["a"])))
		var b_id: String = String(id_map.get(String(item["b"]), String(item["b"])))
		var v_w: int = int(item.get("v", -1))
		var l_opt: Dictionary = {"sys": int(item.get("sys", 1)), "kabel": int(item.get("kabel", 0))}
		var l_neu: Dictionary = RegelnBauen.baue_leitung(s, a_id, b_id, v_w, l_opt)
		if l_neu.is_empty():
			return "grund.bau_fehlgeschlagen"
		var p_last: Dictionary = (s["proj"] as Array).back()
		p_last["plan_batch"] = batch_id
		hat_bau = true

	# 3. Alte Leitungen erst abreissen, wenn alles Neue laeuft (sofort nur wenn nichts neu gebaut wird)
	var abriss_ids: Array[int] = []
	for lid_v: Variant in abriss_liste:
		abriss_ids.append(int(lid_v))
	if not abriss_ids.is_empty():
		if not hat_bau:
			for lid: int in abriss_ids:
				for lx: Dictionary in (s["lines"] as Array).duplicate():
					if int(lx["id"]) == lid:
						RegelnBauen.reisse_ab(s, lx)
						break
		else:
			if not s.has("plan_abriss") or not (s["plan_abriss"] is Array):
				s["plan_abriss"] = []
			(s["plan_abriss"] as Array).append({"batch": batch_id, "ids": abriss_ids})

	s["plan"] = {"bau": [], "abriss": []}
	return ""


static func plan_verwirf(s: Dictionary) -> void:
	s["plan"] = {"bau": [], "abriss": []}


static func pruefe_plan_abriss(s: Dictionary, ev: Array) -> void:
	if not s.has("plan_abriss") or not (s["plan_abriss"] is Array):
		return
	var pending: Array = s["plan_abriss"]
	if pending.is_empty():
		return
	var aktive_batches: Dictionary = {}
	for p: Dictionary in s.get("proj", []):
		if p.has("plan_batch"):
			aktive_batches[int(p["plan_batch"])] = true
	var rest: Array = []
	for eintrag_v: Variant in pending:
		if not (eintrag_v is Dictionary):
			continue
		var eintrag: Dictionary = eintrag_v
		var bid: int = int(eintrag.get("batch", -1))
		if aktive_batches.has(bid):
			rest.append(eintrag)
		else:
			for lid_v: Variant in eintrag.get("ids", []):
				var lid: int = int(lid_v)
				for lx: Dictionary in (s["lines"] as Array).duplicate():
					if int(lx["id"]) == lid:
						RegelnBauen.reisse_ab(s, lx)
						break
			ev.append({"t": "plan_fertig", "batch": bid})
	s["plan_abriss"] = rest
