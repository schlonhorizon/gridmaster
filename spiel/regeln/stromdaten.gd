# Runde 5 Abschnitt 2: Zahlen fuer die Anzeige (strom_jetzt, typtage, reserve,
# anschlussvorschau, aussenhandel, ortsdaten) sowie getrennte Stromnetze.
# Gilt fuer Regelwerk 2; alte Spielstaende und Regelwerk 1 bleiben kompatibel.
class_name RegelnStromdaten
extends RefCounted

const QUELLEN_REIHENFOLGE: Array[String] = [
	"atom", "braun", "kohle", "gas", "oel", "geo", "wasser", "bio", "wind", "solar", "bat", "psw"
]

const TYPTAGE_SCHLUESSEL: Array[String] = ["soa", "sob", "soc", "wia", "wib", "wic"]
const TYPTAGE_GEWICHTE: Dictionary = {
	"soa": 0.05,
	"sob": 0.40,
	"soc": 0.05,
	"wia": 0.05,
	"wib": 0.40,
	"wic": 0.05,
}

# Hauptthread-Caches fuer schnelle UI-Abfragen (auch bei 20 Feldern und 50 Orten)
static var _cache_typ_sig: String = ""
static var _cache_typ_erg: Dictionary = {}
static var _cache_wia_sig: String = ""
static var _cache_wia_d: Dictionary = {}
static var _cache_res_sig: String = ""
static var _cache_res_erg: Dictionary = {}

const SCHNELL_STUNDEN: Array = [0, 3, 6, 9, 12, 15, 18, 19, 21, 23]


# --- Getrennte Stromnetze (Zusammenhangskomponenten fertiger Leitungen inkl. Spannungsebenen) ---
# Orte ohne Umspannwerk trennen verschiedene Spannungen genau wie die Netzflussrechnung.

static func _netz_komponenten_intern(s: Dictionary) -> Array[Dictionary]:
	var sites: Dictionary = s.get("sites", {})
	var lines: Array = s.get("lines", [])
	var adj: Dictionary = {}
	for l: Dictionary in lines:
		var lst: String = String(l.get("st", ""))
		if lst != "ok" and not (lst == "aus" and int(l.get("sys", 1)) >= 2):
			continue
		var lv: int = int(l.get("v", 0))
		var ka: String = "%s|%d" % [String(l["a"]), lv]
		var kb: String = "%s|%d" % [String(l["b"]), lv]
		if not adj.has(ka):
			adj[ka] = []
		if not adj.has(kb):
			adj[kb] = []
		(adj[ka] as Array).append(kb)
		(adj[kb] as Array).append(ka)

	# Nur betriebsbereite Umspannwerke (tr) verbinden zwei Spannungsebenen
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if not t.has("tr"):
			continue
		var lvs: Array = t["lv"]
		if lvs.size() < 2:
			continue
		var k0: String = "%s|%d" % [sid, int(lvs[0])]
		var k1: String = "%s|%d" % [sid, int(lvs[1])]
		if adj.has(k0) or adj.has(k1):
			if not adj.has(k0):
				adj[k0] = []
			if not adj.has(k1):
				adj[k1] = []
			(adj[k0] as Array).append(k1)
			(adj[k1] as Array).append(k0)

	var besucht: Dictionary = {}
	var komp: Array[Dictionary] = []
	var knoten_keys: Array = adj.keys()
	knoten_keys.sort()
	for start_k: Variant in knoten_keys:
		var sk: String = String(start_k)
		if besucht.has(sk):
			continue
		var stapel: Array[String] = [sk]
		besucht[sk] = true
		var orte_set: Dictionary = {}
		var knoten_set: Dictionary = {}
		var sp_set: Dictionary = {}
		while not stapel.is_empty():
			var cur: String = stapel.pop_back()
			knoten_set[cur] = true
			var sep: int = cur.rfind("|")
			var oid: String = cur.substr(0, sep)
			var lv_i: int = int(cur.substr(sep + 1))
			orte_set[oid] = true
			sp_set[lv_i] = true
			for nb: String in adj.get(cur, []):
				if not besucht.has(nb):
					besucht[nb] = true
					stapel.append(nb)
		var orte: Array[String] = []
		for oid_k: String in orte_set:
			orte.append(oid_k)
		orte.sort()
		var sp_liste: Array[int] = []
		for lv_k: Variant in sp_set:
			sp_liste.append(int(lv_k))
		sp_liste.sort()
		var kunden_anz: int = 0
		var erz_anz: int = 0
		var hat_netz: bool = false
		var mw_sum: float = 0.0
		for oid: String in orte:
			if sites.has(oid):
				var o: Dictionary = sites[oid]
				var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
				var tt: String = String(t["t"])
				if tt == "c" and bool(o.get("on", 0)):
					kunden_anz += 1
					mw_sum += float(o.get("mw", 0.0))
				elif tt == "g" and String(o.get("st", "")) == "ok":
					erz_anz += 1
					mw_sum += float(o.get("mw", t.get("mw", 0.0)))
				elif tt == "n" and String(o.get("st", "")) == "ok":
					hat_netz = true
					mw_sum += float(t.get("mw", 0.0))
		komp.append({
			"id": 0,
			"orte": orte,
			"spannungen": sp_liste,
			"hat_netzanschluss": hat_netz,
			"kunden": kunden_anz,
			"erzeuger": erz_anz,
			"_mw": mw_sum,
			"_knoten": knoten_set,
		})

	komp.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var dm: float = float(b["_mw"]) - float(a["_mw"])
		if absf(dm) > 1e-6:
			return dm < 0.0
		var da: int = (b["orte"] as Array).size() - (a["orte"] as Array).size()
		if da != 0:
			return da < 0
		var sa: String = String((a["orte"] as Array)[0])
		var sb: String = String((b["orte"] as Array)[0])
		if sa != sb:
			return sa < sb
		return int((a["spannungen"] as Array)[0]) < int((b["spannungen"] as Array)[0])
	)
	for i: int in range(komp.size()):
		komp[i]["id"] = i
	return komp


static func netze(s: Dictionary) -> Array[Dictionary]:
	var komp: Array[Dictionary] = _netz_komponenten_intern(s)
	var erg: Array[Dictionary] = []
	for k: Dictionary in komp:
		var e: Dictionary = k.duplicate(false)
		e.erase("_mw")
		e.erase("_knoten")
		erg.append(e)
	return erg


static func _teilzustand_fuer_netz(s: Dictionary, netz_id: int) -> Dictionary:
	if netz_id < 0:
		return s
	var liste: Array[Dictionary] = _netz_komponenten_intern(s)
	if netz_id >= liste.size():
		return s
	var knoten_set: Dictionary = liste[netz_id]["_knoten"]
	var erlaubt: Dictionary = {}
	for oid: String in liste[netz_id]["orte"]:
		erlaubt[oid] = true
	var sub_sites: Dictionary = {}
	var sites: Dictionary = s.get("sites", {})
	for oid: String in erlaubt:
		if sites.has(oid):
			sub_sites[oid] = sites[oid]
	var sub_lines: Array = []
	for l: Dictionary in s.get("lines", []):
		var lv: int = int(l.get("v", 0))
		var ka: String = "%s|%d" % [String(l["a"]), lv]
		var kb: String = "%s|%d" % [String(l["b"]), lv]
		if knoten_set.has(ka) and knoten_set.has(kb):
			sub_lines.append(l)
	var kopie: Dictionary = s.duplicate(false)
	kopie["sites"] = sub_sites
	kopie["lines"] = sub_lines
	return kopie


# --- Hilfsfunktionen fuer Typwetter, Simulation mit={"ort"|"bau"} und Interpolation ---

static func _interp_24(arr: Array, h: float) -> float:
	if arr.size() < 24:
		return 0.0
	var hf: float = fposmod(h, 24.0)
	var h0: int = int(floor(hf)) % 24
	var h1: int = (h0 + 1) % 24
	var t: float = hf - floor(hf)
	return float(arr[h0]) * (1.0 - t) + float(arr[h1]) * t


static func _typtag_wetter(schluessel: String) -> Dictionary:
	# Jahreszeit: so -> Monat 4 (Sommer), wi -> Monat 10 (Winter)
	# Wetter: a -> kein Wind/keine Sonne, b -> normal, c -> viel Wind & Sonne
	var ist_wi: bool = schluessel.begins_with("wi")
	var wet: String = schluessel.substr(2, 1) if schluessel.length() >= 3 else "b"
	var m: int = 10 if ist_wi else 4
	var w_basis: float = 0.0
	var sun: float = 0.0
	match wet:
		"a":
			w_basis = 0.0
			sun = 0.0
		"c":
			w_basis = 0.85 if ist_wi else 0.70
			sun = 0.72 if ist_wi else 0.95
		_:
			w_basis = 0.45 if ist_wi else 0.30
			sun = 0.45 if ist_wi else 0.75
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	for h: int in range(24):
		if w_basis <= 0.001:
			wind_arr[h] = 0.0
		else:
			var v: float = w_basis * (1.0 + 0.14 * sin(float(h + 4) / 24.0 * 6.283))
			wind_arr[h] = RegelnLand.runde_stellen(RegelnLand.clamp64(v, 0.0, 0.98), 3)
	return {
		"m": m,
		"wx": {"wind": wind_arr, "sun": sun, "cold": 1.0},
	}


static func _naechster_knoten(s: Dictionary, x: float, z: float, lvs: Array, ohne_id: String = "") -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	var aktiv: Dictionary = {}
	for l: Dictionary in s.get("lines", []):
		if String(l.get("st", "")) == "ok":
			aktiv[String(l["a"])] = true
			aktiv[String(l["b"])] = true
	var best_passend: String = ""
	var best_passend_d: float = 1e18
	var best_passend_lv: int = int(lvs[0]) if not lvs.is_empty() else 0
	var best_irgend: String = ""
	var best_irgend_d: float = 1e18
	var best_irgend_lv: int = 0

	for id: String in sites:
		if id == ohne_id:
			continue
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var tt: String = String(RegelnDaten.ARTEN[o["k"]]["t"])
		if tt == "r":
			continue
		if not aktiv.is_empty() and not aktiv.has(id) and tt != "g" and tt != "n":
			continue
		var dx: float = float(o["x"]) - x
		var dz: float = float(o["z"]) - z
		var d: float = sqrt(dx * dx + dz * dz)
		var o_lvs: Array = RegelnDaten.ARTEN[o["k"]]["lv"]
		var gem_lv: int = -1
		for lv_v: Variant in lvs:
			var lvi: int = int(lv_v)
			if o_lvs.has(lvi):
				gem_lv = lvi
				break
		if gem_lv >= 0 and d < best_passend_d:
			best_passend_d = d
			best_passend = id
			best_passend_lv = gem_lv
		if not o_lvs.is_empty() and d < best_irgend_d:
			best_irgend_d = d
			best_irgend = id
			best_irgend_lv = int(o_lvs[0])

	if not best_passend.is_empty():
		return {"id": best_passend, "lv": best_passend_lv, "d": best_passend_d, "braucht_uw": false}
	if not best_irgend.is_empty():
		return {"id": best_irgend, "lv": best_irgend_lv, "d": best_irgend_d, "braucht_uw": true}
	return {}


static func _mit_zustand(s_basis: Dictionary, mit: Dictionary) -> Dictionary:
	if mit.is_empty():
		return s_basis
	var kopie: Dictionary = s_basis.duplicate(false)
	var sites_k: Dictionary = (s_basis["sites"] as Dictionary).duplicate(false)
	var lines_k: Array = (s_basis["lines"] as Array).duplicate(false)
	var own_k: Array = (s_basis["own"] as Array).duplicate(false)
	kopie["sites"] = sites_k
	kopie["lines"] = lines_k
	kopie["own"] = own_k

	if mit.has("ort"):
		var oid: String = String(mit["ort"])
		if sites_k.has(oid):
			var o_neu: Dictionary = (sites_k[oid] as Dictionary).duplicate(true)
			o_neu["st"] = "ok"
			o_neu["on"] = 1
			sites_k[oid] = o_neu
			if o_neu.has("f") and not own_k.has(o_neu["f"]):
				own_k.append(o_neu["f"])
			var hat_ok_l: bool = false
			for l: Dictionary in lines_k:
				if String(l.get("st", "")) == "ok" and (String(l["a"]) == oid or String(l["b"]) == oid):
					hat_ok_l = true
					break
			if not hat_ok_l:
				var o_lvs: Array = RegelnDaten.ARTEN[o_neu["k"]]["lv"]
				var hub: Dictionary = _naechster_knoten(kopie, float(o_neu["x"]), float(o_neu["z"]), o_lvs, oid)
				if not hub.is_empty():
					var hid: String = String(hub["id"])
					var d_km: float = maxf(2.0, float(hub["d"]))
					if bool(hub["braucht_uw"]):
						var uw_id: String = "_mit_uw"
						var o_lv0: int = int(o_lvs[0]) if not o_lvs.is_empty() else 0
						var h_lv0: int = int(hub["lv"])
						sites_k[uw_id] = {
							"id": uw_id, "k": "uw", "st": "ok",
							"x": (float(o_neu["x"]) + float(sites_k[hid]["x"])) * 0.5,
							"z": (float(o_neu["z"]) + float(sites_k[hid]["z"])) * 0.5,
							"f": o_neu.get("f", "alt"),
						}
						lines_k.append({"id": -9101, "a": oid, "b": uw_id, "v": o_lv0, "d": d_km * 0.5, "st": "ok"})
						lines_k.append({"id": -9102, "a": uw_id, "b": hid, "v": h_lv0, "d": d_km * 0.5, "st": "ok"})
					else:
						lines_k.append({"id": -9101, "a": oid, "b": hid, "v": int(hub["lv"]), "d": d_km, "st": "ok"})

	if mit.has("bau"):
		var bk: String = String(mit["bau"])
		if RegelnDaten.ARTEN.has(bk):
			var t: Dictionary = RegelnDaten.ARTEN[bk]
			var bx: float = float(mit.get("x", 0.0))
			var bz: float = float(mit.get("z", 0.0))
			if not mit.has("x") and sites_k.has("akw"):
				bx = float(sites_k["akw"]["x"]) + 4.0
				bz = float(sites_k["akw"]["z"]) - 4.0
			var bid: String = "_mit_bau"
			var q_val: float = 0.85
			var b_src: String = String(t.get("src", ""))
			if mit.has("x") and mit.has("z"):
				if b_src == "wind":
					q_val = RegelnLand.wind(bx, bz)
				elif b_src == "solar":
					q_val = RegelnLand.sonne(bx, bz)
			if bk == "netz_m" or bk == "netz_g":
				# Ausbau des Start-Netzanschlusses simulieren
				var ersetzt: bool = false
				for sid: String in sites_k:
					var so: Dictionary = sites_k[sid]
					var sk: String = String(so["k"])
					if sk == "netz" or sk == "netz_m":
						var n_kop: Dictionary = so.duplicate(true)
						n_kop["k"] = bk
						n_kop["st"] = "ok"
						sites_k[sid] = n_kop
						ersetzt = true
						break
				if ersetzt:
					return kopie
			var neu_ort: Dictionary = {
				"id": bid,
				"k": bk,
				"st": "ok",
				"x": bx,
				"z": bz,
				"f": String(own_k[0]) if not own_k.is_empty() else "alt",
				"mw": float(t.get("mw", 0.0)),
				"q": q_val,
				"alter": 0.0,
				"mod": 0,
			}
			sites_k[bid] = neu_ort
			var b_lvs: Array = t.get("lv", [0])
			var hub_b: Dictionary = _naechster_knoten(kopie, bx, bz, b_lvs, bid)
			if not hub_b.is_empty():
				var hid_b: String = String(hub_b["id"])
				var d_b: float = maxf(2.0, float(hub_b["d"]))
				if bool(hub_b["braucht_uw"]):
					var uw_id2: String = "_mit_uw_b"
					var b_lv0: int = int(b_lvs[0]) if not b_lvs.is_empty() else 0
					var h_lv2: int = int(hub_b["lv"])
					sites_k[uw_id2] = {
						"id": uw_id2, "k": "uw", "st": "ok",
						"x": (bx + float(sites_k[hid_b]["x"])) * 0.5,
						"z": (bz + float(sites_k[hid_b]["z"])) * 0.5,
						"f": neu_ort["f"],
					}
					lines_k.append({"id": -9201, "a": bid, "b": uw_id2, "v": b_lv0, "d": d_b * 0.5, "st": "ok"})
					lines_k.append({"id": -9202, "a": uw_id2, "b": hid_b, "v": h_lv2, "d": d_b * 0.5, "st": "ok"})
				else:
					lines_k.append({"id": -9201, "a": bid, "b": hid_b, "v": int(hub_b["lv"]), "d": d_b, "st": "ok"})

	return kopie


# --- 1. strom_jetzt(s, h, netz_id) ---

static func strom_jetzt(s: Dictionary, h: float, netz_id: int = -1) -> Dictionary:
	var s_eff: Dictionary = _teilzustand_mit_schaden(s, netz_id)
	var d: Dictionary = RegelnBilanz._heute_gecached(s_eff) if netz_id < 0 else RegelnNetz.heute(s_eff)
	var sites: Dictionary = s_eff.get("sites", {})
	var gen_d: Dictionary = d.get("gen", {})
	var cust_d: Dictionary = d.get("cust", {})
	var m: int = int(s_eff.get("m", 0))
	var q: int = RegelnDaten.jahreszeit(m)
	var wx: Dictionary = s_eff.get("wx", {})

	var hf: float = fposmod(h, 24.0)
	var h0: int = int(floor(hf)) % 24
	var h1: int = (h0 + 1) % 24
	var frac: float = hf - floor(hf)

	# Quellen nach Art gruppieren
	var q_gruppen: Dictionary = {}
	var gen_sum: float = 0.0
	var r2_j: bool = RegelnR2.ist_r2(s_eff)
	var brenn_fak_j: Dictionary = RegelnRohstoffe.kraftwerk_faktoren(s_eff) if r2_j else {}
	var imp_val: float = _interp_24(d["imp"], hf)
	var exp_val: float = _interp_24(d["exp"], hf)
	var lad_val: float = _interp_24(d["chg"], hf)
	var abg_val: float = _interp_24(d["lost"], hf)
	var load_val: float = _interp_24(d["load"], hf)
	var srv_val: float = _interp_24(d["srv"], hf)
	var fehlt_val: float = maxf(0.0, load_val - srv_val)

	# Pruefen, ob teure Kraftwerke / Import laufen oder Kunden fehlen (fuer Abregel-Grund "leitung" vs "ueberschuss")
	var hat_teure_erz: bool = imp_val > 0.05 or fehlt_val > 0.05
	if not hat_teure_erz:
		for src_t: String in ["gas", "kohle", "braun", "oel", "bio"]:
			if d.has(src_t) and _interp_24(d[src_t], hf) > 0.05:
				hat_teure_erz = true
				break
	var line_fl_arr: Array = d.get("line", [])
	var lines_eff: Array = s_eff.get("lines", [])
	var tr_fl: Dictionary = d.get("tr", {})
	var sp_j: Array = RegelnDaten.spannungen_fuer(s_eff)
	var hit_j: Dictionary = _aktive_hit_ids(s_eff)
	var hat_lt_j: bool = r2_j and RegelnDaten.hat_faehigkeit(s_eff, "leittechnik")
	var hat_vk_j: bool = r2_j and RegelnDaten.hat_faehigkeit(s_eff, "verstaerkung")

	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) != "g":
			continue
		if not gen_d.has(id):
			continue
		var mw_ist: float = _interp_24(gen_d[id], hf)
		var mw_max: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t["mw"])
		if r2_j:
			mw_max *= float(RegelnR2.zustand(s_eff, o)["leistung_fak"])
		var src: String = String(t.get("src", ""))
		var mw_moeg: float = mw_max
		if src == "wind" or src == "solar" or src == "wasser" or src == "bio" or src == "geo" or src == "atom" or src == "gas" or src == "kohle" or src == "braun" or src == "oel":
			var bf_o: float = float(brenn_fak_j.get(id, 1.0)) if r2_j else 1.0
			var p0: float = RegelnDaten.leistung(s_eff, o, h0, m, wx) * bf_o
			var p1: float = RegelnDaten.leistung(s_eff, o, h1, m, wx) * bf_o
			mw_moeg = p0 * (1.0 - frac) + p1 * frac
		elif src == "bat" or src == "psw":
			var soc_arr: Array = d.get("soc", [])
			var h_prev: int = (h0 + 23) % 24
			var soc_vor: float = float(soc_arr[h_prev]) if soc_arr.size() >= 24 else 0.0
			var soc_akt: float = _interp_24(soc_arr, hf) if soc_arr.size() >= 24 else 0.0
			var b_mwh: float = float(t.get("mwh", mw_max * 4.0))
			mw_moeg = minf(mw_max, maxf(soc_vor, soc_akt) * b_mwh)
		mw_moeg = maxf(mw_ist, mw_moeg)

		var abg_ort: float = 0.0
		var abg_grund: String = ""
		if (src == "wind" or src == "solar") and mw_moeg - mw_ist > 0.05:
			abg_ort = mw_moeg - mw_ist
			# Grund ermitteln: Leitung/Trafo voll oder abgeschnitten -> "leitung", sonst "ueberschuss"
			var hat_ok_l_o: bool = false
			var leitung_voll_o: bool = false
			for li_idx: int in range(lines_eff.size()):
				var l_v: Variant = lines_eff[li_idx]
				if not (l_v is Dictionary):
					continue
				var l: Dictionary = l_v
				if String(l.get("a", "")) != id and String(l.get("b", "")) != id:
					continue
				if String(l.get("st", "")) != "ok":
					continue
				hat_ok_l_o = true
				var lid: int = int(l.get("id", -1))
				var lv_i: int = int(l.get("v", 0))
				var sys_n: int = clampi(int(l.get("sys", 1)), 1, 2)
				var cap_l: float = float(sp_j[lv_i]["cap"]) * float(sys_n)
				if hat_lt_j and lv_i >= 1:
					cap_l *= 1.15
				if hat_vk_j and bool(l.get("verstaerkt", 0)):
					cap_l *= 1.15
				if hit_j.has(lid):
					cap_l = (cap_l * 0.5) if sys_n >= 2 else 0.0
				if li_idx < line_fl_arr.size() and line_fl_arr[li_idx] is Array and cap_l > 0.01:
					var fl_arr: Array = line_fl_arr[li_idx]
					if fl_arr.size() >= 24 and absf(float(fl_arr[h0])) >= cap_l * 0.96:
						leitung_voll_o = true
						break
				var nachbar: String = String(l.get("b", "")) if String(l.get("a", "")) == id else String(l.get("a", ""))
				if tr_fl.has(nachbar) and sites.has(nachbar):
					var tr_cap: float = float(RegelnDaten.ARTEN[sites[nachbar]["k"]].get("tr", 0.0))
					var tr_arr: Array = tr_fl[nachbar]
					if tr_cap > 0.01 and tr_arr.size() >= 24 and absf(float(tr_arr[h0])) >= tr_cap * 0.96:
						leitung_voll_o = true
						break
			if (not hat_ok_l_o) or leitung_voll_o or hat_teure_erz:
				abg_grund = "leitung"
			else:
				abg_grund = "ueberschuss"

		if not q_gruppen.has(src):
			q_gruppen[src] = {"mw": 0.0, "moeglich": 0.0, "hoechst": 0.0, "abgeregelt": 0.0, "abregeln_grund": "", "orte": []}
		q_gruppen[src]["mw"] = float(q_gruppen[src]["mw"]) + mw_ist
		q_gruppen[src]["moeglich"] = float(q_gruppen[src]["moeglich"]) + mw_moeg
		q_gruppen[src]["hoechst"] = float(q_gruppen[src]["hoechst"]) + mw_max
		q_gruppen[src]["abgeregelt"] = float(q_gruppen[src]["abgeregelt"]) + abg_ort
		if not abg_grund.is_empty() and (String(q_gruppen[src]["abregeln_grund"]).is_empty() or abg_grund == "leitung"):
			q_gruppen[src]["abregeln_grund"] = abg_grund
		(q_gruppen[src]["orte"] as Array).append({
			"id": id,
			"mw": RegelnLand.runde_stellen(mw_ist, 3),
			"moeglich": RegelnLand.runde_stellen(mw_moeg, 2),
			"hoechst": RegelnLand.runde_stellen(mw_max, 2),
			"abgeregelt": RegelnLand.runde_stellen(abg_ort, 2),
			"abregeln_grund": abg_grund,
		})
		gen_sum += mw_ist

	# Netzanschluss-Orte fuer Import / Export sammeln
	var imp_orte: Array[Dictionary] = []
	var exp_orte: Array[Dictionary] = []
	var flaute: bool = bool(wx.get("calm", 0))
	var erster_n: bool = true
	var vt_sum: float = 0.0
	if RegelnR2.ist_r2(s_eff):
		for vt: Dictionary in RegelnHandel.aktive_importvertraege(s_eff):
			vt_sum += float(vt["mw"])
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) != "n" or (String(o.get("st", "")) != "ok" and String(o.get("st", "")) != "umbau") or not gen_d.has(id):
			continue
		var netto_n: float = _interp_24(gen_d[id], hf)
		var kap: Dictionary = RegelnHandel.kapazitaet_knoten(s_eff, o, flaute, erster_n) if RegelnR2.ist_r2(s_eff) else {"import": float(t["mw"]), "export": float(t["mw"])}
		var imp_max_n: float = float(kap["import"]) + (vt_sum if erster_n else 0.0)
		var exp_max_n: float = float(kap["export"])
		erster_n = false
		if netto_n > 0.0001:
			imp_orte.append({"id": id, "mw": RegelnLand.runde_stellen(netto_n, 3), "hoechst": RegelnLand.runde_stellen(imp_max_n, 2)})
		elif netto_n < -0.0001:
			exp_orte.append({"id": id, "mw": RegelnLand.runde_stellen(-netto_n, 3), "hoechst": RegelnLand.runde_stellen(exp_max_n, 2)})

	var quellen: Array[Dictionary] = []
	for art_k: String in QUELLEN_REIHENFOLGE:
		if q_gruppen.has(art_k):
			var g_d: Dictionary = q_gruppen[art_k]
			var mw_g: float = float(g_d["mw"])
			if mw_g > 0.0001 or not (g_d["orte"] as Array).is_empty():
				quellen.append({
					"art": art_k,
					"mw": mw_g,
					"moeglich": RegelnLand.runde_stellen(float(g_d.get("moeglich", mw_g)), 2),
					"hoechst": RegelnLand.runde_stellen(float(g_d.get("hoechst", mw_g)), 2),
					"abgeregelt": RegelnLand.runde_stellen(float(g_d.get("abgeregelt", 0.0)), 2),
					"abregeln_grund": String(g_d.get("abregeln_grund", "")),
					"orte": g_d["orte"],
				})
	if imp_val > 0.0001 or not imp_orte.is_empty():
		quellen.append({
			"art": "import",
			"mw": imp_val,
			"orte": imp_orte,
		})

	# Abnehmer gruppieren: staedte (Wohnen), industrie (Gewerbe + Industrie), speicher (Laden), export
	var st_mw: float = 0.0
	var st_orte: Array[Dictionary] = []
	var ind_mw: float = 0.0
	var ind_orte: Array[Dictionary] = []
	for cid: String in cust_d:
		if not sites.has(cid):
			continue
		var co: Dictionary = sites[cid]
		var ct: Dictionary = RegelnDaten.ARTEN[co["k"]]
		var l_c: float = _interp_24(cust_d[cid]["l"], hf)
		var eintrag: Dictionary = {"id": cid, "mw": RegelnLand.runde_stellen(l_c, 3)}
		if String(ct.get("g", "")) == "Wohnen":
			st_mw += l_c
			st_orte.append(eintrag)
		else:
			ind_mw += l_c
			ind_orte.append(eintrag)

	# Speicher-Laden auf aktive Speicher verteilen
	var sp_orte: Array[Dictionary] = []
	var sp_cap_sum: float = 0.0
	var sp_liste: Array[Dictionary] = []
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var src: String = String(t.get("src", ""))
		if src == "bat" or src == "psw":
			sp_cap_sum += float(t["mw"])
			sp_liste.append({"id": id, "mw": float(t["mw"])})
	if lad_val > 0.0001 and sp_cap_sum > 0.0:
		for sp_e: Dictionary in sp_liste:
			var anteil: float = lad_val * (float(sp_e["mw"]) / sp_cap_sum)
			sp_orte.append({"id": String(sp_e["id"]), "mw": RegelnLand.runde_stellen(anteil, 3)})

	var abnehmer: Array[Dictionary] = []
	if st_mw > 0.0001 or not st_orte.is_empty():
		abnehmer.append({"gruppe": "staedte", "mw": st_mw, "orte": st_orte})
	if ind_mw > 0.0001 or not ind_orte.is_empty():
		abnehmer.append({"gruppe": "industrie", "mw": ind_mw, "orte": ind_orte})
	if lad_val > 0.0001:
		abnehmer.append({"gruppe": "speicher", "mw": lad_val, "orte": sp_orte})
	if exp_val > 0.0001:
		abnehmer.append({"gruppe": "export", "mw": exp_val, "orte": exp_orte})

	# Numerische Exaktheit garantieren: Summe(quellen) + fehlt + kommt_nicht_an == Summe(abnehmer)
	var sum_q: float = gen_sum + imp_val
	var sum_a: float = st_mw + ind_mw + lad_val + exp_val
	var fehlt_ges: float = maxf(0.0, sum_a - sum_q)
	var kommt_nicht_an_val: float = 0.0
	if fehlt_ges > 0.001 and _hat_leitungsschaden(s_eff):
		var s_heil: Dictionary = _heiler_zustand(s_eff)
		var d_heil: Dictionary = RegelnNetz.heute(s_heil)
		var load_h: float = _interp_24(d_heil["load"], hf)
		var srv_h: float = _interp_24(d_heil["srv"], hf)
		var fehlt_heil: float = maxf(0.0, load_h - srv_h)
		var hit_ids_j: Dictionary = _aktive_hit_ids(s_eff)
		var err_k_heil: Dictionary = _erreichbare_orte(s_heil, {}, true)
		var err_k_ist: Dictionary = _erreichbare_orte(s_eff, hit_ids_j, true)
		var abg_mw: float = 0.0
		for cid: String in cust_d:
			if err_k_heil.has(cid) and not err_k_ist.has(cid):
				abg_mw += _interp_24(cust_d[cid]["l"], hf)
		kommt_nicht_an_val = clampf(maxf(fehlt_ges - fehlt_heil, abg_mw), 0.0, fehlt_ges)
		fehlt_val = maxf(0.0, fehlt_ges - kommt_nicht_an_val)
	else:
		fehlt_val = fehlt_ges

	var pi0: float = RegelnNetz._import_preis(s_eff, h0, q, wx, m)
	var pi1: float = RegelnNetz._import_preis(s_eff, h1, q, wx, m)
	var pe0: float = RegelnNetz._export_preis(s_eff, h0, q, wx, m)
	var pe1: float = RegelnNetz._export_preis(s_eff, h1, q, wx, m)

	# Moegliche Gesamtleistung in dieser Stunde (alle angeschlossenen Quellen + Import)
	var moeg0: float = 0.0
	var moeg1: float = 0.0
	var off_arr: Array = d.get("off", [])
	if h0 < off_arr.size() and off_arr[h0] is Array:
		for oe: Variant in off_arr[h0]:
			if oe is Dictionary:
				moeg0 += float((oe as Dictionary).get("c", 0.0))
	if h1 < off_arr.size() and off_arr[h1] is Array:
		for oe: Variant in off_arr[h1]:
			if oe is Dictionary:
				moeg1 += float((oe as Dictionary).get("c", 0.0))
	var moeglich_val: float = maxf(sum_q, moeg0 * (1.0 - frac) + moeg1 * frac)

	return {
		"quellen": quellen,
		"abnehmer": abnehmer,
		"import": RegelnLand.runde_stellen(imp_val, 3),
		"export": RegelnLand.runde_stellen(exp_val, 3),
		"laden": RegelnLand.runde_stellen(lad_val, 3),
		"fehlt": RegelnLand.runde_stellen(fehlt_val, 3),
		"kommt_nicht_an": RegelnLand.runde_stellen(kommt_nicht_an_val, 3),
		"abgeregelt": RegelnLand.runde_stellen(abg_val, 3),
		"moeglich": RegelnLand.runde_stellen(moeglich_val, 2),
		"preis_import": RegelnLand.runde_stellen(pi0 * (1.0 - frac) + pi1 * frac, 1),
		"preis_export": RegelnLand.runde_stellen(pe0 * (1.0 - frac) + pe1 * frac, 1),
	}


# --- 2. typtage(s, mit, netz_id) ---

static func _hat_speicher(s: Dictionary) -> bool:
	for id: String in s.get("sites", {}):
		var o: Dictionary = s["sites"][id]
		if String(o.get("st", "")) != "ok":
			continue
		var src: String = String(RegelnDaten.ARTEN[o["k"]].get("src", ""))
		if src == "bat" or src == "psw":
			return true
	return false


static func _interpoliere_luecken_24(arr: Array[float], stunden: Array) -> void:
	for i: int in range(stunden.size() - 1):
		var a: int = int(stunden[i])
		var b: int = int(stunden[i + 1])
		if b - a <= 1:
			continue
		var va: float = arr[a]
		var vb: float = arr[b]
		for h: int in range(a + 1, b):
			var frac: float = float(h - a) / float(b - a)
			arr[h] = RegelnLand.runde_stellen(va + (vb - va) * frac, 3)


static func _baue_typtag_ergebnis(d: Dictionary, schnell: bool = false) -> Dictionary:
	var last_arr: Array[float] = []
	var imp_arr: Array[float] = []
	var exp_arr: Array[float] = []
	var lad_arr: Array[float] = []
	var abg_arr: Array[float] = []
	var fehlt_arr: Array[float] = []
	last_arr.resize(24)
	imp_arr.resize(24)
	exp_arr.resize(24)
	lad_arr.resize(24)
	abg_arr.resize(24)
	fehlt_arr.resize(24)

	var h_liste: Array = SCHNELL_STUNDEN if schnell else range(24)
	for h_v: Variant in h_liste:
		var h: int = int(h_v)
		var l_h: float = float((d["load"] as Array)[h])
		var s_h: float = float((d["srv"] as Array)[h])
		var i_h: float = float((d["imp"] as Array)[h])
		var e_h: float = float((d["exp"] as Array)[h])
		var c_h: float = float((d["chg"] as Array)[h])
		var a_h: float = float((d["lost"] as Array)[h])
		var f_h: float = maxf(0.0, l_h - s_h)
		last_arr[h] = RegelnLand.runde_stellen(l_h, 3)
		imp_arr[h] = RegelnLand.runde_stellen(i_h, 3)
		exp_arr[h] = RegelnLand.runde_stellen(e_h, 3)
		lad_arr[h] = RegelnLand.runde_stellen(c_h, 3)
		abg_arr[h] = RegelnLand.runde_stellen(a_h, 3)
		fehlt_arr[h] = RegelnLand.runde_stellen(f_h, 3)
	if schnell:
		_interpoliere_luecken_24(last_arr, SCHNELL_STUNDEN)
		_interpoliere_luecken_24(imp_arr, SCHNELL_STUNDEN)
		_interpoliere_luecken_24(exp_arr, SCHNELL_STUNDEN)
		_interpoliere_luecken_24(lad_arr, SCHNELL_STUNDEN)
		_interpoliere_luecken_24(abg_arr, SCHNELL_STUNDEN)
		_interpoliere_luecken_24(fehlt_arr, SCHNELL_STUNDEN)

	var hat_fehlt: bool = false
	var hat_import: bool = false
	for h: int in range(24):
		if fehlt_arr[h] > 0.05:
			hat_fehlt = true
		if imp_arr[h] > 0.05:
			hat_import = true

	var quellen: Dictionary = {}
	for qk: String in QUELLEN_REIHENFOLGE:
		if not d.has(qk):
			continue
		var raw: Array = d[qk]
		var aktiv: bool = false
		for h_v: Variant in h_liste:
			if float(raw[int(h_v)]) > 0.005:
				aktiv = true
				break
		if aktiv:
			var arr: Array[float] = []
			arr.resize(24)
			for h_v: Variant in h_liste:
				var h: int = int(h_v)
				arr[h] = RegelnLand.runde_stellen(float(raw[h]), 3)
			if schnell:
				_interpoliere_luecken_24(arr, SCHNELL_STUNDEN)
			quellen[qk] = arr

	var status: String = "fehlt" if hat_fehlt else ("import" if hat_import else "genug")
	return {
		"status": status,
		"last": last_arr,
		"quellen": quellen,
		"import": imp_arr,
		"export": exp_arr,
		"laden": lad_arr,
		"abgeregelt": abg_arr,
		"fehlt": fehlt_arr,
	}


static func _cache_signatur(s: Dictionary, mit: Dictionary, netz_id: int) -> String:
	var basis: String = RegelnBilanz._zustand_signatur(s)
	return "%s|n%d|mit%s" % [basis, netz_id, str(mit)]


static func typtage(s: Dictionary, mit: Dictionary = {}, netz_id: int = -1) -> Dictionary:
	var haupt: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var s_heil: Dictionary = _heiler_zustand(s)
	var sig: String = _cache_signatur(s_heil, mit, netz_id) if haupt else ""
	if haupt and sig == _cache_typ_sig and not _cache_typ_erg.is_empty():
		return _cache_typ_erg

	var s_eff: Dictionary = _mit_zustand(_teilzustand_fuer_netz(s_heil, netz_id), mit)
	var schnell: bool = (s_eff.get("sites", {}) as Dictionary).size() > 30 and not _hat_speicher(s_eff)
	var erg: Dictionary = {}
	var brenn_norm: Dictionary = RegelnRohstoffe.reserve_faktoren(s_eff) if RegelnR2.ist_r2(s_eff) else {}
	var opt_tag: Dictionary = {"soc": 0.45, "hours": SCHNELL_STUNDEN, "brenn_fak": brenn_norm} if schnell else {"soc": 0.45, "brenn_fak": brenn_norm}
	for schluessel: String in TYPTAGE_SCHLUESSEL:
		var tw: Dictionary = _typtag_wetter(schluessel)
		var d: Dictionary = RegelnNetz.rechne_tag(s_eff, int(tw["m"]), tw["wx"], opt_tag)
		if haupt and schluessel == "wia":
			_cache_wia_sig = sig
			_cache_wia_d = d
		erg[schluessel] = _baue_typtag_ergebnis(d, schnell)

	if haupt:
		_cache_typ_sig = sig
		_cache_typ_erg = erg
	return erg


# --- 3. reserve(s, mit, netz_id) ---
# Beruecksichtigt dauerhafte Netzengpaesse (was nicht bei den Kunden ankommt, zaehlt nicht),
# rechnet aber so, als waeren umgestuerzte Leitungen bereits repariert (Schaden steht in schaden(s)).
# Speicher zaehlen nur soweit, wie sie ueber den Winterabend (5 Spitzenstunden) wirklich halten.

static func _berechne_reserve_kern(s_eff: Dictionary, fak_map: Dictionary, d_wia_cache: Dictionary = {}) -> Dictionary:
	var tw_wia: Dictionary = _typtag_wetter("wia")
	var m_wi: int = int(tw_wia["m"])
	var wx_wi: Dictionary = tw_wia["wx"]
	var d_wia: Dictionary
	if not d_wia_cache.is_empty():
		d_wia = d_wia_cache
	else:
		var schnell_r: bool = (s_eff.get("sites", {}) as Dictionary).size() > 30 and not _hat_speicher(s_eff)
		var opt_r: Dictionary = {"soc": 0.45, "hours": SCHNELL_STUNDEN, "brenn_fak": fak_map} if schnell_r else {"soc": 0.45, "brenn_fak": fak_map}
		d_wia = RegelnNetz.rechne_tag(s_eff, m_wi, wx_wi, opt_r)

	var verbrauch_max: float = 0.0
	var spitzen_h: int = 19
	var max_fehlt: float = 0.0
	for h: int in range(24):
		var lv: float = float((d_wia["load"] as Array)[h])
		var sv: float = float((d_wia["srv"] as Array)[h])
		if lv > verbrauch_max:
			verbrauch_max = lv
			spitzen_h = h
		var fh: float = maxf(0.0, lv - sv)
		if fh > max_fehlt:
			max_fehlt = fh

	var na: Dictionary = RegelnHandel.netzanschluss(s_eff)
	var import_max: float = float(na["import_max"])
	var export_max: float = float(na["export_max"])

	# Angeschlossene sichere Erzeuger + Speicher (ueber 5 Abendstunden haltbar) + Import sammeln
	var hat_ok_leitung: Dictionary = {}
	for l: Dictionary in s_eff.get("lines", []):
		if String(l.get("st", "")) == "ok":
			hat_ok_leitung[String(l["a"])] = true
			hat_ok_leitung[String(l["b"])] = true

	var sites: Dictionary = s_eff.get("sites", {})
	var gen_eigen: Array = []
	var raw_eigen: float = 0.0
	var gen_imp: Array = []
	var cs: Array = []
	var r2: bool = RegelnR2.ist_r2(s_eff)
	var erster_n: bool = true
	var vt_sum: float = 0.0
	if r2:
		for vt: Dictionary in RegelnHandel.aktive_importvertraege(s_eff):
			vt_sum += float(vt["mw"])

	for id: String in sites:
		var o: Dictionary = sites[id]
		var ost_r: String = String(o.get("st", ""))
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var tt: String = String(t["t"])
		if ost_r != "ok" and not (tt == "n" and ost_r == "umbau"):
			continue
		if tt == "c" and bool(o.get("on", 0)):
			cs.append(o)
		elif tt == "g" and hat_ok_leitung.has(id):
			var src: String = String(t.get("src", ""))
			if src == "wind" or src == "solar":
				continue
			var cap_mw: float = 0.0
			if src == "bat" or src == "psw":
				# Speicher zaehlen nur mit, was sie ueber den 5-stuendigen Winterabend wirklich halten
				var b_mw: float = float(t["mw"])
				var b_mwh: float = float(t.get("mwh", b_mw * 4.0))
				var haltbar_mw: float = minf(b_mw, (b_mwh * 0.55) / 5.0)
				cap_mw = haltbar_mw
			else:
				cap_mw = RegelnDaten.leistung(s_eff, o, spitzen_h, m_wi, wx_wi) * float(fak_map.get(id, 1.0))
			if cap_mw > 0.001:
				gen_eigen.append({"o": o, "c": cap_mw, "w": 10.0})
				raw_eigen += cap_mw
		elif tt == "n" and hat_ok_leitung.has(id):
			var kap_n: Dictionary = RegelnHandel.kapazitaet_knoten(s_eff, o, false, erster_n) if r2 else {"import": float(t["mw"]), "export": float(t["mw"])}
			var ic: float = float(kap_n["import"]) + (vt_sum if erster_n else 0.0)
			erster_n = false
			if ic > 0.001:
				gen_imp.append({"o": o, "c": ic, "w": 20.0})

	var eigen_eff: float = raw_eigen
	var mit_imp_eff: float = raw_eigen + import_max
	var imp_ankommend: float = import_max

	if not cs.is_empty():
		# Netzengpaesse per Flussrechnung pruefen: Was nicht bei den Kunden ankommt, zaehlt nicht.
		var skal: float = maxf(4.0, (raw_eigen + import_max + 20.0) / maxf(0.5, verbrauch_max))
		var dem_probe: Array = []
		var hat_sg: bool = r2 and RegelnDaten.hat_faehigkeit(s_eff, "smartgrid")
		var sg_fak: float = 0.94 if (hat_sg and spitzen_h >= 17 and spitzen_h <= 21) else 1.0
		for co: Dictionary in cs:
			var lc: float = RegelnDaten.bedarf(s_eff, co, m_wi, spitzen_h, 1.0) * sg_fak
			dem_probe.append({"o": co, "c": maxf(0.5, lc * skal), "v": 1500.0})

		var fl_eigen: Dictionary = RegelnNetz.loese(s_eff, gen_eigen, dem_probe)
		eigen_eff = 0.0
		for dv: float in fl_eigen["d"]:
			eigen_eff += dv

		var gen_alle: Array = []
		gen_alle.append_array(gen_eigen)
		gen_alle.append_array(gen_imp)
		var fl_ges: Dictionary = RegelnNetz.loese(s_eff, gen_alle, dem_probe)
		mit_imp_eff = 0.0
		for dv2: float in fl_ges["d"]:
			mit_imp_eff += dv2
		imp_ankommend = maxf(0.0, mit_imp_eff - eigen_eff)

	var res_val: float = -max_fehlt if max_fehlt > 0.02 else (mit_imp_eff - verbrauch_max)
	return {
		"eigen": RegelnLand.runde_stellen(eigen_eff, 2),
		"import_max": RegelnLand.runde_stellen(import_max, 2),
		"import_ankommend": RegelnLand.runde_stellen(imp_ankommend, 2),
		"export_max": RegelnLand.runde_stellen(export_max, 2),
		"verbrauch_max": RegelnLand.runde_stellen(verbrauch_max, 2),
		"reserve": RegelnLand.runde_stellen(res_val, 2),
		"_d_wia": d_wia,
	}


static func reserve(s: Dictionary, mit: Dictionary = {}, netz_id: int = -1) -> Dictionary:
	var haupt: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var s_heil: Dictionary = _heiler_zustand(s)
	var sig: String = _cache_signatur(s_heil, mit, netz_id) if haupt else ""
	if haupt and sig == _cache_res_sig and not _cache_res_erg.is_empty():
		return _cache_res_erg

	var s_eff: Dictionary = _mit_zustand(_teilzustand_fuer_netz(s_heil, netz_id), mit)
	var res_fak_map: Dictionary = RegelnRohstoffe.reserve_faktoren(s_eff) if RegelnR2.ist_r2(s_eff) else {}
	var d_cache: Dictionary = _cache_wia_d if (haupt and sig == _cache_wia_sig and not _cache_wia_d.is_empty()) else {}
	var kern: Dictionary = _berechne_reserve_kern(s_eff, res_fak_map, d_cache)
	if haupt and d_cache.is_empty():
		_cache_wia_sig = sig
		_cache_wia_d = kern["_d_wia"]
	kern.erase("_d_wia")
	if haupt:
		_cache_res_sig = sig
		_cache_res_erg = kern
	return kern


# --- 4. anschlussvorschau(s, ort_id, netz_id) ---

static func _tages_import_schnitt(tt: Dictionary) -> float:
	var sum_imp: float = 0.0
	for k: String in TYPTAGE_SCHLUESSEL:
		if not tt.has(k):
			continue
		var gew: float = float(TYPTAGE_GEWICHTE[k])
		var tag_imp: float = 0.0
		for v: float in tt[k]["import"]:
			tag_imp += v
		sum_imp += tag_imp * gew
	return sum_imp


static func _schaetze_anschlusskosten(s: Dictionary, ort_id: String) -> float:
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return 0.0
	var o: Dictionary = sites[ort_id]
	var lvs: Array = RegelnDaten.ARTEN[o["k"]]["lv"]
	var hub: Dictionary = _naechster_knoten(s, float(o["x"]), float(o["z"]), lvs, ort_id)
	if hub.is_empty():
		return 0.0
	var hid: String = String(hub["id"])
	var lv_use: int = int(hub["lv"])
	if not bool(hub["braucht_uw"]):
		var plan: Dictionary = RegelnBauen.plane_leitung(s, hid, ort_id, lv_use)
		if float(plan.get("c", 0.0)) > 0.0:
			return float(plan["c"])
	var d_km: float = float(hub["d"])
	var lv_c: float = float(RegelnDaten.spannungen_fuer(s)[lv_use]["c"])
	var bau_fak: float = RegelnR2.baukosten_faktor(s) if RegelnR2.ist_r2(s) else 1.0
	var k_est: float = d_km * lv_c * bau_fak
	if bool(hub["braucht_uw"]):
		k_est += float(RegelnDaten.ARTEN["uw"]["c"]) * bau_fak
	return float(RegelnLand.js_round(k_est / 10.0) * 10)


static func anschlussvorschau(s: Dictionary, ort_id: String, netz_id: int = -1) -> Dictionary:
	var s_vor: Dictionary = _teilzustand_fuer_netz(s, netz_id)
	var mit: Dictionary = {"ort": ort_id}
	var s_nach: Dictionary = _mit_zustand(s_vor, mit)

	var res_vor: Dictionary = reserve(s_vor)
	var res_nach: Dictionary = reserve(s, mit, netz_id)

	var tt_vor: Dictionary = typtage(s, {}, netz_id)
	var tt_nach: Dictionary = typtage(s, mit, netz_id)

	var imp_vor: float = _tages_import_schnitt(tt_vor)
	var imp_nach: float = _tages_import_schnitt(tt_nach)

	var ohne_strom: Array[int] = []
	var wia_fehlt: Array = tt_nach["wia"]["fehlt"]
	for h: int in range(24):
		if float(wia_fehlt[h]) > 0.05:
			ohne_strom.append(h)

	var mix_vor: Dictionary = RegelnFinanzlage.erwartet_mix(s_vor) if RegelnR2.ist_r2(s_vor) else RegelnNetz.heute(s_vor)
	var mix_nach: Dictionary = RegelnFinanzlage.erwartet_mix(s_nach) if RegelnR2.ist_r2(s_nach) else RegelnNetz.heute(s_nach)
	var erg_vor: float = RegelnNetz.ergebnis(s_vor, mix_vor)
	var erg_nach: float = RegelnNetz.ergebnis(s_nach, mix_nach)

	return {
		"reserve": [float(res_vor["reserve"]), float(res_nach["reserve"])],
		"import_mwh": [RegelnLand.runde_stellen(imp_vor, 1), RegelnLand.runde_stellen(imp_nach, 1)],
		"ohne_strom": ohne_strom,
		"ergebnis": [RegelnLand.runde_stellen(erg_vor, 1), RegelnLand.runde_stellen(erg_nach, 1)],
		"kosten": _schaetze_anschlusskosten(s_vor, ort_id),
	}


# --- 5. aussenhandel(s, netz_id) ---

static func aussenhandel(s: Dictionary, netz_id: int = -1) -> Array[Dictionary]:
	var s_eff: Dictionary = _teilzustand_fuer_netz(s, netz_id)
	var hat_netz: bool = float(RegelnHandel.netzanschluss(s_eff)["import_max"]) > 0.0 or float(RegelnHandel.netzanschluss(s_eff)["export_max"]) > 0.0
	var jahre: Dictionary = {}
	var hist: Array = s.get("hist", [])

	for h_e: Variant in hist:
		if not (h_e is Dictionary):
			continue
		var hd: Dictionary = h_e
		var jahr: int = 1 + int(hd.get("m", 0)) / 12
		if not jahre.has(jahr):
			jahre[jahr] = {"jahr": jahr, "import_mwh": 0.0, "export_mwh": 0.0, "kosten": 0.0, "erloes": 0.0}
		if not hat_netz and netz_id >= 0:
			continue
		var j_e: Dictionary = jahre[jahr]
		var aus: Dictionary = hd.get("ausgaben", {})
		var ein: Dictionary = hd.get("einnahmen", {})
		j_e["import_mwh"] = float(j_e["import_mwh"]) + float(hd.get("imp_mwh", 0.0))
		j_e["export_mwh"] = float(j_e["export_mwh"]) + float(hd.get("exp_mwh", 0.0))
		j_e["kosten"] = float(j_e["kosten"]) + float(aus.get("import", aus.get("zukauf", 0.0)))
		j_e["erloes"] = float(j_e["erloes"]) + float(ein.get("export", 0.0))

	if jahre.is_empty():
		var akt_j: int = 1 + int(s.get("m", 0)) / 12
		jahre[akt_j] = {"jahr": akt_j, "import_mwh": 0.0, "export_mwh": 0.0, "kosten": 0.0, "erloes": 0.0}

	var keys: Array = jahre.keys()
	keys.sort()
	var erg: Array[Dictionary] = []
	for jk: Variant in keys:
		var je: Dictionary = jahre[jk]
		erg.append({
			"jahr": int(je["jahr"]),
			"import_mwh": RegelnLand.runde_stellen(float(je["import_mwh"]), 1),
			"export_mwh": RegelnLand.runde_stellen(float(je["export_mwh"]), 1),
			"kosten": RegelnLand.runde_stellen(float(je["kosten"]), 1),
			"erloes": RegelnLand.runde_stellen(float(je["erloes"]), 1),
		})
	return erg


# --- 6. ortsdaten(s, ort_id, h) ---

static func _groesse_fuer_ort(o: Dictionary, t: Dictionary) -> Dictionary:
	var tt: String = String(t["t"])
	var mw: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t.get("mw", 0.0))
	if tt == "c":
		var g: String = String(t.get("g", ""))
		if g == "Wohnen":
			return {"groesse": maxi(80, int(round(mw * 370.0))), "groesse_art": "einwohner"}
		if g == "Industrie":
			return {"groesse": maxi(12, int(round(mw * 18.0))), "groesse_art": "beschaeftigte"}
		return {"groesse": maxi(10, int(round(mw * 32.0))), "groesse_art": "beschaeftigte"}
	if tt == "g":
		return {"groesse": maxi(3, int(round(mw * 2.2 + 4.0))), "groesse_art": "beschaeftigte"}
	return {"groesse": maxi(2, int(round(mw * 0.5 + 3.0))), "groesse_art": "beschaeftigte"}


static func ortsdaten(s: Dictionary, ort_id: String, h: float = 12.0) -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return {}
	var o: Dictionary = sites[ort_id]
	var k: String = String(o["k"])
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var tt: String = String(t["t"])
	var r2: bool = RegelnR2.ist_r2(s)
	var d: Dictionary = RegelnBilanz._heute_gecached(s)
	var m: int = int(s.get("m", 0))
	var wx: Dictionary = s.get("wx", {})
	var kaelte: float = float(wx.get("cold", 1.0))

	var gr: Dictionary = _groesse_fuer_ort(o, t)
	var kurve: Array[float] = []
	kurve.resize(24)
	kurve.fill(0.0)

	if tt == "c":
		var cust: Dictionary = d.get("cust", {})
		if cust.has(ort_id):
			var la: Array = cust[ort_id]["l"]
			for hi: int in range(24):
				kurve[hi] = RegelnLand.runde_stellen(float(la[hi]), 3)
		else:
			var hat_sg: bool = r2 and RegelnDaten.hat_faehigkeit(s, "smartgrid")
			for hi: int in range(24):
				var sg_f: float = 0.94 if (hat_sg and hi >= 17 and hi <= 21) else 1.0
				kurve[hi] = RegelnLand.runde_stellen(RegelnDaten.bedarf(s, o, m, hi, kaelte) * sg_f, 3)
	elif tt == "g":
		var gen: Dictionary = d.get("gen", {})
		if gen.has(ort_id):
			var ga: Array = gen[ort_id]
			for hi: int in range(24):
				kurve[hi] = RegelnLand.runde_stellen(float(ga[hi]), 3)
	elif tt == "n":
		var gen_n: Dictionary = d.get("gen", {})
		if gen_n.has(ort_id):
			var na: Array = gen_n[ort_id]
			for hi: int in range(24):
				kurve[hi] = RegelnLand.runde_stellen(absf(float(na[hi])), 3)
	elif t.has("tr") and (d.get("tr", {}) as Dictionary).has(ort_id):
		var ta: Array = d["tr"][ort_id]
		for hi: int in range(24):
			kurve[hi] = RegelnLand.runde_stellen(float(ta[hi]), 3)

	var spitze: float = 0.0
	var spitze_stunde: int = 0
	var sum_tag: float = 0.0
	for hi: int in range(24):
		var v: float = kurve[hi]
		sum_tag += v
		if v > spitze:
			spitze = v
			spitze_stunde = hi
	var jetzt: float = _interp_24(kurve, h)
	var mwh_monat: float = sum_tag * 30.0

	var erg: Dictionary = {
		"groesse": int(gr["groesse"]),
		"groesse_art": String(gr["groesse_art"]),
		"kurve": kurve,
		"jetzt": RegelnLand.runde_stellen(jetzt, 3),
		"spitze": RegelnLand.runde_stellen(spitze, 3),
		"spitze_stunde": spitze_stunde,
		"mwh_monat": RegelnLand.runde_stellen(mwh_monat, 1),
	}

	if tt == "c":
		var basis_pr: float = float(o["pr"]) if (o.has("pr") and float(o["pr"]) != 0.0) else float(t["pr"])
		var gv: Dictionary = RegelnIdeen.vertrag_fuer_kunde(s, ort_id) if r2 else {}
		var zuf_f: float = RegelnRohstoffe.dorf_zufriedenheit_faktor(s, o) if r2 else 1.0
		var preis_eff: float = basis_pr * (RegelnR2.kundenpreis_faktor(s) if r2 else 1.0) * (1.0 + float(gv.get("bonus", 0.0))) * zuf_f
		var zahlt: float = mwh_monat * preis_eff / 1000.0
		erg["preis"] = RegelnLand.runde_stellen(preis_eff, 1)
		erg["zahlt"] = RegelnLand.runde_stellen(zahlt, 1)
	elif tt == "g":
		var mw_nenn: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t["mw"])
		var z: Dictionary = RegelnR2.zustand(s, o)
		var hoechst: float = mw_nenn * (float(z["leistung_fak"]) if r2 else 1.0)
		var brenn_mwh: float = RegelnDaten.brennstoff_kosten_je_mwh(s, o)
		var co2_mwh: float = RegelnR2.co2_kosten_je_mwh(s, o) if r2 else 0.0
		var up_fak: float = RegelnR2.unterhalt_faktor(s) if r2 else 1.0
		var kw_up_fak: float = float(RegelnR2.schwierigkeit_daten(s).get("kw_up_fak", 1.0)) if r2 else 1.0
		var off_fak: float = 2.0 if (r2 and String(t.get("modell", "")) == "off" and int(t.get("stufe", 1)) == 1) else 1.0
		var up_monat: float = float(t.get("up", 0.0)) * kw_up_fak * off_fak * up_fak * float(z["unterhalt_fak"])
		var betrieb_mwh: float = (up_monat * 1000.0) / mwh_monat if mwh_monat > 0.5 else 0.0
		var sum_mwh: float = brenn_mwh + co2_mwh + betrieb_mwh
		erg["hoechst"] = RegelnLand.runde_stellen(hoechst, 2)
		erg["kosten_mwh"] = {
			"brennstoff": RegelnLand.runde_stellen(brenn_mwh, 1),
			"co2": RegelnLand.runde_stellen(co2_mwh, 1),
			"betrieb": RegelnLand.runde_stellen(betrieb_mwh, 1),
			"summe": RegelnLand.runde_stellen(sum_mwh, 1),
		}

	return erg


# --- 7. Gruppen (Runde 6 Abschnitt 6) ---

static func setze_gruppen(s: Dictionary, liste: Array) -> Array:
	var sauber: Array = []
	var gesehen: Dictionary = {}
	var idx: int = 0
	for eintrag_v: Variant in liste:
		if not (eintrag_v is Dictionary):
			continue
		var e: Dictionary = eintrag_v
		idx += 1
		var gid: String = String(e.get("id", "grp_%d" % idx)).strip_edges()
		if gid.is_empty():
			gid = "grp_%d" % idx
		if gesehen.has(gid):
			continue
		gesehen[gid] = true
		var gname: String = String(e.get("name", gid)).strip_edges()
		if gname.is_empty():
			gname = gid
		var orte_sauber: Array[String] = []
		var ort_gesehen: Dictionary = {}
		var roh_orte: Variant = e.get("orte", [])
		if roh_orte is Array:
			for oid_v: Variant in roh_orte:
				var oid: String = String(oid_v)
				if not oid.is_empty() and not ort_gesehen.has(oid):
					ort_gesehen[oid] = true
					orte_sauber.append(oid)
		sauber.append({"id": gid, "name": gname, "orte": orte_sauber})
	s["gruppen"] = sauber
	return sauber


static func gruppenbild(s: Dictionary, ids: Array, tag: String = "wib") -> Dictionary:
	# Was koennen die gewaehlten Kraftwerke/Speicher/Anschluesse fuer die gewaehlten Orte an einem Typ-Tag leisten?
	var tw: Dictionary = _typtag_wetter(tag)
	var m_tag: int = int(tw["m"])
	var wx_tag: Dictionary = tw["wx"]
	var kaelte: float = float(wx_tag.get("cold", 1.0))
	var flaute: bool = bool(wx_tag.get("calm", 0))
	var r2: bool = RegelnR2.ist_r2(s)
	var hat_smart: bool = r2 and RegelnDaten.hat_faehigkeit(s, "smartgrid")
	var bat_eta: float = 0.94 if (r2 and RegelnDaten.hat_faehigkeit(s, "bat_g")) else 0.90
	var sites: Dictionary = s.get("sites", {})

	var kunden_grp: Array = []
	var gen_grp: Array = []
	var bat_grp: Array = []
	var netz_grp: Array = []
	var gesehen: Dictionary = {}
	for oid_v: Variant in ids:
		var oid: String = String(oid_v)
		if gesehen.has(oid) or not sites.has(oid):
			continue
		gesehen[oid] = true
		var o: Dictionary = sites[oid]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var tt: String = String(t["t"])
		if tt == "c":
			kunden_grp.append(o)
		elif tt == "g":
			var src: String = String(t.get("src", ""))
			if src == "bat" or src == "psw":
				bat_grp.append(o)
			else:
				gen_grp.append(o)
		elif tt == "n":
			netz_grp.append(o)

	# Erzeuger nach Einsatzkosten (erneuerbar/guenstig zuerst) sortieren
	gen_grp.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: float = RegelnDaten.brennstoff_kosten_je_mwh(s, a) + (RegelnR2.co2_kosten_je_mwh(s, a) if r2 else 0.0)
		var cb: float = RegelnDaten.brennstoff_kosten_je_mwh(s, b) + (RegelnR2.co2_kosten_je_mwh(s, b) if r2 else 0.0)
		if absf(ca - cb) > 1e-6:
			return ca < cb
		return String(a["id"]) < String(b["id"])
	)

	var bat_soc: Array[float] = []
	var bat_mw: Array[float] = []
	var bat_mwh: Array[float] = []
	var bat_src: Array[String] = []
	for bo: Dictionary in bat_grp:
		var bt: Dictionary = RegelnDaten.ARTEN[bo["k"]]
		var bmwh: float = float(bt.get("mwh", 0.0))
		bat_soc.append(bmwh * 0.45)
		bat_mw.append(float(bt.get("mw", 0.0)))
		bat_mwh.append(bmwh)
		bat_src.append(String(bt.get("src", "bat")))

	var last_arr: Array[float] = []
	var fehlt_arr: Array[float] = []
	last_arr.resize(24)
	fehlt_arr.resize(24)
	var quellen_roh: Dictionary = {}
	var alle_quellen_keys: Array[String] = []
	alle_quellen_keys.append_array(QUELLEN_REIHENFOLGE)
	alle_quellen_keys.append("import")
	for qk: String in alle_quellen_keys:
		var arr: Array[float] = []
		arr.resize(24)
		arr.fill(0.0)
		quellen_roh[qk] = arr

	var vt_sum: float = 0.0
	if r2 and not netz_grp.is_empty():
		for vt: Dictionary in RegelnHandel.aktive_importvertraege(s):
			vt_sum += float(vt["mw"])

	for h: int in range(24):
		var sg_f: float = 0.94 if (hat_smart and h >= 17 and h <= 21) else 1.0
		var l_h: float = 0.0
		for co: Dictionary in kunden_grp:
			l_h += RegelnDaten.bedarf(s, co, m_tag, h, kaelte) * sg_f
		last_arr[h] = RegelnLand.runde_stellen(l_h, 3)

		var rest: float = l_h
		var ueberschuss: float = 0.0
		for go: Dictionary in gen_grp:
			var gt: Dictionary = RegelnDaten.ARTEN[go["k"]]
			var gsrc: String = String(gt.get("src", ""))
			var p_h: float = RegelnDaten.leistung(s, go, h, m_tag, wx_tag)
			if p_h <= 1e-6:
				continue
			var genutzt: float = minf(rest, p_h)
			if genutzt > 1e-6:
				(quellen_roh[gsrc] as Array[float])[h] += genutzt
				rest -= genutzt
			var ueb: float = p_h - genutzt
			if ueb > 1e-6 and (gsrc == "wind" or gsrc == "solar" or gsrc == "wasser" or gsrc == "bio" or gsrc == "geo" or gsrc == "atom"):
				ueberschuss += ueb

		# Speicher laden bei Ueberschuss, entladen bei Restbedarf
		if ueberschuss > 1e-6:
			for bi: int in range(bat_grp.size()):
				var platz: float = (bat_mwh[bi] - bat_soc[bi]) / bat_eta
				var lade: float = minf(ueberschuss, minf(bat_mw[bi], maxf(0.0, platz)))
				if lade > 1e-6:
					bat_soc[bi] = minf(bat_mwh[bi], bat_soc[bi] + lade * bat_eta)
					ueberschuss -= lade
		if rest > 1e-6:
			for bi: int in range(bat_grp.size()):
				var entl: float = minf(rest, minf(bat_mw[bi], maxf(0.0, bat_soc[bi])))
				if entl > 1e-6:
					bat_soc[bi] -= entl
					(quellen_roh[bat_src[bi]] as Array[float])[h] += entl
					rest -= entl

		# Falls Importknoten in der Gruppe enthalten sind
		if rest > 1e-6 and not netz_grp.is_empty():
			var imp_cap: float = 0.0
			for ni: int in range(netz_grp.size()):
				var no: Dictionary = netz_grp[ni]
				var kap: Dictionary = RegelnHandel.kapazitaet_knoten(s, no, flaute, ni == 0) if r2 else {"import": float(RegelnDaten.ARTEN[no["k"]]["mw"])}
				imp_cap += float(kap["import"]) + (vt_sum if ni == 0 else 0.0)
			var imp_h: float = minf(rest, imp_cap)
			if imp_h > 1e-6:
				(quellen_roh["import"] as Array[float])[h] += imp_h
				rest -= imp_h

		fehlt_arr[h] = RegelnLand.runde_stellen(maxf(0.0, rest), 3)

	var quellen: Dictionary = {}
	for qk: String in alle_quellen_keys:
		var raw: Array[float] = quellen_roh[qk]
		var aktiv: bool = false
		for h: int in range(24):
			if raw[h] > 0.005:
				aktiv = true
				break
		if aktiv:
			var r_arr: Array[float] = []
			r_arr.resize(24)
			for h: int in range(24):
				r_arr[h] = RegelnLand.runde_stellen(raw[h], 3)
			quellen[qk] = r_arr

	return {
		"last": last_arr,
		"quellen": quellen,
		"fehlt": fehlt_arr,
	}


# --- Runde 9 Abschnitt 4 & 5: Schaden & Krisenreserve ---

static func _hat_leitungsschaden(s: Dictionary) -> bool:
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		var hl: Variant = (hit as Dictionary).get("l", null)
		if hl is Array and not (hl as Array).is_empty():
			return true
	for l_v: Variant in s.get("lines", []):
		if l_v is Dictionary and String((l_v as Dictionary).get("st", "")) == "aus":
			return true
	return false


static func _heiler_zustand(s: Dictionary) -> Dictionary:
	if not _hat_leitungsschaden(s):
		return s
	var kopie: Dictionary = s.duplicate(false)
	var neu_lines: Array = []
	for l_v: Variant in s.get("lines", []):
		if not (l_v is Dictionary):
			continue
		var l: Dictionary = l_v
		if String(l.get("st", "")) == "aus":
			var lk: Dictionary = l.duplicate(false)
			lk["st"] = "ok"
			neu_lines.append(lk)
		else:
			neu_lines.append(l)
	kopie["lines"] = neu_lines
	kopie["hit"] = null
	return kopie


static func _teilzustand_mit_schaden(s: Dictionary, netz_id: int) -> Dictionary:
	# Waehlt das Netz anhand des heilen Zustands (damit eine gerissene Leitung Kunden nicht aus
	# ihrem Netz wirft), behaelt aber die echten Schaeden ("aus" / hit) fuer schaden() bei.
	if netz_id < 0:
		return s
	var s_heil: Dictionary = _heiler_zustand(s)
	var sub_heil: Dictionary = _teilzustand_fuer_netz(s_heil, netz_id)
	var erlaubte_lids: Dictionary = {}
	for lh: Dictionary in sub_heil.get("lines", []):
		erlaubte_lids[int(lh.get("id", -1))] = true
	var sub_lines: Array = []
	for l_v: Variant in s.get("lines", []):
		if l_v is Dictionary and erlaubte_lids.has(int((l_v as Dictionary).get("id", -1))):
			sub_lines.append(l_v)
	var kopie: Dictionary = s.duplicate(false)
	kopie["sites"] = sub_heil.get("sites", {})
	kopie["lines"] = sub_lines
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		var hl_neu: Array = []
		for hid: Variant in (hit as Dictionary).get("l", []):
			if erlaubte_lids.has(int(hid)):
				hl_neu.append(int(hid))
		if hl_neu.is_empty():
			kopie["hit"] = null
		else:
			var hk: Dictionary = (hit as Dictionary).duplicate(false)
			hk["l"] = hl_neu
			kopie["hit"] = hk
	return kopie


static func _aktive_hit_ids(s: Dictionary) -> Dictionary:
	var hit_ids: Dictionary = {}
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		for hid: Variant in (hit as Dictionary).get("l", []):
			hit_ids[int(hid)] = true
	return hit_ids


static func _erreichbare_orte(s: Dictionary, ohne_hit_ids: Dictionary = {}, von_erzeugern: bool = false) -> Dictionary:
	# Gibt alle Ort-IDs zurueck, die ueber heile Leitungen (und Trafos) von aktiven Kunden (von_erzeugern=false)
	# oder von aktiven Kraftwerken/Netzanschluessen (von_erzeugern=true) erreichbar sind.
	var sites: Dictionary = s.get("sites", {})
	var adj: Dictionary = {}
	for l_v: Variant in s.get("lines", []):
		if not (l_v is Dictionary):
			continue
		var l: Dictionary = l_v
		var lid: int = int(l.get("id", -1))
		var lst: String = String(l.get("st", ""))
		var sys_anz: int = clampi(int(l.get("sys", 1)), 1, 2)
		var ist_hit: bool = ohne_hit_ids.has(lid)
		var leitet: bool = (lst == "ok" and not ist_hit) or ((lst == "aus" or ist_hit) and sys_anz >= 2)
		if not leitet:
			continue
		var lv: int = int(l.get("v", 0))
		var ka: String = "%s|%d" % [String(l["a"]), lv]
		var kb: String = "%s|%d" % [String(l["b"]), lv]
		if not adj.has(ka):
			adj[ka] = []
		if not adj.has(kb):
			adj[kb] = []
		(adj[ka] as Array).append(kb)
		(adj[kb] as Array).append(ka)
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if not t.has("tr"):
			continue
		var lvs: Array = t["lv"]
		if lvs.size() < 2:
			continue
		var k0: String = "%s|%d" % [sid, int(lvs[0])]
		var k1: String = "%s|%d" % [sid, int(lvs[1])]
		if adj.has(k0) or adj.has(k1):
			if not adj.has(k0):
				adj[k0] = []
			if not adj.has(k1):
				adj[k1] = []
			(adj[k0] as Array).append(k1)
			(adj[k1] as Array).append(k0)

	var stapel: Array[String] = []
	var besucht: Dictionary = {}
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var tt: String = String(t["t"])
		var ost: String = String(o.get("st", ""))
		var ist_start: bool = false
		if von_erzeugern:
			ist_start = (tt == "g" and ost == "ok") or (tt == "n" and (ost == "ok" or ost == "umbau"))
		else:
			ist_start = tt == "c" and bool(o.get("on", 0))
		if ist_start:
			for lv_v: Variant in t["lv"]:
				var k_s: String = "%s|%d" % [sid, int(lv_v)]
				if adj.has(k_s) and not besucht.has(k_s):
					besucht[k_s] = true
					stapel.append(k_s)
	while not stapel.is_empty():
		var cur: String = stapel.pop_back()
		for nb: String in adj.get(cur, []):
			if not besucht.has(nb):
				besucht[nb] = true
				stapel.append(nb)

	var orte_ok: Dictionary = {}
	for k_b: String in besucht:
		var sep: int = k_b.rfind("|")
		if sep > 0:
			orte_ok[k_b.substr(0, sep)] = true
	return orte_ok


static func schaden(s: Dictionary, netz_id: int = -1) -> Dictionary:
	var s_ist: Dictionary = _teilzustand_mit_schaden(s, netz_id)
	var sm: int = int(s_ist.get("m", 0))
	var rep_fertig: Dictionary = {}
	for p_v: Variant in s_ist.get("proj", []):
		if p_v is Dictionary and String((p_v as Dictionary).get("t", "")) == "fix":
			var lid_p: int = int((p_v as Dictionary).get("id", -1))
			rep_fertig[lid_p] = sm + maxi(1, int((p_v as Dictionary).get("left", 1)))

	var hit_ids: Dictionary = _aktive_hit_ids(s_ist)

	var leitungen: Array = []
	for l_v: Variant in s_ist.get("lines", []):
		if not (l_v is Dictionary):
			continue
		var l: Dictionary = l_v
		var lid: int = int(l.get("id", -1))
		if String(l.get("st", "")) == "aus" or hit_ids.has(lid):
			leitungen.append({
				"id": lid,
				"a": String(l.get("a", "")),
				"b": String(l.get("b", "")),
				"fertig_im": int(rep_fertig.get(lid, -1)),
			})

	if leitungen.is_empty():
		return {
			"mw": 0.0,
			"leitungen": [],
			"orte": [] as Array[String],
			"erzeugung_mw": 0.0,
		}

	var s_heil: Dictionary = _heiler_zustand(s_ist)
	var d_ist: Dictionary = RegelnBilanz._heute_gecached(s_ist) if netz_id < 0 else RegelnNetz.heute(s_ist)
	var d_heil: Dictionary = RegelnNetz.heute(s_heil)
	var err_k_heil: Dictionary = _erreichbare_orte(s_heil, {}, true)
	var err_k_ist: Dictionary = _erreichbare_orte(s_ist, hit_ids, true)
	var cust_ist: Dictionary = d_ist.get("cust", {})
	var cust_heil: Dictionary = d_heil.get("cust", {})
	var abg_kunden: Dictionary = {}
	for cid: String in cust_ist:
		if err_k_heil.has(cid) and not err_k_ist.has(cid):
			abg_kunden[cid] = true

	var max_diff_mw: float = 0.0
	for h: int in range(24):
		var f_ist: float = maxf(0.0, float((d_ist["load"] as Array)[h]) - float((d_ist["srv"] as Array)[h]))
		var f_heil: float = maxf(0.0, float((d_heil["load"] as Array)[h]) - float((d_heil["srv"] as Array)[h]))
		var abg_h: float = 0.0
		for cid_a: String in abg_kunden:
			abg_h += float((cust_ist[cid_a]["l"] as Array)[h])
		max_diff_mw = maxf(max_diff_mw, clampf(maxf(f_ist - f_heil, abg_h), 0.0, f_ist))

	var orte: Array[String] = []
	for cid: String in cust_ist:
		var li: Array = cust_ist[cid]["l"]
		var si: Array = cust_ist[cid]["s"]
		var lh: Array = cust_heil[cid]["l"] if cust_heil.has(cid) else li
		var sh: Array = cust_heil[cid]["s"] if cust_heil.has(cid) else lh
		var c_diff: float = 0.0
		var c_last: float = 0.0
		for h: int in range(24):
			var fi: float = maxf(0.0, float(li[h]) - float(si[h]))
			var fh: float = maxf(0.0, float(lh[h]) - float(sh[h]))
			c_diff = maxf(c_diff, fi - fh)
			c_last = maxf(c_last, float(li[h]))
		if c_diff > 0.05 or (abg_kunden.has(cid) and c_last > 0.05):
			orte.append(cid)
	orte.sort()

	# Durch Leitungsschaden abgeschnittene oder gedrosselte Kraftwerksleistung berechnen
	var err_heil: Dictionary = _erreichbare_orte(s_heil, {}, false)
	var err_ist: Dictionary = _erreichbare_orte(s_ist, hit_ids, false)
	var sites: Dictionary = s_ist.get("sites", {})
	var wx: Dictionary = s_ist.get("wx", {})
	var erz_mw: float = 0.0
	var sp_r: Array = RegelnDaten.spannungen_fuer(s_ist)
	var r2_s: bool = RegelnR2.ist_r2(s_ist)
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) != "g":
			continue
		if not err_heil.has(sid):
			continue
		var cap_o: float = 0.0
		var src_o: String = String(t.get("src", ""))
		if src_o == "bat" or src_o == "psw":
			cap_o = float(t["mw"])
		elif src_o == "wind" or src_o == "solar":
			for h_g: int in range(24):
				cap_o = maxf(cap_o, RegelnDaten.leistung(s_ist, o, h_g, sm, wx))
		else:
			cap_o = RegelnDaten.leistung(s_ist, o, 19, sm, wx)
		if cap_o <= 0.01:
			continue
		if not err_ist.has(sid):
			erz_mw += cap_o
		else:
			# Pruefe Drosselung durch ausgefallenen Stromkreis direkt am Kraftwerk
			var ab_heil: float = 0.0
			var ab_ist: float = 0.0
			for l_v: Variant in s_ist.get("lines", []):
				if not (l_v is Dictionary):
					continue
				var l: Dictionary = l_v
				if String(l.get("a", "")) != sid and String(l.get("b", "")) != sid:
					continue
				var lst: String = String(l.get("st", ""))
				if lst != "ok" and lst != "aus":
					continue
				var lid: int = int(l.get("id", -1))
				var lv_i: int = int(l.get("v", 0))
				var sys_n: int = clampi(int(l.get("sys", 1)), 1, 2)
				var base_c: float = float(sp_r[lv_i]["cap"])
				if r2_s and lv_i >= 1 and RegelnDaten.hat_faehigkeit(s_ist, "leittechnik"):
					base_c *= 1.15
				if r2_s and bool(l.get("verstaerkt", 0)) and RegelnDaten.hat_faehigkeit(s_ist, "verstaerkung"):
					base_c *= 1.15
				ab_heil += base_c * float(sys_n)
				var ist_aus: bool = lst == "aus" or hit_ids.has(lid)
				if not ist_aus:
					ab_ist += base_c * float(sys_n)
				elif sys_n >= 2:
					ab_ist += base_c
			if ab_ist < minf(cap_o, ab_heil) - 0.05:
				erz_mw += minf(cap_o, ab_heil) - ab_ist

	return {
		"mw": RegelnLand.runde_stellen(max_diff_mw, 2),
		"leitungen": leitungen,
		"orte": orte,
		"erzeugung_mw": RegelnLand.runde_stellen(erz_mw, 2),
	}


static func krisenreserve(s: Dictionary, netz_id: int = -1) -> Dictionary:
	var s_heil: Dictionary = _heiler_zustand(s)
	var s_eff: Dictionary = _teilzustand_fuer_netz(s_heil, netz_id)
	if not RegelnR2.ist_r2(s_eff):
		var res_r1: Dictionary = reserve(s, {}, netz_id)
		return {
			"reserve": float(res_r1.get("reserve", 0.0)),
			"fehlt_mwh": 0.0,
			"lager_reicht_monate": 0.0,
		}
	var kr_info: Dictionary = RegelnRohstoffe.krisenreserve_info(s_eff)
	var kr_fak: Dictionary = kr_info["faktoren"]
	var kern: Dictionary = _berechne_reserve_kern(s_eff, kr_fak)
	return {
		"reserve": float(kern.get("reserve", 0.0)),
		"fehlt_mwh": RegelnLand.runde_stellen(float(kr_info["fehlt_mwh"]), 1),
		"lager_reicht_monate": RegelnLand.runde_stellen(float(kr_info["lager_reicht_monate"]), 1),
	}
