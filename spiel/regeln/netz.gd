# Netzflussrechnung (Minimale-Kosten-Fluss), Tagesrechnung, Jahresausblick und Ausfallanalyse.
class_name RegelnNetz
extends RefCounted

const _PROFILE_NAMEN: Array[String] = ["hh", "stadt", "band", "tag", "flug"]


static func _null_24() -> Array[float]:
	var a: Array[float] = []
	a.resize(24)
	a.fill(0.0)
	return a


static func _import_preis(s: Dictionary, h: int, q: int, wx: Dictionary, m: int = -1) -> float:
	if RegelnR2.ist_r2(s):
		var tz: float = 55.0 if (h >= 16 and h <= 21) else (22.0 if (h >= 6 and h <= 9) else 0.0)
		var m_eff: int = m if m >= 0 else int(s.get("m", 0))
		var wi_t: float = 0.5 + 0.5 * cos((float(m_eff % 12) - 10.5) * PI / 6.0)
		var wz: float = 12.0 * wi_t
		var fz: float = 45.0 if bool(wx.get("calm", 0)) else 0.0
		var gas_a: float = (float(s["px"]["gas"]) - 98.0) * 0.55
		var br: float = 14.0 if RegelnDaten.hat_faehigkeit(s, "boerse") else 0.0
		return maxf(165.0, 190.0 + tz + wz + fz + gas_a - br)
	var tages_zuschlag: float = 80.0 if (h >= 16 and h <= 21) else (34.0 if (h >= 6 and h <= 9) else 0.0)
	var winter_zuschlag: float = 22.0 if q == 3 else 0.0
	var flaute_zuschlag: float = 60.0 if bool(wx.get("calm", 0)) else 0.0
	var gas_anteil: float = (float(s["px"]["gas"]) - 98.0) * 0.4
	var boerse_rabatt: float = 14.0 if RegelnDaten.hat_faehigkeit(s, "boerse") else 0.0
	return 84.0 + tages_zuschlag + winter_zuschlag + flaute_zuschlag + gas_anteil - boerse_rabatt


static func _export_preis(s: Dictionary, h: int, q: int, wx: Dictionary, m: int = -1) -> float:
	var w_arr: Array = wx["wind"]
	if RegelnR2.ist_r2(s):
		# Exportpreis nach Runde 5 (~38-68 EUR/MWh je nach Stunde, sanfter Verlauf, unterhalb von Bio/Fossil)
		var ab_r2: float = 12.0 if (h >= 16 and h <= 21) else 0.0
		var m_eff: int = m if m >= 0 else int(s.get("m", 0))
		var wi_t: float = 0.5 + 0.5 * cos((float(m_eff % 12) - 10.5) * PI / 6.0)
		var so_t: float = 1.0 - wi_t
		var tag_s: float = maxf(0.0, sin((float(h) + 0.5 - 6.0) / 13.0 * PI)) * (0.35 + 0.55 * so_t)
		var bo_r2: float = 7.0 if RegelnDaten.hat_faehigkeit(s, "boerse") else 0.0
		var ha_r2: float = 6.0 if RegelnDaten.hat_faehigkeit(s, "hafenhandel") else 0.0
		var p_r2: float = 44.0 - 10.0 * tag_s * float(wx["sun"]) - 8.0 * float(w_arr[h]) + ab_r2 + 4.0 * so_t + bo_r2 + ha_r2
		var pi_r2: float = _import_preis(s, h, q, wx, m_eff)
		var obergrenze: float = 70.0 if (bo_r2 + ha_r2) > 0.0 else 58.0
		return RegelnLand.clamp64(p_r2, 24.0, minf(obergrenze, pi_r2 - 20.0))
	var abend: float = 24.0 if (h >= 16 and h <= 21) else 0.0
	var boerse: float = 14.0 if RegelnDaten.hat_faehigkeit(s, "boerse") else 0.0
	var direkt: float = 15.0 if (RegelnR2.ist_r2(s) and RegelnDaten.hat_faehigkeit(s, "grosshandel")) else 0.0
	var p: float = 56.0 - 44.0 * RegelnDaten.sonne_um(float(h) + 0.5, q) * float(wx["sun"]) - 22.0 * float(w_arr[h]) + abend + boerse + direkt
	return RegelnLand.clamp64(p, 5.0, 135.0 if direkt > 0.0 else 120.0)


# Baut das kompakte Flussnetz fuer einen Satz aus Erzeugern, Verbrauchern, Trafos und Leitungen.
# Nur wirklich vorhandene (Ort, Spannung)-Knoten werden angelegt; bei nur einer Spannungsebene
# entfaellt der ueberfluessige Zwischenknoten. Mathematisch identisch zu regeln.js.
static func _baue_graph(s: Dictionary, gen_orte: Array, dem_orte: Array) -> Dictionary:
	var sites: Dictionary = s["sites"]
	var ids: Array = sites.keys()
	var lines: Array = s["lines"]

	# Knotennummern nur fuer belegte (Ort, Spannung)-Paare vergeben
	var ix: Dictionary = {}
	var nn: int = 0
	for id: String in ids:
		var o: Dictionary = sites[id]
		var lvs: Array = RegelnDaten.ARTEN[o["k"]]["lv"]
		var basis: Array[int] = [-1, -1, -1]
		for lv_val: int in lvs:
			basis[lv_val] = nn
			nn += 1
		ix[id] = basis

	var quelle: int = nn
	nn += 1
	var senke: int = nn
	nn += 1

	# Zwischenknoten nur fuer Erzeuger/Verbraucher mit mehr als einer Spannungsebene
	var extra_knoten: int = 0
	for go: Dictionary in gen_orte:
		if (RegelnDaten.ARTEN[go["k"]]["lv"] as Array).size() > 1:
			extra_knoten += 1
	for do_ort: Dictionary in dem_orte:
		if (RegelnDaten.ARTEN[do_ort["k"]]["lv"] as Array).size() > 1:
			extra_knoten += 1
	var cnt: int = nn + extra_knoten

	var max_kanten: int = (gen_orte.size() + dem_orte.size()) * 8 + ids.size() * 4 + lines.size() * 8 + 16
	var hd: PackedInt32Array = PackedInt32Array()
	hd.resize(cnt)
	hd.fill(-1)
	var to_arr: PackedInt32Array = PackedInt32Array()
	to_arr.resize(max_kanten)
	var cp_arr: PackedFloat64Array = PackedFloat64Array()
	cp_arr.resize(max_kanten)
	var co_arr: PackedFloat64Array = PackedFloat64Array()
	co_arr.resize(max_kanten)
	var nx_arr: PackedInt32Array = PackedInt32Array()
	nx_arr.resize(max_kanten)
	var ec: int = 0

	var ge: PackedInt32Array = PackedInt32Array()
	ge.resize(gen_orte.size())
	for gi: int in range(gen_orte.size()):
		var go: Dictionary = gen_orte[gi]
		var lvs: Array = RegelnDaten.ARTEN[go["k"]]["lv"]
		var basis: Array[int] = ix[go["id"]]
		if lvs.size() == 1:
			var ziel: int = basis[int(lvs[0])]
			ge[gi] = ec
			to_arr[ec] = ziel; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[quelle]; hd[quelle] = ec; ec += 1
			to_arr[ec] = quelle; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[ziel]; hd[ziel] = ec; ec += 1
		else:
			var u: int = nn
			nn += 1
			for lv_val: int in lvs:
				var b_node: int = basis[lv_val]
				to_arr[ec] = b_node; cp_arr[ec] = 1e4; co_arr[ec] = 0.0; nx_arr[ec] = hd[u]; hd[u] = ec; ec += 1
				to_arr[ec] = u; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
			ge[gi] = ec
			to_arr[ec] = u; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[quelle]; hd[quelle] = ec; ec += 1
			to_arr[ec] = quelle; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[u]; hd[u] = ec; ec += 1

	var de: PackedInt32Array = PackedInt32Array()
	de.resize(dem_orte.size())
	for di: int in range(dem_orte.size()):
		var do_ort: Dictionary = dem_orte[di]
		var lvs: Array = RegelnDaten.ARTEN[do_ort["k"]]["lv"]
		var basis: Array[int] = ix[do_ort["id"]]
		if lvs.size() == 1:
			var start_n: int = basis[int(lvs[0])]
			de[di] = ec
			to_arr[ec] = senke; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[start_n]; hd[start_n] = ec; ec += 1
			to_arr[ec] = start_n; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[senke]; hd[senke] = ec; ec += 1
		else:
			var u: int = nn
			nn += 1
			for lv_val: int in lvs:
				var a_node: int = basis[lv_val]
				to_arr[ec] = u; cp_arr[ec] = 1e4; co_arr[ec] = 0.0; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1
				to_arr[ec] = a_node; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[u]; hd[u] = ec; ec += 1
			de[di] = ec
			to_arr[ec] = senke; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[u]; hd[u] = ec; ec += 1
			to_arr[ec] = u; cp_arr[ec] = 0.0; co_arr[ec] = 0.0; nx_arr[ec] = hd[senke]; hd[senke] = ec; ec += 1

	var hat_trafo: bool = RegelnDaten.hat_faehigkeit(s, "trafo")
	var tr_ids: Array[String] = []
	var tr_e0: PackedInt32Array = PackedInt32Array()
	var tr_e1: PackedInt32Array = PackedInt32Array()
	for id: String in ids:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if not t.has("tr") or String(o["st"]) != "ok":
			continue
		var c_tr: float = float(t["tr"]) * (1.5 if hat_trafo else 1.0)
		var lvs: Array = t["lv"]
		var basis: Array[int] = ix[id]
		var a_node: int = basis[int(lvs[0])]
		var b_node: int = basis[int(lvs[1])]
		tr_ids.append(id)
		tr_e0.append(ec)
		to_arr[ec] = b_node; cp_arr[ec] = c_tr; co_arr[ec] = 0.4; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1
		to_arr[ec] = a_node; cp_arr[ec] = 0.0; co_arr[ec] = -0.4; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
		tr_e1.append(ec)
		to_arr[ec] = a_node; cp_arr[ec] = c_tr; co_arr[ec] = 0.4; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
		to_arr[ec] = b_node; cp_arr[ec] = 0.0; co_arr[ec] = -0.4; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1

	var le_base: PackedInt32Array = PackedInt32Array()
	le_base.resize(lines.size())
	var le_sys2: PackedByteArray = PackedByteArray()
	le_sys2.resize(lines.size())
	var lid_zu_idx: Dictionary = {}
	var r2_netz: bool = RegelnR2.ist_r2(s)
	var hat_leit: bool = r2_netz and RegelnDaten.hat_faehigkeit(s, "leittechnik")
	var hat_verst: bool = r2_netz and RegelnDaten.hat_faehigkeit(s, "verstaerkung")
	for li: int in range(lines.size()):
		var l: Dictionary = lines[li]
		lid_zu_idx[int(l["id"])] = li
		var lst: String = String(l["st"])
		var sys_anz: int = clampi(int(l.get("sys", 1)), 1, 2)
		if lst != "ok" and not (lst == "aus" and sys_anz >= 2):
			le_base[li] = -1
			le_sys2[li] = 0
			continue
		var eff_sys: int = 1 if lst == "aus" else sys_anz
		le_sys2[li] = 1 if (lst == "ok" and sys_anz >= 2) else 0
		var lv_idx: int = int(l["v"])
		var a_node: int = (ix[l["a"]] as Array[int])[lv_idx]
		var b_node: int = (ix[l["b"]] as Array[int])[lv_idx]
		var lv_daten: Dictionary = RegelnDaten.spannungen_fuer(s)[lv_idx]
		var c_l: float = float(lv_daten["cap"]) * float(eff_sys)
		if hat_leit and lv_idx >= 1:
			c_l *= 1.15
		if hat_verst and bool(l.get("verstaerkt", 0)):
			c_l *= 1.15
		var c60: float = c_l * 0.6
		var c40: float = c_l * 0.4
		var w_l: float = 0.2 + float(l["d"]) * float(lv_daten["loss"]) * 90.0
		var w_h: float = w_l + 2.0
		le_base[li] = ec
		# 0: a->b 60%
		to_arr[ec] = b_node; cp_arr[ec] = c60; co_arr[ec] = w_l; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1
		to_arr[ec] = a_node; cp_arr[ec] = 0.0; co_arr[ec] = -w_l; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
		# 2: a->b 40%
		to_arr[ec] = b_node; cp_arr[ec] = c40; co_arr[ec] = w_h; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1
		to_arr[ec] = a_node; cp_arr[ec] = 0.0; co_arr[ec] = -w_h; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
		# 4: b->a 60%
		to_arr[ec] = a_node; cp_arr[ec] = c60; co_arr[ec] = w_l; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
		to_arr[ec] = b_node; cp_arr[ec] = 0.0; co_arr[ec] = -w_l; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1
		# 6: b->a 40%
		to_arr[ec] = a_node; cp_arr[ec] = c40; co_arr[ec] = w_h; nx_arr[ec] = hd[b_node]; hd[b_node] = ec; ec += 1
		to_arr[ec] = b_node; cp_arr[ec] = 0.0; co_arr[ec] = -w_h; nx_arr[ec] = hd[a_node]; hd[a_node] = ec; ec += 1

	to_arr.resize(ec)
	cp_arr.resize(ec)
	co_arr.resize(ec)
	nx_arr.resize(ec)

	var dist_arr: PackedFloat64Array = PackedFloat64Array()
	dist_arr.resize(cnt)
	var pot_arr: PackedFloat64Array = PackedFloat64Array()
	pot_arr.resize(cnt)
	var pe: PackedInt32Array = PackedInt32Array()
	pe.resize(cnt)
	var done: PackedByteArray = PackedByteArray()
	done.resize(cnt)
	var heap_node: PackedInt32Array = PackedInt32Array()
	heap_node.resize(cnt * 4 + 16)
	var heap_dist: PackedFloat64Array = PackedFloat64Array()
	heap_dist.resize(cnt * 4 + 16)

	return {
		"cnt": cnt,
		"quelle": quelle,
		"senke": senke,
		"hd": hd,
		"to": to_arr,
		"base_cp": cp_arr,
		"co": co_arr,
		"nx": nx_arr,
		"ge": ge,
		"de": de,
		"tr_ids": tr_ids,
		"tr_e0": tr_e0,
		"tr_e1": tr_e1,
		"le_base": le_base,
		"le_sys2": le_sys2,
		"lid_zu_idx": lid_zu_idx,
		"dist": dist_arr,
		"pot": pot_arr,
		"pe": pe,
		"done": done,
		"heap_node": heap_node,
		"heap_dist": heap_dist,
	}


# Minimale-Kosten-Fluss per Primal-Dual-Dijkstra mit Johnson-Potenzialen.
# Initiale Potenziale (0 ueberall, -1500 an Senke) machen alle reduzierten Kosten >= 0.
static func _spfa_loesen(g: Dictionary, cp_arr: PackedFloat64Array) -> void:
	var cnt: int = int(g["cnt"])
	var quelle: int = int(g["quelle"])
	var senke: int = int(g["senke"])
	var hd: PackedInt32Array = g["hd"]
	var to_arr: PackedInt32Array = g["to"]
	var co_arr: PackedFloat64Array = g["co"]
	var nx_arr: PackedInt32Array = g["nx"]
	var dist_arr: PackedFloat64Array = g["dist"]
	var pot_arr: PackedFloat64Array = g["pot"]
	var pe: PackedInt32Array = g["pe"]
	var done: PackedByteArray = g["done"]
	var heap_node: PackedInt32Array = g["heap_node"]
	var heap_dist: PackedFloat64Array = g["heap_dist"]

	pot_arr.fill(0.0)
	pot_arr[senke] = -1500.0

	for _it: int in range(900):
		dist_arr.fill(1e9)
		done.fill(0)
		dist_arr[quelle] = 0.0
		var hsize: int = 1
		heap_node[0] = quelle
		heap_dist[0] = 0.0
		var senke_erreicht: bool = false

		while hsize > 0:
			var u: int = heap_node[0]
			var du: float = heap_dist[0]
			hsize -= 1
			if hsize > 0:
				var last_n: int = heap_node[hsize]
				var last_d: float = heap_dist[hsize]
				var pos: int = 0
				while true:
					var lch: int = (pos << 1) + 1
					if lch >= hsize:
						break
					var rch: int = lch + 1
					var best: int = rch if (rch < hsize and heap_dist[rch] < heap_dist[lch]) else lch
					if last_d <= heap_dist[best]:
						break
					heap_node[pos] = heap_node[best]
					heap_dist[pos] = heap_dist[best]
					pos = best
				heap_node[pos] = last_n
				heap_dist[pos] = last_d

			if done[u] != 0:
				continue
			done[u] = 1
			if u == senke:
				senke_erreicht = true
				break

			var pu: float = pot_arr[u]
			var e: int = hd[u]
			while e >= 0:
				if cp_arr[e] > 1e-6:
					var v_node: int = to_arr[e]
					if done[v_node] == 0:
						var rc: float = co_arr[e] + pu - pot_arr[v_node]
						if rc < 0.0:
							rc = 0.0
						var nd: float = du + rc
						if nd < dist_arr[v_node] - 1e-9:
							dist_arr[v_node] = nd
							pe[v_node] = e
							if hsize >= heap_node.size():
								var neu_gr: int = heap_node.size() * 2
								heap_node.resize(neu_gr)
								heap_dist.resize(neu_gr)
							var p: int = hsize
							hsize += 1
							while p > 0:
								var par: int = (p - 1) >> 1
								if heap_dist[par] <= nd:
									break
								heap_node[p] = heap_node[par]
								heap_dist[p] = heap_dist[par]
								p = par
							heap_node[p] = v_node
							heap_dist[p] = nd
				e = nx_arr[e]

		if not senke_erreicht:
			break
		var d_senke: float = dist_arr[senke]
		var echte_kosten: float = d_senke + pot_arr[senke] - pot_arr[quelle]
		if echte_kosten > -1e-5:
			break

		for i: int in range(cnt):
			if done[i] != 0:
				pot_arr[i] += dist_arr[i]
			else:
				pot_arr[i] += d_senke

		var f: float = 1e9
		var v_cur: int = senke
		while v_cur != quelle:
			var edge_idx: int = pe[v_cur]
			var c_edge: float = cp_arr[edge_idx]
			if c_edge < f:
				f = c_edge
			v_cur = to_arr[edge_idx ^ 1]
		v_cur = senke
		while v_cur != quelle:
			var edge_idx: int = pe[v_cur]
			cp_arr[edge_idx] -= f
			cp_arr[edge_idx ^ 1] += f
			v_cur = to_arr[edge_idx ^ 1]


static func loese(s: Dictionary, gen: Array, dem: Array, aus: Variant = null) -> Dictionary:
	var gen_orte: Array = []
	gen_orte.resize(gen.size())
	for gi: int in range(gen.size()):
		gen_orte[gi] = gen[gi]["o"]
	var dem_orte: Array = []
	dem_orte.resize(dem.size())
	for di: int in range(dem.size()):
		dem_orte[di] = dem[di]["o"]

	var g: Dictionary = _baue_graph(s, gen_orte, dem_orte)
	var cp_arr: PackedFloat64Array = g["base_cp"]
	var co_arr: PackedFloat64Array = g["co"]
	var ge: PackedInt32Array = g["ge"]
	var de: PackedInt32Array = g["de"]
	for gi: int in range(gen.size()):
		var e: int = ge[gi]
		var w: float = float(gen[gi]["w"])
		cp_arr[e] = float(gen[gi]["c"])
		co_arr[e] = w
		co_arr[e ^ 1] = -w
	for di: int in range(dem.size()):
		var e: int = de[di]
		var v: float = float(dem[di]["v"])
		cp_arr[e] = float(dem[di]["c"])
		co_arr[e] = -v
		co_arr[e ^ 1] = v

	var le_base: PackedInt32Array = g["le_base"]
	if aus is Array:
		var lid_zu_idx: Dictionary = g["lid_zu_idx"]
		for aid: Variant in aus:
			var aid_i: int = int(aid)
			if lid_zu_idx.has(aid_i):
				var eb: int = le_base[int(lid_zu_idx[aid_i])]
				if eb >= 0:
					cp_arr[eb] = 0.0
					cp_arr[eb + 2] = 0.0
					cp_arr[eb + 4] = 0.0
					cp_arr[eb + 6] = 0.0

	_spfa_loesen(g, cp_arr)

	var g_erg: Array[float] = []
	g_erg.resize(ge.size())
	for gi: int in range(ge.size()):
		g_erg[gi] = cp_arr[ge[gi] ^ 1]
	var d_erg: Array[float] = []
	d_erg.resize(de.size())
	for di: int in range(de.size()):
		d_erg[di] = cp_arr[de[di] ^ 1]
	var l_erg: Array[float] = []
	l_erg.resize(le_base.size())
	for li: int in range(le_base.size()):
		var eb: int = le_base[li]
		if eb < 0:
			l_erg[li] = 0.0
		else:
			l_erg[li] = cp_arr[eb + 1] + cp_arr[eb + 3] - cp_arr[eb + 5] - cp_arr[eb + 7]
	var t_erg: Dictionary = {}
	var tr_ids: Array[String] = g["tr_ids"]
	var tr_e0: PackedInt32Array = g["tr_e0"]
	var tr_e1: PackedInt32Array = g["tr_e1"]
	for ti: int in range(tr_ids.size()):
		t_erg[tr_ids[ti]] = absf(cp_arr[tr_e0[ti] ^ 1] - cp_arr[tr_e1[ti] ^ 1])
	return {"g": g_erg, "d": d_erg, "l": l_erg, "t": t_erg}


static func rechne_tag(s: Dictionary, m: int, wx: Dictionary, opt: Dictionary = {}) -> Dictionary:
	var q: int = RegelnDaten.jahreszeit(m)
	var lines: Array = s["lines"]
	var n_lines: int = lines.size()
	var line_fluesse: Array = []
	line_fluesse.resize(n_lines)
	for li: int in range(n_lines):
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
		"co2c": 0.0,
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

	# Schnelle Vorab-Indizes fuer angeschlossene Orte
	var hat_irgend_leitung: Dictionary = {}
	var hat_fertige_leitung: Dictionary = {}
	for l: Dictionary in lines:
		var la: String = String(l["a"])
		var lb: String = String(l["b"])
		hat_irgend_leitung[la] = true
		hat_irgend_leitung[lb] = true
		if String(l["st"]) != "bau":
			hat_fertige_leitung[la] = true
			hat_fertige_leitung[lb] = true

	var cs: Array = []
	var gs: Array = []
	var ns: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var tt: String = String(RegelnDaten.ARTEN[o["k"]]["t"])
		var ost: String = String(o["st"])
		if ost != "ok" and not (tt == "n" and ost == "umbau"):
			continue
		if tt == "c":
			if bool(o.get("on", 0)):
				cs.append(o)
		elif tt == "g":
			if hat_irgend_leitung.has(id):
				gs.append(o)
		elif tt == "n":
			if hat_fertige_leitung.has(id):
				ns.append(o)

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
	var grenz_mw: float = float(RegelnDaten.ARTEN["grenz"]["mw"])
	var s_soc: Dictionary = s.get("soc", {})
	var hat_opt_soc: bool = opt.has("soc")
	var opt_soc: float = float(opt["soc"]) if hat_opt_soc else 0.0
	var r2: bool = RegelnR2.ist_r2(s)
	for g: Dictionary in gs:
		var gt: Dictionary = RegelnDaten.ARTEN[g["k"]]
		var g_src_init: String = String(gt.get("src", ""))
		if g_src_init == "bat" or g_src_init == "psw":
			bat.append(g)
			var bid: String = String(g["id"])
			var b_mwh: float = float(gt["mwh"])
			var def_soc: float = 0.0 if r2 else 0.4
			var start_soc: float = opt_soc if hat_opt_soc else (float(s_soc[bid]) if s_soc.has(bid) else def_soc)
			soc[bid] = start_soc * b_mwh
			be += b_mwh

	# Graph einmal fuer alle Stunden dieses Tages bauen
	var vc_liste: Array[Dictionary] = []
	if r2 and not ns.is_empty():
		vc_liste = RegelnHandel.aktive_importvertraege(s)
	var gen_orte: Array = []
	gen_orte.append_array(gs)
	gen_orte.append_array(ns)
	for _vc: Dictionary in vc_liste:
		gen_orte.append(ns[0])
	var dem_orte: Array = []
	dem_orte.append_array(cs)
	dem_orte.append_array(bat)
	dem_orte.append_array(ns)
	var graph: Dictionary = _baue_graph(s, gen_orte, dem_orte)

	var base_cp: PackedFloat64Array = graph["base_cp"]
	var co_arr: PackedFloat64Array = graph["co"]
	var ge: PackedInt32Array = graph["ge"]
	var de: PackedInt32Array = graph["de"]
	var tr_ids: Array[String] = graph["tr_ids"]
	var tr_e0: PackedInt32Array = graph["tr_e0"]
	var tr_e1: PackedInt32Array = graph["tr_e1"]
	var le_base: PackedInt32Array = graph["le_base"]
	var le_sys2: PackedByteArray = graph["le_sys2"]
	var lid_zu_idx: Dictionary = graph["lid_zu_idx"]

	# Ausfall-Indizes vorab aufloesen (bei 2 Stromkreisen faellt nur ein Kreis aus)
	var aus_eb: PackedInt32Array = PackedInt32Array()
	var aus_sys2: PackedByteArray = PackedByteArray()
	var opt_aus: Variant = opt.get("out", null)
	if opt_aus is Array:
		for aid: Variant in opt_aus:
			var aid_i: int = int(aid)
			if lid_zu_idx.has(aid_i):
				var li_a: int = int(lid_zu_idx[aid_i])
				var eb: int = le_base[li_a]
				if eb >= 0:
					aus_eb.append(eb)
					aus_sys2.append(le_sys2[li_a])
	var hat_aus: bool = not aus_eb.is_empty()
	var opt_ab: int = int(opt.get("from", 0))
	var sofort_eb: PackedInt32Array = PackedInt32Array()
	var sofort_sys2: PackedByteArray = PackedByteArray()
	var opt_sofort: Variant = opt.get("sofort", null)
	if opt_sofort is Array:
		for aid: Variant in opt_sofort:
			var aid_i: int = int(aid)
			if lid_zu_idx.has(aid_i):
				var li_s: int = int(lid_zu_idx[aid_i])
				var eb: int = le_base[li_s]
				if eb >= 0:
					sofort_eb.append(eb)
					sofort_sys2.append(le_sys2[li_s])
	var hat_sofort: bool = not sofort_eb.is_empty()

	# Vorberechnete Metadaten fuer schnelle Stunden-Schleife
	var n_gs: int = gs.size()
	var n_ns: int = ns.size()
	var n_vc: int = vc_liste.size()
	var n_gen: int = n_gs + n_ns + n_vc
	var n_cs: int = cs.size()
	var n_bat: int = bat.size()
	var nc: int = n_cs
	var nb: int = n_cs + n_bat

	var gs_src: Array[String] = []
	var gs_id: Array[String] = []
	var gs_priv: PackedByteArray = PackedByteArray()
	var gs_mc: PackedFloat64Array = PackedFloat64Array()
	var gs_fuel_mc: PackedFloat64Array = PackedFloat64Array()
	var gs_co2_mc: PackedFloat64Array = PackedFloat64Array()
	var gs_ab_off: PackedFloat64Array = PackedFloat64Array()
	gs_src.resize(n_gs)
	gs_id.resize(n_gs)
	gs_priv.resize(n_gs)
	gs_mc.resize(n_gs)
	gs_fuel_mc.resize(n_gs)
	gs_co2_mc.resize(n_gs)
	gs_ab_off.resize(n_gs)
	for gi: int in range(n_gs):
		var g_ort: Dictionary = gs[gi]
		var t: Dictionary = RegelnDaten.ARTEN[g_ort["k"]]
		gs_src[gi] = String(t["src"])
		gs_id[gi] = String(g_ort["id"])
		gs_priv[gi] = 1 if bool(t.get("priv", 0)) else 0
		gs_ab_off[gi] = RegelnHandel.abregelung_kosten_offset(g_ort) if r2 else 0.0
		if gs_src[gi] == "bat" or gs_src[gi] == "psw":
			gs_mc[gi] = 0.0
			gs_fuel_mc[gi] = 0.0
			gs_co2_mc[gi] = 0.0
		else:
			var f_mc: float = RegelnDaten.brennstoff_kosten_je_mwh(s, g_ort)
			var c_mc: float = RegelnR2.co2_kosten_je_mwh(s, g_ort) if r2 else 0.0
			gs_fuel_mc[gi] = f_mc
			gs_co2_mc[gi] = c_mc
			gs_mc[gi] = f_mc + c_mc

	var ns_id: Array[String] = []
	var ns_imp_cap: PackedFloat64Array = PackedFloat64Array()
	var ns_exp_cap: PackedFloat64Array = PackedFloat64Array()
	ns_id.resize(n_ns)
	ns_imp_cap.resize(n_ns)
	ns_exp_cap.resize(n_ns)
	var flaute: bool = bool(wx.get("calm", 0))
	for ni: int in range(n_ns):
		ns_id[ni] = String(ns[ni]["id"])
		if r2:
			var kap_n: Dictionary = RegelnHandel.kapazitaet_knoten(s, ns[ni], flaute, ni == 0)
			ns_imp_cap[ni] = float(kap_n["import"])
			ns_exp_cap[ni] = float(kap_n["export"])
		else:
			ns_imp_cap[ni] = grenz_mw * (0.7 if flaute else 1.0)
			ns_exp_cap[ni] = grenz_mw

	var vc_mw: PackedFloat64Array = PackedFloat64Array()
	var vc_preis: PackedFloat64Array = PackedFloat64Array()
	vc_mw.resize(n_vc)
	vc_preis.resize(n_vc)
	var min_vc_preis: float = 1e9
	for vi: int in range(n_vc):
		vc_mw[vi] = float(vc_liste[vi]["mw"])
		var vp: float = float(vc_liste[vi]["preis"])
		vc_preis[vi] = vp
		if vp < min_vc_preis:
			min_vc_preis = vp

	var preis_fak: float = RegelnR2.kundenpreis_faktor(s) if r2 else 1.0
	var strafe_mwh: float = float(RegelnR2.schwierigkeit_daten(s)["ausfall_strafe"]) if r2 else 150.0
	var verlust_fak: float = 0.70 if (r2 and RegelnDaten.hat_faehigkeit(s, "verlust")) else 1.0
	var hat_smartgrid: bool = r2 and RegelnDaten.hat_faehigkeit(s, "smartgrid")
	var bat_eta: float = 0.94 if (r2 and RegelnDaten.hat_faehigkeit(s, "bat_g")) else 0.9

	var cs_id: Array[String] = []
	var cs_pr: PackedFloat64Array = PackedFloat64Array()
	var cs_strafe: PackedFloat64Array = PackedFloat64Array()
	var cs_cust_l: Array = []
	var cs_cust_s: Array = []
	cs_id.resize(n_cs)
	cs_pr.resize(n_cs)
	cs_strafe.resize(n_cs)
	cs_cust_l.resize(n_cs)
	cs_cust_s.resize(n_cs)
	for ci: int in range(n_cs):
		var c_ort: Dictionary = cs[ci]
		var cid: String = String(c_ort["id"])
		cs_id[ci] = cid
		var base_pr: float = float(c_ort["pr"]) if (c_ort.has("pr") and float(c_ort["pr"]) != 0.0) else float(RegelnDaten.ARTEN[c_ort["k"]]["pr"])
		var gv: Dictionary = RegelnIdeen.vertrag_fuer_kunde(s, cid) if r2 else {}
		var gv_bonus: float = 1.0 + float(gv.get("bonus", 0.0))
		var gv_strafe: float = float(gv.get("strafe_fak", 1.0))
		var unzufr_fak: float = RegelnRohstoffe.dorf_zufriedenheit_faktor(s, c_ort) if r2 else 1.0
		var nf_preis_fak: float = RegelnNotfall.kunde_preis_faktor(s, c_ort) if r2 else 1.0
		cs_pr[ci] = base_pr * preis_fak * gv_bonus * unzufr_fak * nf_preis_fak
		cs_strafe[ci] = strafe_mwh * gv_strafe
		cs_cust_l[ci] = d_cust[cid]["l"]
		cs_cust_s[ci] = d_cust[cid]["s"]

	var bat_id: Array[String] = []
	var bat_mw_arr: PackedFloat64Array = PackedFloat64Array()
	var bat_mwh_arr: PackedFloat64Array = PackedFloat64Array()
	bat_id.resize(n_bat)
	bat_mw_arr.resize(n_bat)
	bat_mwh_arr.resize(n_bat)
	for bi: int in range(n_bat):
		var bo: Dictionary = bat[bi]
		var bt: Dictionary = RegelnDaten.ARTEN[bo["k"]]
		bat_id[bi] = String(bo["id"])
		bat_mw_arr[bi] = float(bt["mw"])
		bat_mwh_arr[bi] = float(bt["mwh"])
	var gs_bat_mw: PackedFloat64Array = PackedFloat64Array()
	gs_bat_mw.resize(n_gs)
	for gi: int in range(n_gs):
		gs_bat_mw[gi] = float(RegelnDaten.ARTEN[gs[gi]["k"]].get("mw", 0.0))

	var line_loss_fak: PackedFloat64Array = PackedFloat64Array()
	line_loss_fak.resize(n_lines)
	var sp_netz: Array = RegelnDaten.spannungen_fuer(s)
	for li: int in range(n_lines):
		var l_obj: Dictionary = lines[li]
		line_loss_fak[li] = float(l_obj["d"]) * float(sp_netz[int(l_obj["v"])]["loss"]) * verlust_fak

	var stunden: Array = opt["hours"] if opt.has("hours") else range(24)
	var rule: Dictionary = s["rule"]
	var rule_bat: bool = bool(rule["bat"])
	var rule_imp: bool = bool(rule["imp"])
	var kaelte: float = float(wx.get("cold", 1.0))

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
	var rev_sum: float = 0.0
	var co2c_sum: float = 0.0
	var impc_sum: float = 0.0
	var ppa_sum: float = 0.0
	var expr_sum: float = 0.0
	var comp_sum: float = 0.0
	var lossc_sum: float = 0.0
	var e_sum: float = 0.0
	var u_sum: float = 0.0
	var green_sum: float = 0.0

	var brenn_fak_map: Dictionary = {}
	if r2:
		if opt.has("brenn_fak") and opt["brenn_fak"] is Dictionary:
			brenn_fak_map = opt["brenn_fak"]
		else:
			brenn_fak_map = RegelnRohstoffe.kraftwerk_faktoren(s)

	# R2: Restlast-Profil fuer sinnvollen Batterie-/PSW-Einsatz vorberechnen
	# (laedt nur aus Wind-/Sonnen-Ueberschuss, nie aus Gas; entlaedt verteilt ueber die hoechsten Restlast-Stunden)
	var r2_ee_24: PackedFloat64Array = PackedFloat64Array()
	var r2_ueb_24: PackedFloat64Array = PackedFloat64Array()
	var r2_rest_24: PackedFloat64Array = PackedFloat64Array()
	var r2_entl_gew: PackedFloat64Array = PackedFloat64Array()
	var r2_rem_gew: PackedFloat64Array = PackedFloat64Array()
	var r2_cap_ohne_bat: PackedFloat64Array = PackedFloat64Array()
	var r2_min_fossil_mc: float = 999.0
	var r2_min_gas_mc: float = 999.0
	if r2 and n_bat > 0:
		r2_ee_24.resize(24)
		r2_ueb_24.resize(24)
		r2_rest_24.resize(24)
		r2_entl_gew.resize(24)
		r2_rem_gew.resize(24)
		r2_cap_ohne_bat.resize(24)
		var imp_sum_cap: float = 0.0
		for ni_c: int in range(n_ns):
			imp_sum_cap += ns_imp_cap[ni_c]
		for vi_c: int in range(n_vc):
			imp_sum_cap += vc_mw[vi_c]
		for gi_m: int in range(n_gs):
			var src_m: String = gs_src[gi_m]
			if src_m == "gas" or src_m == "kohle" or src_m == "braun" or src_m == "oel" or src_m == "bio":
				r2_min_fossil_mc = minf(r2_min_fossil_mc, gs_mc[gi_m])
			if src_m == "gas":
				r2_min_gas_mc = minf(r2_min_gas_mc, gs_mc[gi_m])
		var max_rl: float = 0.0
		var sum_rl: float = 0.0
		for hh: int in range(24):
			var sg_f: float = 0.94 if (hat_smartgrid and hh >= 17 and hh <= 21) else 1.0
			var l_hh: float = 0.0
			for ci_h: int in range(n_cs):
				l_hh += RegelnDaten.bedarf(s, cs[ci_h], m, hh, kaelte) * sg_f
			var ee_hh: float = 0.0
			var cap_hh: float = imp_sum_cap
			for gi_h: int in range(n_gs):
				var src_h: String = gs_src[gi_h]
				if src_h == "bat" or src_h == "psw":
					continue
				var p_gh: float = RegelnDaten.leistung(s, gs[gi_h], hh, m, wx)
				if brenn_fak_map.has(gs_id[gi_h]):
					p_gh *= float(brenn_fak_map[gs_id[gi_h]])
				cap_hh += p_gh
				if src_h == "wind" or src_h == "solar":
					ee_hh += p_gh
			var rl_hh: float = maxf(0.0, l_hh - ee_hh)
			r2_ee_24[hh] = ee_hh
			r2_ueb_24[hh] = maxf(0.0, ee_hh - l_hh)
			r2_rest_24[hh] = rl_hh
			r2_cap_ohne_bat[hh] = cap_hh
			max_rl = maxf(max_rl, rl_hh)
			sum_rl += rl_hh
		var avg_rl: float = sum_rl / 24.0
		if max_rl > 0.05:
			var schwelle: float = maxf(avg_rl * 1.12, max_rl * 0.88)
			for hh: int in range(24):
				var ist_abend_spitze: bool = hh >= 17 and hh <= 21 and r2_rest_24[hh] > 0.05
				var ist_sonst_spitze: bool = r2_rest_24[hh] >= schwelle
				if ist_abend_spitze or ist_sonst_spitze:
					r2_entl_gew[hh] = maxf(0.15, r2_rest_24[hh] - avg_rl * 0.50)
			var akk: float = 0.0
			for hh_rev: int in range(23, -1, -1):
				akk += r2_entl_gew[hh_rev]
				r2_rem_gew[hh_rev] = akk

	var gen_c_buf: PackedFloat64Array = PackedFloat64Array()
	gen_c_buf.resize(n_gen)
	var gen_w_buf: PackedFloat64Array = PackedFloat64Array()
	gen_w_buf.resize(n_gen)
	var dem_c_buf: PackedFloat64Array = PackedFloat64Array()
	dem_c_buf.resize(n_cs)

	for h_var: Variant in stunden:
		var h: int = int(h_var)
		var abend: bool = h >= 16 and h <= 22
		var pot: float = 0.0
		var cp_arr: PackedFloat64Array = base_cp.duplicate()

		var pi: float = _import_preis(s, h, q, wx, m)
		var pe: float = _export_preis(s, h, q, wx, m)
		var w_imp: float = pi if rule_imp else maxf(260.0, pi)

		# Erzeuger-Kanten aktualisieren
		for gi: int in range(n_gs):
			var src: String = gs_src[gi]
			var c_val: float
			var w_val: float
			if src == "bat" or src == "psw":
				var soc_akt: float = float(soc[gs_id[gi]])
				var max_entl: float = minf(gs_bat_mw[gi], soc_akt)
				if r2:
					if not rule_bat:
						c_val = max_entl
						w_val = 600.0
					elif r2_entl_gew.size() == 24 and r2_entl_gew[h] > 0.0 and r2_rem_gew[h] > 0.0:
						var ist_knapp: bool = r2_rest_24[h] > r2_cap_ohne_bat[h] - 0.5
						var budget_h: float = soc_akt * (r2_entl_gew[h] / r2_rem_gew[h])
						c_val = max_entl if ist_knapp else minf(max_entl, budget_h)
						var ziel_w: float = minf(pi - 5.0, 95.0)
						if r2_min_gas_mc < 900.0:
							ziel_w = minf(ziel_w, r2_min_gas_mc - 4.0)
						w_val = maxf(25.0, ziel_w)
					else:
						# Ausserhalb der Spitzenstunden nicht entladen (nur bei drohendem Ausfall)
						c_val = max_entl
						w_val = 600.0
				else:
					c_val = max_entl
					w_val = 75.0 if (abend and rule_bat) else 600.0
			else:
				c_val = RegelnDaten.leistung(s, gs[gi], h, m, wx)
				if r2 and brenn_fak_map.has(gs_id[gi]):
					c_val *= float(brenn_fak_map[gs_id[gi]])
				w_val = gs_mc[gi] + gs_ab_off[gi]
				if src == "wind" or src == "solar":
					pot += c_val
			gen_c_buf[gi] = c_val
			gen_w_buf[gi] = gs_mc[gi] if (src != "bat" and src != "psw") else w_val
			var e: int = ge[gi]
			cp_arr[e] = c_val
			co_arr[e] = w_val
			co_arr[e ^ 1] = -w_val

		for ni: int in range(n_ns):
			var idx: int = n_gs + ni
			var c_n: float = ns_imp_cap[ni]
			gen_c_buf[idx] = c_n
			gen_w_buf[idx] = w_imp
			var e: int = ge[idx]
			cp_arr[e] = c_n
			co_arr[e] = w_imp
			co_arr[e ^ 1] = -w_imp
		for vi: int in range(n_vc):
			var idx_v: int = n_gs + n_ns + vi
			var c_v: float = vc_mw[vi]
			var w_v: float = vc_preis[vi] if rule_imp else maxf(260.0, vc_preis[vi])
			gen_c_buf[idx_v] = c_v
			gen_w_buf[idx_v] = w_v
			var e_v: int = ge[idx_v]
			cp_arr[e_v] = c_v
			co_arr[e_v] = w_v
			co_arr[e_v ^ 1] = -w_v

		# Verbraucher-, Speicherlade- und Export-Kanten aktualisieren
		var sg_fak: float = 0.94 if (hat_smartgrid and h >= 17 and h <= 21) else 1.0
		for ci: int in range(n_cs):
			var lc: float = RegelnDaten.bedarf(s, cs[ci], m, h, kaelte) * sg_fak
			dem_c_buf[ci] = lc
			var e: int = de[ci]
			cp_arr[e] = lc
			co_arr[e] = -1500.0
			co_arr[e ^ 1] = 1500.0
		var v_exp_grenze: float = minf(pi - 3.0, min_vc_preis - 10.0) if (r2 and n_vc > 0) else (pi - 3.0)
		var v_exp: float = minf(pe, v_exp_grenze)
		var bat_lade_wert: float = 58.0
		var bat_lade_skal: float = 1.0
		if r2:
			if n_bat > 0 and r2_ee_24.size() == 24 and r2_ee_24[h] > 0.05:
				var ueb_h: float = r2_ueb_24[h]
				if ueb_h > 0.05:
					# Laden aus Wind/Sonne-Ueberschuss vor billigem Export oder Abregelung, aber strikt unter Fossil/Import
					var obergrenze: float = minf(pi - 3.0, minf(r2_min_fossil_mc - 5.0, 52.0))
					var wunsch_lade: float = (v_exp + 8.0) if v_exp <= 50.0 else 12.0
					bat_lade_wert = clampf(minf(wunsch_lade, obergrenze), 8.0, maxf(8.0, obergrenze))
					var sum_bat_mw: float = 0.0
					for bi_s: int in range(n_bat):
						sum_bat_mw += minf(bat_mw_arr[bi_s], (bat_mwh_arr[bi_s] - float(soc[bat_id[bi_s]])) / bat_eta)
					if sum_bat_mw > ueb_h + 0.01:
						bat_lade_skal = ueb_h / sum_bat_mw
				else:
					# Kein globaler EE-Ueberschuss: nur lokal abgeregelten 0-EUR-Wind/Solar aufnehmen, nie Fossil/Atom/Import
					bat_lade_wert = 8.0
			else:
				bat_lade_wert = 0.0
				bat_lade_skal = 0.0
		for bi: int in range(n_bat):
			var bc: float = minf(bat_mw_arr[bi], (bat_mwh_arr[bi] - float(soc[bat_id[bi]])) / bat_eta) * bat_lade_skal
			var e: int = de[nc + bi]
			cp_arr[e] = bc
			co_arr[e] = -bat_lade_wert
			co_arr[e ^ 1] = bat_lade_wert
		for ni: int in range(n_ns):
			var e: int = de[nb + ni]
			cp_arr[e] = ns_exp_cap[ni]
			co_arr[e] = -v_exp
			co_arr[e ^ 1] = v_exp

		if hat_aus and h >= opt_ab:
			for ai: int in range(aus_eb.size()):
				var eb: int = aus_eb[ai]
				if aus_sys2[ai] != 0:
					cp_arr[eb] *= 0.5
					cp_arr[eb + 2] *= 0.5
					cp_arr[eb + 4] *= 0.5
					cp_arr[eb + 6] *= 0.5
				else:
					cp_arr[eb] = 0.0
					cp_arr[eb + 2] = 0.0
					cp_arr[eb + 4] = 0.0
					cp_arr[eb + 6] = 0.0
		if hat_sofort and h == opt_ab:
			for ai: int in range(sofort_eb.size()):
				var eb: int = sofort_eb[ai]
				if sofort_sys2[ai] != 0:
					cp_arr[eb] *= 0.5
					cp_arr[eb + 2] *= 0.5
					cp_arr[eb + 4] *= 0.5
					cp_arr[eb + 6] *= 0.5
				else:
					cp_arr[eb] = 0.0
					cp_arr[eb + 2] = 0.0
					cp_arr[eb + 4] = 0.0
					cp_arr[eb + 6] = 0.0

		_spfa_loesen(graph, cp_arr)

		var off_h: Array = []
		off_h.resize(n_gen)
		for gi: int in range(n_gs):
			var g_src: String = gs_src[gi]
			var gid: String = gs_id[gi]
			var v: float = cp_arr[ge[gi] ^ 1]
			var g_w: float = 75.0 if (g_src == "bat" or g_src == "psw") else gen_w_buf[gi]
			off_h[gi] = {"id": gid, "src": g_src, "c": gen_c_buf[gi], "w": g_w, "g": v}
			(d_erg[g_src] as Array[float])[h] += v
			(d_gen[gid] as Array[float])[h] = v
			if g_src == "bat" or g_src == "psw":
				soc[gid] = float(soc[gid]) - v
			elif gs_priv[gi] != 0:
				ppa_sum += v * gen_w_buf[gi]
			else:
				if gs_fuel_mc[gi] != 0.0:
					d_fuel[g_src] = float(d_fuel.get(g_src, 0.0)) + v * gs_fuel_mc[gi]
				if gs_co2_mc[gi] != 0.0:
					co2c_sum += v * gs_co2_mc[gi]
			if g_src == "solar" or g_src == "wind" or g_src == "wasser" or g_src == "bio" or g_src == "geo":
				green_sum += v

		var d_imp_arr: Array[float] = d_erg["imp"]
		for ni: int in range(n_ns):
			var idx: int = n_gs + ni
			var nid: String = ns_id[ni]
			var v: float = cp_arr[ge[idx] ^ 1]
			off_h[idx] = {"id": nid, "src": "imp", "c": ns_imp_cap[ni], "w": pi, "g": v}
			d_imp_arr[h] += v
			(d_gen[nid] as Array[float])[h] = v
			impc_sum += v * pi
		for vi: int in range(n_vc):
			var idx_v: int = n_gs + n_ns + vi
			var v_v: float = cp_arr[ge[idx_v] ^ 1]
			off_h[idx_v] = {"id": String(vc_liste[vi]["id"]), "src": "imp", "c": vc_mw[vi], "w": vc_preis[vi], "g": v_v}
			d_imp_arr[h] += v_v
			if n_ns > 0:
				(d_gen[ns_id[0]] as Array[float])[h] += v_v
			impc_sum += v_v * vc_preis[vi]
		off_arr[h] = off_h

		var h_load: float = 0.0
		var h_srv: float = 0.0
		for ci: int in range(n_cs):
			var l_val: float = dem_c_buf[ci]
			var v: float = cp_arr[de[ci] ^ 1]
			h_load += l_val
			h_srv += v
			(cs_cust_l[ci] as Array[float])[h] = l_val
			(cs_cust_s[ci] as Array[float])[h] = v
			rev_sum += v * cs_pr[ci]
			e_sum += l_val
			var u_val: float = l_val - v
			if u_val > 0.01:
				u_sum += u_val
				comp_sum += u_val * cs_strafe[ci]
		d_load[h] = h_load
		d_srv[h] = h_srv

		for bi: int in range(n_bat):
			var bid: String = bat_id[bi]
			var v: float = cp_arr[de[nc + bi] ^ 1]
			d_chg[h] += v
			var neu_soc: float = minf(bat_mwh_arr[bi], float(soc[bid]) + v * bat_eta)
			soc[bid] = neu_soc
			d_soc[h] += neu_soc / be

		for ni: int in range(n_ns):
			var nid: String = ns_id[ni]
			var v: float = cp_arr[de[nb + ni] ^ 1]
			d_exp[h] += v
			expr_sum += v * pe
			(d_gen[nid] as Array[float])[h] -= v

		d_lost[h] = maxf(0.0, pot - d_wind[h] - d_solar[h])
		var h_loss: float = 0.0
		for li: int in range(n_lines):
			var eb: int = le_base[li]
			var v: float = 0.0 if eb < 0 else (cp_arr[eb + 1] + cp_arr[eb + 3] - cp_arr[eb + 5] - cp_arr[eb + 7])
			(line_fluesse[li] as Array[float])[h] = v
			h_loss += absf(v) * line_loss_fak[li]
		d_loss[h] = h_loss
		lossc_sum += h_loss * 85.0

		for ti: int in range(tr_ids.size()):
			var tid: String = tr_ids[ti]
			if not d_tr.has(tid):
				d_tr[tid] = _null_24()
			(d_tr[tid] as Array[float])[h] = absf(cp_arr[tr_e0[ti] ^ 1] - cp_arr[tr_e1[ti] ^ 1])

	var end_soc: Dictionary = {}
	for bi: int in range(n_bat):
		var bid: String = bat_id[bi]
		end_soc[bid] = float(soc[bid]) / bat_mwh_arr[bi]
	d_erg["end"] = end_soc

	d_erg["rev"] = rev_sum * 0.03
	d_erg["co2c"] = co2c_sum * 0.03
	d_erg["impc"] = impc_sum * 0.03
	d_erg["ppa"] = ppa_sum * 0.03
	d_erg["expr"] = expr_sum * 0.03
	d_erg["comp"] = comp_sum * 0.03
	d_erg["lossc"] = lossc_sum * 0.03
	d_erg["E"] = e_sum
	d_erg["U"] = u_sum
	d_erg["green"] = green_sum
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
		var opt: Dictionary = {"out": h_dict["ids"], "from": int(h_dict["h"])}
		if h_dict.has("sofort") and not (h_dict["sofort"] as Array).is_empty():
			opt["sofort"] = h_dict["sofort"]
		return rechne_tag(s, int(s["m"]), s["wx"], opt)
	return rechne_tag(s, int(s["m"]), s["wx"])


static func ausblick(s: Dictionary) -> Dictionary:
	var sm: int = int(s["m"])
	var jahr_start: int = int(sm / 12) * 12
	var mon: Array = []
	var hard: Dictionary = {"load": 0.0, "m": sm, "h": 19}

	var hat_fertige: Dictionary = {}
	for l: Dictionary in s["lines"]:
		if String(l["st"]) != "bau":
			hat_fertige[String(l["a"])] = true
			hat_fertige[String(l["b"])] = true

	var cs: Array = []
	var gs: Array = []
	var ns: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var tt: String = String(RegelnDaten.ARTEN[o["k"]]["t"])
		var ost: String = String(o["st"])
		if ost != "ok" and not (tt == "n" and ost == "umbau"):
			continue
		if tt == "c":
			if bool(o.get("on", 0)):
				cs.append(o)
		elif tt == "g" and hat_fertige.has(id):
			gs.append(o)
		elif tt == "n" and hat_fertige.has(id):
			ns.append(o)

	# Spitzenlast und Stunde pro Jahreszeit (4 statt 12 Durchlaeufe)
	var gew: PackedFloat64Array = PackedFloat64Array()
	gew.resize(20)
	gew.fill(0.0)
	for c: Dictionary in cs:
		var t: Dictionary = RegelnDaten.ARTEN[c["k"]]
		var p_idx: int = _PROFILE_NAMEN.find(String(t["p"]))
		if p_idx >= 0:
			var mw: float = float(c["mw"])
			var w: float = float(t["w"])
			var kf: float = 1.0 + (w - 1.0) * 0.35
			var ks: float = 1.0 - (w - 1.0) * 0.35
			gew[0 * 5 + p_idx] += mw * kf
			gew[1 * 5 + p_idx] += mw * ks
			gew[2 * 5 + p_idx] += mw * kf
			gew[3 * 5 + p_idx] += mw * w

	var q_pk: PackedFloat64Array = PackedFloat64Array()
	var q_ph: PackedInt32Array = PackedInt32Array()
	q_pk.resize(4)
	q_ph.resize(4)
	var p_hh: Array = RegelnDaten.PROFILE["hh"]
	var p_st: Array = RegelnDaten.PROFILE["stadt"]
	var p_ba: Array = RegelnDaten.PROFILE["band"]
	var p_ta: Array = RegelnDaten.PROFILE["tag"]
	var p_fl: Array = RegelnDaten.PROFILE["flug"]
	for sq: int in range(4):
		var base: int = sq * 5
		var g0: float = gew[base]
		var g1: float = gew[base + 1]
		var g2: float = gew[base + 2]
		var g3: float = gew[base + 3]
		var g4: float = gew[base + 4]
		var pk: float = 0.0
		var ph: int = 19
		for h: int in range(24):
			var v: float = g0 * float(p_hh[h]) + g1 * float(p_st[h]) + g2 * float(p_ba[h]) + g3 * float(p_ta[h]) + g4 * float(p_fl[h])
			if v > pk:
				pk = v
				ph = h
		q_pk[sq] = pk
		q_ph[sq] = ph

	var grenz_mw: float = float(RegelnDaten.ARTEN["grenz"]["mw"])
	var r2_aus: bool = RegelnR2.ist_r2(s)
	var imp_sicher_sum: float = 0.0
	if r2_aus:
		for ni_a: int in range(ns.size()):
			imp_sicher_sum += float(RegelnHandel.kapazitaet_knoten(s, ns[ni_a], true, ni_a == 0)["import"])
		if not ns.is_empty():
			imp_sicher_sum += RegelnHandel.vertrag_bonus_mw(s)
	else:
		imp_sicher_sum = float(ns.size()) * grenz_mw * 0.7
	var q_sure: PackedFloat64Array = PackedFloat64Array()
	var q_exp: PackedFloat64Array = PackedFloat64Array()
	q_sure.resize(4)
	q_exp.resize(4)
	for sq: int in range(4):
		var sure: float = imp_sicher_sum
		var exp_val: float = 0.0
		var ph_q: int = q_ph[sq]
		for g: Dictionary in gs:
			var t: Dictionary = RegelnDaten.ARTEN[g["k"]]
			var src: String = String(t["src"])
			var tmw: float = float(t["mw"])
			if src == "wind":
				var oq: float = float(g["q"]) if (g.has("q") and float(g["q"]) != 0.0) else 1.0
				exp_val += tmw * RegelnDaten.wind_faktor(RegelnDaten.WIND_MITTEL[sq], oq)
			elif src == "solar":
				exp_val += tmw * RegelnDaten.sonne_um(float(ph_q) + 0.5, sq) * 0.8
			elif src == "wasser":
				sure += tmw * RegelnDaten.WASSER_FAKTOR[sq]
			else:
				sure += tmw
		q_sure[sq] = sure
		q_exp[sq] = sure + exp_val

	for k: int in range(12):
		var m: int = jahr_start + k
		var sq: int = RegelnDaten.jahreszeit(m)
		var pk: float = q_pk[sq]
		var ph: int = q_ph[sq]
		mon.append({"m": m, "pk": pk, "ph": ph, "sure": q_sure[sq], "exp": q_exp[sq]})
		if pk > float(hard["load"]) + 1e-6:
			hard = {"load": pk, "m": m, "h": ph}

	var wind_flaute: Array[float] = []
	wind_flaute.resize(24)
	wind_flaute.fill(0.05)
	var wx_hart: Dictionary = {"wind": wind_flaute, "sun": 0.3, "cold": 1.0, "calm": 1}
	var hard_m: int = int(hard["m"])
	var hard_h: int = int(hard["h"])
	var d_hart: Dictionary = rechne_tag(s, hard_m, wx_hart, {"hours": [hard_h], "soc": 1.0})
	return {
		"mon": mon,
		"peak": hard,
		"safe": minf(float(hard["load"]), float((d_hart["srv"] as Array[float])[hard_h])),
		"sure": q_sure[RegelnDaten.jahreszeit(hard_m)],
	}


static func kritisch(s: Dictionary, nur: Array = []) -> Dictionary:
	var h: int = 19
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	wind_arr.fill(0.4)
	var wx: Dictionary = {"wind": wind_arr, "sun": 0.6, "cold": 1.0}
	var m: int = int(int(s["m"]) / 12) * 12 + 9
	var q: int = RegelnDaten.jahreszeit(m)

	var lines: Array = s["lines"]
	var hat_irgend_leitung: Dictionary = {}
	var hat_fertige_leitung: Dictionary = {}
	for l: Dictionary in lines:
		var la: String = String(l["a"])
		var lb: String = String(l["b"])
		hat_irgend_leitung[la] = true
		hat_irgend_leitung[lb] = true
		if String(l["st"]) != "bau":
			hat_fertige_leitung[la] = true
			hat_fertige_leitung[lb] = true

	var cs: Array = []
	var gs: Array = []
	var ns: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var tt: String = String(RegelnDaten.ARTEN[o["k"]]["t"])
		var ost: String = String(o["st"])
		if ost != "ok" and not (tt == "n" and ost == "umbau"):
			continue
		if tt == "c":
			if bool(o.get("on", 0)):
				cs.append(o)
		elif tt == "g" and hat_irgend_leitung.has(id):
			gs.append(o)
		elif tt == "n" and hat_fertige_leitung.has(id):
			ns.append(o)

	var bat: Array = []
	for g: Dictionary in gs:
		var gsrc: String = String(RegelnDaten.ARTEN[g["k"]].get("src", ""))
		if gsrc == "bat" or gsrc == "psw":
			bat.append(g)

	var gen_orte: Array = []
	gen_orte.append_array(gs)
	gen_orte.append_array(ns)
	var dem_orte: Array = []
	dem_orte.append_array(cs)
	dem_orte.append_array(bat)
	dem_orte.append_array(ns)

	# Graph genau einmal bauen und mit Stunde 19 belegen
	var graph: Dictionary = _baue_graph(s, gen_orte, dem_orte)
	var base_cp: PackedFloat64Array = graph["base_cp"]
	var co_arr: PackedFloat64Array = graph["co"]
	var ge: PackedInt32Array = graph["ge"]
	var de: PackedInt32Array = graph["de"]
	var le_base: PackedInt32Array = graph["le_base"]
	var lid_zu_idx: Dictionary = graph["lid_zu_idx"]

	var grenz_mw: float = float(RegelnDaten.ARTEN["grenz"]["mw"])
	var rule: Dictionary = s["rule"]
	var rule_bat: bool = bool(rule["bat"])
	var rule_imp: bool = bool(rule["imp"])

	for gi: int in range(gs.size()):
		var g_ort: Dictionary = gs[gi]
		var gt: Dictionary = RegelnDaten.ARTEN[g_ort["k"]]
		var src: String = String(gt["src"])
		var ist_sp: bool = src == "bat" or src == "psw"
		var c_val: float = minf(float(gt["mw"]), 0.8 * float(gt["mwh"])) if ist_sp else RegelnDaten.leistung(s, g_ort, h, m, wx)
		var w_val: float = (75.0 if rule_bat else 600.0) if ist_sp else RegelnDaten.kosten_je_mwh(s, g_ort)
		var e: int = ge[gi]
		base_cp[e] = c_val
		co_arr[e] = w_val
		co_arr[e ^ 1] = -w_val

	var pi: float = _import_preis(s, h, q, wx)
	var pe: float = _export_preis(s, h, q, wx)
	var w_imp: float = pi if rule_imp else maxf(260.0, pi)
	var r2_kr: bool = RegelnR2.ist_r2(s)
	for ni: int in range(ns.size()):
		var e: int = ge[gs.size() + ni]
		base_cp[e] = float(RegelnHandel.kapazitaet_knoten(s, ns[ni], false, ni == 0)["import"]) if r2_kr else grenz_mw
		co_arr[e] = w_imp
		co_arr[e ^ 1] = -w_imp

	var n_cs: int = cs.size()
	var cs_load: PackedFloat64Array = PackedFloat64Array()
	cs_load.resize(n_cs)
	var cs_ids: Array[String] = []
	cs_ids.resize(n_cs)
	for ci: int in range(n_cs):
		var c_ort: Dictionary = cs[ci]
		var lc: float = RegelnDaten.bedarf(s, c_ort, m, h, 1.0)
		cs_load[ci] = lc
		cs_ids[ci] = String(c_ort["id"])
		var e: int = de[ci]
		base_cp[e] = lc
		co_arr[e] = -1500.0
		co_arr[e ^ 1] = 1500.0
	for bi: int in range(bat.size()):
		var bt: Dictionary = RegelnDaten.ARTEN[bat[bi]["k"]]
		var bmwh: float = float(bt["mwh"])
		var e: int = de[n_cs + bi]
		base_cp[e] = minf(float(bt["mw"]), (bmwh - 0.8 * bmwh) / 0.9)
		co_arr[e] = -58.0
		co_arr[e ^ 1] = 58.0
	var v_exp: float = minf(pe, pi - 3.0)
	for ni: int in range(ns.size()):
		var e: int = de[n_cs + bat.size() + ni]
		base_cp[e] = float(RegelnHandel.kapazitaet_knoten(s, ns[ni], false, ni == 0)["export"]) if r2_kr else grenz_mw
		co_arr[e] = -v_exp
		co_arr[e ^ 1] = v_exp

	# Basislauf ohne Leitungsausfall
	var cp_basis: PackedFloat64Array = base_cp.duplicate()
	_spfa_loesen(graph, cp_basis)
	var basis_grenze: PackedFloat64Array = PackedFloat64Array()
	basis_grenze.resize(n_cs)
	for ci: int in range(n_cs):
		var u_b: float = maxf(0.0, cs_load[ci] - cp_basis[de[ci] ^ 1])
		basis_grenze[ci] = 0.05 + u_b

	var r: Dictionary = {}
	var liste: Array = lines if nur.is_empty() else nur
	for l: Dictionary in liste:
		if String(l["st"]) != "ok":
			continue
		var lid: int = int(l["id"])
		var cp_test: PackedFloat64Array = base_cp.duplicate()
		if lid_zu_idx.has(lid):
			var eb: int = le_base[int(lid_zu_idx[lid])]
			if eb >= 0:
				cp_test[eb] = 0.0
				cp_test[eb + 2] = 0.0
				cp_test[eb + 4] = 0.0
				cp_test[eb + 6] = 0.0
		_spfa_loesen(graph, cp_test)
		var dunkel: Array[String] = []
		for ci: int in range(n_cs):
			if cs_load[ci] - cp_test[de[ci] ^ 1] > basis_grenze[ci]:
				dunkel.append(cs_ids[ci])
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
			var l_st: String = String(l["st"])
			var l_leitet: bool = l_st == "ok" or (l_st == "aus" and int(l.get("sys", 1)) >= 2)
			if l_leitet and int(l["v"]) == v:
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
	if RegelnR2.ist_r2(s):
		var d_mix: Dictionary = d if bool(d.get("ist_mix", false)) else RegelnFinanzlage.monatsmix(s, d)
		return RegelnFinanzlage.ergebnis_aus_mix(s, d_mix)
	var vor_steuer: float = (
		float(d["rev"]) + float(d["expr"])
		- float(d["fuels"]) - float(d.get("co2c", 0.0))
		- float(d["impc"]) - float(d["ppa"])
		- float(d["comp"]) - float(d["lossc"])
		- RegelnDaten.fixkosten(s)
	)
	return vor_steuer
