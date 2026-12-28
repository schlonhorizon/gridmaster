# Leistungsbilanz und schnelle Vorschau fuer die Oberflaeche.
class_name RegelnBilanz
extends RefCounted

const _PROFILE_NAMEN: Array[String] = ["hh", "stadt", "band", "tag", "flug"]
static var _solar_jahresmittel: float = -1.0
static var _cache_heute_sig: String = ""
static var _cache_heute_erg: Dictionary = {}
static var _cache_schlimm_sig: String = ""
static var _cache_schlimm_erg: Dictionary = {}


static func _gib_solar_jahresmittel() -> float:
	if _solar_jahresmittel < 0.0:
		var summe: float = 0.0
		for q: int in range(4):
			for h: int in range(24):
				summe += RegelnDaten.sonne_um(float(h) + 0.5, q) * 0.8
		_solar_jahresmittel = summe / 96.0
	return _solar_jahresmittel


static func _hat_fertige_leitung(s: Dictionary, ort_id: String) -> bool:
	for l: Dictionary in s["lines"]:
		if (String(l["a"]) == ort_id or String(l["b"]) == ort_id) and String(l["st"]) != "bau":
			return true
	return false


static func _erzeugung_beitrag(s: Dictionary, k: String, mw_vorgabe: float, q_wert: float) -> Array[float]:
	# Gibt [sicher, mittel, hoechstens] in MW zurueck.
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var tt: String = String(t["t"])
	if tt == "n":
		var imp: float = float(t["mw"]) if RegelnR2.ist_r2(s) else float(t["mw"]) * 0.7
		return [imp, imp, imp]
	if tt != "g":
		return [0.0, 0.0, 0.0]
	var mw: float = mw_vorgabe if mw_vorgabe > 0.0 else float(t["mw"])
	var src: String = String(t["src"])
	if src == "wasser":
		var w_fak: float = RegelnDaten.WASSER_FAKTOR[RegelnDaten.jahreszeit(int(s["m"]))] if RegelnR2.ist_r2(s) else 0.72
		var w_sicher: float = mw * w_fak
		return [w_sicher, w_sicher, w_sicher]
	if src == "wind":
		var oq: float = q_wert if q_wert > 0.0 else 1.0
		var rotor_fak: float = 1.0
		if not bool(t.get("priv", 0)):
			if RegelnR2.ist_r2(s):
				if RegelnDaten.hat_faehigkeit(s, "rotor1"):
					rotor_fak *= 1.15
				if RegelnDaten.hat_faehigkeit(s, "rotor2"):
					rotor_fak *= 1.15
				if RegelnDaten.hat_faehigkeit(s, "rotor3"):
					rotor_fak *= 1.15
			elif RegelnDaten.hat_faehigkeit(s, "rotor"):
				rotor_fak = 1.2
		var wf_sum: float = 0.0
		for sq: int in range(4):
			wf_sum += RegelnDaten.wind_faktor(RegelnDaten.WIND_MITTEL[sq], oq)
		var mittel_w: float = mw * (wf_sum * 0.25) * rotor_fak
		var max_w: float = mw * rotor_fak
		return [0.0, mittel_w, max_w]
	if src == "solar":
		var oq: float = q_wert if q_wert > 0.0 else 1.0
		var s_fak: float = 1.12 if (RegelnR2.ist_r2(s) and not bool(t.get("priv", 0)) and RegelnDaten.hat_faehigkeit(s, "solar_g")) else 1.0
		var mittel_s: float = mw * _gib_solar_jahresmittel() * oq * s_fak
		return [0.0, mittel_s, mw * s_fak]
	if src == "geo":
		var oq_g: float = q_wert if q_wert > 0.0 else 0.75
		var g_val: float = mw * (0.6 + 0.5 * oq_g)
		return [g_val, g_val, g_val]
	var gas_fak: float = 1.12 if (RegelnR2.ist_r2(s) and src == "gas" and k != "alt" and RegelnDaten.hat_faehigkeit(s, "gasturbine1")) else 1.0
	return [mw * gas_fak, mw * gas_fak, mw * gas_fak]


static func _bedarf_stunde_interpoliert(o: Dictionary, m: int, h: float, kaelte: float) -> float:
	var c: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var q: int = RegelnDaten.jahreszeit(m)
	var w: float = float(c["w"])
	var k: float
	if q == 3:
		k = w * kaelte
	elif q == 1:
		k = 1.0 - (w - 1.0) * 0.35
	else:
		k = 1.0 + (w - 1.0) * 0.35
	var prof: Array = RegelnDaten.PROFILE[c["p"]]
	var h_norm: float = fposmod(h, 24.0)
	var h0: int = int(floor(h_norm)) % 24
	var frac: float = h_norm - floor(h_norm)
	var p_val: float = float(prof[h0])
	if frac > 1e-9:
		var h1: int = (h0 + 1) % 24
		p_val = p_val + (float(prof[h1]) - p_val) * frac
	return float(o["mw"]) * p_val * k


static func _grundbilanz(s: Dictionary, h: float, zusatz_kunden: Array, zusatz_erzeuger: Array) -> Dictionary:
	var sicher: float = 0.0
	var mittel: float = 0.0
	var hoechstens: float = 0.0

	# Fertig angeschlossene Orte sammeln (ein Durchlauf ueber Leitungen)
	var hat_leitung: Dictionary = {}
	for l: Dictionary in s["lines"]:
		if String(l["st"]) != "bau":
			hat_leitung[String(l["a"])] = true
			hat_leitung[String(l["b"])] = true

	var sm: int = int(s["m"])
	var jahr_start: int = int(sm / 12) * 12
	var kaelte: float = float((s.get("wx", {}) as Dictionary).get("cold", 1.0))

	# Profilgewichte je Jahreszeit (4 x 5) fuer O(N) Spitzen- und Mittelwertrechnung
	var gew: PackedFloat64Array = PackedFloat64Array()
	gew.resize(20)
	gew.fill(0.0)
	var bedarf_jetzt: float = 0.0

	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) != "ok":
			continue
		var k: String = String(o["k"])
		var t: Dictionary = RegelnDaten.ARTEN[k]
		var tt: String = String(t["t"])
		if tt == "c":
			if not bool(o.get("on", 0)):
				continue
			bedarf_jetzt += _bedarf_stunde_interpoliert(o, sm, h, kaelte)
			_addiere_kunde_gewichte(gew, o, t)
		elif (tt == "g" or tt == "n") and hat_leitung.has(id):
			var mw_o: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else 0.0
			var q_o: float = float(o["q"]) if (o.has("q") and float(o["q"]) != 0.0) else 0.0
			var b: Array[float] = _erzeugung_beitrag(s, k, mw_o, q_o)
			sicher += b[0]
			mittel += b[1]
			hoechstens += b[2]

	for zk: Dictionary in zusatz_kunden:
		var t: Dictionary = RegelnDaten.ARTEN[zk["k"]]
		bedarf_jetzt += _bedarf_stunde_interpoliert(zk, sm, h, kaelte)
		_addiere_kunde_gewichte(gew, zk, t)

	for ze: Dictionary in zusatz_erzeuger:
		var b: Array[float] = _erzeugung_beitrag(s, String(ze["k"]), float(ze.get("mw", 0.0)), float(ze.get("q", 0.0)))
		sicher += b[0]
		mittel += b[1]
		hoechstens += b[2]

	var bedarf_max: float = 0.0
	var spitzen_monat: int = sm
	var spitzen_stunde: int = 19
	var jahres_summe: float = 0.0

	for q: int in range(4):
		var base: int = q * 5
		var g0: float = gew[base]
		var g1: float = gew[base + 1]
		var g2: float = gew[base + 2]
		var g3: float = gew[base + 3]
		var g4: float = gew[base + 4]
		var p_hh: Array = RegelnDaten.PROFILE["hh"]
		var p_st: Array = RegelnDaten.PROFILE["stadt"]
		var p_ba: Array = RegelnDaten.PROFILE["band"]
		var p_ta: Array = RegelnDaten.PROFILE["tag"]
		var p_fl: Array = RegelnDaten.PROFILE["flug"]
		var q_pk: float = 0.0
		var q_ph: int = 19
		for st: int in range(24):
			var v: float = g0 * float(p_hh[st]) + g1 * float(p_st[st]) + g2 * float(p_ba[st]) + g3 * float(p_ta[st]) + g4 * float(p_fl[st])
			jahres_summe += v
			if v > q_pk:
				q_pk = v
				q_ph = st
		if q_pk > bedarf_max + 1e-6:
			bedarf_max = q_pk
			spitzen_monat = jahr_start + q * 3
			spitzen_stunde = q_ph

	return {
		"sicher": sicher,
		"mittel": mittel,
		"hoechstens": hoechstens,
		"bedarf_jetzt": bedarf_jetzt,
		"bedarf_max": bedarf_max,
		"bedarf_mittel": jahres_summe / 96.0,
		"monat": spitzen_monat,
		"stunde": spitzen_stunde,
	}


static func _addiere_kunde_gewichte(gew: PackedFloat64Array, o: Dictionary, t: Dictionary) -> void:
	var p_name: String = String(t["p"])
	var p_idx: int = _PROFILE_NAMEN.find(p_name)
	if p_idx < 0:
		return
	var mw: float = float(o["mw"])
	var w: float = float(t["w"])
	var k_frueh: float = 1.0 + (w - 1.0) * 0.35
	var k_sommer: float = 1.0 - (w - 1.0) * 0.35
	gew[0 * 5 + p_idx] += mw * k_frueh
	gew[1 * 5 + p_idx] += mw * k_sommer
	gew[2 * 5 + p_idx] += mw * k_frueh
	gew[3 * 5 + p_idx] += mw * w


static func bilanz(s: Dictionary, h: float = 12.0, mit_netz: bool = true) -> Dictionary:
	var erg: Dictionary = _grundbilanz(s, h, [], [])
	if mit_netz:
		var wind_flaute: Array[float] = []
		wind_flaute.resize(24)
		wind_flaute.fill(0.05)
		var wx_hart: Dictionary = {"wind": wind_flaute, "sun": 0.3, "cold": 1.0, "calm": 1}
		var sp_mon: int = int(erg["monat"])
		var sp_std: int = int(erg["stunde"])
		var d_hart: Dictionary = RegelnNetz.rechne_tag(s, sp_mon, wx_hart, {"hours": [sp_std], "soc": 1.0})
		var bedarf_max: float = float(erg["bedarf_max"])
		var kommt_an: float = minf(bedarf_max, float((d_hart["srv"] as Array[float])[sp_std]))
		erg["kommt_an"] = kommt_an
		erg["netz_bremst"] = float(erg["sicher"]) >= bedarf_max - 1e-6 and kommt_an < bedarf_max - 1e-6
	else:
		erg["netz_bremst"] = false
	return erg


static func vorschau(s: Dictionary, aktion: Dictionary, h: float = 12.0) -> Dictionary:
	var zusatz_kunden: Array = []
	var zusatz_erzeuger: Array = []
	var art: String = String(aktion.get("art", ""))

	if art == "ort":
		var id: String = String(aktion.get("id", ""))
		var sites: Dictionary = s["sites"]
		if sites.has(id):
			var o: Dictionary = sites[id]
			var k: String = String(o["k"])
			var t: Dictionary = RegelnDaten.ARTEN[k]
			var tt: String = String(t["t"])
			if tt == "c" and not bool(o.get("on", 0)):
				zusatz_kunden.append(o)
			elif (tt == "g" or tt == "n") and (String(o["st"]) != "ok" or not _hat_fertige_leitung(s, id)):
				var q_o: float = float(o["q"]) if (o.has("q") and float(o["q"]) != 0.0) else 0.0
				zusatz_erzeuger.append({"k": k, "mw": float(o.get("mw", 0.0)), "q": q_o})

	elif art == "bauen":
		var k: String = String(aktion.get("k", ""))
		if RegelnDaten.ARTEN.has(k):
			var t: Dictionary = RegelnDaten.ARTEN[k]
			var src: String = String(t.get("src", ""))
			var q_val: float = 0.0
			if aktion.has("x") and aktion.has("z"):
				var pos: Array = RegelnLand.einrasten(float(aktion["x"]), float(aktion["z"]))
				var rx: float = float(pos[0])
				var rz: float = float(pos[1])
				if src == "wind":
					q_val = RegelnLand.runde_stellen(RegelnLand.wind(rx, rz), 2)
				elif src == "solar":
					q_val = RegelnLand.runde_stellen(RegelnLand.sonne(rx, rz), 2)
				elif src == "geo":
					q_val = RegelnLand.runde_stellen(float(RegelnLand.vorkommen(rx, rz).get("waerme", 0.0)), 2)
			zusatz_erzeuger.append({"k": k, "mw": float(t.get("mw", 0.0)), "q": q_val})

	elif art == "anfrage":
		var id: String = String(aktion.get("id", ""))
		var platz: int = int(aktion.get("platz", 0))
		for q: Dictionary in s["ask"]:
			if String(q["id"]) == id:
				var spots: Array = q["spots"]
				if platz >= 0 and platz < spots.size():
					var p: Dictionary = spots[platz]
					var qk: String = String(q["k"])
					var t: Dictionary = RegelnDaten.ARTEN[qk]
					if String(t["t"]) == "c":
						zusatz_kunden.append({"k": qk, "mw": float(q["mw"])})
					else:
						zusatz_erzeuger.append({"k": qk, "mw": float(q["mw"]), "q": float(p.get("q", 0.0))})
				break

	var erg: Dictionary = _grundbilanz(s, h, zusatz_kunden, zusatz_erzeuger)
	erg["netz_bremst"] = false
	return erg


# --- Runde 3 Abschnitt 7: Schnelle Anzeige-Daten (mit Zwischenspeicher) ---

static func _zustand_signatur(s: Dictionary) -> String:
	var teile: PackedStringArray = PackedStringArray()
	teile.append(str(int(s.get("m", 0))))
	teile.append(str(int(s.get("nl", 0))))
	teile.append(str(int(s.get("regelwerk", 1))))
	teile.append(String(s.get("schwierigkeit", "normal")))
	var rule: Dictionary = s.get("rule", {})
	teile.append("%d:%d" % [int(bool(rule.get("imp", 1))), int(bool(rule.get("bat", 1)))])
	var sk: Dictionary = s.get("sk", {})
	teile.append(str(sk.size()))
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		teile.append("H:%s:%d" % [str((hit as Dictionary).get("ids", [])), int((hit as Dictionary).get("h", 0))])
	else:
		teile.append("H0")
	var wx: Dictionary = s.get("wx", {})
	teile.append("%.2f:%d:%d:%.2f" % [float(wx.get("sun", 0.0)), int(wx.get("calm", 0)), int(wx.get("hitze", 0)), float(wx.get("cold", 1.0))])
	var sites: Dictionary = s.get("sites", {})
	teile.append("S%d" % sites.size())
	for id: String in sites:
		var o: Dictionary = sites[id]
		var extra_lg: String = ""
		if RegelnRohstoffe.ist_lager(String(o["k"])):
			extra_lg = ":L%.0f:%s:%d" % [float(o.get("stand", 0.0)), String(o.get("roh", "")), (o.get("ziele", []) as Array).size()]
		teile.append("%s:%s:%s:%d:%.1f:%d%s" % [id, String(o["k"]), String(o["st"]), int(bool(o.get("on", 0))), float(o.get("mw", 0.0)), int(o.get("mod", 0)), extra_lg])
	teile.append("KR%d:LV%d:LA%d" % [int(s.get("kris", 0)), (s.get("liefervertraege", []) as Array).size(), (s.get("lieferausfaelle", {}) as Dictionary).size()])
	var lines: Array = s.get("lines", [])
	teile.append("L%d" % lines.size())
	for l: Dictionary in lines:
		teile.append("%d:%s:%d:%d:%d" % [int(l["id"]), String(l["st"]), int(bool(l.get("verstaerkt", 0))), int(l.get("sys", 1)), int(bool(l.get("kabel", 0)))])
	return "|".join(teile)


static func _heute_gecached(s: Dictionary) -> Dictionary:
	var haupt: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	if not haupt:
		return RegelnNetz.heute(s)
	var sig: String = _zustand_signatur(s)
	if sig == _cache_heute_sig and not _cache_heute_erg.is_empty():
		return _cache_heute_erg
	_cache_heute_erg = RegelnNetz.heute(s)
	_cache_heute_sig = sig
	return _cache_heute_erg


static func lage_jetzt(s: Dictionary, h: float) -> Dictionary:
	var d: Dictionary = _heute_gecached(s)
	var h_norm: float = fposmod(h, 24.0)
	var h0: int = int(floor(h_norm)) % 24
	var h1: int = (h0 + 1) % 24
	var frac: float = h_norm - floor(h_norm)

	var load_arr: Array = d["load"]
	var srv_arr: Array = d["srv"]
	var bedarf: float = float(load_arr[h0]) + (float(load_arr[h1]) - float(load_arr[h0])) * frac
	var geliefert: float = float(srv_arr[h0]) + (float(srv_arr[h1]) - float(srv_arr[h0])) * frac
	var fehlt: float = maxf(0.0, bedarf - geliefert)
	if fehlt < 0.01:
		fehlt = 0.0

	var quellen: Dictionary = {}
	for qk: String in RegelnDaten.QUELLEN:
		if d.has(qk):
			var arr: Array = d[qk]
			var v: float = float(arr[h0]) + (float(arr[h1]) - float(arr[h0])) * frac
			if v > 0.005:
				quellen[qk] = RegelnLand.runde_stellen(v, 2)

	return {
		"bedarf": RegelnLand.runde_stellen(bedarf, 2),
		"geliefert": RegelnLand.runde_stellen(geliefert, 2),
		"fehlt": RegelnLand.runde_stellen(fehlt, 2),
		"quellen": quellen,
	}


static func lage_schlimmste(s: Dictionary) -> Dictionary:
	var haupt: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var sig: String = _zustand_signatur(s) if haupt else ""
	if haupt and sig == _cache_schlimm_sig and not _cache_schlimm_erg.is_empty():
		return _cache_schlimm_erg

	var grund: Dictionary = _grundbilanz(s, 12.0, [], [])
	var monat: int = int(grund["monat"])
	var stunde: int = int(grund["stunde"])
	var bedarf: float = float(grund["bedarf_max"])

	# Gesicherte Leistung je Quelle fuer den schlimmsten Monat berechnen
	var hat_leitung: Dictionary = {}
	for l: Dictionary in s["lines"]:
		if String(l["st"]) == "ok":
			hat_leitung[String(l["a"])] = true
			hat_leitung[String(l["b"])] = true

	var q_idx: int = RegelnDaten.jahreszeit(monat)
	var r2: bool = RegelnR2.ist_r2(s)
	var quellen: Dictionary = {}
	var gesichert_summe: float = 0.0
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) != "ok" or not hat_leitung.has(id):
			continue
		var k: String = String(o["k"])
		var t: Dictionary = RegelnDaten.ARTEN[k]
		var tt: String = String(t["t"])
		if tt == "n":
			var imp_mw: float = float(t["mw"]) if r2 else float(t["mw"]) * 0.7
			if imp_mw > 0.0:
				quellen["imp"] = float(quellen.get("imp", 0.0)) + imp_mw
				gesichert_summe += imp_mw
		elif tt == "g":
			var src: String = String(t.get("src", ""))
			if src == "wind" or src == "solar" or src == "bat" or src == "psw":
				continue
			var mw_o: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t["mw"])
			var z_fak: float = float(RegelnR2.zustand(s, o)["leistung_fak"]) if r2 else 1.0
			var beitrag: float = mw_o * z_fak
			if src == "wasser":
				beitrag *= RegelnDaten.WASSER_FAKTOR[q_idx] if r2 else 0.72
			elif src == "gas" and r2 and k != "alt" and RegelnDaten.hat_faehigkeit(s, "gasturbine1"):
				beitrag *= 1.12
			if beitrag > 0.0:
				quellen[src] = float(quellen.get(src, 0.0)) + beitrag
				gesichert_summe += beitrag

	for qk: String in quellen:
		quellen[qk] = RegelnLand.runde_stellen(float(quellen[qk]), 2)

	var erg: Dictionary = {
		"monat": monat,
		"stunde": stunde,
		"gesichert": RegelnLand.runde_stellen(gesichert_summe, 2),
		"bedarf": RegelnLand.runde_stellen(bedarf, 2),
		"uebrig": RegelnLand.runde_stellen(gesichert_summe - bedarf, 2),
		"quellen": quellen,
	}
	if haupt:
		_cache_schlimm_sig = sig
		_cache_schlimm_erg = erg
	return erg


static func stromhandel(s: Dictionary) -> Dictionary:
	var angeschlossen: bool = false
	var grenze_mw: float = 0.0
	var own: Array = s.get("own", [])
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		var ok: String = String(o["k"])
		if ok == "grenz" or (RegelnR2.ist_r2(s) and RegelnHandel.ist_netzanschluss_art(ok)):
			var mw_g: float = float(RegelnDaten.ARTEN[ok]["mw"])
			if own.has(o["f"]):
				for l: Dictionary in RegelnDaten.leitungen_von(s, id):
					if String(l["st"]) == "ok":
						angeschlossen = true
						grenze_mw += mw_g
						break
	var import_mwh: float = 0.0
	var export_mwh: float = 0.0
	var kosten: float = 0.0
	var erloes: float = 0.0
	var hist: Array = s.get("hist", [])
	if not hist.is_empty():
		var h_last: Dictionary = hist[hist.size() - 1]
		import_mwh = float(h_last.get("imp_mwh", 0.0))
		export_mwh = float(h_last.get("exp_mwh", 0.0))
		if h_last.has("ausgaben") and h_last["ausgaben"] is Dictionary:
			kosten = float((h_last["ausgaben"] as Dictionary).get("import", 0.0))
		if h_last.has("einnahmen") and h_last["einnahmen"] is Dictionary:
			erloes = float((h_last["einnahmen"] as Dictionary).get("export", 0.0))
	elif angeschlossen:
		var d: Dictionary = _heute_gecached(s)
		var imp_s: float = 0.0
		var exp_s: float = 0.0
		for h_i: int in range(24):
			imp_s += float((d["imp"] as Array)[h_i])
			exp_s += float((d["exp"] as Array)[h_i])
		import_mwh = imp_s * 30.0
		export_mwh = exp_s * 30.0
		kosten = float(d["impc"])
		erloes = float(d["expr"])
	return {
		"angeschlossen": angeschlossen,
		"grenze_mw": RegelnLand.runde_stellen(grenze_mw, 1),
		"import_mwh": RegelnLand.runde_stellen(import_mwh, 1),
		"export_mwh": RegelnLand.runde_stellen(export_mwh, 1),
		"kosten": RegelnLand.runde_stellen(kosten, 2),
		"erloes": RegelnLand.runde_stellen(erloes, 2),
	}


static func spannweite(s: Dictionary) -> Dictionary:
	var hat_leitung: Dictionary = {}
	for l: Dictionary in s["lines"]:
		if String(l["st"]) == "ok":
			hat_leitung[String(l["a"])] = true
			hat_leitung[String(l["b"])] = true

	var r2: bool = RegelnR2.ist_r2(s)
	var hat_smart: bool = r2 and RegelnDaten.hat_faehigkeit(s, "smartgrid")
	var sm: int = int(s.get("m", 0))
	var erz_sicher: float = 0.0
	var erz_schnitt: float = 0.0
	var erz_hoechst: float = 0.0
	var orte: Array[Dictionary] = []

	# 4 Jahreszeiten x 24 Stunden fuer gleichzeitigen Gesamtverbrauch
	var ges_last: PackedFloat64Array = PackedFloat64Array()
	ges_last.resize(96)
	ges_last.fill(0.0)
	var hat_kunden: bool = false

	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) != "ok":
			continue
		var k: String = String(o["k"])
		var t: Dictionary = RegelnDaten.ARTEN[k]
		var tt: String = String(t["t"])
		if tt == "c":
			if not bool(o.get("on", 0)):
				continue
			hat_kunden = true
			var mw_c: float = float(o["mw"])
			var w: float = float(t["w"])
			var prof: Array = RegelnDaten.PROFILE[t["p"]]
			var saison_f: Array[float] = [
				1.0 + (w - 1.0) * 0.35,
				1.0 - (w - 1.0) * 0.35,
				1.0 + (w - 1.0) * 0.35,
				w,
			]
			var c_min: float = 1e9
			var c_max: float = 0.0
			var c_sum: float = 0.0
			for qi: int in range(4):
				var sf: float = saison_f[qi]
				for h_i: int in range(24):
					var v: float = mw_c * float(prof[h_i]) * sf
					if hat_smart and h_i >= 17 and h_i <= 21:
						v *= 0.94
					ges_last[qi * 24 + h_i] += v
					c_sum += v
					if v < c_min:
						c_min = v
					if v > c_max:
						c_max = v
			orte.append({
				"id": id,
				"art": "kunde",
				"mindest": RegelnLand.runde_stellen(c_min, 2),
				"schnitt": RegelnLand.runde_stellen(c_sum / 96.0, 2),
				"hoechst": RegelnLand.runde_stellen(c_max, 2),
			})
		elif (tt == "g" or tt == "n") and hat_leitung.has(id):
			var src: String = String(t.get("src", ""))
			if src == "bat" or src == "psw":
				continue
			var mw_o: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else 0.0
			var q_o: float = float(o["q"]) if (o.has("q") and float(o["q"]) != 0.0) else 0.0
			var z_fak: float = float(RegelnR2.zustand(s, o)["leistung_fak"]) if (r2 and tt == "g") else 1.0
			var b: Array[float] = _erzeugung_beitrag(s, k, mw_o, q_o)
			var e_min: float = b[0] * z_fak
			var e_mid: float = b[1] * z_fak
			var e_max: float = b[2] * z_fak
			if src == "wasser" and r2:
				var mw_w: float = mw_o if mw_o > 0.0 else float(t["mw"])
				# Jahres-Spannweite fuer Wasser: Winter/Sommer-Minimum bis Fruehling-Maximum
				var wf_min: float = 1.0
				var wf_max: float = 0.0
				var wf_sum: float = 0.0
				for wv: float in RegelnDaten.WASSER_FAKTOR:
					wf_sum += wv
					if wv < wf_min:
						wf_min = wv
					if wv > wf_max:
						wf_max = wv
				e_min = mw_w * float(RegelnDaten.WASSER_FAKTOR[RegelnDaten.jahreszeit(sm)]) * z_fak
				e_mid = mw_w * (wf_sum * 0.25) * z_fak
				e_max = mw_w * wf_max * z_fak
			erz_sicher += e_min
			erz_schnitt += e_mid
			erz_hoechst += e_max
			orte.append({
				"id": id,
				"art": "erzeuger",
				"mindest": RegelnLand.runde_stellen(e_min, 2),
				"schnitt": RegelnLand.runde_stellen(e_mid, 2),
				"hoechst": RegelnLand.runde_stellen(e_max, 2),
			})

	var verb_min: float = 0.0
	var verb_schnitt: float = 0.0
	var verb_max: float = 0.0
	if hat_kunden:
		verb_min = 1e9
		var v_sum: float = 0.0
		for i: int in range(96):
			var lv: float = ges_last[i]
			v_sum += lv
			if lv < verb_min:
				verb_min = lv
			if lv > verb_max:
				verb_max = lv
		verb_schnitt = v_sum / 96.0

	orte.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ha: float = float(a["hoechst"])
		var hb: float = float(b["hoechst"])
		if absf(ha - hb) > 1e-6:
			return ha > hb
		return String(a["id"]) < String(b["id"])
	)

	return {
		"erzeugung": {
			"sicher": RegelnLand.runde_stellen(erz_sicher, 2),
			"schnitt": RegelnLand.runde_stellen(erz_schnitt, 2),
			"hoechst": RegelnLand.runde_stellen(erz_hoechst, 2),
		},
		"verbrauch": {
			"mindest": RegelnLand.runde_stellen(verb_min, 2),
			"schnitt": RegelnLand.runde_stellen(verb_schnitt, 2),
			"hoechst": RegelnLand.runde_stellen(verb_max, 2),
		},
		"orte": orte,
	}
