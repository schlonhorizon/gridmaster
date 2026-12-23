# Automatischer Spieler (Nachbau von referenz/web-prototyp/test/klug.js + bots.js).
# Aufruf:
#   godot --headless --path spiel -s res://tests/spieler.gd
#   godot --headless --path spiel -s res://tests/spieler.gd -- --spiele=20 --monate=96
extends SceneTree


func _initialize() -> void:
	var anzahl_spiele: int = 20
	var monate: int = 96
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--spiele="):
			anzahl_spiele = int(arg.substr(9))
		elif arg.begins_with("--monate="):
			monate = int(arg.substr(9))

	Regeln.lade_karte("buchtal")
	# Einmalig initialisieren fuer Thread-Sicherheit
	Regeln.bilanz(Regeln.neues_spiel(1), 12.0, false)

	var seeds: Array[int] = []
	for i: int in range(anzahl_spiele):
		seeds.append((i + 1) * 77)

	var ergebnisse: Array = []
	ergebnisse.resize(anzahl_spiele)

	var t0: int = Time.get_ticks_msec()
	if anzahl_spiele == 1:
		ergebnisse[0] = _spiele_partie(seeds[0], {}, monate)
	else:
		var gruppe: int = WorkerThreadPool.add_group_task(
			func(idx: int) -> void:
				ergebnisse[idx] = _spiele_partie(seeds[idx], {}, monate),
			anzahl_spiele,
			-1,
			true,
			"Gridmaster Balancing"
		)
		WorkerThreadPool.wait_for_group_task_completion(gruppe)
	var dauer_s: float = float(Time.get_ticks_msec() - t0) / 1000.0

	_drucke_bericht(ergebnisse, monate, dauer_s)
	quit(0)


static func _tag_ergebnis(s: Dictionary, m: int, w: float, sun: float, cold: float = 1.0, calm: int = 0) -> float:
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	wind_arr.fill(w)
	var wx: Dictionary = {"wind": wind_arr, "sun": sun, "cold": cold}
	if calm != 0:
		wx["calm"] = 1
	var d: Dictionary = RegelnNetz.rechne_tag(s, m, wx)
	return RegelnNetz.ergebnis(s, d)


static func _bewerte(s: Dictionary) -> float:
	var y: int = int(int(s["m"]) / 12) * 12
	return (
		_tag_ergebnis(s, y + 4, 0.33, 0.8) * 3.0
		+ _tag_ergebnis(s, y + 1, 0.45, 0.8) * 3.0
		+ _tag_ergebnis(s, y + 9, 0.55, 0.8) * 3.0
		+ _tag_ergebnis(s, y + 10, 0.12, 0.5, 1.05, 1)
	) / 10.0


static func _fertigstellen(s: Dictionary) -> Dictionary:
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) == "bau":
			o["st"] = "ok"
	for l: Dictionary in s["lines"]:
		l["st"] = "ok"
	s["proj"] = []
	RegelnAblauf.verbinde_kunden(s, [])
	return s


static func _platz_nah(s: Dictionary, k: String, x: float, z: float, rmin: int, rmax: int, score_art: String, hx: float = 0.0, hz: float = 0.0) -> Dictionary:
	var best: Dictionary = {}
	var best_v: float = -1e18
	var r: int = rmin
	while r <= rmax:
		var fr: float = float(r)
		for a: int in range(16):
			var ang: float = float(a) * 0.3927
			var pos: Array = Regeln.einrasten(x + cos(ang) * fr, z + sin(ang) * fr)
			var rx: float = float(pos[0])
			var rz: float = float(pos[1])
			if not Regeln.darf_bauen(s, k, rx, rz).is_empty():
				continue
			var v: float
			if score_art == "wind":
				v = Regeln.wind(rx, rz)
			elif score_art == "sonne":
				v = Regeln.sonne(rx, rz)
			elif score_art == "nah_hub":
				v = -RegelnLand.hypot(rx - hx, rz - hz) / 30.0
			else:
				v = -fr
			if best.is_empty() or v > best_v:
				best_v = v
				best = {"x": rx, "z": rz, "v": v}
		r += 3
	return best


static func _knotenpunkte(s: Dictionary, v: int, o: Dictionary, max_d: float) -> Array:
	var erg: Array = []
	var sites: Dictionary = s["sites"]
	var own: Array = s["own"]
	var oid: String = String(o["id"])
	for id: String in sites:
		if id == oid:
			continue
		var x: Dictionary = sites[id]
		if not own.has(x["f"]):
			continue
		var xt: Dictionary = RegelnDaten.ARTEN[x["k"]]
		var xlv: Array = xt["lv"]
		if not xlv.has(v):
			continue
		var xtt: String = String(xt["t"])
		if v == 1 and xtt != "k":
			continue
		if not (xtt == "k" or (v == 0 and bool(x.get("linkd", 0))) or id == "akw"):
			continue
		var d: float = RegelnLand.abstand(o, x)
		if d <= max_d:
			var strafe: float = 0.0 if v != 0 else (0.0 if xtt == "k" else 9.0)
			erg.append({"x": x, "d": d, "sort": d + strafe})
	erg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["sort"]) < float(b["sort"]))
	return erg


static func _verbinde(s: Dictionary, o: Dictionary) -> bool:
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var lv: Array = t["lv"]
	var mw_wert: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t.get("mw", 0.0))
	var sp: Array = RegelnDaten.SPANNUNGEN
	if lv.has(1) and mw_wert > 3.0:
		var hs: Array = _knotenpunkte(s, 1, o, float(sp[1]["max"]))
		if not hs.is_empty():
			var h: Dictionary = hs[0]
			var n: int = int(ceil((mw_wert if mw_wert > 0.0 else 1.0) * 1.2 / 40.0))
			var l: Dictionary = Regeln.baue_leitung(s, String(o["id"]), String(h["x"]["id"]), 1)
			if not l.is_empty():
				o["linkd"] = 1
				if n > 1:
					Regeln.baue_leitung(s, String(o["id"]), String(h["x"]["id"]), 1)
				return true
			return false
	if lv.has(0):
		var hs0: Array = _knotenpunkte(s, 0, o, float(sp[0]["max"]))
		for h: Dictionary in hs0:
			if RegelnDaten.leitungen_von(s, String(h["x"]["id"])).size() < 5 and float(h["d"]) > 0.0:
				var l: Dictionary = Regeln.baue_leitung(s, String(o["id"]), String(h["x"]["id"]), 0)
				if not l.is_empty():
					o["linkd"] = 1
					return true
				return false
	if not RegelnBauen.darf_zahlen(s, 1100.0).is_empty():
		return false
	var p: Dictionary = _platz_nah(s, "uw", float(o["x"]), float(o["z"]), 9, 18 if lv.has(0) else 36, "")
	if p.is_empty():
		return false
	var u: Dictionary = Regeln.baue(s, "uw", float(p["x"]), float(p["z"]))
	if u.is_empty():
		return false
	var g1: Array = _knotenpunkte(s, 1, u, float(sp[1]["max"]))
	if not g1.is_empty():
		Regeln.baue_leitung(s, String(u["id"]), String(g1[0]["x"]["id"]), 1)
	else:
		var g0: Array = _knotenpunkte(s, 0, u, float(sp[0]["max"]))
		if not g0.is_empty():
			Regeln.baue_leitung(s, String(u["id"]), String(g0[0]["x"]["id"]), 0)
	var l_neu: Dictionary = Regeln.baue_leitung(s, String(o["id"]), String(u["id"]), 1 if lv.has(1) else 0)
	if not l_neu.is_empty():
		o["linkd"] = 1
	return true


static func _fuehre_idee_aus(c: Dictionary, idee: Dictionary) -> bool:
	var art: String = String(idee["art"])
	match art:
		"con":
			var oid: String = String(idee["id"])
			return _verbinde(c, c["sites"][oid])
		"bau":
			var g: Dictionary = Regeln.baue(c, String(idee["k"]), float(idee["x"]), float(idee["z"]))
			if g.is_empty():
				return false
			return _verbinde(c, g)
		"ring":
			return not Regeln.baue_leitung(c, String(idee["a"]), String(idee["b"]), 1).is_empty()
		"zweite":
			return not Regeln.baue_leitung(c, String(idee["a"]), String(idee["b"]), int(idee["v"])).is_empty()
	return false


static func _spiele_partie(seed_wert: int, opt: Dictionary, monate: int) -> Dictionary:
	var s: Dictionary = Regeln.neues_spiel(seed_wert)
	s["sites"]["akw"]["linkd"] = 1
	Regeln.baue_leitung(s, "akw", "alt", 0)
	s["sites"]["alt"]["linkd"] = 1

	var sk_liste: Array = opt.get("sk", ["crew2", "fertig", "sturm", "boerse", "crew3", "rotor", "bat", "hv", "auto", "crew4"])
	var ohne: Array = opt.get("ohne", [])
	var lim: float = float(opt.get("lim", 1.0 / 22.0))
	var need: float = float(opt.get("res", 150.0))

	var u_ges: float = 0.0
	var q_ges: float = 0.0
	var aus_ges: int = 0
	var jahre: Array = []
	var jahr_aus: int = 0
	var jahr_u: float = 0.0
	var jahr_e: float = 0.0
	var letzter_sparmonat: int = -1
	var letzter_knapp_2000: int = -1
	var aktionen_log: Array[String] = []
	var felder: Dictionary = RegelnLand.karte()["felder"]
	var fids: Array[String] = RegelnLand.feld_ids()
	var sp: Array = RegelnDaten.SPANNUNGEN

	for i: int in range(monate):
		if bool(s["over"]):
			break

		for sk_k: String in sk_liste:
			if not RegelnDaten.hat_faehigkeit(s, sk_k):
				Regeln.lerne(s, sk_k)
				break

		for l: Dictionary in s["lines"]:
			if String(l["st"]) == "aus":
				Regeln.repariere(s, l)

		while not (s["ask"] as Array).is_empty():
			var q0: Dictionary = s["ask"][0]
			var erg_a: Dictionary = Regeln.antworte(s, String(q0["id"]), 0)
			if erg_a.is_empty():
				Regeln.antworte(s, String(q0["id"]), -1)

		var proj: Array = s["proj"]
		if proj.size() < Regeln.bautrupps(s) + 1:
			var basis_kopie: Dictionary = s.duplicate(true)
			basis_kopie["cash"] = 1e6
			var b0: float = _bewerte(_fertigstellen(basis_kopie))
			var ideen: Array = []

			var sites: Dictionary = s["sites"]
			var own: Array = s["own"]
			var sm: int = int(s["m"])
			var hubs: Array = []
			for id: String in sites:
				var x: Dictionary = sites[id]
				if own.has(x["f"]):
					var xk: String = String(x["k"])
					if xk == "uw" or (bool(x.get("linkd", 0)) and (RegelnDaten.ARTEN[xk]["lv"] as Array).has(0)):
						hubs.append(x)

			for id: String in sites:
				var w: Dictionary = sites[id]
				var wt: Dictionary = RegelnDaten.ARTEN[w["k"]]
				var wtt: String = String(wt["t"])
				if own.has(w["f"]) and not bool(w.get("linkd", 0)) and int(w.get("m", 0)) <= sm and (wtt != "g" or bool(wt.get("priv", 0))) and wtt != "k":
					ideen.append({"name": "con", "art": "con", "id": id})

			for k: String in ["gas", "wind", "solar", "kohle", "braun", "wasser", "bat"]:
				if ohne.has(k):
					continue
				var tk: Dictionary = RegelnDaten.ARTEN[k]
				if tk.has("skill") and not RegelnDaten.hat_faehigkeit(s, String(tk["skill"])):
					continue
				var lv0: int = int((tk["lv"] as Array)[0])
				var rmax: int = 40 if lv0 == 1 else 18
				var score_art: String = "wind" if k == "wind" else ("sonne" if k == "solar" else "nah_hub")
				var sp_liste: Array = []
				for h_ort: Dictionary in hubs:
					if lv0 == 1 and String(h_ort["k"]) != "uw":
						continue
					var p: Dictionary = _platz_nah(s, k, float(h_ort["x"]), float(h_ort["z"]), 8, rmax, score_art, float(h_ort["x"]), float(h_ort["z"]))
					if not p.is_empty():
						sp_liste.append(p)
				sp_liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["v"]) > float(b["v"]))
				for pi: int in range(mini(3, sp_liste.size())):
					var p: Dictionary = sp_liste[pi]
					ideen.append({"name": k, "art": "bau", "k": k, "x": float(p["x"]), "z": float(p["z"])})

			var uw: Array = []
			for h_ort: Dictionary in hubs:
				if String(h_ort["k"]) == "uw":
					uw.append(h_ort)
			var lines: Array = s["lines"]
			for ai: int in range(uw.size()):
				var a: Dictionary = uw[ai]
				var aid: String = String(a["id"])
				for bi: int in range(uw.size()):
					var b: Dictionary = uw[bi]
					var bid: String = String(b["id"])
					if aid < bid and RegelnLand.abstand(a, b) < 64.0:
						var gibt_schon: bool = false
						for l: Dictionary in lines:
							var la: String = String(l["a"])
							var lb: String = String(l["b"])
							if (la == aid and lb == bid) or (la == bid and lb == aid):
								gibt_schon = true
								break
						if not gibt_schon:
							ideen.append({"name": "ring", "art": "ring", "a": aid, "b": bid})

			var td: Dictionary = Regeln.heute(s)
			var td_lines: Array = td["line"]
			for li: int in range(lines.size()):
				var l: Dictionary = lines[li]
				var fluss_arr: Array = td_lines[li]
				var max_fl: float = 0.0
				for hv: float in fluss_arr:
					if absf(hv) > max_fl:
						max_fl = absf(hv)
				if max_fl > float(sp[int(l["v"])]["cap"]) * 0.9:
					ideen.append({"name": "zweite", "art": "zweite", "a": String(l["a"]), "b": String(l["b"]), "v": int(l["v"])})

			var kauf_feld: String = ""
			var kauf_preis: float = 1e18
			var s_reich: Dictionary = s.duplicate(false)
			s_reich["cash"] = 1e9
			for fid: String in fids:
				if String(felder[fid]["t"]) != "M" and Regeln.darf_feld(s_reich, fid).is_empty():
					var fp: float = float(felder[fid]["preis"])
					if fp < kauf_preis:
						kauf_preis = fp
						kauf_feld = fid

			var best: Dictionary = {}
			for idee: Dictionary in ideen:
				var c: Dictionary = s.duplicate(true)
				c["cash"] = 1e6
				if not _fuehre_idee_aus(c, idee):
					continue
				var cost: float = 1e6 - float(c["cash"])
				if cost <= 0.0:
					continue
				var g_val: float = _bewerte(_fertigstellen(c)) - b0
				var rendite: float = g_val / cost
				if best.is_empty() or rendite > float(best["r"]):
					best = {"idee": idee, "r": rendite, "cost": cost, "g": g_val}

			if not best.is_empty() and float(best["r"]) > lim:
				if float(s["cash"]) < float(best["cost"]) + need and (s["loans"] as Array).size() < 1 and float(best["r"]) > 0.07:
					Regeln.kredit(s)
				if float(s["cash"]) > float(best["cost"]) + need:
					_fuehre_idee_aus(s, best["idee"])
					aktionen_log.append("%d:%s" % [sm, String(best["idee"]["name"])])
				else:
					letzter_sparmonat = i
					aktionen_log.append("%d:spart" % sm)
			elif not kauf_feld.is_empty() and float(s["cash"]) > kauf_preis + 800.0:
				Regeln.kaufe_feld(s, kauf_feld)
				aktionen_log.append("%d:Feld %s" % [sm, kauf_feld])

		var h_idx: int = (s["hist"] as Array).size()
		Regeln.monat_weiter(s)
		var q_eintrag: Dictionary = s["hist"][h_idx]
		var q_u: float = float(q_eintrag["U"])
		var q_e: float = float(q_eintrag["E"])
		u_ges += q_u
		q_ges += q_e
		jahr_u += q_u
		jahr_e += q_e
		if q_u > 0.05:
			aus_ges += 1
			jahr_aus += 1
		if float(s["cash"]) < 2000.0:
			letzter_knapp_2000 = i

		if i % 12 == 11:
			jahre.append({
				"jahr": int(i / 12) + 1,
				"cash": float(s["cash"]),
				"kunden": int(s["st"]["orte"]),
				"mw": float(s["st"]["mw"]),
				"aus": jahr_aus,
				"u_proz": (jahr_u / jahr_e * 100.0) if jahr_e > 0.0 else 0.0,
				"felder": (s["own"] as Array).size(),
				"ziele": (s["ms"] as Dictionary).size(),
			})
			jahr_aus = 0
			jahr_u = 0.0
			jahr_e = 0.0

	print("Fertig Seed %d: Ende=%s Geld=%.0f Kunden=%d Spitze=%.1fMW Aus=%d Felder=%d" % [
		seed_wert, "PLEITE" if bool(s["over"]) else "ok", float(s["cash"]),
		int(s["st"]["orte"]), float(s["st"]["mw"]), aus_ges, (s["own"] as Array).size()
	])

	return {
		"seed": seed_wert,
		"over": bool(s["over"]),
		"cash": float(s["cash"]),
		"kunden": int(s["st"]["orte"]),
		"mw": float(s["st"]["mw"]),
		"felder": (s["own"] as Array).size(),
		"ziele": (s["ms"] as Dictionary).size(),
		"aus": aus_ges,
		"u_proz": (u_ges / q_ges * 100.0) if q_ges > 0.0 else 0.0,
		"ab_nicht_knapp_monat": (letzter_knapp_2000 + 2) if letzter_knapp_2000 < monate - 1 else -1,
		"letzter_sparmonat": letzter_sparmonat + 1 if letzter_sparmonat >= 0 else 0,
		"jahre": jahre,
	}


static func _drucke_bericht(ergs: Array, monate: int, dauer_s: float) -> void:
	var n: int = ergs.size()
	var n_jahre: int = int(monate / 12)
	print("=== Automatischer Spieler: %d Spiele x %d Monate auf buchtal (%.1f s) ===" % [n, monate, dauer_s])
	print("Seed | Ende | Geld (Tsd. EUR) | Kunden | Spitze MW | Ausfallmonate | Fehlstrom % | Felder | Ziele | Nicht knapp ab M | Letzt. Sparmonat")
	var pleiten: int = 0
	var knapp_monate: Array[int] = []
	var spar_monate: Array[int] = []
	for r: Dictionary in ergs:
		if bool(r["over"]):
			pleiten += 1
		var ab_m: int = int(r["ab_nicht_knapp_monat"])
		if ab_m > 0:
			knapp_monate.append(ab_m)
		spar_monate.append(int(r["letzter_sparmonat"]))
		print("%4d | %4s | %15.0f | %6d | %9.1f | %13d | %10.2f%% | %6d | %5d | %16d | %16d" % [
			int(r["seed"]),
			"PLEITE" if bool(r["over"]) else "ok",
			float(r["cash"]),
			int(r["kunden"]),
			float(r["mw"]),
			int(r["aus"]),
			float(r["u_proz"]),
			int(r["felder"]),
			int(r["ziele"]),
			ab_m,
			int(r["letzter_sparmonat"]),
		])

	print("\n=== Jahresdurchschnitt ueber %d Spiele ===" % n)
	print("Jahr | Geld (Tsd. EUR) | Kunden | Spitze MW | Ausfallmonate/J | Fehlstrom % | Felder | Ziele")
	for j: int in range(n_jahre):
		var c_sum: float = 0.0
		var k_sum: float = 0.0
		var m_sum: float = 0.0
		var a_sum: float = 0.0
		var u_sum: float = 0.0
		var f_sum: float = 0.0
		var z_sum: float = 0.0
		var cnt: int = 0
		for r: Dictionary in ergs:
			var js: Array = r["jahre"]
			if j < js.size():
				var jd: Dictionary = js[j]
				c_sum += float(jd["cash"])
				k_sum += float(jd["kunden"])
				m_sum += float(jd["mw"])
				a_sum += float(jd["aus"])
				u_sum += float(jd["u_proz"])
				f_sum += float(jd["felder"])
				z_sum += float(jd["ziele"])
				cnt += 1
		if cnt > 0:
			print("%4d | %15.0f | %6.1f | %9.1f | %15.2f | %10.2f%% | %6.2f | %5.1f" % [
				j + 1,
				c_sum / float(cnt),
				k_sum / float(cnt),
				m_sum / float(cnt),
				a_sum / float(cnt),
				u_sum / float(cnt),
				f_sum / float(cnt),
				z_sum / float(cnt),
			])

	knapp_monate.sort()
	spar_monate.sort()
	var med_knapp: int = knapp_monate[int(knapp_monate.size() / 2)] if not knapp_monate.is_empty() else -1
	var med_spar: int = spar_monate[int(spar_monate.size() / 2)] if not spar_monate.is_empty() else -1
	print("\nPleiten: %d/%d | Dauerhaft >= 2000 Tsd. EUR ab Monat (Median): %d (erreicht: %d/%d) | Letzter Sparmonat (Median): %d" % [
		pleiten, n, med_knapp, knapp_monate.size(), n, med_spar
	])
