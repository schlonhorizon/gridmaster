# Runde 4 Abschnitt 1: Ruhige Monatsrechnung (Mehr-Tages-Mix), geld_lage, guv und vermoegen.
# Gilt ausschliesslich fuer Regelwerk 2; Regelwerk 1 bleibt unveraendert.
class_name RegelnFinanzlage
extends RefCounted

const PROBE_STUNDEN: Array = [1, 4, 7, 10, 13, 16, 19, 22]

static var _cache_mix_sig: String = ""
static var _cache_mix_erg: Dictionary = {}
static var _cache_erw_sig: String = ""
static var _cache_erw_erg: Dictionary = {}


static func _saison_wetter(m: int, typ: String) -> Dictionary:
	# Sanfter Wind-Jahresverlauf passend zur Jahreszeit (ohne harte Quartalsspruenge)
	var winkel: float = (float(m % 12) - 10.5) * PI / 6.0
	var wm: float = 0.475 + 0.145 * cos(winkel)
	var w_val: float
	var sun_val: float
	match typ:
		"flau":
			w_val = RegelnLand.clamp64(wm * 0.45, 0.08, 0.45)
			sun_val = 0.68
		"windig":
			w_val = RegelnLand.clamp64(wm * 1.45, 0.35, 0.92)
			sun_val = 0.88
		_:
			w_val = wm
			sun_val = 0.80
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	for i: int in range(24):
		var fi: float = float(i)
		var v: float = w_val + 0.06 * sin(fi / 24.0 * 6.283)
		wind_arr[i] = RegelnLand.runde_stellen(RegelnLand.clamp64(v, 0.04, 0.98), 3)
	return {"wind": wind_arr, "sun": sun_val, "cold": 1.0}


static func _skaliere_probe(d_probe: Dictionary) -> Dictionary:
	# PROBE_STUNDEN hat 8 Stunden (1/3 eines Tages) -> Werte mit 3.0 auf 24 Stunden hochrechnen.
	var fak: float = 24.0 / float(PROBE_STUNDEN.size())
	var fuel_s: Dictionary = {}
	for fk: String in d_probe.get("fuel", {}):
		fuel_s[fk] = float(d_probe["fuel"][fk]) * fak
	var gen_s: Dictionary = {}
	for gid: String in d_probe.get("gen", {}):
		var arr: Array = d_probe["gen"][gid]
		var sum_g: float = 0.0
		for h: int in PROBE_STUNDEN:
			sum_g += float(arr[h])
		gen_s[gid] = sum_g * fak
	var quellen_s: Dictionary = {}
	for qk: String in RegelnDaten.QUELLEN:
		if d_probe.has(qk):
			var qarr: Array = d_probe[qk]
			var qsum: float = 0.0
			for h: int in PROBE_STUNDEN:
				qsum += float(qarr[h])
			quellen_s[qk] = qsum * fak
	var srv_sum: float = 0.0
	var imp_sum: float = 0.0
	var exp_sum: float = 0.0
	for h: int in PROBE_STUNDEN:
		srv_sum += float(d_probe["srv"][h])
		imp_sum += float(d_probe["imp"][h])
		exp_sum += float(d_probe["exp"][h])
	var cust_s: Dictionary = {}
	for cid: String in d_probe.get("cust", {}):
		var c_d: Dictionary = d_probe["cust"][cid]
		var cl: float = 0.0
		var cs_v: float = 0.0
		var cu: float = 0.0
		for h: int in PROBE_STUNDEN:
			var lv: float = float((c_d["l"] as Array)[h])
			var sv: float = float((c_d["s"] as Array)[h])
			cl += lv
			cs_v += sv
			if lv - sv > 0.01:
				cu += lv - sv
		cust_s[cid] = {"l": cl * fak, "s": cs_v * fak, "u": cu * fak}
	var line_sp: Array[float] = []
	var d_line_p: Array = d_probe.get("line", [])
	line_sp.resize(d_line_p.size())
	for li: int in range(d_line_p.size()):
		var larr: Array = d_line_p[li]
		var mf: float = 0.0
		for h: int in PROBE_STUNDEN:
			mf = maxf(mf, absf(float(larr[h])))
		line_sp[li] = mf
	return {
		"rev": float(d_probe["rev"]) * fak,
		"expr": float(d_probe["expr"]) * fak,
		"fuels": float(d_probe["fuels"]) * fak,
		"co2c": float(d_probe.get("co2c", 0.0)) * fak,
		"impc": float(d_probe["impc"]) * fak,
		"ppa": float(d_probe["ppa"]) * fak,
		"comp": float(d_probe["comp"]) * fak,
		"lossc": float(d_probe["lossc"]) * fak,
		"E": float(d_probe["E"]) * fak,
		"U": float(d_probe["U"]) * fak,
		"green": float(d_probe["green"]) * fak,
		"fuel": fuel_s,
		"gen_sum": gen_s,
		"quellen_sum": quellen_s,
		"cust_sum": cust_s,
		"line_spitze": line_sp,
		"srv_sum": srv_sum * fak,
		"imp_sum": imp_sum * fak,
		"exp_sum": exp_sum * fak,
	}


static func _volltag_zu_kompakt(d: Dictionary) -> Dictionary:
	var gen_s: Dictionary = {}
	for gid: String in d.get("gen", {}):
		var sum_g: float = 0.0
		for v: float in d["gen"][gid]:
			sum_g += v
		gen_s[gid] = sum_g
	var quellen_s: Dictionary = {}
	for qk: String in RegelnDaten.QUELLEN:
		if d.has(qk):
			var qsum: float = 0.0
			for v: float in d[qk]:
				qsum += v
			quellen_s[qk] = qsum
	var srv_sum: float = 0.0
	var imp_sum: float = 0.0
	var exp_sum: float = 0.0
	for h: int in range(24):
		srv_sum += float(d["srv"][h])
		imp_sum += float(d["imp"][h])
		exp_sum += float(d["exp"][h])
	var cust_s: Dictionary = {}
	for cid: String in d.get("cust", {}):
		var c_d: Dictionary = d["cust"][cid]
		var cl: float = 0.0
		var cs_v: float = 0.0
		var cu: float = 0.0
		for h: int in range(24):
			var lv: float = float((c_d["l"] as Array)[h])
			var sv: float = float((c_d["s"] as Array)[h])
			cl += lv
			cs_v += sv
			if lv - sv > 0.01:
				cu += lv - sv
		cust_s[cid] = {"l": cl, "s": cs_v, "u": cu}
	var line_sp_v: Array[float] = []
	var d_line_v: Array = d.get("line", [])
	line_sp_v.resize(d_line_v.size())
	for li: int in range(d_line_v.size()):
		var mf: float = 0.0
		for fv: float in d_line_v[li]:
			mf = maxf(mf, absf(fv))
		line_sp_v[li] = mf
	return {
		"rev": float(d["rev"]),
		"expr": float(d["expr"]),
		"fuels": float(d["fuels"]),
		"co2c": float(d.get("co2c", 0.0)),
		"impc": float(d["impc"]),
		"ppa": float(d["ppa"]),
		"comp": float(d["comp"]),
		"lossc": float(d["lossc"]),
		"E": float(d["E"]),
		"U": float(d["U"]),
		"green": float(d["green"]),
		"fuel": (d.get("fuel", {}) as Dictionary).duplicate(),
		"gen_sum": gen_s,
		"quellen_sum": quellen_s,
		"cust_sum": cust_s,
		"line_spitze": line_sp_v,
		"srv_sum": srv_sum,
		"imp_sum": imp_sum,
		"exp_sum": exp_sum,
	}


static func _mische_tage(tage: Array, gewichte: Array[float], d_heute: Dictionary) -> Dictionary:
	var rev: float = 0.0
	var expr: float = 0.0
	var fuels: float = 0.0
	var co2c: float = 0.0
	var impc: float = 0.0
	var ppa: float = 0.0
	var comp: float = 0.0
	var lossc: float = 0.0
	var e_sum: float = 0.0
	var u_sum: float = 0.0
	var green_sum: float = 0.0
	var fuel_mix: Dictionary = {}
	var gen_sum_mix: Dictionary = {}
	var q_sum_mix: Dictionary = {}
	var cust_sum_mix: Dictionary = {}
	var line_sp_mix: Array[float] = []
	var srv_sum: float = 0.0
	var imp_sum: float = 0.0
	var exp_sum: float = 0.0

	for i: int in range(tage.size()):
		var t: Dictionary = tage[i]
		var g: float = gewichte[i]
		rev += float(t["rev"]) * g
		expr += float(t["expr"]) * g
		fuels += float(t["fuels"]) * g
		co2c += float(t["co2c"]) * g
		impc += float(t["impc"]) * g
		ppa += float(t["ppa"]) * g
		comp += float(t["comp"]) * g
		lossc += float(t["lossc"]) * g
		e_sum += float(t["E"]) * g
		u_sum += float(t["U"]) * g
		green_sum += float(t["green"]) * g
		srv_sum += float(t["srv_sum"]) * g
		imp_sum += float(t["imp_sum"]) * g
		exp_sum += float(t["exp_sum"]) * g
		for fk: String in t["fuel"]:
			fuel_mix[fk] = float(fuel_mix.get(fk, 0.0)) + float(t["fuel"][fk]) * g
		for gid: String in t["gen_sum"]:
			gen_sum_mix[gid] = float(gen_sum_mix.get(gid, 0.0)) + float(t["gen_sum"][gid]) * g
		for qk: String in t["quellen_sum"]:
			q_sum_mix[qk] = float(q_sum_mix.get(qk, 0.0)) + float(t["quellen_sum"][qk]) * g
		for cid: String in t.get("cust_sum", {}):
			var cs_e: Dictionary = t["cust_sum"][cid]
			if not cust_sum_mix.has(cid):
				cust_sum_mix[cid] = {"l": 0.0, "s": 0.0, "u": 0.0}
			cust_sum_mix[cid]["l"] = float(cust_sum_mix[cid]["l"]) + float(cs_e["l"]) * g
			cust_sum_mix[cid]["s"] = float(cust_sum_mix[cid]["s"]) + float(cs_e["s"]) * g
			cust_sum_mix[cid]["u"] = float(cust_sum_mix[cid]["u"]) + float(cs_e["u"]) * g
		var lsp_t: Array = t.get("line_spitze", [])
		if line_sp_mix.size() < lsp_t.size():
			var alt_sz: int = line_sp_mix.size()
			line_sp_mix.resize(lsp_t.size())
			for ni_l: int in range(alt_sz, lsp_t.size()):
				line_sp_mix[ni_l] = 0.0
		for li: int in range(lsp_t.size()):
			line_sp_mix[li] += float(lsp_t[li]) * g

	# Kompatibles Tages-Dictionary bauen, damit Rohstoffe, Umwelt & monatsverlauf_details direkt damit rechnen
	var erg: Dictionary = {
		"rev": rev,
		"expr": expr,
		"fuels": fuels,
		"co2c": co2c,
		"impc": impc,
		"ppa": ppa,
		"comp": comp,
		"lossc": lossc,
		"E": e_sum,
		"U": u_sum,
		"green": green_sum,
		"fuel": fuel_mix,
		"end": d_heute.get("end", {}),
		"srv": d_heute.get("srv", []),
		"imp": _gleichverteilt_24(imp_sum),
		"exp": _gleichverteilt_24(exp_sum),
		"gen": {},
		"cust_mix": cust_sum_mix,
		"line_spitze_mix": line_sp_mix,
		"srv_sum_mix": srv_sum,
		"imp_sum_mix": imp_sum,
		"exp_sum_mix": exp_sum,
		"ist_mix": true,
	}
	var gen_24: Dictionary = erg["gen"]
	for gid: String in gen_sum_mix:
		gen_24[gid] = _gleichverteilt_24(float(gen_sum_mix[gid]))
	for qk: String in RegelnDaten.QUELLEN:
		erg[qk] = _gleichverteilt_24(float(q_sum_mix.get(qk, 0.0)))
	return erg


static func _gleichverteilt_24(tagessumme: float) -> Array[float]:
	var arr: Array[float] = []
	arr.resize(24)
	arr.fill(tagessumme / 24.0)
	return arr


static func _signatur(s: Dictionary, mit_wetter: bool) -> String:
	var basis: String = RegelnBilanz._zustand_signatur(s)
	var px: Dictionary = s.get("px", {})
	var abs_cnt: int = 0
	var mang_sum: int = 0
	for sid_s: String in s.get("sites", {}):
		var os_s: Dictionary = s["sites"][sid_s]
		if bool(os_s.get("abschaltbar", 0)):
			abs_cnt += 1
		mang_sum += int(os_s.get("mangel_monate", 0))
	var sys_sum: int = 0
	for lx_s: Dictionary in s.get("lines", []):
		sys_sum += int(lx_s.get("sys", 1)) + (10 if bool(lx_s.get("kabel", 0)) else 0)
	var st_s: Dictionary = s.get("st", {})
	var extra: String = "|k%d|p%d:%d:%d|v%d|l%d|r%s|a%d:%d|s%d|rm%d:%.1f|lv%s|la%s" % [
		int(s.get("kris", 0)),
		int(px.get("gas", 98)),
		int(px.get("kohle", 68)),
		int(px.get("oel", 132)),
		(s.get("vt", {}) as Dictionary).size(),
		(s.get("loans", []) as Array).size(),
		str(s.get("roh_regel", {})),
		abs_cnt,
		mang_sum,
		sys_sum,
		int(st_s.get("reserve_mangel_monate", 0)),
		float(st_s.get("reserve_defizit_mw", 0.0)),
		str(s.get("liefervertraege", [])),
		str(s.get("lieferausfaelle", {})),
	]
	if mit_wetter:
		var wx: Dictionary = s.get("wx", {})
		var wa: Array = wx.get("wind", [])
		var w0: float = float(wa[0]) if not wa.is_empty() else 0.0
		var w12: float = float(wa[12]) if wa.size() > 12 else 0.0
		extra += "|w%.2f:%.2f" % [w0, w12]
	return basis + extra


static func monatsmix(s: Dictionary, d_heute: Dictionary = {}) -> Dictionary:
	# Rechnet den geglaetteten Mehr-Tages-Monat fuer Regelwerk 2 (Hauptthread-Cache, thread-sicher).
	if not RegelnR2.ist_r2(s):
		return d_heute if not d_heute.is_empty() else RegelnNetz.heute(s)
	var haupt: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var sig: String = _signatur(s, true) if haupt else ""
	if haupt and sig == _cache_mix_sig and not _cache_mix_erg.is_empty():
		return _cache_mix_erg

	var dh: Dictionary = d_heute if not d_heute.is_empty() else RegelnNetz.heute(s)
	var m: int = int(s["m"])
	var opt_p: Dictionary = {"hours": PROBE_STUNDEN, "soc": 0.4}
	var d_flau: Dictionary = _skaliere_probe(RegelnNetz.rechne_tag(s, m, _saison_wetter(m, "flau"), opt_p))
	var d_norm: Dictionary = _skaliere_probe(RegelnNetz.rechne_tag(s, m, _saison_wetter(m, "normal"), opt_p))
	var d_wind: Dictionary = _skaliere_probe(RegelnNetz.rechne_tag(s, m, _saison_wetter(m, "windig"), opt_p))
	var d_h_komp: Dictionary = _volltag_zu_kompakt(dh)

	var wx: Dictionary = s.get("wx", {})
	var hat_sturm: bool = s.get("hit", null) is Dictionary and not ((s["hit"] as Dictionary).get("ids", []) as Array).is_empty()
	var gew: Array[float]
	if hat_sturm:
		# Sturm dauert genau 1 Tag (seine Ausfallstunden zaehlen 1/30 Monat statt 30 Tage!)
		gew = [0.27, 0.48, 0.216667, 1.0 / 30.0]
	elif bool(wx.get("calm", 0)) or bool(wx.get("hitze", 0)):
		# Flaute oder Hitzewelle haelt rund 6 Tage (20 %) an
		gew = [0.25, 0.40, 0.15, 0.20]
	else:
		# Normaler Monat: 90 % typischer Saison-Mix, 10 % gezeigter Tag
		gew = [0.25, 0.45, 0.20, 0.10]

	var mix: Dictionary = _mische_tage([d_flau, d_norm, d_wind, d_h_komp], gew, dh)
	if haupt:
		_cache_mix_sig = sig
		_cache_mix_erg = mix
	return mix


static func erwartet_mix(s: Dictionary) -> Dictionary:
	# Normaler Monat bei heutigem Ausbau (ohne zufaelligen Einzeltag, ohne Sturm).
	var haupt: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var sig: String = _signatur(s, false) if haupt else ""
	if haupt and sig == _cache_erw_sig and not _cache_erw_erg.is_empty():
		return _cache_erw_erg

	var m: int = int(s["m"])
	var opt_p: Dictionary = {"hours": PROBE_STUNDEN, "soc": 0.4}
	var d_flau: Dictionary = _skaliere_probe(RegelnNetz.rechne_tag(s, m, _saison_wetter(m, "flau"), opt_p))
	var d_norm: Dictionary = _skaliere_probe(RegelnNetz.rechne_tag(s, m, _saison_wetter(m, "normal"), opt_p))
	var d_wind: Dictionary = _skaliere_probe(RegelnNetz.rechne_tag(s, m, _saison_wetter(m, "windig"), opt_p))
	var mix: Dictionary = _mische_tage([d_flau, d_norm, d_wind], [0.28, 0.50, 0.22], {})
	if haupt:
		_cache_erw_sig = sig
		_cache_erw_erg = mix
	return mix


static func ergebnis_aus_mix(s: Dictionary, d_mix: Dictionary) -> float:
	var vor_steuer: float = (
		float(d_mix["rev"]) + float(d_mix["expr"])
		- float(d_mix["fuels"]) - float(d_mix.get("co2c", 0.0))
		- float(d_mix["impc"]) - float(d_mix["ppa"])
		- float(d_mix["comp"]) - float(d_mix["lossc"])
		- RegelnDaten.fixkosten(s)
	)
	if RegelnR2.ist_r2(s):
		var roh_res: Dictionary = RegelnRohstoffe.berechne_monat(s, d_mix, false)
		var umw_res: Dictionary = RegelnUmwelt.berechne(s, d_mix)
		var oeko_res: Dictionary = RegelnOekostrom.tarif_netto_tsd(s, d_mix)
		var res_abg: float = RegelnR2.reserve_abgabe(s)
		vor_steuer += float(roh_res["netto"]) - float(umw_res["strafe"]) + float(oeko_res["delta"]) - res_abg
		var steuer_basis: float = vor_steuer + float(roh_res.get("steuer_korrektur", 0.0))
		return vor_steuer - RegelnR2.gewinnsteuer(s, steuer_basis)
	return vor_steuer


static func _posten_aus_hist(h: Dictionary) -> Dictionary:
	var ein: Dictionary = h.get("einnahmen", {})
	var aus: Dictionary = h.get("ausgaben", {})
	return {
		"strom": float(ein.get("strom", 0.0)),
		"export": float(ein.get("export", 0.0)),
		"rohstoffe": float(ein.get("rohstoffe", 0.0)),
		"brennstoff": float(aus.get("brennstoff", 0.0)),
		"co2": float(aus.get("co2", 0.0)),
		"import": float(aus.get("import", 0.0)),
		"ppa": float(aus.get("ppa", 0.0)),
		"ausfall": float(aus.get("ausfall", 0.0)),
		"verlust": float(aus.get("verlust", 0.0)),
		"transport": float(aus.get("transport", 0.0)),
		"umwelt": float(aus.get("umwelt", 0.0)),
		"reserve": float(aus.get("reserve", 0.0)),
		"unterhalt": float(aus.get("unterhalt", 0.0)),
		"zinsen": float(aus.get("zinsen", 0.0)),
		"tilgung": float(aus.get("tilgung", 0.0)),
		"steuer": float(aus.get("steuer", 0.0)),
	}


static func _erwartet_posten(s: Dictionary) -> Dictionary:
	var d_erw: Dictionary = erwartet_mix(s) if RegelnR2.ist_r2(s) else RegelnBilanz._heute_gecached(s)
	var det_z: float = 0.0
	var det_t: float = 0.0
	if RegelnR2.ist_r2(s):
		for lx: Dictionary in s.get("loans", []):
			var ld: Dictionary = RegelnFinanz.monatsrate_details(lx)
			det_z += float(ld["zins"])
			det_t += float(ld["tilgung"])
	var roh_res: Dictionary = RegelnRohstoffe.berechne_monat(s, d_erw, false) if RegelnR2.ist_r2(s) else {}
	var umw_res: Dictionary = RegelnUmwelt.berechne(s, d_erw) if RegelnR2.ist_r2(s) else {}
	var det: Dictionary = RegelnR2.monatsverlauf_details(s, d_erw, det_z, det_t, roh_res, umw_res)
	var erg: Dictionary = _posten_aus_hist(det)
	erg["pf"] = ergebnis_aus_mix(s, d_erw)
	return erg


static func geld_lage(s: Dictionary) -> Dictionary:
	var erw_p: Dictionary = _erwartet_posten(s)
	var erwartet: float = RegelnLand.runde_stellen(float(erw_p["pf"]), 1)
	var hist: Array = s.get("hist", [])
	if hist.is_empty():
		return {
			"erwartet": erwartet,
			"schnitt_12": erwartet,
			"letzter": erwartet,
			"gruende": [],
		}

	var cnt: int = mini(12, hist.size())
	var sum_12: float = 0.0
	for i: int in range(hist.size() - cnt, hist.size()):
		sum_12 += float((hist[i] as Dictionary).get("pf", 0.0))
	var schnitt_12: float = RegelnLand.runde_stellen(sum_12 / float(cnt), 1)

	var h_last: Dictionary = hist[hist.size() - 1]
	var letzter: float = RegelnLand.runde_stellen(float(h_last.get("pf", 0.0)), 1)
	var diff: float = letzter - erwartet

	var gruende: Array = []
	var lp: Dictionary = _posten_aus_hist(h_last)
	var ereignis_tag: String = String(h_last.get("ereignis", ""))

	# Posten-Abweichungen zwischen letztem Monat und heutigem Normalmonat sammeln
	var kandidaten: Array = []
	var d_ausfall: float = float(erw_p["ausfall"]) - float(lp["ausfall"])
	if absf(d_ausfall) >= 5.0:
		var g_key: String = "geld.grund.sturm" if ereignis_tag == "sturm" else "geld.grund.ausfall"
		kandidaten.append({"schluessel": g_key, "betrag": d_ausfall})

	var d_brenn: float = (float(erw_p["brennstoff"]) + float(erw_p["co2"])) - (float(lp["brennstoff"]) + float(lp["co2"]))
	if absf(d_brenn) >= 5.0:
		var b_key: String = "geld.grund.krise" if ereignis_tag == "krise" else ("geld.grund.flaute" if ereignis_tag == "flaute" else "geld.grund.brennstoff")
		kandidaten.append({"schluessel": b_key, "betrag": d_brenn})

	var d_handel: float = (float(lp["export"]) - float(lp["import"])) - (float(erw_p["export"]) - float(erw_p["import"]))
	if absf(d_handel) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.stromhandel", "betrag": d_handel})

	var d_strom: float = float(lp["strom"]) - float(erw_p["strom"])
	if absf(d_strom) >= 5.0:
		var s_key: String = "geld.grund.hitze" if ereignis_tag == "hitze" else "geld.grund.ausbau"
		kandidaten.append({"schluessel": s_key, "betrag": d_strom})

	var d_umw: float = float(erw_p["umwelt"]) - float(lp["umwelt"])
	if absf(d_umw) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.umwelt", "betrag": d_umw})

	var d_res: float = float(erw_p["reserve"]) - float(lp["reserve"])
	if absf(d_res) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.reserve", "betrag": d_res})

	var d_roh: float = (float(lp["rohstoffe"]) - float(lp["transport"])) - (float(erw_p["rohstoffe"]) - float(erw_p["transport"]))
	if absf(d_roh) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.rohstoffe", "betrag": d_roh})

	var d_up: float = float(erw_p["unterhalt"]) - float(lp["unterhalt"])
	if absf(d_up) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.ausbau", "betrag": d_up})

	var d_zins: float = (float(erw_p["zinsen"]) + float(erw_p["tilgung"])) - (float(lp["zinsen"]) + float(lp["tilgung"]))
	if absf(d_zins) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.zinsen", "betrag": d_zins})

	var d_st: float = float(erw_p["steuer"]) - float(lp["steuer"])
	if absf(d_st) >= 5.0:
		kandidaten.append({"schluessel": "geld.grund.steuer", "betrag": d_st})

	# Nach groesster absoluter Wirkung sortieren und doppelte Schluessel zusammenfassen
	var zusammen: Dictionary = {}
	for k: Dictionary in kandidaten:
		var sk: String = String(k["schluessel"])
		zusammen[sk] = float(zusammen.get(sk, 0.0)) + float(k["betrag"])
	for sk: String in zusammen:
		var v: float = RegelnLand.runde_stellen(float(zusammen[sk]), 1)
		if absf(v) >= 5.0:
			gruende.append({"schluessel": sk, "betrag": v})
	gruende.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(float(a["betrag"])) > absf(float(b["betrag"])))

	# Garantie: Jede Abweichung ueber 10 % hat mindestens einen genannten Grund
	var schwelle: float = maxf(10.0, absf(erwartet) * 0.10)
	if absf(diff) > schwelle and gruende.is_empty():
		var fallback_key: String = "geld.grund.jahreszeit"
		if ereignis_tag == "sturm":
			fallback_key = "geld.grund.sturm"
		elif ereignis_tag == "krise":
			fallback_key = "geld.grund.krise"
		elif ereignis_tag == "flaute":
			fallback_key = "geld.grund.flaute"
		elif ereignis_tag == "hitze":
			fallback_key = "geld.grund.hitze"
		gruende.append({"schluessel": fallback_key, "betrag": RegelnLand.runde_stellen(diff, 1)})

	if gruende.size() > 5:
		gruende = gruende.slice(0, 5)

	return {
		"erwartet": erwartet,
		"schnitt_12": schnitt_12,
		"letzter": letzter,
		"gruende": gruende,
	}


static func guv(s: Dictionary, monate: int = 1) -> Dictionary:
	var n: int = maxi(1, monate)
	var hist: Array = s.get("hist", [])
	var summen: Dictionary = {
		"strom": 0.0, "export": 0.0, "rohstoffe": 0.0,
		"brennstoff": 0.0, "co2": 0.0, "import": 0.0, "ppa": 0.0,
		"ausfall": 0.0, "verlust": 0.0, "transport": 0.0, "umwelt": 0.0,
		"reserve": 0.0, "unterhalt": 0.0, "zinsen": 0.0, "tilgung": 0.0, "steuer": 0.0,
	}
	if hist.is_empty():
		var ep: Dictionary = _erwartet_posten(s)
		for k: String in summen:
			summen[k] = float(ep.get(k, 0.0))
	else:
		var start_i: int = maxi(0, hist.size() - n)
		for i: int in range(start_i, hist.size()):
			var hp: Dictionary = _posten_aus_hist(hist[i])
			for k: String in summen:
				summen[k] = float(summen[k]) + float(hp.get(k, 0.0))

	var einnahmen: Array = []
	var ein_sum: float = 0.0
	for ek: String in ["strom", "export", "rohstoffe"]:
		var v: float = RegelnLand.runde_stellen(float(summen[ek]), 1)
		if v > 0.05 or ek == "strom":
			einnahmen.append({"schluessel": "guv." + ek, "betrag": v})
			ein_sum += v

	var ausgaben: Array = []
	var aus_sum: float = 0.0
	for ak: String in ["brennstoff", "co2", "import", "ppa", "ausfall", "verlust", "transport", "umwelt", "reserve", "unterhalt", "zinsen", "tilgung", "steuer"]:
		var v: float = RegelnLand.runde_stellen(float(summen[ak]), 1)
		if v > 0.05 or ak == "unterhalt":
			ausgaben.append({"schluessel": "guv." + ak, "betrag": v})
			aus_sum += v

	return {
		"einnahmen": einnahmen,
		"ausgaben": ausgaben,
		"ergebnis": RegelnLand.runde_stellen(ein_sum - aus_sum, 1),
	}


static func vermoegen(s: Dictionary) -> Dictionary:
	var anlagen: float = RegelnFinanz.anlagenwert(s)
	# Leitungen mit 75 % Wiederbeschaffungswert als Netzvermoegen
	for l: Dictionary in s.get("lines", []):
		if String(l.get("st", "")) != "aus":
			anlagen += RegelnBauen.leitungskosten(float(l.get("d", 0.0)), int(l.get("v", 0))) * 0.75
	# Gekaufte Felder als Grundstueckswert
	var felder: Dictionary = RegelnLand.karte().get("felder", {})
	for fid: String in s.get("own", []):
		if felder.has(fid):
			anlagen += float((felder[fid] as Dictionary).get("preis", 0.0))

	var kasse: float = float(s.get("cash", 0.0))
	var schulden: float = RegelnFinanz.restschuld(s)
	var eigenkapital: float = anlagen + kasse - schulden
	return {
		"anlagen": RegelnLand.runde_stellen(anlagen, 1),
		"kasse": RegelnLand.runde_stellen(kasse, 1),
		"schulden": RegelnLand.runde_stellen(schulden, 1),
		"eigenkapital": RegelnLand.runde_stellen(eigenkapital, 1),
	}
