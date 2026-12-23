# Netzflussrechnung (Minimale-Kosten-Fluss), Tagesrechnung, Jahresausblick und Ausfallanalyse.
class_name RegelnNetz
extends RefCounted


static func _null_24() -> Array[float]:
	var a: Array[float] = []
	a.resize(24)
	a.fill(0.0)
	return a


static func _import_preis(s: Dictionary, h: int, q: int, wx: Dictionary) -> float:
	var tages_zuschlag: float = 80.0 if (h >= 16 and h <= 21) else (34.0 if (h >= 6 and h <= 9) else 0.0)
	var winter_zuschlag: float = 22.0 if q == 3 else 0.0
	var flaute_zuschlag: float = 60.0 if bool(wx.get("calm", 0)) else 0.0
	var gas_anteil: float = (float(s["px"]["gas"]) - 98.0) * 0.4
	var boerse_rabatt: float = 14.0 if RegelnDaten.hat_faehigkeit(s, "boerse") else 0.0
	return 84.0 + tages_zuschlag + winter_zuschlag + flaute_zuschlag + gas_anteil - boerse_rabatt


static func _export_preis(s: Dictionary, h: int, q: int, wx: Dictionary) -> float:
	var w_arr: Array = wx["wind"]
	var abend: float = 24.0 if (h >= 16 and h <= 21) else 0.0
	var boerse: float = 14.0 if RegelnDaten.hat_faehigkeit(s, "boerse") else 0.0
	var p: float = 56.0 - 44.0 * RegelnDaten.sonne_um(float(h) + 0.5, q) * float(wx["sun"]) - 22.0 * float(w_arr[h]) + abend + boerse
	return RegelnLand.clamp64(p, 5.0, 120.0)


static func loese(s: Dictionary, gen: Array, dem: Array, aus: Variant = null) -> Dictionary:
	var sites: Dictionary = s["sites"]
	var ids: Array = sites.keys()
	var ix: Dictionary = {}
	var n: int = 0
	for id: String in ids:
		ix[id] = n * 3
		n += 1
	var nn: int = n * 3
	var quelle: int = nn
	nn += 1
	var senke: int = nn
	nn += 1
	var cnt: int = nn + gen.size() + dem.size()

	var hd: PackedInt32Array = PackedInt32Array()
	hd.resize(cnt)
	hd.fill(-1)

	var to_arr: PackedInt32Array = PackedInt32Array()
	var cp_arr: PackedFloat64Array = PackedFloat64Array()
	var co_arr: PackedFloat64Array = PackedFloat64Array()
	var nx_arr: PackedInt32Array = PackedInt32Array()

	var add_edge := func(a: int, b: int, c: float, w: float) -> int:
		var idx: int = to_arr.size()
		to_arr.append(b)
		cp_arr.append(c)
		co_arr.append(w)
		nx_arr.append(hd[a])
		hd[a] = idx
		to_arr.append(a)
		cp_arr.append(0.0)
		co_arr.append(-w)
		nx_arr.append(hd[b])
		hd[b] = idx + 1
		return idx

	var ge: PackedInt32Array = PackedInt32Array()
	ge.resize(gen.size())
	for gi: int in range(gen.size()):
		var g: Dictionary = gen[gi]
		var u: int = nn
		nn += 1
		var go: Dictionary = g["o"]
		var base_ix: int = int(ix[go["id"]])
		for lv_val: int in RegelnDaten.ARTEN[go["k"]]["lv"]:
			add_edge.call(u, base_ix + lv_val, 1e4, 0.0)
		ge[gi] = add_edge.call(quelle, u, float(g["c"]), float(g["w"]))

	var de: PackedInt32Array = PackedInt32Array()
	de.resize(dem.size())
	for di: int in range(dem.size()):
		var d: Dictionary = dem[di]
		var u: int = nn
		nn += 1
		var do_ort: Dictionary = d["o"]
		var base_ix: int = int(ix[do_ort["id"]])
		for lv_val: int in RegelnDaten.ARTEN[do_ort["k"]]["lv"]:
			add_edge.call(base_ix + lv_val, u, 1e4, 0.0)
		de[di] = add_edge.call(u, senke, float(d["c"]), -float(d["v"]))

	var hat_trafo: bool = RegelnDaten.hat_faehigkeit(s, "trafo")
	var tr: Dictionary = {}
	for id: String in ids:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if not t.has("tr") or String(o["st"]) != "ok":
			continue
		var c_tr: float = float(t["tr"]) * (1.5 if hat_trafo else 1.0)
		var lvs: Array = t["lv"]
		var a_node: int = int(ix[id]) + int(lvs[0])
		var b_node: int = int(ix[id]) + int(lvs[1])
		tr[id] = [add_edge.call(a_node, b_node, c_tr, 0.4), add_edge.call(b_node, a_node, c_tr, 0.4)]

	var aus_menge: Dictionary = {}
	if aus is Array:
		for aid: Variant in aus:
			aus_menge[int(aid)] = true

	var lines: Array = s["lines"]
	var le: Array = []
	le.resize(lines.size())
	for li: int in range(lines.size()):
		var l: Dictionary = lines[li]
		if String(l["st"]) != "ok" or aus_menge.has(int(l["id"])):
			le[li] = null
			continue
		var lv_idx: int = int(l["v"])
		var a_node: int = int(ix[l["a"]]) + lv_idx
		var b_node: int = int(ix[l["b"]]) + lv_idx
		var lv_daten: Dictionary = RegelnDaten.SPANNUNGEN[lv_idx]
		var c_l: float = float(lv_daten["cap"])
		var w_l: float = 0.2 + float(l["d"]) * float(lv_daten["loss"]) * 90.0
		le[li] = [
			add_edge.call(a_node, b_node, c_l * 0.6, w_l),
			add_edge.call(a_node, b_node, c_l * 0.4, w_l + 2.0),
			add_edge.call(b_node, a_node, c_l * 0.6, w_l),
			add_edge.call(b_node, a_node, c_l * 0.4, w_l + 2.0),
		]

	var dist_arr: PackedFloat64Array = PackedFloat64Array()
	dist_arr.resize(cnt)
	var pe: PackedInt32Array = PackedInt32Array()
	pe.resize(cnt)
	var inq: PackedByteArray = PackedByteArray()
	inq.resize(cnt)
	inq.fill(0)

	var q_arr: PackedInt32Array = PackedInt32Array()
	for _it: int in range(900):
		dist_arr.fill(1e9)
		dist_arr[quelle] = 0.0
		q_arr.resize(1)
		q_arr[0] = quelle
		var qi: int = 0
		while qi < q_arr.size():
			var u: int = q_arr[qi]
			qi += 1
			inq[u] = 0
			var du: float = dist_arr[u]
			var e: int = hd[u]
			while e >= 0:
				if cp_arr[e] > 1e-6:
					var v_node: int = to_arr[e]
					var nd: float = du + co_arr[e]
					if nd < dist_arr[v_node] - 1e-6:
						dist_arr[v_node] = nd
						pe[v_node] = e
						if inq[v_node] == 0:
							inq[v_node] = 1
							q_arr.append(v_node)
				e = nx_arr[e]
		if dist_arr[senke] > -1e-5:
			break
		var f: float = 1e9
		var v_cur: int = senke
		while v_cur != quelle:
			var edge_idx: int = pe[v_cur]
			if cp_arr[edge_idx] < f:
				f = cp_arr[edge_idx]
			v_cur = to_arr[edge_idx ^ 1]
		v_cur = senke
		while v_cur != quelle:
			var edge_idx: int = pe[v_cur]
			cp_arr[edge_idx] -= f
			cp_arr[edge_idx ^ 1] += f
			v_cur = to_arr[edge_idx ^ 1]

	var g_erg: Array[float] = []
	g_erg.resize(ge.size())
	for gi: int in range(ge.size()):
		g_erg[gi] = cp_arr[ge[gi] ^ 1]

	var d_erg: Array[float] = []
	d_erg.resize(de.size())
	for di: int in range(de.size()):
		d_erg[di] = cp_arr[de[di] ^ 1]

	var l_erg: Array[float] = []
	l_erg.resize(le.size())
	for li: int in range(le.size()):
		var eintrag: Variant = le[li]
		if eintrag == null:
			l_erg[li] = 0.0
		else:
			var es: Array = eintrag
			l_erg[li] = cp_arr[int(es[0]) ^ 1] + cp_arr[int(es[1]) ^ 1] - cp_arr[int(es[2]) ^ 1] - cp_arr[int(es[3]) ^ 1]

	var t_erg: Dictionary = {}
	for tid: String in tr:
		var es: Array = tr[tid]
		t_erg[tid] = absf(cp_arr[int(es[0]) ^ 1] - cp_arr[int(es[1]) ^ 1])

	return {"g": g_erg, "d": d_erg, "l": l_erg, "t": t_erg}


static func rechne_tag(s: Dictionary, m: int, wx: Dictionary, opt: Dictionary = {}) -> Dictionary:
	var q: int = RegelnDaten.jahreszeit(m)
	var lines: Array = s["lines"]
	var line_fluesse: Array = []
	line_fluesse.resize(lines.size())
	for li: int in range(lines.size()):
		line_fluesse[li] = _null_24()
	var off_arr: Array = []
	off_arr.resize(24)

	var d_erg: Dictionary = {
		"load": _null_24(),
		"srv": _null_24(),
		"exp": _null_24(),
		"chg": _null_24(),
		"lost": _null_24(),
		"loss": _null_24(),
		"line": line_fluesse,
		"tr": {},
		"cust": {},
		"gen": {},
		"off": off_arr,
		"rev": 0.0,
		"fuel": {},
		"impc": 0.0,
		"ppa": 0.0,
		"expr": 0.0,
		"comp": 0.0,
		"lossc": 0.0,
		"E": 0.0,
		"U": 0.0,
		"green": 0.0,
		"soc": _null_24(),
	}
	for src_k: String in RegelnDaten.QUELLEN:
		d_erg[src_k] = _null_24()

	var cs: Array = RegelnDaten.kunden(s)
	var gs: Array = []
	for x: Dictionary in RegelnDaten.alle_orte(s, "g"):
		if not RegelnDaten.leitungen_von(s, String(x["id"])).is_empty():
			gs.append(x)
	var ns: Array = []
	for x: Dictionary in RegelnDaten.alle_orte(s, "n"):
		var hat_fertige: bool = false
		for l: Dictionary in RegelnDaten.leitungen_von(s, String(x["id"])):
			if String(l["st"]) != "bau":
				hat_fertige = true
				break
		if hat_fertige:
			ns.append(x)

	var d_cust: Dictionary = d_erg["cust"]
	for c: Dictionary in cs:
		d_cust[c["id"]] = {"l": _null_24(), "s": _null_24()}
	var d_gen: Dictionary = d_erg["gen"]
	for g: Dictionary in gs:
		d_gen[g["id"]] = _null_24()
	for n_ort: Dictionary in ns:
		d_gen[n_ort["id"]] = _null_24()

	var bat: Array = []
	var soc: Dictionary = {}
	var be: float = 0.0
	var bat_mwh: float = float(RegelnDaten.ARTEN["bat"]["mwh"])
	var bat_mw: float = float(RegelnDaten.ARTEN["bat"]["mw"])
	var grenz_mw: float = float(RegelnDaten.ARTEN["grenz"]["mw"])
	var s_soc: Dictionary = s.get("soc", {})
	var hat_opt_soc: bool = opt.has("soc")
	var opt_soc: float = float(opt["soc"]) if hat_opt_soc else 0.0
	for g: Dictionary in gs:
		if String(g["k"]) == "bat":
			bat.append(g)
			var bid: String = String(g["id"])
			var start_soc: float = opt_soc if hat_opt_soc else (float(s_soc[bid]) if s_soc.has(bid) else 0.4)
			soc[bid] = start_soc * bat_mwh
			be += bat_mwh

	var stunden: Array = opt["hours"] if opt.has("hours") else range(24)
	var rule: Dictionary = s["rule"]
	var rule_bat: bool = bool(rule["bat"])
	var rule_imp: bool = bool(rule["imp"])
	var kaelte: float = float(wx.get("cold", 1.0))
	var flaute: bool = bool(wx.get("calm", 0))
	var opt_aus: Variant = opt.get("out", null)
	var opt_ab: int = int(opt.get("from", 0))

	var d_load: Array[float] = d_erg["load"]
	var d_srv: Array[float] = d_erg["srv"]
	var d_exp: Array[float] = d_erg["exp"]
	var d_chg: Array[float] = d_erg["chg"]
	var d_lost: Array[float] = d_erg["lost"]
	var d_loss: Array[float] = d_erg["loss"]
	var d_soc: Array[float] = d_erg["soc"]
	var d_wind: Array[float] = d_erg["wind"]
	var d_solar: Array[float] = d_erg["solar"]
	var d_fuel: Dictionary = d_erg["fuel"]
	var d_tr: Dictionary = d_erg["tr"]

	for h_var: Variant in stunden:
		var h: int = int(h_var)
		var gen: Array = []
		var dem: Array = []
		var abend: bool = h >= 16 and h <= 22
		var pot: float = 0.0

		for g: Dictionary in gs:
			var t: Dictionary = RegelnDaten.ARTEN[g["k"]]
			var src: String = String(t["src"])
			if src == "bat":
				gen.append({
					"o": g,
					"src": "bat",
					"c": minf(bat_mw, float(soc[g["id"]])),
					"w": 75.0 if (abend and rule_bat) else 600.0,
				})
				continue
			var c_val: float = RegelnDaten.leistung(s, g, h, m, wx)
			var w_val: float = RegelnDaten.kosten_je_mwh(s, g)
			if src == "wind" or src == "solar":
				pot += c_val
			gen.append({"o": g, "src": src, "c": c_val, "w": w_val})

		var pi: float = _import_preis(s, h, q, wx)
		var pe: float = _export_preis(s, h, q, wx)
		var c_imp: float = grenz_mw * (0.7 if flaute else 1.0)
		var w_imp: float = pi if rule_imp else maxf(260.0, pi)
		for n_ort: Dictionary in ns:
			gen.append({"o": n_ort, "src": "imp", "c": c_imp, "w": w_imp, "p": pi})

		for c: Dictionary in cs:
			dem.append({"o": c, "c": RegelnDaten.bedarf(s, c, m, h, kaelte), "v": 1500.0})
		var nc: int = dem.size()
		for b: Dictionary in bat:
			dem.append({"o": b, "c": minf(bat_mw, (bat_mwh - float(soc[b["id"]])) / 0.9), "v": 58.0})
		var nb: int = dem.size()
		for n_ort: Dictionary in ns:
			dem.append({"o": n_ort, "c": grenz_mw, "v": minf(pe, pi - 3.0)})

		var aktive_aus: Variant = opt_aus if (opt_aus != null and h >= opt_ab) else null
		var f: Dictionary = loese(s, gen, dem, aktive_aus)
		var fg: Array[float] = f["g"]
		var fd_arr: Array[float] = f["d"]
		var fl: Array[float] = f["l"]
		var ft: Dictionary = f["t"]

		var off_h: Array = []
		off_h.resize(gen.size())
		for k: int in range(gen.size()):
			var g_eintrag: Dictionary = gen[k]
			var g_src: String = String(g_eintrag["src"])
			var g_w: float = 75.0 if g_src == "bat" else (float(g_eintrag["p"]) if g_eintrag.has("p") else float(g_eintrag["w"]))
			var v: float = fg[k]
			off_h[k] = {"id": g_eintrag["o"]["id"], "src": g_src, "c": float(g_eintrag["c"]), "w": g_w, "g": v}

			var src_arr: Array[float] = d_erg[g_src]
			src_arr[h] += v
			var go: Dictionary = g_eintrag["o"]
			(d_gen[go["id"]] as Array[float])[h] = v
			if g_src == "imp":
				d_erg["impc"] = float(d_erg["impc"]) + v * pi
			elif g_src == "bat":
				soc[go["id"]] = float(soc[go["id"]]) - v
			elif bool(RegelnDaten.ARTEN[go["k"]].get("priv", 0)):
				d_erg["ppa"] = float(d_erg["ppa"]) + v * float(g_eintrag["w"])
			elif float(g_eintrag["w"]) != 0.0:
				d_fuel[g_src] = float(d_fuel.get(g_src, 0.0)) + v * float(g_eintrag["w"])
			if g_src == "solar" or g_src == "wind" or g_src == "wasser":
				d_erg["green"] = float(d_erg["green"]) + v
		off_arr[h] = off_h

		for k: int in range(cs.size()):
			var c: Dictionary = cs[k]
			var cid: String = String(c["id"])
			var l_val: float = float(dem[k]["c"])
			var v: float = fd_arr[k]
			d_load[h] += l_val
			d_srv[h] += v
			var dc: Dictionary = d_cust[cid]
			(dc["l"] as Array[float])[h] = l_val
			(dc["s"] as Array[float])[h] = v
			var preis_c: float = float(c["pr"]) if (c.has("pr") and float(c["pr"]) != 0.0) else float(RegelnDaten.ARTEN[c["k"]]["pr"])
			d_erg["rev"] = float(d_erg["rev"]) + v * preis_c
			d_erg["E"] = float(d_erg["E"]) + l_val
			var u_val: float = maxf(0.0, l_val - v)
			if u_val > 0.01:
				d_erg["U"] = float(d_erg["U"]) + u_val
				d_erg["comp"] = float(d_erg["comp"]) + u_val * 150.0

		for k: int in range(bat.size()):
			var b: Dictionary = bat[k]
			var bid: String = String(b["id"])
			var v: float = fd_arr[nc + k]
			d_chg[h] += v
			soc[bid] = minf(bat_mwh, float(soc[bid]) + v * 0.9)
			d_soc[h] += float(soc[bid]) / be

		for k: int in range(ns.size()):
			var n_ort: Dictionary = ns[k]
			var v: float = fd_arr[nb + k]
			d_exp[h] += v
			d_erg["expr"] = float(d_erg["expr"]) + v * pe
			(d_gen[n_ort["id"]] as Array[float])[h] -= v

		d_lost[h] = maxf(0.0, pot - d_wind[h] - d_solar[h])
		for k: int in range(fl.size()):
			var v: float = fl[k]
			(line_fluesse[k] as Array[float])[h] = v
			var l_obj: Dictionary = lines[k]
			d_loss[h] += absf(v) * float(l_obj["d"]) * float(RegelnDaten.SPANNUNGEN[int(l_obj["v"])]["loss"])
		d_erg["lossc"] = float(d_erg["lossc"]) + d_loss[h] * 85.0
		for tid: String in ft:
			if not d_tr.has(tid):
				d_tr[tid] = _null_24()
			(d_tr[tid] as Array[float])[h] = float(ft[tid])

	var end_soc: Dictionary = {}
	for b: Dictionary in bat:
		var bid: String = String(b["id"])
		end_soc[bid] = float(soc[bid]) / bat_mwh
	d_erg["end"] = end_soc

	for schluessel: String in ["rev", "impc", "ppa", "expr", "comp", "lossc"]:
		d_erg[schluessel] = float(d_erg[schluessel]) * 0.03
	var fuels_summe: float = 0.0
	for fk: String in d_fuel:
		var v: float = float(d_fuel[fk]) * 0.03
		d_fuel[fk] = v
		fuels_summe += v
	d_erg["fuels"] = fuels_summe
	return d_erg


static func heute(s: Dictionary) -> Dictionary:
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary and not (hit as Dictionary).is_empty():
		var h_dict: Dictionary = hit
		return rechne_tag(s, int(s["m"]), s["wx"], {"out": h_dict["ids"], "from": int(h_dict["h"])})
	return rechne_tag(s, int(s["m"]), s["wx"])


static func ausblick(s: Dictionary) -> Dictionary:
	var sm: int = int(s["m"])
	var jahr_start: int = int(sm / 12) * 12
	var mon: Array = []
	var hard: Dictionary = {"load": 0.0, "m": sm, "h": 19}
	var cs: Array = RegelnDaten.kunden(s)
	var gs: Array = []
	for g: Dictionary in RegelnDaten.alle_orte(s, "g"):
		for l: Dictionary in RegelnDaten.leitungen_von(s, String(g["id"])):
			if String(l["st"]) != "bau":
				gs.append(g)
				break
	var ns: Array = []
	for n_ort: Dictionary in RegelnDaten.alle_orte(s, "n"):
		for l: Dictionary in RegelnDaten.leitungen_von(s, String(n_ort["id"])):
			if String(l["st"]) != "bau":
				ns.append(n_ort)
				break

	var grenz_mw: float = float(RegelnDaten.ARTEN["grenz"]["mw"])
	for k: int in range(12):
		var m: int = jahr_start + k
		var q: int = RegelnDaten.jahreszeit(m)
		var pk: float = 0.0
		var ph: int = 19
		for h: int in range(24):
			var v: float = 0.0
			for c: Dictionary in cs:
				v += RegelnDaten.bedarf(s, c, m, h, 1.0)
			if v > pk:
				pk = v
				ph = h
		var sure: float = float(ns.size()) * grenz_mw * 0.7
		var exp_val: float = 0.0
		for g: Dictionary in gs:
			var t: Dictionary = RegelnDaten.ARTEN[g["k"]]
			var src: String = String(t["src"])
			var tmw: float = float(t["mw"])
			if src == "wind":
				var oq: float = float(g["q"]) if (g.has("q") and float(g["q"]) != 0.0) else 1.0
				exp_val += tmw * RegelnDaten.wind_faktor(RegelnDaten.WIND_MITTEL[q], oq)
			elif src == "solar":
				exp_val += tmw * RegelnDaten.sonne_um(float(ph) + 0.5, q) * 0.8
			elif src == "wasser":
				sure += tmw * RegelnDaten.WASSER_FAKTOR[q]
			else:
				sure += tmw
		mon.append({"m": m, "pk": pk, "ph": ph, "sure": sure, "exp": sure + exp_val})
		if pk > float(hard["load"]) + 1e-6:
			hard = {"load": pk, "m": m, "h": ph}

	var wind_flaute: Array[float] = []
	wind_flaute.resize(24)
	wind_flaute.fill(0.05)
	var wx_hart: Dictionary = {"wind": wind_flaute, "sun": 0.3, "cold": 1.0, "calm": 1}
	var hard_m: int = int(hard["m"])
	var hard_h: int = int(hard["h"])
	var d_hart: Dictionary = rechne_tag(s, hard_m, wx_hart, {"hours": [hard_h], "soc": 1.0})
	var sure_hard: float = 0.0
	for eintrag: Dictionary in mon:
		if int(eintrag["m"]) == hard_m:
			sure_hard = float(eintrag["sure"])
			break
	return {
		"mon": mon,
		"peak": hard,
		"safe": minf(float(hard["load"]), float((d_hart["srv"] as Array[float])[hard_h])),
		"sure": sure_hard,
	}


static func kritisch(s: Dictionary, nur: Array = []) -> Dictionary:
	var h: int = 19
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	wind_arr.fill(0.4)
	var wx: Dictionary = {"wind": wind_arr, "sun": 0.6, "cold": 1.0}
	var m: int = int(int(s["m"]) / 12) * 12 + 9
	var basis: Dictionary = rechne_tag(s, m, wx, {"hours": [h], "soc": 0.8, "out": null, "from": 0})
	var b_cust: Dictionary = basis["cust"]
	var r: Dictionary = {}
	var cs: Array = RegelnDaten.kunden(s)
	var liste: Array = s["lines"] if nur.is_empty() else nur
	for l: Dictionary in liste:
		if String(l["st"]) != "ok":
			continue
		var lid: int = int(l["id"])
		var d: Dictionary = rechne_tag(s, m, wx, {"hours": [h], "soc": 0.8, "out": [lid], "from": 0})
		var d_cust: Dictionary = d["cust"]
		var dunkel: Array[String] = []
		for c: Dictionary in cs:
			var cid: String = String(c["id"])
			var u_aus: float = float((d_cust[cid]["l"] as Array[float])[h]) - float((d_cust[cid]["s"] as Array[float])[h])
			var u_basis: float = maxf(0.0, float((b_cust[cid]["l"] as Array[float])[h]) - float((b_cust[cid]["s"] as Array[float])[h]))
			if u_aus > 0.05 + u_basis:
				dunkel.append(cid)
		r[lid] = dunkel
	return r


static func erreichbar(s: Dictionary) -> Dictionary:
	var st: Array[String] = []
	var seen: Dictionary = {}
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var tt: String = String(t["t"])
		if String(o["st"]) == "ok" and (tt == "g" or tt == "n"):
			for v: int in t["lv"]:
				var key: String = "%s%d" % [id, v]
				st.append(key)
				seen[key] = 1
	var lines: Array = s["lines"]
	while not st.is_empty():
		var k: String = st.pop_back()
		var id: String = k.substr(0, k.length() - 1)
		var v: int = int(k.substr(k.length() - 1))
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if t.has("tr") and String(o["st"]) == "ok":
			for w: int in t["lv"]:
				var nk: String = "%s%d" % [id, w]
				if not seen.has(nk):
					seen[nk] = 1
					st.append(nk)
		for l: Dictionary in lines:
			if String(l["st"]) == "ok" and int(l["v"]) == v:
				if String(l["a"]) == id:
					var nk: String = "%s%d" % [String(l["b"]), v]
					if not seen.has(nk):
						seen[nk] = 1
						st.append(nk)
				if String(l["b"]) == id:
					var nk: String = "%s%d" % [String(l["a"]), v]
					if not seen.has(nk):
						seen[nk] = 1
						st.append(nk)
	return seen


static func ergebnis(s: Dictionary, d: Dictionary) -> float:
	return (
		float(d["rev"]) + float(d["expr"])
		- float(d["fuels"]) - float(d["impc"])
		- float(d["ppa"]) - float(d["comp"])
		- float(d["lossc"]) - RegelnDaten.fixkosten(s)
	)
