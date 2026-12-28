# Runde 6 Abschnitt 2: Flaechen-Parks (Windpark, Solarpark, Wind auf See, Tagebau).
# Sechseck-Raster mit 2,5 km Radius, gemeinsamer Anschluss, schrittweiser Ausbau,
# Alterung & Modernisierung als Ganzes, Tagebau graebt Zelle fuer Zelle weiter.
# Reine 64-Bit-float-Geometrie ohne Nodes und ohne Grafik.
class_name RegelnParks
extends RefCounted

const ZELLE_R: float = 2.5
const HEX_W: float = sqrt(3.0) * 2.5
const HEX_H: float = 1.5 * 2.5

const PARK_ARTEN: Array[String] = ["windpark", "solarpark", "seepark", "tagebau"]

const NACHBARN: Array = [
	[1, 0], [-1, 0], [0, 1], [0, -1], [1, -1], [-1, 1],
]


static func ist_park_art(k: String) -> bool:
	return PARK_ARTEN.has(k)


static func ist_park(o: Dictionary) -> bool:
	return ist_park_art(String(o.get("k", ""))) and o.has("zellen")


static func _id_zu_qr(cid: String) -> Array[int]:
	var teile: PackedStringArray = cid.split(",")
	if teile.size() != 2:
		return []
	if not teile[0].is_valid_int() or not teile[1].is_valid_int():
		return []
	return [int(teile[0]), int(teile[1])]


static func _qr_zu_id(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


static func _qr_zu_xz(q: int, r: int) -> Array[float]:
	var x: float = RegelnLand.runde_stellen(HEX_W * (float(q) + float(r) * 0.5), 2)
	var z: float = RegelnLand.runde_stellen(HEX_H * float(r), 2)
	return [x, z]


static func _xz_zu_qr(x: float, z: float) -> Array[int]:
	var rf: float = z / HEX_H
	var qf: float = x / HEX_W - rf * 0.5
	var sf: float = -qf - rf
	var rq: int = RegelnLand.js_round(qf)
	var rr: int = RegelnLand.js_round(rf)
	var rs: int = RegelnLand.js_round(sf)
	var dq: float = absf(float(rq) - qf)
	var dr: float = absf(float(rr) - rf)
	var ds: float = absf(float(rs) - sf)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return [rq, rr]


static func park_werte(s: Dictionary, k: String) -> Dictionary:
	# Staerkere Anlagen & groessere Flaechen durch bisherige _m / _g Entwicklungsstufen.
	match k:
		"windpark":
			if RegelnDaten.hat_faehigkeit(s, "wind_g"):
				return {"mw": 4.8, "kosten": 1160.0, "pacht": 2.2, "up": 18.5, "max_zellen": 28, "cf": 0.42, "lv": [0, 1, 2]}
			if RegelnDaten.hat_faehigkeit(s, "wind_m"):
				return {"mw": 3.2, "kosten": 820.0, "pacht": 2.2, "up": 13.0, "max_zellen": 16, "cf": 0.42, "lv": [0, 1]}
			return {"mw": 2.0, "kosten": 560.0, "pacht": 2.2, "up": 8.5, "max_zellen": 8, "cf": 0.42, "lv": [0, 1]}
		"solarpark":
			if RegelnDaten.hat_faehigkeit(s, "solar_g"):
				return {"mw": 3.8, "kosten": 580.0, "pacht": 1.4, "up": 8.2, "max_zellen": 28, "cf": 0.16, "lv": [0, 1]}
			if RegelnDaten.hat_faehigkeit(s, "solar_m"):
				return {"mw": 2.6, "kosten": 420.0, "pacht": 1.4, "up": 5.8, "max_zellen": 16, "cf": 0.16, "lv": [0, 1]}
			return {"mw": 1.6, "kosten": 280.0, "pacht": 1.4, "up": 3.8, "max_zellen": 8, "cf": 0.16, "lv": [0, 1]}
		"seepark":
			if RegelnDaten.hat_faehigkeit(s, "off_g"):
				return {"mw": 9.0, "kosten": 2300.0, "pacht": 4.5, "up": 30.0, "max_zellen": 24, "cf": 0.54, "lv": [1, 2]}
			return {"mw": 6.0, "kosten": 1650.0, "pacht": 4.5, "up": 22.0, "max_zellen": 12, "cf": 0.54, "lv": [1, 2]}
		"tagebau":
			return {"mw": 0.0, "kosten": 650.0, "pacht": 3.0, "up": 26.0, "max_zellen": 16, "cf": 0.0, "foerd": 14000.0, "vorrat": 180000.0, "lv": []}
		_:
			return {"mw": 0.0, "kosten": 0.0, "pacht": 0.0, "up": 0.0, "max_zellen": 0, "cf": 0.0, "lv": []}


static func kosten_je_anlage(s: Dictionary, k: String) -> float:
	var w: Dictionary = park_werte(s, k)
	var basis: float = float(w["kosten"])
	if basis <= 0.0:
		return 0.0
	var fak: float = RegelnR2.baukosten_faktor(s)
	var t: Dictionary = RegelnDaten.ARTEN[k]
	if String(t.get("b", "")) == "Erneuerbar" and RegelnDaten.hat_faehigkeit(s, "foerderung_sk"):
		fak *= 0.85
	fak *= RegelnBaufirmen.preisfaktor(s, k, false)
	return float(RegelnLand.js_round(basis * fak / 10.0) * 10)


static func _belegte_zellen_map(s: Dictionary, ignorier_ort: String = "") -> Dictionary:
	var map: Dictionary = {}
	var sites: Dictionary = s.get("sites", {})
	for sid: String in sites:
		if sid == ignorier_ort:
			continue
		var o: Dictionary = sites[sid]
		if o.has("zellen") and o["zellen"] is Array:
			for z_v: Variant in o["zellen"]:
				if z_v is Dictionary:
					map[String((z_v as Dictionary).get("id", ""))] = String(o.get("n", sid))
	return map


static func _guete_stelle(k: String, x: float, z: float) -> float:
	match k:
		"windpark", "seepark":
			return RegelnLand.runde_stellen(RegelnLand.wind(x, z), 2)
		"solarpark":
			return RegelnLand.runde_stellen(RegelnLand.sonne(x, z), 2)
		"tagebau":
			return float(RegelnLand.vorkommen(x, z).get("braunkohle", 0.0))
		_:
			return 0.0


static func _pruefe_zelle(s: Dictionary, k: String, cid: String, x: float, z: float, belegt_map: Dictionary, ignorier_ort: String = "") -> Dictionary:
	var guete: float = _guete_stelle(k, x, z)
	var grund: String = ""
	if not RegelnR2.ist_r2(s):
		grund = "grund.nur_regelwerk2"
	elif not ist_park_art(k):
		grund = "grund.unbekannte_parkart"
	else:
		var t: Dictionary = RegelnDaten.ARTEN[k]
		if t.has("skill") and not RegelnDaten.hat_faehigkeit(s, String(t["skill"])):
			grund = "grund.braucht_faehigkeit|%s" % String(t["skill"])
	if grund.is_empty():
		var f: Variant = RegelnLand.feld_bei(x, z)
		var own: Array = s.get("own", [])
		if not (f is String) or not own.has(f):
			grund = "grund.feld_fremd"
	if grund.is_empty():
		var y: float = RegelnLand.hoehe(x, z)
		var meer: bool = y < -1.4
		if k == "seepark":
			if not meer:
				grund = "grund.nur_meer"
		else:
			if meer:
				grund = "grund.nicht_wasser"
			elif RegelnLand.fluss_abstand(x, z) < 5.2:
				grund = "grund.zu_nah_fluss"
			elif k == "tagebau" and guete < 0.30:
				grund = "grund.kein_vorkommen|braunkohle"
	if grund.is_empty() and belegt_map.has(cid):
		grund = "grund.zu_nah|%s" % String(belegt_map[cid])
	if grund.is_empty():
		# Abstand zu bestehenden Gebaeuden (fremde Leitungen duerfen darueberlaufen!)
		# Windraeder halten mindestens eine volle Zelle Abstand zu Wohnhaeusern.
		var sites: Dictionary = s.get("sites", {})
		for sid: String in sites:
			if sid == ignorier_ort:
				continue
			var o: Dictionary = sites[sid]
			if o.has("zellen"):
				continue
			var t_o: Dictionary = RegelnDaten.ARTEN[o["k"]]
			var r_o: float = float(t_o["r"])
			var dist_o: float = RegelnLand.hypot(float(o["x"]) - x, float(o["z"]) - z)
			if k == "windpark" and String(t_o.get("g", "")) == "Wohnen":
				if dist_o < r_o + ZELLE_R * 3.0:
					grund = "grund.zu_nah_haus|%s" % String(o["n"])
					break
			elif dist_o < (r_o + ZELLE_R) * 0.85:
				grund = "grund.zu_nah|%s" % String(o["n"])
				break
	if grund.is_empty():
		for q_v: Variant in s.get("ask", []):
			if not (q_v is Dictionary):
				continue
			var qd: Dictionary = q_v
			var t_q: Dictionary = RegelnDaten.ARTEN[qd["k"]]
			var r_anf: float = float(t_q["r"])
			var min_ab_q: float = (r_anf + ZELLE_R * 3.0) if (k == "windpark" and String(t_q.get("g", "")) == "Wohnen") else ((r_anf + ZELLE_R) * 0.85)
			for p: Dictionary in qd.get("spots", []):
				if RegelnLand.hypot(float(p["x"]) - x, float(p["z"]) - z) < min_ab_q:
					grund = "grund.reserviert|%s" % String(qd["n"])
					break
			if not grund.is_empty():
				break
	return {
		"id": cid,
		"x": x,
		"z": z,
		"frei": grund.is_empty(),
		"grund": grund,
		"guete": guete,
	}


static func parkzellen(s: Dictionary, k: String, x: float, z: float, umkreis: float) -> Array:
	var erg: Array = []
	if not ist_park_art(k):
		return erg
	var r_lim: float = clampf(umkreis, ZELLE_R, 120.0)
	var zentrum: Array[int] = _xz_zu_qr(x, z)
	var cq: int = zentrum[0]
	var cr: int = zentrum[1]
	var schritte: int = int(ceil(r_lim / minf(HEX_W, HEX_H))) + 2
	var belegt: Dictionary = _belegte_zellen_map(s)
	for dr: int in range(-schritte, schritte + 1):
		var rr: int = cr + dr
		for dq: int in range(-schritte, schritte + 1):
			var qq: int = cq + dq
			var pos: Array[float] = _qr_zu_xz(qq, rr)
			var cx: float = pos[0]
			var cz: float = pos[1]
			if RegelnLand.hypot(cx - x, cz - z) > r_lim:
				continue
			var cid: String = _qr_zu_id(qq, rr)
			erg.append(_pruefe_zelle(s, k, cid, cx, cz, belegt))
	return erg


static func _ist_zusammenhaengend(ids: Array) -> bool:
	if ids.size() <= 1:
		return not ids.is_empty()
	var menge: Dictionary = {}
	for v: Variant in ids:
		menge[String(v)] = true
	var besucht: Dictionary = {}
	var start_id: String = String(ids[0])
	var schlange: Array[String] = [start_id]
	besucht[start_id] = true
	var idx: int = 0
	while idx < schlange.size():
		var akt: String = schlange[idx]
		idx += 1
		var qr: Array[int] = _id_zu_qr(akt)
		if qr.is_empty():
			continue
		for nb: Array in NACHBARN:
			var nid: String = _qr_zu_id(qr[0] + int(nb[0]), qr[1] + int(nb[1]))
			if menge.has(nid) and not besucht.has(nid):
				besucht[nid] = true
				schlange.append(nid)
	return besucht.size() == menge.size()


static func _berechne_anschluss(s: Dictionary, k: String, zellen_daten: Array) -> Dictionary:
	# Waehlt die Zelle am Rand der Flaeche, die am naechsten am bestehenden Netz (oder Feldmitte) liegt.
	var sites: Dictionary = s.get("sites", {})
	var ref_x: float = 0.0
	var ref_z: float = 0.0
	var hat_ref: bool = false
	var best_ref_d: float = 1e18
	var sum_x: float = 0.0
	var sum_z: float = 0.0
	for zd: Dictionary in zellen_daten:
		sum_x += float(zd["x"])
		sum_z += float(zd["z"])
	var mx: float = sum_x / float(maxi(1, zellen_daten.size()))
	var mz: float = sum_z / float(maxi(1, zellen_daten.size()))
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		var ot: String = String(RegelnDaten.ARTEN[o["k"]]["t"])
		if ot == "k" or ot == "g" or ot == "c":
			var d: float = RegelnLand.hypot(float(o["x"]) - mx, float(o["z"]) - mz)
			if d < best_ref_d:
				best_ref_d = d
				ref_x = float(o["x"])
				ref_z = float(o["z"])
				hat_ref = true
	if not hat_ref:
		ref_x = mx
		ref_z = mz
	var best_z: Dictionary = zellen_daten[0]
	var best_d: float = 1e18
	for zd: Dictionary in zellen_daten:
		var d: float = RegelnLand.hypot(float(zd["x"]) - ref_x, float(zd["z"]) - ref_z)
		if d < best_d:
			best_d = d
			best_z = zd
	var _k_unused: String = k
	return {"x": float(best_z["x"]), "z": float(best_z["z"])}


static func park_vorschau(s: Dictionary, k: String, ids: Array) -> Dictionary:
	var w: Dictionary = park_werte(s, k)
	var k_anlage: float = kosten_je_anlage(s, k)
	var up_fak: float = RegelnR2.unterhalt_faktor(s) if RegelnR2.ist_r2(s) else 1.0
	var anschluss_c: float = RegelnR2.baukosten_fuer(s, k) if RegelnDaten.ARTEN.has(k) else 0.0
	var leer: Dictionary = {
		"grund": "",
		"pacht_monat": 0.0,
		"hoechst_mw": 0.0,
		"anlagen_max": 0,
		"mwh_jahr": 0.0,
		"kosten_je_anlage": k_anlage,
		"anschluss_kosten": anschluss_c,
		"anschluss": {"x": 0.0, "z": 0.0},
	}
	if not RegelnR2.ist_r2(s):
		leer["grund"] = "grund.nur_regelwerk2"
		return leer
	if not ist_park_art(k):
		leer["grund"] = "grund.unbekannte_parkart"
		return leer
	if ids.is_empty():
		leer["grund"] = "grund.keine_zellen"
		return leer
	var unik: Array[String] = []
	var seen: Dictionary = {}
	for v: Variant in ids:
		var cid: String = String(v)
		if not seen.has(cid):
			seen[cid] = true
			unik.append(cid)
	var max_z: int = int(w["max_zellen"])
	var grund: String = ""
	if unik.size() > max_z:
		grund = "grund.park_zu_gross|%d" % max_z
	var belegt: Dictionary = _belegte_zellen_map(s)
	var zellen_daten: Array = []
	var guete_sum: float = 0.0
	for cid: String in unik:
		var qr: Array[int] = _id_zu_qr(cid)
		if qr.is_empty():
			if grund.is_empty():
				grund = "grund.ungueltige_zelle"
			continue
		var pos: Array[float] = _qr_zu_xz(qr[0], qr[1])
		var zd: Dictionary = _pruefe_zelle(s, k, cid, pos[0], pos[1], belegt)
		if not bool(zd["frei"]) and grund.is_empty():
			grund = String(zd["grund"])
		zellen_daten.append(zd)
		guete_sum += float(zd["guete"])
	if grund.is_empty() and not _ist_zusammenhaengend(unik):
		grund = "grund.flaeche_nicht_zusammenhaengend"
	if grund.is_empty():
		var bf_g: String = RegelnBaufirmen.darf_bauen_mit_firma(s, k)
		if not bf_g.is_empty():
			grund = bf_g
	if grund.is_empty():
		var zahl_g: String = RegelnBauen.darf_zahlen(s, anschluss_c)
		if not zahl_g.is_empty():
			grund = zahl_g
	var n: int = zellen_daten.size()
	var pacht_m: float = RegelnLand.runde_stellen(float(n) * float(w["pacht"]) * up_fak, 1)
	var hoechst_mw: float = RegelnLand.runde_stellen(float(n) * float(w["mw"]), 1)
	var guete_avg: float = guete_sum / float(maxi(1, n))
	var mwh_j: float = 0.0
	if k == "tagebau":
		mwh_j = RegelnLand.runde_stellen(float(w.get("foerd", 14000.0)) * guete_avg * 12.0, 0)
	else:
		mwh_j = RegelnLand.runde_stellen(hoechst_mw * 8760.0 * float(w["cf"]) * clampf(guete_avg, 0.3, 1.5), 0)
	var anschluss: Dictionary = _berechne_anschluss(s, k, zellen_daten) if not zellen_daten.is_empty() else {"x": 0.0, "z": 0.0}
	return {
		"grund": grund,
		"pacht_monat": pacht_m,
		"hoechst_mw": hoechst_mw,
		"anlagen_max": n,
		"mwh_jahr": mwh_j,
		"kosten_je_anlage": k_anlage,
		"anschluss_kosten": anschluss_c,
		"anschluss": anschluss,
	}


static func lege_park_an(s: Dictionary, k: String, ids: Array) -> Dictionary:
	var vorschau: Dictionary = park_vorschau(s, k, ids)
	if not String(vorschau.get("grund", "")).is_empty():
		return {}
	var anschluss: Dictionary = vorschau["anschluss"]
	var ax: float = float(anschluss["x"])
	var az: float = float(anschluss["z"])
	var kosten: float = float(vorschau["anschluss_kosten"])
	var zellen: Array = []
	var seen: Dictionary = {}
	for v: Variant in ids:
		var cid: String = String(v)
		if seen.has(cid):
			continue
		seen[cid] = true
		var qr: Array[int] = _id_zu_qr(cid)
		var pos: Array[float] = _qr_zu_xz(qr[0], qr[1])
		var g_val: float = _guete_stelle(k, pos[0], pos[1])
		zellen.append({
			"id": cid,
			"x": pos[0],
			"z": pos[1],
			"st": "frei",
			"alter": 0.0,
			"guete": g_val,
		})
	var extra: Dictionary = {
		"st": "ok",
		"mw": 0.0,
		"zellen": zellen,
		"anschluss": {"x": ax, "z": az},
	}
	if k == "tagebau":
		extra["roh"] = "braunkohle"
	s["cash"] = float(s["cash"]) - kosten
	var o: Dictionary = RegelnBauen.ort_setzen(s, k, ax, az, extra)
	aktualisiere_park(s, o)
	return o


static func erweitere_park(s: Dictionary, ort_id: String, ids: Array) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return "grund.anderer_ort"
	var o: Dictionary = sites[ort_id]
	if not ist_park(o):
		return "grund.kein_park"
	if ids.is_empty():
		return "grund.keine_zellen"
	var k: String = String(o["k"])
	var w: Dictionary = park_werte(s, k)
	var besteh_ids: Array[String] = []
	var besteh_set: Dictionary = {}
	for z: Dictionary in o["zellen"]:
		var zid: String = String(z["id"])
		besteh_ids.append(zid)
		besteh_set[zid] = true
	var neu_ids: Array[String] = []
	var neu_set: Dictionary = {}
	for v: Variant in ids:
		var cid: String = String(v)
		if besteh_set.has(cid) or neu_set.has(cid):
			continue
		neu_set[cid] = true
		neu_ids.append(cid)
	if neu_ids.is_empty():
		return "grund.keine_zellen"
	var max_z: int = int(w["max_zellen"])
	if besteh_ids.size() + neu_ids.size() > max_z:
		return "grund.park_zu_gross|%d" % max_z
	var belegt: Dictionary = _belegte_zellen_map(s, ort_id)
	var neu_daten: Array = []
	for cid: String in neu_ids:
		var qr: Array[int] = _id_zu_qr(cid)
		if qr.is_empty():
			return "grund.ungueltige_zelle"
		var pos: Array[float] = _qr_zu_xz(qr[0], qr[1])
		var zd: Dictionary = _pruefe_zelle(s, k, cid, pos[0], pos[1], belegt, ort_id)
		if not bool(zd["frei"]):
			return String(zd["grund"])
		neu_daten.append(zd)
	var alle_ids: Array = besteh_ids.duplicate()
	for cid: String in neu_ids:
		alle_ids.append(cid)
	if not _ist_zusammenhaengend(alle_ids):
		return "grund.flaeche_nicht_zusammenhaengend"
	var zellen: Array = o["zellen"]
	for zd: Dictionary in neu_daten:
		zellen.append({
			"id": String(zd["id"]),
			"x": float(zd["x"]),
			"z": float(zd["z"]),
			"st": "frei",
			"alter": 0.0,
			"guete": float(zd["guete"]),
		})
	aktualisiere_park(s, o)
	return ""


static func baue_anlagen(s: Dictionary, ort_id: String, anzahl: int) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if anzahl <= 0:
		return "grund.keine_zellen"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return "grund.anderer_ort"
	var o: Dictionary = sites[ort_id]
	if not ist_park(o):
		return "grund.kein_park"
	if String(o.get("st", "")) == "umbau":
		return "grund.ort_nicht_bereit"
	var k: String = String(o["k"])
	var bf_g: String = RegelnBaufirmen.darf_bauen_mit_firma(s, k)
	if not bf_g.is_empty():
		return bf_g
	var frei_zellen: Array = []
	var ax: float = float(o["x"])
	var az: float = float(o["z"])
	for z: Dictionary in o["zellen"]:
		if String(z.get("st", "")) == "frei":
			frei_zellen.append(z)
	if frei_zellen.size() < anzahl:
		return "grund.nicht_genug_zellen|%d" % frei_zellen.size()
	var k_einz: float = kosten_je_anlage(s, k)
	var gesamt_c: float = k_einz * float(anzahl)
	var zahl_g: String = RegelnBauen.darf_zahlen(s, gesamt_c)
	if not zahl_g.is_empty():
		return zahl_g
	# Beste freie Zellen automatisch waehlen (hoechste Guete, dann kuerzester Abstand zum Anschluss)
	frei_zellen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga: float = float(a.get("guete", _guete_stelle(k, float(a["x"]), float(a["z"]))))
		var gb: float = float(b.get("guete", _guete_stelle(k, float(b["x"]), float(b["z"]))))
		if absf(ga - gb) > 1e-6:
			return ga > gb
		var da: float = RegelnLand.hypot(float(a["x"]) - ax, float(a["z"]) - az)
		var db: float = RegelnLand.hypot(float(b["x"]) - ax, float(b["z"]) - az)
		if absf(da - db) > 1e-6:
			return da < db
		return String(a["id"]) < String(b["id"])
	)
	var w: Dictionary = park_werte(s, k)
	var mw_neu: float = float(w["mw"])
	var gewaehlt_ids: Array[String] = []
	for i: int in range(anzahl):
		var z: Dictionary = frei_zellen[i]
		z["st"] = "bau"
		z["alter"] = 0.0
		if k == "tagebau":
			var g_v: float = float(z.get("guete", 0.75))
			z["vorrat"] = float(w.get("vorrat", 180000.0)) * g_v
		else:
			z["mw"] = mw_neu
		gewaehlt_ids.append(String(z["id"]))
	var basis_mon: int = 1 if anzahl <= 3 else (2 if anzahl <= 8 else 3)
	if k == "seepark":
		basis_mon += 1
	var dauer: int = RegelnBauen.bauzeit(s, basis_mon)
	s["cash"] = float(s["cash"]) - gesamt_c
	var p_park: Dictionary = {
		"t": "park_bau",
		"id": ort_id,
		"zellen": gewaehlt_ids,
		"left": dauer,
		"of": dauer,
		"c": gesamt_c,
		"m": int(s["m"]),
	}
	RegelnBaufirmen.markiere_projekt(s, p_park)
	(s["proj"] as Array).append(p_park)
	return ""


static func aktualisiere_park(s: Dictionary, o: Dictionary) -> void:
	if not ist_park(o):
		return
	var k: String = String(o["k"])
	var w: Dictionary = park_werte(s, k)
	var mw_sum: float = 0.0
	var q_gewicht: float = 0.0
	var ok_anz: int = 0
	for z: Dictionary in o["zellen"]:
		if String(z.get("st", "")) == "ok":
			ok_anz += 1
			var g_v: float = float(z.get("guete", _guete_stelle(k, float(z["x"]), float(z["z"]))))
			if k == "tagebau":
				q_gewicht += g_v
			else:
				var zmw: float = float(z.get("mw", float(w["mw"])))
				mw_sum += zmw
				q_gewicht += zmw * g_v
	if k == "tagebau":
		o["mw"] = 0.0
		o["q"] = RegelnLand.runde_stellen(q_gewicht / float(ok_anz), 2) if ok_anz > 0 else 0.0
	else:
		o["mw"] = RegelnLand.runde_stellen(mw_sum, 2)
		o["q"] = RegelnLand.runde_stellen(q_gewicht / mw_sum, 2) if mw_sum > 1e-6 else _guete_stelle(k, float(o["x"]), float(o["z"]))


static func schliesse_park_bau_ab(s: Dictionary, p: Dictionary) -> void:
	var sites: Dictionary = s.get("sites", {})
	var oid: String = String(p.get("id", ""))
	if not sites.has(oid):
		return
	var o: Dictionary = sites[oid]
	if not ist_park(o):
		return
	var ziel_ids: Dictionary = {}
	for zid: Variant in p.get("zellen", []):
		ziel_ids[String(zid)] = true
	for z: Dictionary in o["zellen"]:
		if ziel_ids.has(String(z["id"])) and String(z.get("st", "")) == "bau":
			z["st"] = "ok"
			z["alter"] = 0.0
	aktualisiere_park(s, o)


static func zaehle_zellen(o: Dictionary, status: String = "") -> int:
	if not ist_park(o):
		return 0
	var n: int = 0
	for z: Dictionary in o["zellen"]:
		if status.is_empty() or String(z.get("st", "")) == status:
			n += 1
	return n


static func unterhalt_basis(s: Dictionary, o: Dictionary) -> float:
	# Monats-Unterhalt (vor Inflations-/Schwierigkeits-/Altersfaktor): Anschluss + Flaechenpacht + aktive Anlagen.
	var k: String = String(o["k"])
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var w: Dictionary = park_werte(s, k)
	var gesamt_z: int = (o["zellen"] as Array).size()
	var ok_z: int = zaehle_zellen(o, "ok")
	return float(t.get("up", 0.0)) + float(gesamt_z) * float(w["pacht"]) + float(ok_z) * float(w["up"])


static func modernisierungskosten(s: Dictionary, o: Dictionary) -> float:
	var k: String = String(o["k"])
	var ok_z: int = maxi(1, zaehle_zellen(o, "ok"))
	var basis: float = float(ok_z) * kosten_je_anlage(s, k) + RegelnR2.baukosten_fuer(s, k)
	var roh: float = basis * 0.45
	if RegelnDaten.hat_faehigkeit(s, "umbau"):
		roh *= 0.85
	return float(RegelnLand.js_round(roh / 10.0) * 10)


static func modernisiere_park_fertig(s: Dictionary, o: Dictionary) -> void:
	if not ist_park(o):
		return
	var k: String = String(o["k"])
	var w: Dictionary = park_werte(s, k)
	var mw_aktuell: float = float(w["mw"])
	for z: Dictionary in o["zellen"]:
		if String(z.get("st", "")) == "ok":
			z["alter"] = 0.0
			if k != "tagebau" and mw_aktuell > float(z.get("mw", 0.0)):
				z["mw"] = mw_aktuell
	aktualisiere_park(s, o)


static func tagebau_foerderung_ort(s: Dictionary, o: Dictionary, buchen: bool = false) -> float:
	if not ist_park(o) or String(o["k"]) != "tagebau":
		return 0.0
	var w: Dictionary = park_werte(s, "tagebau")
	var basis_f: float = float(w.get("foerd", 14000.0))
	var summe: float = 0.0
	var zellen: Array = o["zellen"]
	var neu_leer: int = 0
	for z: Dictionary in zellen:
		if String(z.get("st", "")) != "ok":
			continue
		var g_v: float = clampf(float(z.get("guete", 0.75)), 0.30, 1.0)
		var vorr: float = float(z.get("vorrat", float(w.get("vorrat", 180000.0)) * g_v))
		if vorr <= 0.0:
			if buchen:
				z["st"] = "leer"
				neu_leer += 1
			continue
		var menge: float = minf(vorr, basis_f * g_v)
		summe += menge
		if buchen:
			var rest: float = vorr - menge
			z["vorrat"] = maxf(0.0, rest)
			if rest <= 1e-3:
				z["st"] = "leer"
				neu_leer += 1
	# Wenn Zellen leer gegraben sind, wandert der Bagger automatisch zur naechsten freien Zelle weiter
	if buchen and neu_leer > 0:
		for _i: int in range(neu_leer):
			var best_idx: int = -1
			var best_g: float = -1.0
			for zi: int in range(zellen.size()):
				var zf: Dictionary = zellen[zi]
				if String(zf.get("st", "")) == "frei":
					var g_f: float = float(zf.get("guete", 0.5))
					if g_f > best_g:
						best_g = g_f
						best_idx = zi
			if best_idx >= 0:
				var zn: Dictionary = zellen[best_idx]
				zn["st"] = "ok"
				zn["alter"] = 0.0
				zn["vorrat"] = float(w.get("vorrat", 180000.0)) * clampf(best_g, 0.30, 1.0)
		aktualisiere_park(s, o)
	return summe


static func kollidiert_mit_parkzelle(s: Dictionary, x: float, z: float, r_neu: float, ignorier_ort: String = "") -> String:
	var sites: Dictionary = s.get("sites", {})
	var grenz: float = (r_neu + ZELLE_R) * 0.82
	for sid: String in sites:
		if sid == ignorier_ort:
			continue
		var o: Dictionary = sites[sid]
		if not ist_park(o):
			continue
		for cell: Dictionary in o["zellen"]:
			if RegelnLand.hypot(float(cell["x"]) - x, float(cell["z"]) - z) < grenz:
				return "grund.zu_nah|%s" % String(o["n"])
	return ""
