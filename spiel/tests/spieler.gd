# Automatischer Spieler fuer Regelwerk 1 (klug.js) und Regelwerk 2 (Groessen, Ausbau, Modernisieren, Kredite, Meerfeld, Sturmvorsorge).
# Aufruf:
#   godot --headless --path spiel -s res://tests/spieler.gd -- --spiele=20 --monate=96 --regelwerk=2 --schwierigkeit=normal
extends SceneTree

const STUNDEN_PROBE: Array = [4, 13, 19]


func _initialize() -> void:
	var anzahl_spiele: int = 20
	var monate: int = 96
	var regelwerk: int = 2
	var schwierigkeit: String = "normal"
	var stil: String = "standard"
	var rohstoff_test: bool = false
	var trace_seed: int = -1
	var ohne: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--spiele="):
			anzahl_spiele = int(arg.substr(9))
		elif arg.begins_with("--monate="):
			monate = int(arg.substr(9))
		elif arg.begins_with("--regelwerk="):
			regelwerk = int(arg.substr(12))
		elif arg.begins_with("--schwierigkeit="):
			schwierigkeit = arg.substr(16)
		elif arg.begins_with("--stil="):
			stil = arg.substr(7)
		elif arg.begins_with("--trace="):
			trace_seed = int(arg.substr(8))
		elif arg == "--rohstoff-test":
			rohstoff_test = true
		elif arg.begins_with("--ohne="):
			for t: String in arg.substr(7).split(","):
				if not t.is_empty():
					ohne.append(t)

	var karten_id: String = "buchtal2" if regelwerk >= 2 else "buchtal"
	Regeln.lade_karte(karten_id)
	if rohstoff_test:
		_pruefe_reiner_rohstoffverkauf(schwierigkeit, monate)
		quit(0)
		return
	Regeln.bilanz(Regeln.neues_spiel(1, regelwerk, schwierigkeit), 12.0, false)

	var seeds: Array[int] = []
	for i: int in range(anzahl_spiele):
		seeds.append((i + 1) * 77)

	var opt: Dictionary = {"regelwerk": regelwerk, "schwierigkeit": schwierigkeit, "stil": stil, "ohne": ohne, "trace_seed": trace_seed}
	var ergebnisse: Array = []
	if trace_seed > 0:
		anzahl_spiele = 1
		seeds = [trace_seed]
	ergebnisse.resize(anzahl_spiele)

	var t0: int = Time.get_ticks_msec()
	if anzahl_spiele == 1:
		ergebnisse[0] = _spiele_partie(seeds[0], opt, monate)
	else:
		var gruppe: int = WorkerThreadPool.add_group_task(
			func(idx: int) -> void:
				ergebnisse[idx] = _spiele_partie(seeds[idx], opt, monate),
			anzahl_spiele,
			-1,
			true,
			"Gridmaster Balancing"
		)
		WorkerThreadPool.wait_for_group_task_completion(gruppe)
	var dauer_s: float = float(Time.get_ticks_msec() - t0) / 1000.0

	_drucke_bericht(ergebnisse, monate, regelwerk, schwierigkeit, stil, dauer_s)
	quit(0)


static func _tag_ergebnis(s: Dictionary, m: int, w: float, sun: float, cold: float = 1.0, calm: int = 0, schnell: bool = false) -> float:
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	wind_arr.fill(w)
	var wx: Dictionary = {"wind": wind_arr, "sun": sun, "cold": cold}
	if calm != 0:
		wx["calm"] = 1
	if schnell:
		var d: Dictionary = RegelnNetz.rechne_tag(s, m, wx, {"hours": STUNDEN_PROBE, "soc": 0.0})
		var skal: float = 24.0 / float(STUNDEN_PROBE.size())
		var roh: float = (
			float(d["rev"]) + float(d["expr"])
			- float(d["fuels"]) - float(d.get("co2c", 0.0))
			- float(d["impc"]) - float(d["ppa"])
			- float(d["comp"]) - float(d["lossc"])
		) * skal
		var vor_s: float = roh - RegelnDaten.fixkosten(s)
		if RegelnR2.ist_r2(s):
			# Echter Notfall-Malus in der Bewertung, damit der Spieler Engpaesse/Fehlstrom sofort behebt
			var max_f: float = 0.0
			for hp: int in STUNDEN_PROBE:
				var fh: float = float((d["load"] as Array)[hp]) - float((d["srv"] as Array)[hp])
				if fh > max_f:
					max_f = fh
			if max_f >= 0.2:
				vor_s -= 110.0 + max_f * 25.0
		return vor_s - RegelnR2.gewinnsteuer(s, vor_s) if RegelnR2.ist_r2(s) else vor_s
	var d_voll: Dictionary = RegelnNetz.rechne_tag(s, m, wx)
	return RegelnNetz.ergebnis(s, d_voll)


static func _bewerte(s: Dictionary, schnell: bool = false) -> float:
	var y: int = int(int(s["m"]) / 12) * 12
	if schnell:
		var t_norm: float = _tag_ergebnis(s, y + 10, 0.36, 0.72, 1.03, 0, true)
		var t_flaute: float = _tag_ergebnis(s, y + 10, 0.06, 0.55, 1.08, 1, true)
		return t_norm * 0.76 + t_flaute * 0.24
	return (
		_tag_ergebnis(s, y + 4, 0.33, 0.8, 1.0, 0, false) * 3.0
		+ _tag_ergebnis(s, y + 1, 0.45, 0.8, 1.0, 0, false) * 3.0
		+ _tag_ergebnis(s, y + 9, 0.55, 0.8, 1.0, 0, false) * 3.0
		+ _tag_ergebnis(s, y + 10, 0.12, 0.5, 1.05, 1, false)
	) / 10.0


static func _fertigstellen(s: Dictionary) -> Dictionary:
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var ost: String = String(o["st"])
		if ost == "bau" or ost == "umbau":
			o["st"] = "ok"
	for p: Dictionary in s["proj"]:
		var pt: String = String(p["t"])
		if pt == "ausbau" and sites.has(p["id"]):
			var ziel_k: String = String(p["ziel"])
			sites[p["id"]]["k"] = ziel_k
			sites[p["id"]]["stufe"] = int(RegelnDaten.ARTEN[ziel_k].get("stufe", 1))
			sites[p["id"]]["alter"] = 0.0
			sites[p["id"]]["mod"] = 0
		elif pt == "mod" and sites.has(p["id"]):
			sites[p["id"]]["alter"] = 0.0
			sites[p["id"]]["mod"] = int(sites[p["id"]].get("mod", 0)) + 1
			if RegelnParks.ist_park(sites[p["id"]]):
				RegelnParks.modernisiere_park_fertig(s, sites[p["id"]])
		elif pt == "park_bau":
			RegelnParks.schliesse_park_bau_ab(s, p)
		elif pt == "line_sys2":
			var lid_s2: int = int(p["id"])
			for lx: Dictionary in s["lines"]:
				if int(lx["id"]) == lid_s2:
					lx["sys"] = 2
					break
	for l: Dictionary in s["lines"]:
		l["st"] = "ok"
	s["proj"] = []
	RegelnAblauf.verbinde_kunden(s, [])
	return s


static func _freie_flaeche_alt(s: Dictionary) -> float:
	# Anteil freier Bauflaeche fuer einen kleinen Speicher ("bat") im Startgebiet ("alt") in Prozent.
	var felder: Dictionary = RegelnLand.karte()["felder"]
	if not felder.has("alt"):
		return 0.0
	var af: Dictionary = felder["alt"]
	var ax: float = float(af["x"])
	var az: float = float(af["z"])
	var s_probe: Dictionary = s.duplicate(false)
	s_probe["sk"] = (s["sk"] as Dictionary).duplicate()
	s_probe["sk"]["bat"] = 1
	var ges: int = 0
	var frei: int = 0
	for dx: int in range(-44, 45, 4):
		for dz: int in range(-44, 45, 4):
			var tx: float = ax + float(dx)
			var tz: float = az + float(dz)
			if RegelnLand.feld_bei(tx, tz) != "alt":
				continue
			var gel: Dictionary = RegelnLand.gelaende(tx, tz)
			var gt: String = String(gel.get("t", ""))
			if gt == "W" or gt == "R":
				continue
			ges += 1
			if Regeln.darf_bauen(s_probe, "bat", tx, tz).is_empty():
				frei += 1
	return (float(frei) / float(ges) * 100.0) if ges > 0 else 0.0


static func _suche_park_zellen(s: Dictionary, k: String, hx: float, hz: float, ziel_anzahl: int) -> Array[String]:
	var zellen: Array = Regeln.parkzellen(s, k, hx, hz, 22.0)
	var freie: Dictionary = {}
	var beste: Array = []
	for z: Dictionary in zellen:
		if bool(z["frei"]):
			freie[String(z["id"])] = z
			beste.append(z)
	if beste.size() < 2:
		return []
	beste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["guete"]) > float(b["guete"]))
	var gewaehlt: Array[String] = [String((beste[0] as Dictionary)["id"])]
	var max_z: int = mini(ziel_anzahl, int(RegelnParks.park_werte(s, k)["max_zellen"]))
	while gewaehlt.size() < max_z:
		var naechste_id: String = ""
		var naechste_g: float = -1.0
		for gid: String in gewaehlt:
			var teile: PackedStringArray = gid.split(",")
			var q: int = int(teile[0])
			var r: int = int(teile[1])
			for nb: Array in [[q + 1, r], [q - 1, r], [q, r + 1], [q, r - 1], [q + 1, r - 1], [q - 1, r + 1]]:
				var nid: String = "%d,%d" % [int(nb[0]), int(nb[1])]
				if freie.has(nid) and not gewaehlt.has(nid):
					var gv: float = float((freie[nid] as Dictionary)["guete"])
					if gv > naechste_g:
						naechste_g = gv
						naechste_id = nid
		if naechste_id.is_empty():
			break
		gewaehlt.append(naechste_id)
	return gewaehlt


static func _verbinde_planlos(s: Dictionary, o: Dictionary) -> bool:
	# Planlos-Stil (wie Leon): verkettet 20-kV-Leitungen an den naechsten angeschlossenen Ort,
	# weicht erst auf 110 kV / UW aus wenn 20 kV nicht reicht.
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var lv: Array = t["lv"]
	var sp: Array = RegelnDaten.spannungen_fuer(s)
	var oid: String = String(o["id"])
	var sites: Dictionary = s["sites"]
	var own: Array = s["own"]
	if lv.has(0):
		var best_id: String = ""
		var best_d: float = float(sp[0]["max"])
		for sid: String in sites:
			if sid == oid:
				continue
			var x: Dictionary = sites[sid]
			if not own.has(x["f"]) or not (bool(x.get("linkd", 0)) or sid == "akw"):
				continue
			if not (RegelnDaten.ARTEN[x["k"]]["lv"] as Array).has(0):
				continue
			var d: float = RegelnLand.abstand(o, x)
			if d < best_d and Regeln.darf_leitung(s, oid, sid, 0).is_empty():
				best_d = d
				best_id = sid
		if not best_id.is_empty():
			var l0: Dictionary = Regeln.baue_leitung(s, oid, best_id, 0)
			if not l0.is_empty():
				o["linkd"] = 1
				return true
	return _verbinde(s, o)


static func _platz_nah(s: Dictionary, k: String, x: float, z: float, rmin: int, rmax: int, score_art: String, hx: float = 0.0, hz: float = 0.0) -> Dictionary:
	var best: Dictionary = {}
	var best_v: float = -1e18
	var r2_opt: bool = RegelnR2.ist_r2(s)
	var winkel_cnt: int = 10 if r2_opt else 16
	var winkel_step: float = 6.283185307 / float(winkel_cnt)
	var r_step: int = 5 if r2_opt else 3
	var r: int = rmin
	while r <= rmax:
		var fr: float = float(r)
		for a: int in range(winkel_cnt):
			var ang: float = float(a) * winkel_step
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
		r += r_step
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
		if String(x["k"]) == "abzw":
			continue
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


static func _verbinde(s: Dictionary, o: Dictionary, stats: Dictionary = {}) -> bool:
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var lv: Array = t["lv"]
	var mw_wert: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t.get("mw", 0.0))
	var sp: Array = RegelnDaten.spannungen_fuer(s)
	var r2: bool = RegelnR2.ist_r2(s)
	var kf: float = RegelnLand.karten_faktor() if r2 else 1.0

	# R4: Bei echtem Zug (nicht bei Kandidaten-Simulation) gezielt von naechster passender Leitung abzweigen
	if r2 and not stats.is_empty() and int(stats.get("abzweige", 0)) < 5 and String(t["t"]) != "k" and not (s["lines"] as Array).is_empty():
		var ziel_v: int = 1 if (lv.has(1) and mw_wert > 3.0) else (0 if lv.has(0) else -1)
		if ziel_v >= 0:
			var best_lid: int = -1
			var best_mx: float = 0.0
			var best_mz: float = 0.0
			var best_d: float = (15.0 if ziel_v == 0 else 34.0) * kf
			var sites: Dictionary = s["sites"]
			for l: Dictionary in s["lines"]:
				if String(l["st"]) != "ok" or int(l["v"]) != ziel_v:
					continue
				var la: String = String(l["a"])
				var lb: String = String(l["b"])
				if la == String(o["id"]) or lb == String(o["id"]):
					continue
				if not sites.has(la) or not sites.has(lb):
					continue
				var sa: Dictionary = sites[la]
				var sb: Dictionary = sites[lb]
				if RegelnLand.abstand(sa, sb) < 10.0:
					continue
				var mx: float = (float(sa["x"]) + float(sb["x"])) * 0.5
				var mz: float = (float(sa["z"]) + float(sb["z"])) * 0.5
				var dm: float = RegelnLand.hypot(float(o["x"]) - mx, float(o["z"]) - mz)
				if dm < best_d and dm >= 4.0:
					best_d = dm
					best_lid = int(l["id"])
					best_mx = mx
					best_mz = mz
			if best_lid >= 0:
				var pl: Dictionary = Regeln.plane_abzweig(s, best_lid, best_mx, best_mz, String(o["id"]))
				if String(pl.get("e", "")).is_empty():
					var erg_ab: Dictionary = Regeln.baue_abzweig(s, best_lid, best_mx, best_mz, String(o["id"]))
					if not erg_ab.is_empty():
						o["linkd"] = 1
						stats["abzweige"] = int(stats.get("abzweige", 0)) + 1
						return true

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


static func _fuehre_idee_aus(c: Dictionary, idee: Dictionary, stats: Dictionary = {}) -> bool:
	var art: String = String(idee["art"])
	match art:
		"con":
			return _verbinde(c, c["sites"][String(idee["id"])], stats)
		"bau":
			var bk: String = String(idee["k"])
			var bx: float = float(idee["x"])
			var bz: float = float(idee["z"])
			var g: Dictionary = {}
			if bool(idee.get("mit_projekt", false)):
				g = Regeln.baue(c, bk, bx, bz, {"bezahlen": "projekt"})
				if not g.is_empty() and not stats.is_empty():
					stats["projektkredite"] = int(stats.get("projektkredite", 0)) + 1
			else:
				g = Regeln.baue(c, bk, bx, bz)
			if g.is_empty():
				return false
			return _verbinde(c, g, stats)
		"ausbau":
			return Regeln.baue_aus(c, c["sites"][String(idee["id"])])
		"mod":
			return Regeln.modernisiere(c, c["sites"][String(idee["id"])])
		"ring":
			return not Regeln.baue_leitung(c, String(idee["a"]), String(idee["b"]), 1).is_empty()
		"zweite":
			return not Regeln.baue_leitung(c, String(idee["a"]), String(idee["b"]), int(idee["v"])).is_empty()
		"sys2":
			var lid_u: int = int(idee["lid"])
			for lu: Dictionary in c["lines"]:
				if int(lu["id"]) == lid_u:
					var ok_s2: bool = Regeln.zweites_system(c, lu).is_empty()
					if ok_s2 and not stats.is_empty():
						stats["sys2"] = int(stats.get("sys2", 0)) + 1
					return ok_s2
			return false
		"park_neu":
			var pk_k: String = String(idee["k"])
			var pk_ids: Array = idee["ids"]
			var pk_o: Dictionary = Regeln.lege_park_an(c, pk_k, pk_ids)
			if pk_o.is_empty():
				return false
			var anz_start: int = int(idee.get("anzahl", 3))
			Regeln.baue_anlagen(c, String(pk_o["id"]), anz_start)
			if not stats.is_empty():
				stats["parks"] = int(stats.get("parks", 0)) + 1
			return _verbinde(c, pk_o, stats)
		"park_bau":
			var pid_b: String = String(idee["id"])
			var anz_b: int = int(idee.get("anzahl", 3))
			var g_pb: String = Regeln.baue_anlagen(c, pid_b, anz_b)
			if g_pb.is_empty() and not stats.is_empty():
				stats["park_anlagen"] = int(stats.get("park_anlagen", 0)) + anz_b
			return g_pb.is_empty()
	return false


static func _finanziere_wenn_noetig(s: Dictionary, fehlbetrag: float) -> void:
	if not RegelnR2.ist_r2(s):
		if (s["loans"] as Array).size() < 1:
			Regeln.kredit(s)
		return
	# Bevorzugt guenstige Foerderung, dann Anleihe, zuletzt Bankkredit (Projektkredit laeuft direkt ueber baue)
	var sites: Dictionary = s["sites"]
	if RegelnDaten.hat_faehigkeit(s, "foerderung_sk"):
		for id: String in sites:
			if Regeln.darf_kredit(s, "foerderung", id).is_empty():
				Regeln.kredit_aufnehmen(s, "foerderung", id)
				if float(s["cash"]) >= fehlbetrag:
					return
	if fehlbetrag > 3500.0 and Regeln.darf_kredit(s, "anleihe").is_empty():
		Regeln.kredit_aufnehmen(s, "anleihe")
		if float(s["cash"]) >= fehlbetrag:
			return
	if Regeln.darf_kredit(s, "bank").is_empty():
		Regeln.kredit_aufnehmen(s, "bank")


static func _verwalte_oekostrom(s: Dictionary, stats: Dictionary) -> void:
	var gs: Dictionary = Regeln.gruenstrom(s)
	var erzeugt: float = float(gs.get("erzeugt", 0.0))
	var orte: Dictionary = gs.get("orte", {})
	if orte.is_empty():
		return
	# Bestehende Gruen-Orte bei Unterdeckung zurueck auf normal schalten
	var gebunden: float = 0.0
	for oid: String in orte:
		var od: Dictionary = orte[oid]
		var braucht: float = float(od.get("braucht", 0.0))
		if String(s["sites"][oid].get("tarif", "normal")) == "gruen":
			if float(od.get("anteil", 0.0)) < 0.92 or erzeugt < gebunden + braucht * 1.10:
				Regeln.setze_tarif(s, oid, "normal")
			else:
				gebunden += braucht
	# Freien Oekostrom-Topf an Kunden vergeben (Wunsch-Ort zuerst, dann groessere Orte mit Puffer)
	var wunsch: Dictionary = Regeln.buergermeister_wunsch(s)
	var wunsch_ort: String = String(wunsch.get("ort_id", "")) if String(wunsch.get("art", "")) == "gruen_anteil" else ""
	var kandidaten: Array[String] = []
	if not wunsch_ort.is_empty() and orte.has(wunsch_ort):
		kandidaten.append(wunsch_ort)
	for oid: String in orte:
		if oid != wunsch_ort:
			kandidaten.append(oid)
	for oid: String in kandidaten:
		if String(s["sites"][oid].get("tarif", "normal")) == "gruen":
			continue
		var braucht: float = float((orte[oid] as Dictionary).get("braucht", 0.0))
		if braucht > 10.0 and gebunden + braucht * 1.18 <= erzeugt:
			if Regeln.setze_tarif(s, oid, "gruen"):
				gebunden += braucht
				stats["oekostrom"] = int(stats.get("oekostrom", 0)) + 1


static func _spiele_partie(seed_wert: int, opt: Dictionary, monate: int) -> Dictionary:
	var rw: int = int(opt.get("regelwerk", 2))
	var schw: String = String(opt.get("schwierigkeit", "normal"))
	var stil: String = String(opt.get("stil", "standard"))
	var ist_mensch: bool = stil == "mensch"
	var ist_planlos: bool = stil == "planlos"
	var r2: bool = rw >= 2
	var s: Dictionary = Regeln.neues_spiel(seed_wert, rw, schw)
	if r2:
		Regeln.setze_vorsorge(s, {"notstrom": true, "grenze": 200.0 if ist_planlos else 260.0, "reihenfolge": []})
	s["sites"]["akw"]["linkd"] = 1
	if s["sites"].has("netz_start"):
		s["sites"]["netz_start"]["linkd"] = 1
	Regeln.baue_leitung(s, "akw", "alt", 0)
	s["sites"]["alt"]["linkd"] = 1
	var pt_j2: int = 0
	var pf_j2_sum: float = 0.0
	var pf_j2_cnt: int = 0
	var fruehester_zweig: int = -1
	var r4_stats: Dictionary = {"abzweige": 0, "oekostrom": 0, "auftraege": 0, "projektkredite": 0, "parks": 0, "park_anlagen": 0, "sys2": 0}
	var r5_stats: Dictionary = {"importvertraege": 0, "netz_ausbau": 0, "abregelung": 0, "notstrom": 0, "abschalten": 0, "kuendigungen": 0}
	var nf_fenster_ges: int = 0
	var nf_fenster_jahr: int = 0
	var nf_fenster_max_j: int = 0
	var frei_alt_j8: float = -1.0
	var pt_je_monat: Array[int] = []
	var j47_min_cash: float = 1e18
	var j47_res_abg: float = 0.0
	var j47_aus: int = 0
	var j47_kuend: int = 0
	var j47_mangel_max: int = 0
	var letzter_fehlstrom: float = 0.0
	var abschalt_cnt: int = 0
	var mod_geplant_cnt: int = 0
	var res_abg_ges: float = 0.0

	var ohne: Array = opt.get("ohne", [])
	var sk_liste: Array
	if r2:
		if ohne.has("gas") and ohne.has("kohle"):
			sk_liste = [
				"crew2", "bat", "rotor1", "wind_m", "fertig", "solar_m", "boerse", "bank",
				"foerderung_sk", "bat_m", "off", "sturm", "bauplanung", "rotor2", "trafo",
				"crew3", "wasser_m", "wind_g", "solar_g", "bat_g", "umbau", "wartung",
				"investoren", "ruf", "auto", "hv", "anleihe_sk", "verlust", "leittechnik",
				"verstaerkung", "rotor3", "off_g", "crew4",
			]
		elif ohne.has("wind") and ohne.has("solar"):
			sk_liste = [
				"crew2", "gasturbine1", "gas_m", "fertig", "boerse", "vertrag", "bank",
				"gasturbine2", "kohle_g", "bauplanung", "trafo", "sturm", "crew3",
				"gas_g", "abscheidung", "umbau", "wartung", "anleihe_sk", "auto", "hv",
				"verlust", "leittechnik", "verstaerkung", "crew4",
			]
		else:
			sk_liste = [
				"crew2", "fertig", "boerse", "vertrag", "rotor1", "wind_m", "off", "gasturbine1", "gas_m",
				"bank", "sturm", "bauplanung", "foerderung_sk", "solar_m", "bat", "crew3",
				"gasturbine2", "trafo", "rotor2", "umbau", "wartung", "kohle_g", "investoren",
				"ruf", "auto", "bat_m", "wind_g", "gas_g", "wasser_m", "hv", "anleihe_sk",
				"abscheidung", "verlust", "leittechnik", "solar_g", "verstaerkung", "rotor3", "off_g", "crew4",
			]
	else:
		sk_liste = ["crew2", "fertig", "sturm", "boerse", "crew3", "rotor", "bat", "hv", "auto", "crew4"]
	var lim: float = float(opt.get("lim", 1.0 / 34.0 if r2 else 1.0 / 22.0))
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
	var felder: Dictionary = RegelnLand.karte()["felder"]
	var fids: Array[String] = RegelnLand.feld_ids()
	var sp: Array = RegelnDaten.spannungen_fuer(s)

	var bau_typen: Array[String]
	if r2:
		bau_typen = ["gas", "gas_m", "gas_g", "kohle", "kohle_g", "braun", "braun_g", "wasser", "bat", "bat_m", "bio", "bio_m", "geo"]
	else:
		bau_typen = ["gas", "wind", "solar", "kohle", "braun", "wasser", "bat"]

	for i: int in range(monate):
		if bool(s["over"]):
			break

		# Umgestuerzte Leitungen zuerst reparieren
		for l: Dictionary in s["lines"]:
			if String(l["st"]) == "aus":
				Regeln.repariere(s, l)

		# R5/R6: Echte Notfallfenster zaehlen (nur wenn noch nicht automatisch durch Vorsorge entschieden)
		if r2:
			var nf_chk: Variant = s.get("notfall", null)
			if nf_chk is Dictionary and not bool((nf_chk as Dictionary).get("entschieden", false)):
				nf_fenster_ges += 1
				nf_fenster_jahr += 1
			_behandle_notfall(s, r5_stats)
			if bool(s["over"]):
				break
			if i >= 12 and i % 4 == 0 and not ist_planlos:
				_verwalte_handel_r5(s, r5_stats)
			if i >= 4 and i % 4 == 0 and not ist_planlos:
				_verwalte_abregelung_r5(s, r5_stats)
			# R6: Abschaltvertraege fuer Grosskunden bei Bedarf (nicht bei planlos)
			if not ist_planlos and i >= 24 and i % 6 == 0:
				var res_ab_chk: Dictionary = Regeln.reserve(s)
				if float(res_ab_chk.get("reserve", 10.0)) < 4.0:
					for sid_ab: String in s["sites"]:
						var o_ab: Dictionary = s["sites"][sid_ab]
						if not bool(o_ab.get("abschaltbar", 0)) and bool(o_ab.get("on", 0)):
							if Regeln.abschaltvertrag(s, sid_ab, true):
								abschalt_cnt += 1
								break
			# R6: Geplante Modernisierung fuer alternde Anlagen (ab 24 Mon. Vorwarnung)
			if not ist_planlos and i >= 18 and i % 4 == 0:
				for alt_e: Dictionary in Regeln.altern(s):
					if int(alt_e.get("geplant", -1)) < 0 and int(alt_e.get("monate_rest", 99)) <= 12:
						if Regeln.plane_modernisierung(s, String(alt_e["id"]), int(s["m"]) + 2).is_empty():
							mod_geplant_cnt += 1
			# Brennstoffvertrag fuer Gas abschliessen, wenn nennenswert Gaskapazitaet laeuft und Preis normal ist
			if (not ist_planlos or i >= 48) and RegelnDaten.hat_faehigkeit(s, "vertrag") and not (s["vt"] as Dictionary).has("gas") and int(s["kris"]) == 0 and float(s["px"]["gas"]) <= 112.0:
				var gas_mw_sum: float = 0.0
				for id_gv: String in s["sites"]:
					var ogv: Dictionary = s["sites"][id_gv]
					if String(ogv["st"]) == "ok" and String(RegelnDaten.ARTEN[ogv["k"]].get("src", "")) == "gas":
						gas_mw_sum += float(RegelnDaten.ARTEN[ogv["k"]].get("mw", 0.0))
				if gas_mw_sum >= 12.0:
					Regeln.vertrag(s, "gas")

		# Entwicklung lernen (fuer teurere Prioritaets-Faehigkeiten sparen, statt alles in 1-Pt-Skills zu stecken)
		for sk_k: String in sk_liste:
			if RegelnDaten.hat_faehigkeit(s, sk_k):
				continue
			var sk_grund: String = Regeln.darf_lernen(s, sk_k)
			if sk_grund.is_empty():
				Regeln.lerne(s, sk_k)
				break
			elif sk_grund.begins_with("grund.punkte_noetig"):
				break

		# R2: Sturmvorsorge vor dem Sturmmonat (Monat 6)
		if r2:
			if not ist_planlos:
				var vorl: Dictionary = Regeln.sturm_vorlauf(s)
				if bool(vorl["aktiv"]) and int(vorl["monate"]) == 1:
					if float(s["cash"]) > 600.0 and int(s["bereitschaft"]) == 0:
						Regeln.sturm_bereitschaft(s, 1)
					if float(s["cash"]) > 2500.0:
						var gef: Array = Regeln.gefaehrdet(s)
						if not gef.is_empty() and not bool(gef[0]["verstaerkt"]):
							var ziel_lid: int = int(gef[0]["id"])
							for l: Dictionary in s["lines"]:
								if int(l["id"]) == ziel_lid:
									Regeln.verstaerke_leitung(s, l)
									break
			# R2: Liquiditaetsbruecke bei drohender Pleite
			if float(s["cash"]) < -400.0:
				_finanziere_wenn_noetig(s, 600.0)
			# R2: Sondertilgung bei reichlich Kasse, um Zinsen zu sparen
			if not ist_planlos and float(s["cash"]) > 5500.0 and not (s["loans"] as Array).is_empty():
				for li_k: int in range((s["loans"] as Array).size()):
					var lk: Dictionary = s["loans"][li_k]
					if float(lk.get("rest", 0.0)) < float(s["cash"]) - 2500.0:
						Regeln.sondertilgung(s, li_k, -1.0)
						break

		# Auftraege (R4) bzw. Anfragen (R1) bearbeiten
		if r2:
			for a_o: Dictionary in Regeln.auftraege(s):
				if String(a_o["status"]) != "neu":
					continue
				var aid_o: String = String(a_o["id"])
				if ist_planlos or float(s["cash"]) > -300.0:
					if Regeln.nimm_an(s, aid_o):
						r4_stats["auftraege"] = int(r4_stats["auftraege"]) + 1
				else:
					Regeln.lehne_ab(s, aid_o)
			if i % 3 == 0:
				_verwalte_oekostrom(s, r4_stats)
		else:
			while not (s["ask"] as Array).is_empty():
				var q0: Dictionary = s["ask"][0]
				var annehmen: bool = float(s["cash"]) > -300.0
				var erg_a: Dictionary = Regeln.antworte(s, String(q0["id"]), 0 if annehmen else -1)
				if annehmen and erg_a.is_empty():
					Regeln.antworte(s, String(q0["id"]), -1)

		# Menschlicher Spieler: frueh Windpark-Flaeche anlegen und ausbauen
		if r2 and ist_mensch and i >= 2 and i <= 14 and int(s["st"]["orte"]) >= 2:
			var wp_id: String = ""
			for id_w: String in s["sites"]:
				if String(s["sites"][id_w]["k"]) == "windpark":
					wp_id = id_w
					break
			if (s["proj"] as Array).size() < Regeln.bautrupps(s) + 1:
				if wp_id.is_empty():
					var akw_o: Dictionary = s["sites"]["akw"]
					var z_ids: Array[String] = _suche_park_zellen(s, "windpark", float(akw_o["x"]), float(akw_o["z"]), 6)
					if z_ids.size() >= 3 and float(s["cash"]) > 1200.0:
						var wp_o: Dictionary = Regeln.lege_park_an(s, "windpark", z_ids)
						if not wp_o.is_empty():
							r4_stats["parks"] = int(r4_stats["parks"]) + 1
							Regeln.baue_anlagen(s, String(wp_o["id"]), 3)
							r4_stats["park_anlagen"] = int(r4_stats["park_anlagen"]) + 3
							_verbinde(s, wp_o, r4_stats)
				elif float(s["sites"][wp_id].get("mw", 0.0)) < 10.0 and float(s["cash"]) > 1100.0:
					if Regeln.baue_anlagen(s, wp_id, 2).is_empty():
						r4_stats["park_anlagen"] = int(r4_stats["park_anlagen"]) + 2

		# R2: Sobald zweites Feld gekauft (oder >= 4 Kunden), ein 110-kV-Umspannwerk im Startfeld fuer die Fernverbindung bauen (nicht bei planlos)
		if r2 and not ist_planlos and ((s["own"] as Array).size() >= 2 or int(s["st"]["orte"]) >= 4) and float(s["cash"]) > 950.0 and (s["proj"] as Array).size() < Regeln.bautrupps(s) + 1:
			var hat_start_uw: bool = false
			for id_u: String in s["sites"]:
				var ou: Dictionary = s["sites"][id_u]
				if (String(ou["k"]) == "uw" or String(ou["k"]) == "uw3") and String(ou["f"]) == String(s["own"][0]):
					hat_start_uw = true
					break
			if not hat_start_uw:
				var ref_o: Dictionary = s["sites"]["alt"]
				var pu: Dictionary = _platz_nah(s, "uw", float(ref_o["x"]), float(ref_o["z"]), 10, 26, "")
				if not pu.is_empty():
					var u0: Dictionary = Regeln.baue(s, "uw", float(pu["x"]), float(pu["z"]))
					if not u0.is_empty():
						Regeln.baue_leitung(s, String(u0["id"]), "alt", 0)
						Regeln.baue_leitung(s, String(u0["id"]), "akw", 0)
						if s["sites"].has("netz_start") and RegelnLand.abstand(u0, s["sites"]["netz_start"]) <= float(sp[0]["max"]):
							Regeln.baue_leitung(s, String(u0["id"]), "netz_start", 0)
						u0["linkd"] = 1

		var proj: Array = s["proj"]
		if r2 and ist_planlos and proj.size() < Regeln.bautrupps(s) + 1:
			# Planlos-Stil (wie Leon): sagt jeder Anfrage zu, verkettet 20-kV-Leitungen,
			# baut guenstige Parks bei laufendem Import, ignoriert aber die Winter-Reserve bis
			# akuter Mangel / Reserve-Umlage in Jahr 4-7 zuschlaegt — kann sich dann aber fangen!
			var pl_gehandelt: bool = false
			var pl_sites: Dictionary = s["sites"]
			var pl_own: Array = s["own"]
			var pl_sm: int = int(s["m"])
			var pl_res: float = float(Regeln.reserve(s).get("reserve", 0.0))
			var pl_abg: float = RegelnR2.reserve_abgabe(s)
			var pl_bil: Dictionary = Regeln.bilanz(s, 19.0, false)
			var pl_mittel_ueber: float = float(pl_bil.get("mittel", 0.0)) - float(pl_bil.get("bedarf_max", 0.0))
			var pl_druck: bool = letzter_fehlstrom > 0.1 or s.get("notfall", null) != null or pl_abg > 0.0 or pl_res < -4.0

			# 1. Bei akutem Engpass, Ausfall oder Reserve-Umlage: reaktiv Leitung verstaerken / UW / Gas nachbauen
			if pl_druck:
				var td_pl: Dictionary = Regeln.heute(s)
				var tdl_pl: Array = td_pl["line"]
				for li_p: int in range((s["lines"] as Array).size()):
					var lp: Dictionary = s["lines"][li_p]
					if String(lp["st"]) != "ok":
						continue
					var mfl_p: float = 0.0
					for hv_p: float in tdl_pl[li_p]:
						mfl_p = maxf(mfl_p, absf(hv_p))
					if mfl_p > RegelnNetzwerk.leitungs_kapazitaet(s, lp) * 0.85:
						if int(lp.get("sys", 1)) < 2 and not bool(lp.get("kabel", 0)):
							if Regeln.zweites_system(s, lp).is_empty():
								r4_stats["sys2"] = int(r4_stats["sys2"]) + 1
								pl_gehandelt = true
								break
						elif not Regeln.baue_leitung(s, String(lp["a"]), String(lp["b"]), int(lp["v"])).is_empty():
							pl_gehandelt = true
							break
				if not pl_gehandelt and (pl_res < -2.5 or letzter_fehlstrom > 0.1 or pl_abg > 0.0):
					# Bei groesserem Bedarf spaet doch noch ein 110-kV-UW im Startfeld bauen, damit Gas_m anschliessbar ist
					var hat_uw_pl: bool = false
					for uid_p: String in pl_sites:
						if String(pl_sites[uid_p]["k"]) == "uw":
							hat_uw_pl = true
							break
					if not hat_uw_pl and pl_res < -6.0 and float(s["cash"]) > 700.0:
						var pu_pl: Dictionary = _platz_nah(s, "uw", float(pl_sites["alt"]["x"]), float(pl_sites["alt"]["z"]), 10, 28, "")
						if not pu_pl.is_empty():
							var uw_pl: Dictionary = Regeln.baue(s, "uw", float(pu_pl["x"]), float(pu_pl["z"]))
							if not uw_pl.is_empty():
								Regeln.baue_leitung(s, String(uw_pl["id"]), "alt", 0)
								Regeln.baue_leitung(s, String(uw_pl["id"]), "akw", 0)
								uw_pl["linkd"] = 1
								pl_gehandelt = true
					if not pl_gehandelt:
						# Erst Importvertrag sichern wenn verfuegbar, dann Gas / Gas_m (bevorzugt mit Projektkredit) bauen
						if pl_res < -3.0 and float(s["cash"]) > 400.0:
							_verwalte_handel_r5(s, r5_stats)
						var ziel_k_pl: String = "gas_m" if (RegelnDaten.hat_faehigkeit(s, "gas_m") and pl_res < -8.0) else "gas"
						var p_gpl: Dictionary = _platz_nah(s, ziel_k_pl, float(pl_sites["alt"]["x"]), float(pl_sites["alt"]["z"]), 10, 48, "")
						if p_gpl.is_empty():
							for fid_g: String in pl_own:
								var fg: Dictionary = felder[fid_g]
								p_gpl = _platz_nah(s, ziel_k_pl, float(fg["x"]), float(fg["z"]), 8, 36, "")
								if not p_gpl.is_empty():
									break
						if not p_gpl.is_empty():
							var ang_pl: Dictionary = Regeln.projektangebot(s, ziel_k_pl, float(p_gpl["x"]), float(p_gpl["z"]))
							if bool(ang_pl.get("moeglich", false)) and float(s["cash"]) >= float(ang_pl["eigenanteil"]) + 200.0 and (s["loans"] as Array).size() < 5:
								var g_pl_p: Dictionary = Regeln.baue(s, ziel_k_pl, float(p_gpl["x"]), float(p_gpl["z"]), {"bezahlen": "projekt"})
								if not g_pl_p.is_empty():
									r4_stats["projektkredite"] = int(r4_stats["projektkredite"]) + 1
									_verbinde(s, g_pl_p, r4_stats)
									pl_gehandelt = true
							if not pl_gehandelt:
								var k_pl: float = Regeln.baukosten_fuer(s, ziel_k_pl)
								if float(s["cash"]) < k_pl + 350.0:
									_finanziere_wenn_noetig(s, k_pl + 500.0)
								if float(s["cash"]) >= k_pl + 100.0:
									var g_pl: Dictionary = Regeln.baue(s, ziel_k_pl, float(p_gpl["x"]), float(p_gpl["z"]))
									if not g_pl.is_empty():
										_verbinde(s, g_pl, r4_stats)
										pl_gehandelt = true

			# 2. Wartende Kunden fast immer sofort auf die 20-kV-Kette haengen (typisch Leon: sagt allem zu, bremst erst bei Krise!)
			if not pl_gehandelt and float(s["cash"]) > 200.0 and pl_abg < 60.0 and pl_res > -10.0:
				for wid_p: String in pl_sites:
					var wo_p: Dictionary = pl_sites[wid_p]
					var wt_p: Dictionary = RegelnDaten.ARTEN[wo_p["k"]]
					if pl_own.has(wo_p["f"]) and String(wt_p["t"]) == "c" and not bool(wo_p.get("linkd", 0)) and not bool(wo_p.get("gekuendigt", 0)) and int(wo_p.get("m", 0)) <= pl_sm:
						if _verbinde_planlos(s, wo_p):
							pl_gehandelt = true
							break

			# 3. Wenn Import/Verbrauch steigt ODER Gas-Anteil zu hoch: guenstigen Wind- oder Solarpark nachlegen
			if not pl_gehandelt and (pl_mittel_ueber < 4.0 or (i >= 36 and float(s["cash"]) > 1600.0)) and float(s["cash"]) > 1050.0 and pl_res > -10.0:
				for sid_wp: String in pl_sites:
					var owp: Dictionary = pl_sites[sid_wp]
					if (String(owp["k"]) == "windpark" or String(owp["k"]) == "solarpark") and String(owp["st"]) == "ok":
						var frei_wp: int = 0
						for z_wp: Dictionary in owp.get("zellen", []):
							if String(z_wp.get("st", "")) == "frei":
								frei_wp += 1
						if frei_wp >= 2 and Regeln.baue_anlagen(s, sid_wp, mini(3, frei_wp)).is_empty():
							r4_stats["park_anlagen"] = int(r4_stats["park_anlagen"]) + mini(3, frei_wp)
							pl_gehandelt = true
							break
				if not pl_gehandelt:
					var pk_wahl: String = "windpark" if i % 4 != 0 else "solarpark"
					var z_pl: Array[String] = _suche_park_zellen(s, pk_wahl, float(pl_sites["akw"]["x"]), float(pl_sites["akw"]["z"]), 6)
					if z_pl.size() >= 3:
						var p_obj: Dictionary = Regeln.lege_park_an(s, pk_wahl, z_pl)
						if not p_obj.is_empty():
							r4_stats["parks"] = int(r4_stats["parks"]) + 1
							Regeln.baue_anlagen(s, String(p_obj["id"]), 3)
							r4_stats["park_anlagen"] = int(r4_stats["park_anlagen"]) + 3
							_verbinde_planlos(s, p_obj)
							pl_gehandelt = true
			# 3b. Nach Jahr 5: wenn zu wenig guenstige Parks stehen, Windpark-Flaeche im 2. Feld anlegen (gegen Gaskrisen)
			if not pl_gehandelt and i >= 54 and float(s["cash"]) > 1800.0 and pl_own.size() >= 2:
				var f2_id: String = String(pl_own[1])
				var f2_d: Dictionary = felder[f2_id]
				var z_pl2: Array[String] = _suche_park_zellen(s, "windpark", float(f2_d["x"]), float(f2_d["z"]), 6)
				if z_pl2.size() >= 3:
					var p_obj2: Dictionary = Regeln.lege_park_an(s, "windpark", z_pl2)
					if not p_obj2.is_empty():
						r4_stats["parks"] = int(r4_stats["parks"]) + 1
						Regeln.baue_anlagen(s, String(p_obj2["id"]), 3)
						r4_stats["park_anlagen"] = int(r4_stats["park_anlagen"]) + 3
						_verbinde(s, p_obj2, r4_stats)
						pl_gehandelt = true

			# 4. Eifrig Felder kaufen sobald Kasse reicht (bis 4 Felder, nicht mitten in einer Reserve-Krise)
			if not pl_gehandelt and pl_own.size() < 4 and float(s["cash"]) > 1800.0 and pl_abg <= 0.0 and pl_res > -4.0:
				for fid_p: String in fids:
					if String(felder[fid_p]["t"]) == "M" and not RegelnDaten.hat_faehigkeit(s, "off"):
						continue
					if Regeln.darf_feld(s, fid_p).is_empty() and float(s["cash"]) > float(felder[fid_p]["preis"]) + 700.0:
						Regeln.kaufe_feld(s, fid_p)
						pl_gehandelt = true
						break
		elif proj.size() < Regeln.bautrupps(s) + 1:
			var s_klein: Dictionary = s.duplicate(false)
			s_klein["hist"] = []
			var basis_kopie: Dictionary = s_klein.duplicate(true)
			basis_kopie["cash"] = 1e6
			var b0: float = _bewerte(_fertigstellen(basis_kopie), r2)
			var ideen: Array = []

			var sites: Dictionary = s["sites"]
			var own: Array = s["own"]
			var sm: int = int(s["m"])
			var hubs: Array = []
			var lv0_hubs: int = 0
			for id: String in sites:
				var x: Dictionary = sites[id]
				if own.has(x["f"]):
					var xk: String = String(x["k"])
					if xk == "uw" or xk == "uw3":
						hubs.append(x)
					elif (not r2 or lv0_hubs < 3) and bool(x.get("linkd", 0)) and (RegelnDaten.ARTEN[xk]["lv"] as Array).has(0):
						hubs.append(x)
						lv0_hubs += 1

			# Wartende Kunden / Grenzstellen / fremde Parks anschliessen
			for id: String in sites:
				var w: Dictionary = sites[id]
				var wt: Dictionary = RegelnDaten.ARTEN[w["k"]]
				var wtt: String = String(wt["t"])
				if own.has(w["f"]) and not bool(w.get("linkd", 0)) and int(w.get("m", 0)) <= sm and (wtt != "g" or bool(wt.get("priv", 0))) and wtt != "k":
					ideen.append({"name": "con", "art": "con", "id": id})

			# R2/R6: Ausbauen, Modernisieren und bestehende Flaechenparks weiterbestuecken
			if r2:
				var ok_erzeuger: int = 0
				for id_g: String in sites:
					var og: Dictionary = sites[id_g]
					var tg: Dictionary = RegelnDaten.ARTEN[og["k"]]
					if String(tg["t"]) == "g" and not bool(tg.get("priv", 0)) and String(og["st"]) == "ok":
						ok_erzeuger += 1
				var s_test_reich: Dictionary = s.duplicate(false)
				s_test_reich["cash"] = 1e6
				for id: String in sites:
					var o: Dictionary = sites[id]
					if String(o["st"]) != "ok":
						continue
					if RegelnParks.ist_park(o) and String(o["k"]) != "tagebau":
						var frei_z: int = 0
						for z_p: Dictionary in o.get("zellen", []):
							if String(z_p.get("st", "")) == "frei":
								frei_z += 1
						if frei_z >= 2:
							ideen.append({"name": String(o["k"]) + "_bau", "art": "park_bau", "id": id, "anzahl": mini(3, frei_z)})
					if ok_erzeuger >= 2 and Regeln.darf_ausbauen(s_test_reich, o).is_empty():
						ideen.append({"name": "ausbau", "art": "ausbau", "id": id})
					var z: Dictionary = Regeln.zustand(s, o)
					if ok_erzeuger >= 2 and float(z["wert"]) < 0.50 and Regeln.darf_modernisieren(s_test_reich, o).is_empty():
						ideen.append({"name": "mod", "art": "mod", "id": id})

			# R6: Neue Flaechenparks (windpark, solarpark, seepark) vorschlagen (jeden 2. Monat fuer Tempo)
			if r2 and i % 2 == 0:
				var park_arten: Array[String] = ["windpark", "solarpark"]
				if own.has("bucht") and RegelnDaten.hat_faehigkeit(s, "off"):
					park_arten.append("seepark")
				for pk_k: String in park_arten:
					var pk_src: String = String(RegelnDaten.ARTEN[pk_k].get("src", ""))
					if ohne.has(pk_k) or ohne.has(pk_src):
						continue
					var hat_unfertig: bool = false
					for sid_pk: String in sites:
						var opk: Dictionary = sites[sid_pk]
						if String(opk["k"]) == pk_k:
							for zp_c: Dictionary in opk.get("zellen", []):
								if String(zp_c.get("st", "")) == "frei":
									hat_unfertig = true
									break
					if hat_unfertig:
						continue
					var ref_x: float = float(felder["bucht"]["x"]) if pk_k == "seepark" else float((hubs[0] as Dictionary)["x"]) if not hubs.is_empty() else 0.0
					var ref_z: float = float(felder["bucht"]["z"]) if pk_k == "seepark" else float((hubs[0] as Dictionary)["z"]) if not hubs.is_empty() else 0.0
					var z_neu: Array[String] = _suche_park_zellen(s, pk_k, ref_x, ref_z, 8 if pk_k == "seepark" else 6)
					if z_neu.size() >= 3:
						ideen.append({"name": pk_k, "art": "park_neu", "k": pk_k, "ids": z_neu, "anzahl": mini(3, z_neu.size())})

			# Neue Einzelkraftwerke (inkl. feste Wasserstellen im Bergfluss)
			for k: String in bau_typen:
				var tk: Dictionary = RegelnDaten.ARTEN[k]
				var modell_k: String = String(tk.get("modell", k))
				if ohne.has(k) or ohne.has(modell_k):
					continue
				var braucht_sk: bool = tk.has("skill") and not (r2 and (k == "bat" or k == "wasser"))
				if braucht_sk and not RegelnDaten.hat_faehigkeit(s, String(tk["skill"])):
					continue
				if r2 and k == "wasser":
					for ws: Dictionary in Regeln.wasserstellen(s):
						if bool(ws.get("frei", false)):
							ideen.append({"name": String(ws["groesse"]), "art": "bau", "k": "wasser", "x": float(ws["x"]), "z": float(ws["z"])})
							break
					continue
				var lv0: int = int((tk["lv"] as Array)[0])
				var rmax: int = 56 if lv0 >= 1 else 26
				var score_art: String = "wind" if String(tk.get("src", "")) == "wind" else ("sonne" if String(tk.get("src", "")) == "solar" else "nah_hub")
				var sp_liste: Array = []
				for h_ort: Dictionary in hubs:
					if lv0 >= 1 and String(h_ort["k"]) != "uw" and String(h_ort["k"]) != "uw3":
						continue
					var p: Dictionary = _platz_nah(s, k, float(h_ort["x"]), float(h_ort["z"]), 9, rmax, score_art, float(h_ort["x"]), float(h_ort["z"]))
					if not p.is_empty():
						sp_liste.append(p)
				sp_liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["v"]) > float(b["v"]))
				for pi: int in range(mini(1 if r2 else 3, sp_liste.size())):
					var p: Dictionary = sp_liste[pi]
					ideen.append({"name": k, "art": "bau", "k": k, "x": float(p["x"]), "z": float(p["z"])})

			# Ringverbindungen zwischen UWs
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
					if aid < bid and RegelnLand.abstand(a, b) < float(sp[1]["max"]) * 0.9:
						var gibt_schon: bool = false
						for l: Dictionary in lines:
							var la: String = String(l["a"])
							var lb: String = String(l["b"])
							if (la == aid and lb == bid) or (la == bid and lb == aid):
								gibt_schon = true
								break
						if not gibt_schon:
							ideen.append({"name": "ring", "art": "ring", "a": aid, "b": bid})

			# Ueberlastete Leitungen per zweitem System (R6) oder Parallelleitung entlasten
			if not r2 or i % 2 == 0 or s.get("notfall", null) != null:
				var td: Dictionary = Regeln.heute(s)
				var td_lines: Array = td["line"]
				for li: int in range(lines.size()):
					var l: Dictionary = lines[li]
					var fluss_arr: Array = td_lines[li]
					var max_fl: float = 0.0
					for hv: float in fluss_arr:
						if absf(hv) > max_fl:
							max_fl = absf(hv)
					var cap_li: float = RegelnNetzwerk.leitungs_kapazitaet(s, l) if r2 else float(sp[int(l["v"])]["cap"])
					if max_fl > cap_li * 0.85:
						if r2 and int(l.get("sys", 1)) < 2 and not bool(l.get("kabel", 0)):
							ideen.append({"name": "sys2", "art": "sys2", "lid": int(l["id"])})
						else:
							ideen.append({"name": "zweite", "art": "zweite", "a": String(l["a"]), "b": String(l["b"]), "v": int(l["v"])})

			# Naechstes kaufbares Feld (in R2 inkl. Meerfeld bucht sobald off gelernt)
			var kauf_feld: String = ""
			var kauf_preis: float = 1e18
			var s_reich: Dictionary = s.duplicate(false)
			s_reich["cash"] = 1e9
			for fid: String in fids:
				var ft: String = String(felder[fid]["t"])
				if ft == "M" and (not r2 or not RegelnDaten.hat_faehigkeit(s, "off")):
					continue
				if Regeln.darf_feld(s_reich, fid).is_empty():
					var fp: float = float(felder[fid]["preis"])
					if fp < kauf_preis:
						kauf_preis = fp
						kauf_feld = fid

			var best: Dictionary = {}
			var budget_limit: float = maxf(float(s["cash"]) + 5500.0, 6500.0)
			for idee: Dictionary in ideen:
				if r2 and String(idee["art"]) == "bau":
					var bk_preis: float = Regeln.baukosten_fuer(s, String(idee["k"]))
					if bk_preis * 0.35 > budget_limit:
						continue
				var c: Dictionary = s_klein.duplicate(true)
				c["cash"] = 1e6
				if not _fuehre_idee_aus(c, idee):
					continue
				var cost: float = 1e6 - float(c["cash"])
				if cost <= 0.0:
					continue
				var g_val: float = _bewerte(_fertigstellen(c), r2) - b0
				var rendite: float = g_val / cost
				if best.is_empty() or rendite > float(best["r"]):
					best = {"idee": idee, "r": rendite, "cost": cost, "g": g_val}

			# Meerfeld bucht gezielt freischalten, sobald Offshore verfuegbar und bezahlbar
			if r2 and not own.has("bucht") and RegelnDaten.hat_faehigkeit(s, "off") and Regeln.darf_feld(s, "bucht").is_empty() and float(s["cash"]) > float(felder["bucht"]["preis"]) + 1200.0:
				Regeln.kaufe_feld(s, "bucht")

			# R5: Wartende Kunden auf eigenen Feldern erfassen (loest Henne-Ei-Blockade bei teurem Import / guenstigem Export)
			var wartende: Array = []
			var wartend_mw: float = 0.0
			if r2:
				for id_w: String in sites:
					var wo: Dictionary = sites[id_w]
					var wt_w: Dictionary = RegelnDaten.ARTEN[wo["k"]]
					if own.has(wo["f"]) and String(wt_w["t"]) == "c" and not bool(wo.get("linkd", 0)) and not bool(wo.get("gekuendigt", 0)) and int(wo.get("m", 0)) <= sm:
						var wmw: float = float(wo.get("mw", 2.0))
						wartende.append({"id": id_w, "mw": wmw})
						wartend_mw += wmw
				wartende.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["mw"]) < float(b["mw"]))

			var gehandelt: bool = false
			var res_now: Dictionary = Regeln.reserve(s) if r2 else {}
			var res_mw: float = float(res_now.get("reserve", 5.0)) if r2 else 5.0
			var bil_now: Dictionary = Regeln.bilanz(s, 19.0, false) if r2 else {}
			# Mittlere eigene Erzeugung (inkl. Wind/Solar/Wasser) minus mittlerer Bedarf: zeigt, ob wir guenstig selbst liefern
			var mittel_ueber: float = (float(bil_now.get("mittel", 0.0)) - float(bil_now.get("bedarf_max", 0.0))) if r2 else 5.0

			# Bei akutem Engpass / Notfall zuerst ueberlastete Leitung doppeln, bevor Geld anderswo gebunden wird
			if r2 and (res_mw < 0.5 or s.get("notfall", null) != null) and float(s["cash"]) > 250.0:
				for idee_z: Dictionary in ideen:
					if String(idee_z["art"]) == "zweite":
						if _fuehre_idee_aus(s, idee_z, r4_stats):
							gehandelt = true
							break

			# Wenn wartender Kunde sofort ins Netz passt (Reserve ok + genug eigene mittlere Erzeugung): direkt anschliessen
			if r2 and not gehandelt and not wartende.is_empty() and res_mw >= 1.5:
				var wk0: Dictionary = wartende[0]
				var wk0_mw: float = float(wk0["mw"]) * 1.15
				var wk0_pr: float = float(RegelnDaten.ARTEN[sites[String(wk0["id"])]["k"]].get("pr", 160.0))
				var braucht_viel_eigen: bool = wk0_pr < 140.0 or wk0_mw >= 8.0
				var eigen_ok: bool = (mittel_ueber >= wk0_mw * 0.70) if braucht_viel_eigen else (mittel_ueber + 3.0 >= wk0_mw * 0.55)
				if res_mw >= maxf(0.8, wk0_mw * 0.75) and eigen_ok and float(s["cash"]) > 350.0:
					if _verbinde(s, sites[String(wk0["id"])], r4_stats):
						gehandelt = true

			if not gehandelt and not best.is_empty() and float(best["r"]) > lim and (not r2 or res_mw >= 0.0 or String(best["idee"]["art"]) == "sys2" or String(best["idee"]["art"]) == "zweite"):
				var best_idee: Dictionary = best["idee"]
				# Grossen/guenstigen Industriekunden (z. B. Stahlwerk 114 EUR) nicht auf teuren Dauer-Import oder reine Gaslast haengen
				var skip_import_con: bool = false
				if r2 and String(best_idee["art"]) == "con":
					var co_b: Dictionary = sites[String(best_idee["id"])]
					if String(RegelnDaten.ARTEN[co_b["k"]]["t"]) == "c":
						var cmw_b: float = float(co_b.get("mw", 2.0)) * 1.15
						var cpr_b: float = float(RegelnDaten.ARTEN[co_b["k"]].get("pr", 160.0))
						if res_mw < 1.5 or ((cpr_b < 140.0 or cmw_b >= 8.0) and mittel_ueber < cmw_b * 0.60):
							skip_import_con = true
				if not skip_import_con:
					var dar_pk: bool = (s["loans"] as Array).size() < 5
					if r2 and dar_pk and String(best_idee["art"]) == "bau":
						var p_ang_b: Dictionary = Regeln.projektangebot(s, String(best_idee["k"]), float(best_idee["x"]), float(best_idee["z"]))
						if bool(p_ang_b.get("moeglich", false)) and (float(s["cash"]) < float(best["cost"]) + 900.0 or int(r4_stats["projektkredite"]) < 2):
							if float(s["cash"]) > float(p_ang_b["eigenanteil"]) + need:
								best_idee = best_idee.duplicate()
								best_idee["mit_projekt"] = true
								if _fuehre_idee_aus(s, best_idee, r4_stats):
									gehandelt = true
					if not gehandelt:
						if float(s["cash"]) < float(best["cost"]) + need and float(best["r"]) > 0.04:
							_finanziere_wenn_noetig(s, float(best["cost"]) + need)
						if float(s["cash"]) > float(best["cost"]) + need:
							_fuehre_idee_aus(s, best_idee, r4_stats)
							gehandelt = true
						else:
							letzter_sparmonat = i
			if not gehandelt and r2 and not ideen.is_empty():
				var umw_now: Dictionary = Regeln.umwelt(s)
				var co2_knapp: bool = float(umw_now.get("grenzwert", 0.0)) > 0.0 and float(umw_now.get("co2_je_mwh", 0.0)) > float(umw_now.get("grenzwert", 0.0)) * 0.85
				# Gesicherte Leistung NUR erzwingen, wenn echte Flauten-Reserve (inkl. Import) knapp ist!
				var braucht_gesichert: bool = res_mw < 1.8
				var braucht_eigen: bool = mittel_ueber < -1.5
				var ziel_kunde: Dictionary = wartende[0] if not wartende.is_empty() else {}
				var kunde_mw: float = float(ziel_kunde.get("mw", 0.0)) * 1.15
				var kunde_passt: bool = not ziel_kunde.is_empty() and res_mw >= maxf(0.8, kunde_mw * 0.75) and mittel_ueber + 2.5 >= kunde_mw * 0.60

				# 1. Wenn wir genug eigene Erzeugung + Reserve fuer einen wartenden Kunden haben: direkt anschliessen
				if kunde_passt and not braucht_gesichert:
					var kid: String = String(ziel_kunde["id"])
					if float(s["cash"]) > 350.0 and _verbinde(s, sites[kid], r4_stats):
						gehandelt = true

				# 2. Wenn Reserve knapp ist, wir zu viel teuer importieren ODER fuer den naechsten Kunden Erzeugung brauchen
				if not gehandelt and (braucht_gesichert or braucht_eigen or not ziel_kunde.is_empty()):
					# Zuerst ueberlastete Leitung per 2. System oder Doppelleitung entlasten
					if res_mw < 0.8:
						for idee: Dictionary in ideen:
							var art_z: String = String(idee["art"])
							if (art_z == "sys2" or art_z == "zweite") and float(s["cash"]) > 300.0:
								if _fuehre_idee_aus(s, idee, r4_stats):
									gehandelt = true
									break
					# Passendes Kraftwerk suchen: gesichert NUR bei knapper Flauten-Reserve, sonst guenstige Erneuerbare (Parks/Wasser)!
					if not gehandelt:
						var ges_vorzug: bool = braucht_gesichert and not co2_knapp
						var best_kw: Dictionary = {}
						var best_kw_score: float = -1e18
						for idee: Dictionary in ideen:
							var iart: String = String(idee["art"])
							if iart != "bau" and iart != "ausbau" and iart != "park_neu" and iart != "park_bau":
								continue
							var k_test: String = ""
							if iart == "bau" or iart == "park_neu":
								k_test = String(idee.get("k", ""))
							elif iart == "park_bau":
								k_test = String(sites[String(idee["id"])]["k"])
							else:
								k_test = String(RegelnDaten.ARTEN[sites[String(idee["id"])]["k"]].get("naechste", ""))
							if k_test.is_empty() or not RegelnDaten.ARTEN.has(k_test):
								continue
							var tk_t: Dictionary = RegelnDaten.ARTEN[k_test]
							var src_t: String = String(tk_t.get("src", ""))
							var ist_fossil: bool = (src_t == "gas" or src_t == "kohle" or src_t == "braun" or src_t == "oel")
							if co2_knapp and ist_fossil:
								continue
							var ist_sicher: bool = (src_t == "gas" or src_t == "wasser" or src_t == "kohle" or src_t == "braun" or src_t == "bio" or src_t == "geo" or src_t == "oel" or src_t == "atom" or src_t == "bat" or src_t == "psw")
							if ges_vorzug and not ist_sicher:
								continue
							var k_cost: float = 0.0
							var mw_neu: float = 0.0
							if iart == "bau":
								k_cost = Regeln.baukosten_fuer(s, k_test)
								mw_neu = float(tk_t.get("mw", 5.0))
							elif iart == "ausbau":
								k_cost = Regeln.ausbaukosten(s, sites[String(idee["id"])])
								mw_neu = maxf(2.0, float(tk_t.get("mw", 5.0)) - float(RegelnDaten.ARTEN[sites[String(idee["id"])]["k"]].get("mw", 0.0)))
							elif iart == "park_neu":
								var anz_n: int = int(idee.get("anzahl", 3))
								var pw_n: Dictionary = RegelnParks.park_werte(s, k_test)
								k_cost = RegelnR2.baukosten_fuer(s, k_test) + RegelnParks.kosten_je_anlage(s, k_test) * float(anz_n)
								mw_neu = float(pw_n["mw"]) * float(anz_n)
							else:
								var anz_b: int = int(idee.get("anzahl", 3))
								var pw_b: Dictionary = RegelnParks.park_werte(s, k_test)
								k_cost = RegelnParks.kosten_je_anlage(s, k_test) * float(anz_b)
								mw_neu = float(pw_b["mw"]) * float(anz_b)
							if k_cost > maxf(float(s["cash"]) + 5500.0, 6500.0):
								continue
							var score_kw: float = mw_neu / maxf(200.0, k_cost) * 1000.0
							if src_t == "wasser" or src_t == "geo":
								score_kw *= 1.80
							elif src_t == "wind":
								score_kw *= (2.05 if k_test == "seepark" else 1.80)
							elif src_t == "solar":
								score_kw *= 1.30
							elif src_t == "gas":
								score_kw *= (1.20 if ges_vorzug else 0.45)
							elif src_t == "kohle" or src_t == "braun":
								score_kw *= 0.35
							elif src_t == "bat":
								score_kw *= 0.65
							if score_kw > best_kw_score:
								best_kw_score = score_kw
								best_kw = {"idee": idee, "cost": k_cost, "k": k_test}
						if not best_kw.is_empty():
							var kw_idee: Dictionary = best_kw["idee"]
							var kw_cost: float = float(best_kw["cost"])
							if String(kw_idee["art"]) == "bau" and (s["loans"] as Array).size() < 5:
								var p_knapp: Dictionary = Regeln.projektangebot(s, String(kw_idee["k"]), float(kw_idee["x"]), float(kw_idee["z"]))
								if bool(p_knapp.get("moeglich", false)) and float(s["cash"]) > float(p_knapp["eigenanteil"]) + 350.0:
									var id_p: Dictionary = kw_idee.duplicate()
									id_p["mit_projekt"] = true
									if _fuehre_idee_aus(s, id_p, r4_stats):
										gehandelt = true
							if not gehandelt:
								if float(s["cash"]) < kw_cost + 450.0 and (braucht_gesichert or (s["loans"] as Array).size() < 4):
									_finanziere_wenn_noetig(s, kw_cost + 450.0)
								if float(s["cash"]) > kw_cost + 250.0 and _fuehre_idee_aus(s, kw_idee, r4_stats):
									gehandelt = true

				# 3. Fallback: kleiner profitabler Anschluss
				if not gehandelt and not best.is_empty() and float(best["r"]) > 0.012 and String(best["idee"]["art"]) == "con":
					var co_fb: Dictionary = sites[String(best["idee"]["id"])]
					var cmw_fb: float = float(co_fb.get("mw", 2.0)) * 1.15
					if mittel_ueber + 3.0 >= cmw_fb * 0.55 and float(s["cash"]) > float(best["cost"]) + need and _fuehre_idee_aus(s, best["idee"], r4_stats):
						gehandelt = true

			# R2: Bei >= 2 Umspannwerken eine Ringverbindung fuer Sturmsicherheit anlegen
			if r2 and not gehandelt and float(s["cash"]) > 1200.0:
				for idee_r: Dictionary in ideen:
					if String(idee_r["art"]) == "ring":
						if _fuehre_idee_aus(s, idee_r, r4_stats):
							gehandelt = true
							break

			# Feld-Expansion: erst kaufen, wenn laufende Felder weitgehend angeschlossen sind (kein Blindkauf bei wartenden Kunden)
			if r2 and not gehandelt and not kauf_feld.is_empty() and wartend_mw <= 2.5 and res_mw >= 0.0 and (s["loans"] as Array).size() < 5:
				var min_puffer: float = 650.0 if ist_mensch else 1050.0
				if ist_mensch and float(s["cash"]) < kauf_preis + min_puffer and float(s["cash"]) > 600.0 and int(s["st"]["orte"]) >= own.size() * 2:
					_finanziere_wenn_noetig(s, kauf_preis + min_puffer)
				if float(s["cash"]) > kauf_preis + min_puffer:
					if ist_mensch or int(s["st"]["orte"]) >= (own.size() * 2):
						Regeln.kaufe_feld(s, kauf_feld)
						gehandelt = true
			elif not r2 and not gehandelt and not kauf_feld.is_empty() and float(s["cash"]) > kauf_preis + 800.0:
				Regeln.kaufe_feld(s, kauf_feld)

		var h_idx: int = (s["hist"] as Array).size()
		var ev_m: Array = Regeln.monat_weiter(s)
		if int(opt.get("trace_seed", -1)) == seed_wert and (i < 12 or i >= 48 or float((s["hist"][h_idx] as Dictionary)["pf"]) < -100.0):
			var he_t: Dictionary = s["hist"][h_idx]
			var nf_t: Variant = s.get("notfall", null)
			var nf_str: String = ""
			if nf_t is Dictionary:
				nf_str = " NF(%s %.1fMW %s)" % [String((nf_t as Dictionary).get("ursache", "")), float((nf_t as Dictionary).get("fehlt_mw", 0.0)), String((nf_t as Dictionary).get("wahl", "offen"))]
			var res_t: Dictionary = Regeln.reserve(s) if r2 else {}
			var ein_t: Dictionary = he_t.get("einnahmen", {})
			var aus_t: Dictionary = he_t.get("ausgaben", {})
			print("M%02d cash=%6.0f pf=%5.0f [str=%.0f exp=%.0f | fu=%.0f co2=%.0f imp=%.0f up=%.0f zn=%.0f tl=%.0f umw=%.0f ausf=%.0f] K=%d F=%d%s" % [
				i, float(s["cash"]), float(he_t["pf"]),
				float(ein_t.get("strom", 0.0)), float(ein_t.get("export", 0.0)),
				float(aus_t.get("brennstoff", 0.0)), float(aus_t.get("co2", 0.0)),
				float(aus_t.get("import", 0.0)), float(aus_t.get("unterhalt", 0.0)),
				float(aus_t.get("zinsen", 0.0)), float(aus_t.get("tilgung", 0.0)),
				float(aus_t.get("umwelt", 0.0)), float(aus_t.get("ausfall", 0.0)),
				int(s["st"]["orte"]), (s["own"] as Array).size(), nf_str
			])
		if r2:
			var m_pt_ev: int = 0
			for ev_e: Dictionary in ev_m:
				var et_m: String = String(ev_e.get("t", ""))
				if et_m == "kunde_kuendigt":
					r5_stats["kuendigungen"] = int(r5_stats["kuendigungen"]) + 1
					if i >= 36 and i < 84:
						j47_kuend += 1
				elif et_m == "ziel":
					m_pt_ev += int(ev_e.get("pt", 0))
			pt_je_monat.append(m_pt_ev)
			var ra_m: float = float((s["hist"][h_idx].get("ausgaben", {}) as Dictionary).get("reserve", 0.0))
			res_abg_ges += ra_m
			if i >= 36 and i < 84:
				j47_min_cash = minf(j47_min_cash, float(s["cash"]))
				j47_res_abg += ra_m
				var mgl_cnt: int = Regeln.mangel(s).size()
				j47_mangel_max = maxi(j47_mangel_max, mgl_cnt)
			if i == 95:
				frei_alt_j8 = _freie_flaeche_alt(s)
		var q_eintrag: Dictionary = s["hist"][h_idx]
		var q_u: float = float(q_eintrag["U"])
		var q_e: float = float(q_eintrag["E"])
		letzter_fehlstrom = q_u
		if i >= 12 and i < 24:
			pf_j2_sum += float(q_eintrag["pf"])
			pf_j2_cnt += 1
		if i == 23:
			pt_j2 = int((s["st"] as Dictionary).get("ges_pt", (s["ms"] as Dictionary).size()))
		if r2 and fruehester_zweig < 0:
			var z_voll: Dictionary = {}
			for k_sk: Dictionary in RegelnEntwicklung.BAUM:
				var zw: String = String(k_sk["zweig"])
				if not z_voll.has(zw):
					z_voll[zw] = true
				if not RegelnDaten.hat_faehigkeit(s, String(k_sk["id"])):
					z_voll[zw] = false
			for zw: String in z_voll:
				if bool(z_voll[zw]):
					fruehester_zweig = i + 1
					break
		u_ges += q_u
		q_ges += q_e
		jahr_u += q_u
		jahr_e += q_e
		if q_u > 0.05:
			aus_ges += 1
			jahr_aus += 1
			if i >= 36 and i < 84:
				j47_aus += 1
		if float(s["cash"]) < 2000.0:
			letzter_knapp_2000 = i

		if i % 12 == 11:
			nf_fenster_max_j = maxi(nf_fenster_max_j, nf_fenster_jahr)
			jahre.append({
				"jahr": int(i / 12) + 1,
				"cash": float(s["cash"]),
				"kunden": int(s["st"]["orte"]),
				"mw": float(s["st"]["mw"]),
				"aus": jahr_aus,
				"u_proz": (jahr_u / jahr_e * 100.0) if jahr_e > 0.0 else 0.0,
				"felder": (s["own"] as Array).size(),
				"ziele": (s["ms"] as Dictionary).size(),
				"nf_fenster": nf_fenster_jahr,
			})
			jahr_aus = 0
			jahr_u = 0.0
			jahr_e = 0.0
			nf_fenster_jahr = 0

	if r2 and frei_alt_j8 < 0.0:
		frei_alt_j8 = _freie_flaeche_alt(s)
	var max_pt_6m: int = 0
	for pi_6: int in range(pt_je_monat.size()):
		var s6: int = 0
		for pj_6: int in range(maxi(0, pi_6 - 5), pi_6 + 1):
			s6 += pt_je_monat[pj_6]
		max_pt_6m = maxi(max_pt_6m, s6)
	var j47_schwierig: bool = j47_min_cash < 1500.0 or j47_res_abg > 200.0 or j47_mangel_max >= 2 or j47_kuend >= 1 or j47_aus >= 4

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
		"ausgebaut": int(s["st"].get("ausgebaut", 0)),
		"modernisiert": int(s["st"].get("modernisiert", 0)),
		"hat_meer": (s["own"] as Array).has("bucht"),
		"pt_j2": pt_j2,
		"pt_j8": int((s["st"] as Dictionary).get("ges_pt", (s["ms"] as Dictionary).size())),
		"pf_j2": pf_j2_sum / float(pf_j2_cnt) if pf_j2_cnt > 0 else 0.0,
		"fruehester_zweig": fruehester_zweig,
		"abzweige": int(r4_stats["abzweige"]),
		"oekostrom": int(r4_stats["oekostrom"]),
		"auftraege": int(r4_stats["auftraege"]),
		"projektkredite": int(r4_stats["projektkredite"]),
		"parks": int(r4_stats["parks"]),
		"park_anlagen": int(r4_stats["park_anlagen"]),
		"sys2": int(r4_stats["sys2"]),
		"abschaltvertraege": abschalt_cnt,
		"mod_geplant": mod_geplant_cnt,
		"res_abg_ges": res_abg_ges,
		"nf_fenster_ges": nf_fenster_ges,
		"nf_fenster_max_j": nf_fenster_max_j,
		"frei_alt_j8": frei_alt_j8,
		"max_pt_6m": max_pt_6m,
		"j47_schwierig": j47_schwierig,
		"j47_min_cash": j47_min_cash if j47_min_cash < 1e17 else float(s["cash"]),
		"j47_res_abg": j47_res_abg,
		"importvertraege": int(r5_stats["importvertraege"]),
		"netz_ausbau": int(r5_stats["netz_ausbau"]),
		"abregelung": int(r5_stats["abregelung"]),
		"notstrom": int(r5_stats["notstrom"]),
		"abschalten": int(r5_stats["abschalten"]),
		"kuendigungen": int(r5_stats["kuendigungen"]),
		"lizenz_verlust": String(s.get("over_grund", "")) == "lizenz_verlust",
		"jahre": jahre,
	}


static func _behandle_notfall(s: Dictionary, r5_stats: Dictionary) -> void:
	var nf_v: Variant = s.get("notfall", null)
	if not (nf_v is Dictionary) or bool((nf_v as Dictionary).get("entschieden", false)):
		return
	var opt: Dictionary = Regeln.notfall_optionen(s)
	if not bool(opt.get("aktiv", false)):
		return
	var ns: Dictionary = opt["notstrom"]
	var ist_hart: bool = String(s.get("schwierigkeit", "normal")) == "hart"
	if bool(ns["moeglich"]) and (ist_hart or float(s["cash"]) >= float(ns["kosten"]) - 1050.0):
		if Regeln.notfall_entscheide(s, "notstrom"):
			r5_stats["notstrom"] = int(r5_stats["notstrom"]) + 1
			return
	var abs_d: Dictionary = opt["abschalten"]
	var orte_opt: Array = (abs_d["orte"] as Array).duplicate()
	orte_opt.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a["kuendigt_bei"]) - int(a["ausfaelle_bisher"])
		var rb: int = int(b["kuendigt_bei"]) - int(b["ausfaelle_bisher"])
		if ra != rb:
			return ra > rb
		return float(a["entschaedigung"]) < float(b["entschaedigung"])
	)
	var ben: float = float(abs_d["benoetigt_mw"])
	var wahl: Array = []
	var sum_mw: float = 0.0
	for oe: Dictionary in orte_opt:
		wahl.append(String(oe["id"]))
		sum_mw += float(oe["mw"])
		if sum_mw >= ben - 0.05:
			break
	var vor_kuend: int = 0
	for sid_k: String in s["sites"]:
		if bool((s["sites"][sid_k] as Dictionary).get("gekuendigt", 0)):
			vor_kuend += 1
	if Regeln.notfall_entscheide(s, "abschalten", wahl):
		r5_stats["abschalten"] = int(r5_stats["abschalten"]) + 1
		var nach_kuend: int = 0
		for sid_k: String in s["sites"]:
			if bool((s["sites"][sid_k] as Dictionary).get("gekuendigt", 0)):
				nach_kuend += 1
		if nach_kuend > vor_kuend:
			r5_stats["kuendigungen"] = int(r5_stats["kuendigungen"]) + (nach_kuend - vor_kuend)


static func _verwalte_handel_r5(s: Dictionary, r5_stats: Dictionary) -> void:
	var na: Dictionary = Regeln.netzanschluss(s)
	var ausb: Dictionary = na.get("ausbau", {})
	var res: Dictionary = Regeln.reserve(s)
	if bool(ausb.get("moeglich", false)) and (s["own"] as Array).size() >= 2 and int(s["st"]["orte"]) >= 5 and float(s["cash"]) > float(ausb.get("kosten", 0.0)) + 2500.0 and float(res.get("reserve", 10.0)) < 4.0:
		var oid: String = String(ausb.get("ort_id", ""))
		if not oid.is_empty() and s["sites"].has(oid) and Regeln.baue_aus(s, s["sites"][oid]):
			r5_stats["netz_ausbau"] = int(r5_stats["netz_ausbau"]) + 1
	if float(res.get("reserve", 10.0)) < 1.0 and float(s["cash"]) > 1000.0:
		var vts: Array[Dictionary] = Regeln.importvertraege(s)
		var hat_aktiv: bool = false
		for vt: Dictionary in vts:
			if bool(vt.get("aktiv", false)):
				hat_aktiv = true
				break
		if not hat_aktiv:
			for vt: Dictionary in vts:
				if bool(vt.get("freigeschaltet", false)):
					if Regeln.schliesse_importvertrag(s, String(vt["id"])):
						r5_stats["importvertraege"] = int(r5_stats["importvertraege"]) + 1
						break


static func _verwalte_abregelung_r5(s: Dictionary, r5_stats: Dictionary) -> void:
	var erneuerbar: Array = []
	for id: String in s.get("sites", {}):
		var o: Dictionary = s["sites"][id]
		if String(o.get("st", "")) != "ok":
			continue
		var src: String = String(RegelnDaten.ARTEN[o["k"]].get("src", ""))
		if src == "wind" or src == "solar":
			erneuerbar.append(o)
	if erneuerbar.size() < 2:
		return
	erneuerbar.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("q", 0.8)) < float(b.get("q", 0.8))
	)
	var schwach: Dictionary = erneuerbar[0]
	var stark: Dictionary = erneuerbar[-1]
	if String(schwach.get("abregeln", "normal")) != "zuerst":
		if Regeln.setze_abregelung(s, String(schwach["id"]), "zuerst"):
			r5_stats["abregelung"] = int(r5_stats["abregelung"]) + 1
	if String(stark.get("abregeln", "normal")) != "zuletzt":
		if Regeln.setze_abregelung(s, String(stark["id"]), "zuletzt"):
			r5_stats["abregelung"] = int(r5_stats["abregelung"]) + 1


static func _median_float(werte: Array[float]) -> float:
	if werte.is_empty():
		return 0.0
	werte.sort()
	var mid: int = int(werte.size() / 2)
	if werte.size() % 2 == 1:
		return werte[mid]
	return (werte[mid - 1] + werte[mid]) * 0.5


static func _drucke_bericht(ergs: Array, monate: int, rw: int, schw: String, stil: String, dauer_s: float) -> void:
	var n: int = ergs.size()
	var n_jahre: int = int(monate / 12)
	print("=== Spieler R%d (%s, %s): %d Spiele x %d Monate auf %s (%.1f s) ===" % [rw, schw, stil, n, monate, String(RegelnLand.karte().get("id", "buchtal2")), dauer_s])
	var pleiten: int = 0
	var meer_cnt: int = 0
	var ausb_sum: int = 0
	var mod_sum: int = 0
	var pt2_list: Array[float] = []
	var pt8_list: Array[float] = []
	var pf2_list: Array[float] = []
	var knapp_monate: Array[int] = []
	for r: Dictionary in ergs:
		if bool(r["over"]):
			pleiten += 1
		if bool(r["hat_meer"]):
			meer_cnt += 1
		ausb_sum += int(r["ausgebaut"])
		mod_sum += int(r["modernisiert"])
		if int(r["pt_j2"]) > 0:
			pt2_list.append(float(r["pt_j2"]))
		pt8_list.append(float(r["pt_j8"]))
		if float(r["pf_j2"]) != 0.0:
			pf2_list.append(float(r["pf_j2"]))
		var ab_m: int = int(r["ab_nicht_knapp_monat"])
		if ab_m > 0:
			knapp_monate.append(ab_m)
		print("Seed %4d | %6s | Geld %8.0f | %2d K | %5.1f MW | Aus %2d (%4.1f%%) | %d F | %2d Z | Ausb %d Mod %d Meer=%s" % [
			int(r["seed"]), "PLEITE" if bool(r["over"]) else "ok", float(r["cash"]),
			int(r["kunden"]), float(r["mw"]), int(r["aus"]), float(r["u_proz"]),
			int(r["felder"]), int(r["ziele"]), int(r["ausgebaut"]), int(r["modernisiert"]), str(r["hat_meer"]),
		])

	print("\nJahr | Geld Med | Geld Avg | Kunden | Spitze MW | Aus/J | Fehlstrom | Felder")
	var max_med_cash: float = -1e18
	for j: int in range(n_jahre):
		var c_list: Array[float] = []
		var c_sum: float = 0.0
		var k_sum: float = 0.0
		var m_sum: float = 0.0
		var a_sum: float = 0.0
		var u_sum: float = 0.0
		var f_sum: float = 0.0
		var cnt: int = 0
		for r: Dictionary in ergs:
			var js: Array = r["jahre"]
			if j < js.size():
				var jd: Dictionary = js[j]
				c_list.append(float(jd["cash"]))
				c_sum += float(jd["cash"])
				k_sum += float(jd["kunden"])
				m_sum += float(jd["mw"])
				a_sum += float(jd["aus"])
				u_sum += float(jd["u_proz"])
				f_sum += float(jd["felder"])
				cnt += 1
		if cnt > 0:
			var med_c: float = _median_float(c_list)
			if med_c > max_med_cash:
				max_med_cash = med_c
			print("%4d | %8.0f | %8.0f | %6.1f | %9.1f | %5.2f | %8.2f%% | %6.2f" % [
				j + 1, med_c, c_sum / float(cnt), k_sum / float(cnt),
				m_sum / float(cnt), a_sum / float(cnt), u_sum / float(cnt), f_sum / float(cnt),
			])

	knapp_monate.sort()
	var med_knapp: int = knapp_monate[int(knapp_monate.size() / 2)] if not knapp_monate.is_empty() else -1
	var med_pt2: float = _median_float(pt2_list)
	var med_pt8: float = _median_float(pt8_list)
	var med_pf2: float = _median_float(pf2_list)
	var min_zweig: int = -1
	var abz_sum: int = 0
	var oeko_sum: int = 0
	var auf_sum: int = 0
	var pk_sum: int = 0
	var impvt_sum: int = 0
	var netza_sum: int = 0
	var abreg_sum: int = 0
	var notst_sum: int = 0
	var absch_sum: int = 0
	var kuend_sum: int = 0
	var liz_sum: int = 0
	var nf_ges_sum: int = 0
	var nf_max_alle: int = 0
	var frei_alt_list: Array[float] = []
	var max_pt_6m_alle: int = 0
	var parks_sum: int = 0
	var park_anl_sum: int = 0
	var sys2_sum: int = 0
	var abschv_sum: int = 0
	var modpl_sum: int = 0
	var res_abg_sum: float = 0.0
	var j47_schw_cnt: int = 0
	var j47_gefangen_cnt: int = 0
	for r: Dictionary in ergs:
		var fz: int = int(r.get("fruehester_zweig", -1))
		if fz > 0 and (min_zweig < 0 or fz < min_zweig):
			min_zweig = fz
		abz_sum += int(r.get("abzweige", 0))
		oeko_sum += int(r.get("oekostrom", 0))
		auf_sum += int(r.get("auftraege", 0))
		pk_sum += int(r.get("projektkredite", 0))
		impvt_sum += int(r.get("importvertraege", 0))
		netza_sum += int(r.get("netz_ausbau", 0))
		abreg_sum += int(r.get("abregelung", 0))
		notst_sum += int(r.get("notstrom", 0))
		absch_sum += int(r.get("abschalten", 0))
		kuend_sum += int(r.get("kuendigungen", 0))
		if bool(r.get("lizenz_verlust", false)):
			liz_sum += 1
		nf_ges_sum += int(r.get("nf_fenster_ges", 0))
		nf_max_alle = maxi(nf_max_alle, int(r.get("nf_fenster_max_j", 0)))
		if float(r.get("frei_alt_j8", -1.0)) >= 0.0:
			frei_alt_list.append(float(r["frei_alt_j8"]))
		max_pt_6m_alle = maxi(max_pt_6m_alle, int(r.get("max_pt_6m", 0)))
		parks_sum += int(r.get("parks", 0))
		park_anl_sum += int(r.get("park_anlagen", 0))
		sys2_sum += int(r.get("sys2", 0))
		abschv_sum += int(r.get("abschaltvertraege", 0))
		modpl_sum += int(r.get("mod_geplant", 0))
		res_abg_sum += float(r.get("res_abg_ges", 0.0))
		if bool(r.get("j47_schwierig", false)):
			j47_schw_cnt += 1
			if not bool(r["over"]):
				j47_gefangen_cnt += 1
	var nf_avg_jahr: float = float(nf_ges_sum) / maxf(1.0, float(n * n_jahre))
	var med_frei_alt: float = _median_float(frei_alt_list)
	print("\nZusammenfassung R%d (%s, %s): Pleiten %d/%d | Max Median-Kasse %.0f Tsd. EUR | Meer %d/%d | Ausbauten %d | Mod %d | Pt J2=%.1f J8=%.1f | Gewinn J2=%.0f | Zweig voll ab M %d | Nicht knapp ab M %d | R4: Abzw %d, Oeko %d, Auftr %d, ProjKr %d | R5: ImpVt %d, NetzA %d, Abreg %d, Notst %d, Absch %d, Kuend %d, Liz %d" % [
		rw, schw, stil, pleiten, n, max_med_cash, meer_cnt, n, ausb_sum, mod_sum, med_pt2, med_pt8, med_pf2, min_zweig, med_knapp, abz_sum, oeko_sum, auf_sum, pk_sum, impvt_sum, netza_sum, abreg_sum, notst_sum, absch_sum, kuend_sum, liz_sum,
	])
	print("Runde-6-KPIs (%s, %s): Notfallfenster/J Schnitt=%.2f Max=%d (Ziel <=2 / <1) | Frei Startgebiet J8=%.1f%% (Ziel >=25%%) | Max Pt/6M=%d (Ziel <=3) | Parks=%d (%d Anl.) Sys2=%d AbschV=%d ModPl=%d | ResAbg=%.0f Tsd. EUR | J4-7 schwierig=%d/%d (gefangen=%d)" % [
		schw, stil, nf_avg_jahr, nf_max_alle, med_frei_alt, max_pt_6m_alle, parks_sum, park_anl_sum, sys2_sum, abschv_sum, modpl_sum, res_abg_sum / maxf(1.0, float(n)), j47_schw_cnt, n, j47_gefangen_cnt,
	])


static func _pruefe_reiner_rohstoffverkauf(schw: String, monate: int) -> void:
	# Prueft, ob reiner Rohstoffverkauf (ohne weitere Kunden anzuschliessen) jemals besser ist als Strom zu liefern.
	var s: Dictionary = Regeln.neues_spiel(77, 2, schw)
	s["own"] = ["alt", "revier", "kueste"]
	for sk_id: String in ["tagebau_sk", "bergwerk_sk", "gasfeld_sk", "hafenhandel"]:
		s["sk"][sk_id] = 1
	s["cash"] = 6000.0
	# Baue 1 Tagebau, 1 Gasfeld, 1 Kohlehafen und verkaufe alles
	var hat_tb: bool = false
	for gx: int in range(44, 72, 4):
		for gz: int in range(-8, 20, 4):
			if Regeln.darf_bauen(s, "tagebau", float(gx), float(gz)).is_empty():
				Regeln.baue(s, "tagebau", float(gx), float(gz))
				hat_tb = true
				break
		if hat_tb:
			break
	var hat_gf: bool = false
	for gx: int in range(-24, 4, 4):
		for gz: int in range(4, 24, 4):
			if Regeln.darf_bauen(s, "gasfeld", float(gx), float(gz)).is_empty():
				Regeln.baue(s, "gasfeld", float(gx), float(gz))
				hat_gf = true
				break
		if hat_gf:
			break
	var hat_hf: bool = false
	for gx: int in range(0, 60, 4):
		for gz: int in range(-72, -16, 4):
			if Regeln.darf_bauen(s, "kohlehafen", float(gx), float(gz)).is_empty():
				Regeln.baue(s, "kohlehafen", float(gx), float(gz))
				hat_hf = true
				break
		if hat_hf:
			break
	for r: String in RegelnRohstoffe.LISTE:
		Regeln.setze_rohstoffhandel(s, r, "alles")
	for _m: int in range(monate):
		if bool(s["over"]):
			break
		Regeln.monat_weiter(s)
	var pf_sum: float = 0.0
	for h: Dictionary in s["hist"]:
		pf_sum += float(h["pf"])
	var pf_avg: float = pf_sum / float(maxi(1, (s["hist"] as Array).size()))
	print("=== Rohstoffverkauf-Test (%s, %d Monate): Endkasse %.0f Tsd. EUR | Avg Gewinn/Monat %.1f Tsd. EUR | Pleite=%s ===" % [
		schw, (s["hist"] as Array).size(), float(s["cash"]), pf_avg, str(bool(s["over"])),
	])
