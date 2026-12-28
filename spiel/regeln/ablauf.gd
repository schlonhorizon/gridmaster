# Spielstart, Wetter, Sturm und Monatswechsel.
class_name RegelnAblauf
extends RefCounted


static func wetter(s: Dictionary, m: int) -> Dictionary:
	var q: int = RegelnDaten.jahreszeit(m)
	var w: float = RegelnLand.clamp64(RegelnDaten.WIND_MITTEL[q] + (RegelnLand.zufall(s) - 0.5) * 0.4, 0.1, 0.9)
	var ph: float = RegelnLand.zufall(s) * 24.0
	var a: float = 0.1 + RegelnLand.zufall(s) * 0.16
	var wind_arr: Array[float] = []
	wind_arr.resize(24)
	for i: int in range(24):
		var fi: float = float(i)
		var val: float = w + a * sin((fi + ph) / 24.0 * 6.283) + a * 0.5 * sin((fi + ph) / 9.0 * 6.283)
		wind_arr[i] = RegelnLand.runde_stellen(RegelnLand.clamp64(val, 0.02, 1.0), 3)
	var sonne_val: float = RegelnLand.runde_stellen(0.6 + RegelnLand.zufall(s) * 0.4, 2)
	var o: Dictionary = {
		"wind": wind_arr,
		"sun": sonne_val,
		"cold": 1.0,
	}
	var r2: bool = RegelnR2.ist_r2(s)
	var in_jahr1_r2: bool = r2 and m < 12
	var quartal_id: int = int(m / 3)
	var quartal_frei: bool = (not r2) or int(s.get("letztes_ereignis_quartal", -10)) != quartal_id
	if r2:
		# Runde 6: Stuerme fruehestens ab Jahr 3 (m >= 24), im Schnitt alle 2-3 Jahre, max. 1 grosses Ereignis/Quartal.
		var naechster_st: int = int(s.get("naechster_sturm", 31))
		if m >= 24 and m % 12 == 7 and m >= naechster_st and quartal_frei:
			o["storm"] = 16
			quartal_frei = false
			s["letztes_ereignis_quartal"] = quartal_id
			s["naechster_sturm"] = m + 24 + (12 if RegelnLand.zufall(s) < 0.5 else 0)
			for i: int in range(24):
				var v: float = wind_arr[i]
				wind_arr[i] = RegelnLand.runde_stellen(minf(1.0, v + maxf(0.0, 0.6 - absf(float(i) - 17.0) * 0.07)), 3)
	elif m % 12 == 7:
		o["storm"] = 16
		for i: int in range(24):
			var v: float = wind_arr[i]
			wind_arr[i] = RegelnLand.runde_stellen(minf(1.0, v + maxf(0.0, 0.6 - absf(float(i) - 17.0) * 0.07)), 3)
	if m % 12 == 10:
		var r_flaute: float = RegelnLand.zufall(s)
		if r_flaute < 0.6 and m > 12 and quartal_frei:
			o["calm"] = 1
			o["cold"] = 1.1
			if r2:
				quartal_frei = false
				s["letztes_ereignis_quartal"] = quartal_id
			for i: int in range(24):
				wind_arr[i] = RegelnLand.runde_stellen(0.05 + 0.04 * sin(float(i) / 4.0), 3)
	if m % 12 == 5 and RegelnLand.zufall(s) < 0.45 and not in_jahr1_r2 and quartal_frei:
		o["hitze"] = 1
		o["sun"] = 1.0
		if r2:
			quartal_frei = false
			s["letztes_ereignis_quartal"] = quartal_id
	# Runde 5 Abschnitt 4: Geplante Einfuehrungs-Flaute in Jahr 1 sobald ein Windpark steht (mit und ohne Tutorial)
	if r2 and m >= 8 and m <= 10 and not bool(s.get("einfuehrung_flaute", 0)):
		var hat_wind_ok: bool = false
		for sid: String in s.get("sites", {}):
			var so: Dictionary = s["sites"][sid]
			if String(so.get("st", "")) == "ok" and String(RegelnDaten.ARTEN[so["k"]].get("src", "")) == "wind":
				hat_wind_ok = true
				break
		if hat_wind_ok:
			o["calm"] = 1
			o["cold"] = 1.12
			s["einfuehrung_flaute"] = 1
			for i: int in range(24):
				wind_arr[i] = RegelnLand.runde_stellen(0.02 + 0.02 * sin(float(i) / 4.0), 3)
	return o


static func sturm(s: Dictionary, h: float) -> Array:
	var c: Array = []
	for l: Dictionary in s["lines"]:
		if String(l["st"]) == "ok" and not bool(l.get("kabel", 0)):
			c.append(l)
	var fak: float = 0.5 if RegelnDaten.hat_faehigkeit(s, "sturm") else 1.0
	var n: int = maxi(1, RegelnLand.js_round((1.0 + float(c.size()) / 14.0) * fak))
	if RegelnR2.ist_r2(s):
		n = mini(2 if RegelnDaten.hat_faehigkeit(s, "sturm") else 3, n)
	if c.size() < 2:
		return []
	var hit: Array = []
	var hit_ids: Array[int] = []
	for _k: int in range(n):
		var p: Array = []
		for l: Dictionary in c:
			if not hit_ids.has(int(l["id"])):
				p.append(l)
		if p.is_empty():
			break
		var w: Array[float] = []
		var w_sum: float = 0.0
		for l: Dictionary in p:
			var gew: float = RegelnR2.sturm_gewicht_leitung(s, l)
			w.append(gew)
			w_sum += gew
		var r: float = RegelnLand.zufall(s) * w_sum
		var gewaehlt: Dictionary = p[0]
		for pi: int in range(w.size()):
			r -= w[pi]
			if r <= 0.0:
				gewaehlt = p[pi]
				break
		hit.append(gewaehlt)
		hit_ids.append(int(gewaehlt["id"]))
	var sofort_ids: Array[int] = []
	var ausfall_ids: Array[int] = hit_ids
	if RegelnR2.ist_r2(s):
		var ber: int = clampi(int(s.get("bereitschaft", 0)), 0, RegelnDaten.bautrupps(s))
		if ber > 0:
			s["cash"] = float(s["cash"]) - float(ber) * 40.0
			var abgefangen: int = mini(ber, hit_ids.size())
			sofort_ids = hit_ids.slice(0, abgefangen)
			ausfall_ids = hit_ids.slice(abgefangen)
			s["bereitschaft"] = 0
	s["hit"] = {"ids": ausfall_ids, "sofort": sofort_ids, "h": int(ceil(h))}
	return hit


static func verbinde_kunden(s: Dictionary, ev: Array) -> void:
	var c: Dictionary = RegelnNetz.erreichbar(s)
	var sites: Dictionary = s["sites"]
	var own: Array = s["own"]
	var sm: int = int(s["m"])
	var ruf_fak: float = 2.0 if RegelnDaten.hat_faehigkeit(s, "ruf") else 1.0
	var st: Dictionary = s["st"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) == "c" and not bool(o.get("on", 0)) and not bool(o.get("gekuendigt", 0)) and own.has(o["f"]) and int(o.get("m", 0)) <= sm:
			var erreichbar_flag: bool = false
			for v: int in t["lv"]:
				if c.has("%s%d" % [id, v]):
					erreichbar_flag = true
					break
			if erreichbar_flag:
				o["on"] = 1
				o["since"] = sm
				var b: float = float(o.get("b", 0.0)) * ruf_fak
				if RegelnR2.ist_r2(s):
					var ans_f: float = float(st.get("ansehen", 100.0))
					if ans_f < 100.0:
						b *= 0.70 + 0.30 * RegelnLand.clamp64(ans_f / 100.0, 0.0, 1.0)
				s["cash"] = float(s["cash"]) + b
				if o.has("due") and int(o["due"]) != 0:
					RegelnAuftraege.vermerke_anschluss(s, o, true)
					o.erase("due")
					st["anf"] = int(st["anf"]) + 1
				ev.append({"t": "join", "id": id, "b": b})
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if o.has("due") and int(o["due"]) != 0 and bool(t.get("priv", 0)):
			var hat_ok: bool = false
			for l: Dictionary in RegelnDaten.leitungen_von(s, id):
				if String(l["st"]) == "ok":
					hat_ok = true
					break
			if hat_ok:
				o.erase("due")
				st["anf"] = int(st["anf"]) + 1
				ev.append({"t": "feed", "id": id})


static func ziele_pruefen(s: Dictionary, ev: Array) -> void:
	var ms: Dictionary = s["ms"]
	var feld_anzahl: int = RegelnLand.feld_ids().size()
	var r2: bool = RegelnR2.ist_r2(s)
	var liste: Array = RegelnEntwicklung.meilensteine_fuer_karte(feld_anzahl) if r2 else RegelnDaten.MEILENSTEINE
	if not r2:
		for g: Dictionary in liste:
			var gid: String = String(g["id"])
			if not bool(ms.get(gid, 0)):
				if RegelnDaten.ziel_erfuellt(s, gid, feld_anzahl):
					ms[gid] = 1
					s["pt"] = int(s["pt"]) + 1
					ev.append({"t": "ziel", "id": gid, "pt": 1})
		return

	# Runde 6 Abschnitt 6: Entwicklungspunkte gleichmaessig verteilen — nie mehr als 3 Punkte in 6 Monaten.
	var st: Dictionary = s["st"]
	if not st.has("pt_verlauf") or not (st["pt_verlauf"] is Array):
		st["pt_verlauf"] = []
	if not st.has("pt_wartend") or not (st["pt_wartend"] is Array):
		st["pt_wartend"] = []
	var pt_verlauf: Array = st["pt_verlauf"]
	var pt_wartend: Array = st["pt_wartend"]
	var sm: int = int(s.get("m", 0))

	for g: Dictionary in liste:
		var gid: String = String(g["id"])
		if not bool(ms.get(gid, 0)):
			if RegelnEntwicklung.ziel_erfuellt_r2(s, gid, feld_anzahl):
				ms[gid] = 1
				var pt_gewinn: int = int(g.get("pt", 1))
				if pt_gewinn <= 0:
					ev.append({"t": "ziel", "id": gid, "pt": 0})
				else:
					pt_wartend.append({"id": gid, "pt": pt_gewinn})

	# Rollierendes 6-Monats-Fenster [sm - 5 .. sm] pruefen (max. 3 Punkte je 6 Monate)
	var aktiv_verlauf: Array = []
	var vergeben_6m: int = 0
	for eintrag_v: Variant in pt_verlauf:
		if eintrag_v is Dictionary:
			var ed: Dictionary = eintrag_v
			if sm - int(ed.get("m", -99)) < 6:
				aktiv_verlauf.append(ed)
				vergeben_6m += int(ed.get("pt", 0))
	st["pt_verlauf"] = aktiv_verlauf

	var rest_wartend: Array = []
	for w_v: Variant in pt_wartend:
		if not (w_v is Dictionary):
			continue
		var wd: Dictionary = w_v
		var w_pt: int = int(wd.get("pt", 0))
		var frei_6m: int = maxi(0, 3 - vergeben_6m)
		if frei_6m <= 0:
			rest_wartend.append(wd)
		elif w_pt <= frei_6m:
			s["pt"] = int(s["pt"]) + w_pt
			st["ges_pt"] = int(st.get("ges_pt", 0)) + w_pt
			(st["pt_verlauf"] as Array).append({"m": sm, "pt": w_pt})
			vergeben_6m += w_pt
			ev.append({"t": "ziel", "id": String(wd["id"]), "pt": w_pt})
		else:
			s["pt"] = int(s["pt"]) + frei_6m
			st["ges_pt"] = int(st.get("ges_pt", 0)) + frei_6m
			(st["pt_verlauf"] as Array).append({"m": sm, "pt": frei_6m})
			vergeben_6m += frei_6m
			ev.append({"t": "ziel", "id": String(wd["id"]), "pt": frei_6m})
			rest_wartend.append({"id": String(wd["id"]), "pt": w_pt - frei_6m})
	st["pt_wartend"] = rest_wartend


static func monat_weiter(s: Dictionary) -> Array:
	if bool(s.get("over", 0)):
		return []
	var ev: Array = []
	var st: Dictionary = s["st"]
	var wx: Dictionary = s["wx"]
	if bool(wx.get("storm", 0)) and s.get("hit", null) == null:
		sturm(s, float(wx["storm"]))

	var d: Dictionary = RegelnNetz.heute(s)
	var d_monat: Dictionary = RegelnFinanzlage.monatsmix(s, d) if RegelnR2.ist_r2(s) else d
	if RegelnR2.ist_r2(s):
		var hatte_sturm_jetzt: bool = s.get("hit", null) is Dictionary and not ((s["hit"] as Dictionary).get("ids", []) as Array).is_empty()
		var nf_v: Variant = s.get("notfall", null)
		if nf_v == null and not hatte_sturm_jetzt:
			nf_v = RegelnNotfall.pruefe(s, d)
		if nf_v is Dictionary:
			var nf_d: Dictionary = nf_v
			if bool(nf_d.get("automatisch", false)) and not bool(nf_d.get("gebucht", false)):
				RegelnNotfall.buche_automatisch(s, nf_d, ev)
			elif not bool(nf_d.get("entschieden", false)):
				RegelnNotfall.entscheide(s, "abschalten", [], ev)
			if bool(nf_d.get("entschieden", false)):
				# Notstrom oder Notfall-Entschaedigung decken den Ausfall ab (keine Doppelbelastung ueber d.comp)
				d_monat = d_monat.duplicate(false)
				d_monat["comp"] = 0.0
		RegelnNotfall.buche_mangel_monat(s, d, nf_v, ev)
	var pf: float = RegelnNetz.ergebnis(s, d_monat)
	var roh_monat: Dictionary = {}
	var umw_monat: Dictionary = {}
	if RegelnR2.ist_r2(s):
		roh_monat = RegelnRohstoffe.berechne_monat(s, d_monat, true, ev)
		umw_monat = RegelnUmwelt.buche_monat(s, d_monat, ev)
		RegelnOekostrom.buche_monat(s, d_monat, ev)
	s["cash"] = float(s["cash"]) + pf
	s["soc"] = d["end"]

	var srv_arr: Array = d["srv"]
	var pk: float = float(srv_arr[0])
	for h: int in range(1, 24):
		var v: float = float(srv_arr[h])
		if v > pk:
			pk = v

	var gsum: float = 0.0
	for sk: String in RegelnDaten.QUELLEN:
		if sk == "bat" or sk == "psw":
			continue
		if d_monat.has(sk):
			var s_arr: Array = d_monat[sk]
			for h: int in range(24):
				gsum += float(s_arr[h])

	if float(d_monat["U"]) < 0.05 and not RegelnDaten.kunden(s).is_empty():
		st["ruhe"] = int(st["ruhe"]) + 1
	else:
		st["ruhe"] = 0
	st["best"] = maxi(int(st["best"]), int(st["ruhe"]))
	st["mw"] = maxf(float(st["mw"]), pk)
	st["gruen"] = float(d_monat["green"]) / gsum if gsum != 0.0 else 0.0
	if s.get("hit", null) != null and float(d["U"]) < 0.05:
		st["sturm"] = int(st["sturm"]) + 1

	var fin_monat: Dictionary = {"zinsen": 0.0, "tilgung": 0.0}
	if RegelnR2.ist_r2(s):
		var det_z: float = 0.0
		var det_t: float = 0.0
		for lx: Dictionary in s["loans"]:
			var ld: Dictionary = RegelnFinanz.monatsrate_details(lx)
			det_z += float(ld["zins"])
			det_t += float(ld["tilgung"])
		fin_monat = {"zinsen": det_z, "tilgung": det_t}

	var hist_eintrag: Dictionary = {
		"m": int(s["m"]),
		"pf": RegelnLand.js_round(pf),
		"E": RegelnLand.runde_stellen(float(d_monat["E"]), 1),
		"U": RegelnLand.runde_stellen(float(d_monat["U"]), 2),
		"cash": RegelnLand.js_round(float(s["cash"])),
		"pk": RegelnLand.runde_stellen(pk, 1),
	}
	if RegelnR2.ist_r2(s):
		var r2_hist: Dictionary = RegelnR2.monatsverlauf_details(s, d_monat, float(fin_monat["zinsen"]), float(fin_monat["tilgung"]), roh_monat, umw_monat)
		for rk: String in r2_hist:
			hist_eintrag[rk] = r2_hist[rk]
		var ereignis_tag: String = ""
		if s.get("hit", null) is Dictionary and not ((s["hit"] as Dictionary).get("ids", []) as Array).is_empty():
			ereignis_tag = "sturm"
		elif int(s.get("kris", 0)) > 0:
			ereignis_tag = "krise"
		elif bool(wx.get("calm", 0)):
			ereignis_tag = "flaute"
		elif bool(wx.get("hitze", 0)):
			ereignis_tag = "hitze"
		if not ereignis_tag.is_empty():
			hist_eintrag["ereignis"] = ereignis_tag
	(s["hist"] as Array).append(hist_eintrag)

	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		if RegelnR2.ist_r2(s):
			st["stuerme"] = int(st.get("stuerme", 0)) + 1
			if not ((hit as Dictionary).get("ids", []) as Array).is_empty():
				st["sturm_schaden"] = int(st.get("sturm_schaden", 0)) + 1
		var auto_rep: bool = RegelnDaten.hat_faehigkeit(s, "auto")
		var lines: Array = s["lines"]
		for hid: Variant in (hit as Dictionary)["ids"]:
			var hid_int: int = int(hid)
			var hat_fix: bool = false
			for px_i: Dictionary in s["proj"]:
				if String(px_i["t"]) == "fix" and int(px_i["id"]) == hid_int:
					hat_fix = true
					break
			for l: Dictionary in lines:
				if int(l["id"]) == hid_int:
					if auto_rep and not hat_fix:
						s["cash"] = float(s["cash"]) - RegelnBauen.reparaturkosten(l, s)
					elif not auto_rep:
						l["st"] = "aus"
					break
		s["hit"] = null

	if RegelnR2.ist_r2(s):
		RegelnFinanz.buche_monat(s, d_monat, ev)
	else:
		var loans_neu: Array = []
		for x: Dictionary in s["loans"]:
			var n_rest: int = int(x["n"]) - 1
			x["n"] = n_rest
			if n_rest > 0:
				loans_neu.append(x)
		s["loans"] = loans_neu

	s["m"] = int(s["m"]) + 1
	s["h"] = 0
	var sm: int = int(s["m"])

	var proj: Array = s["proj"]
	if RegelnR2.ist_r2(s):
		RegelnHandel.buche_monat(s, ev)
		RegelnRohstoffe.monat_fortschreiben(s, ev)
		RegelnBaufirmen.pruefe_monat(s, ev)
		var freie_trupps: int = RegelnDaten.bautrupps(s)
		for p_akt: Dictionary in proj:
			if int(p_akt.get("truppfrei", 0)) != 0:
				p_akt["left"] = int(p_akt["left"]) - 1
			elif freie_trupps > 0:
				p_akt["left"] = int(p_akt["left"]) - 1
				freie_trupps -= 1
	else:
		var aktive_trupps: int = mini(RegelnDaten.bautrupps(s), proj.size())
		for pi: int in range(aktive_trupps):
			proj[pi]["left"] = int(proj[pi]["left"]) - 1
	var proj_neu: Array = []
	var sites: Dictionary = s["sites"]
	var lines_arr: Array = s["lines"]
	for p: Dictionary in proj:
		if int(p["left"]) <= 0:
			var pt: String = String(p["t"])
			if pt == "site":
				var pid_s: String = String(p["id"])
				if sites.has(pid_s):
					sites[pid_s]["st"] = "ok"
					if RegelnR2.ist_r2(s) and RegelnRohstoffe.ist_lager(String(sites[pid_s]["k"])):
						RegelnRohstoffe.lager_fertig(s, sites[pid_s])
			elif pt == "ausbau":
				var pid_s: String = String(p["id"])
				if sites.has(pid_s):
					var ziel_k: String = String(p["ziel"])
					var o_u: Dictionary = sites[pid_s]
					o_u["k"] = ziel_k
					o_u["st"] = "ok"
					o_u["stufe"] = int(RegelnDaten.ARTEN[ziel_k].get("stufe", 1))
					o_u["alter"] = 0.0
					o_u["mod"] = 0
					st["ausgebaut"] = int(st.get("ausgebaut", 0)) + 1
			elif pt == "mod":
				var pid_s: String = String(p["id"])
				if sites.has(pid_s):
					var o_m: Dictionary = sites[pid_s]
					o_m["st"] = "ok"
					o_m["alter"] = 0.0
					o_m["mod"] = int(o_m.get("mod", 0)) + 1
					o_m.erase("alter_gewarnt")
					o_m.erase("mod_geplant")
					if RegelnParks.ist_park(o_m):
						RegelnParks.modernisiere_park_fertig(s, o_m)
					st["modernisiert"] = int(st.get("modernisiert", 0)) + 1
			elif pt == "park_bau":
				RegelnParks.schliesse_park_bau_ab(s, p)
			elif pt == "line_sys2":
				var pid_s2: int = int(p["id"])
				for l: Dictionary in lines_arr:
					if int(l["id"]) == pid_s2:
						l["sys"] = 2
						break
			else:
				var pid_i: int = int(p["id"])
				for l: Dictionary in lines_arr:
					if int(l["id"]) == pid_i:
						l["st"] = "ok"
						break
				if RegelnR2.ist_r2(s) and p.has("ersetzt_leitung"):
					var alt_lid: int = int(p["ersetzt_leitung"])
					for lx: Dictionary in (s["lines"] as Array).duplicate():
						if int(lx["id"]) == alt_lid:
							RegelnBauen.reisse_ab(s, lx)
							break
					lines_arr = s["lines"]
			if RegelnR2.ist_r2(s):
				RegelnBaufirmen.baustelle_fertig(s, p)
			ev.append({"t": "done", "p": p})
		else:
			proj_neu.append(p)
	s["proj"] = proj_neu
	if RegelnR2.ist_r2(s):
		RegelnNetzwerk.pruefe_plan_abriss(s, ev)

	var vt: Dictionary = s["vt"]
	var vt_keys: Array = vt.keys()
	for vk: String in vt_keys:
		var vn: int = int(vt[vk]["n"]) - 1
		vt[vk]["n"] = vn
		if vn <= 0:
			vt.erase(vk)
			ev.append({"t": "vertrag", "k": vk})

	if int(s["kris"]) > 0:
		var kn: int = int(s["kris"]) - 1
		s["kris"] = kn
		if kn <= 0:
			s["kris"] = 0
			ev.append({"t": "krisend"})
	elif sm > 16:
		var r_kris: float = RegelnLand.zufall(s)
		var q_kris_ok: bool = (not RegelnR2.ist_r2(s)) or int(s.get("letztes_ereignis_quartal", -10)) != int(sm / 3)
		if r_kris < 0.05 and sm - int(s.get("lk", 0)) > 18 and q_kris_ok:
			s["kris"] = 5
			s["lk"] = sm
			if RegelnR2.ist_r2(s):
				s["letztes_ereignis_quartal"] = int(sm / 3)
				st["krisen"] = int(st.get("krisen", 0)) + 1
			ev.append({"t": "krise"})

	var px: Dictionary = s["px"]
	var gas_ziel: float = 185.0 if int(s["kris"]) > 0 else 98.0
	px["gas"] = RegelnLand.js_round(RegelnLand.clamp64(float(px["gas"]) + (gas_ziel - float(px["gas"])) * 0.45 + (RegelnLand.zufall(s) - 0.5) * 16.0, 65.0, 230.0))
	var kohle_ziel: float = 84.0 if int(s["kris"]) > 0 else 68.0
	px["kohle"] = RegelnLand.js_round(RegelnLand.clamp64(float(px["kohle"]) + (kohle_ziel - float(px["kohle"])) * 0.35 + (RegelnLand.zufall(s) - 0.5) * 9.0, 48.0, 120.0))
	if RegelnR2.ist_r2(s):
		var oel_akt: float = float(px.get("oel", 132.0))
		var oel_ziel: float = 175.0 if int(s["kris"]) > 0 else 132.0
		px["oel"] = RegelnLand.js_round(RegelnLand.clamp64(oel_akt + (oel_ziel - oel_akt) * 0.35 + (RegelnLand.zufall(s) - 0.5) * 14.0, 95.0, 210.0))

	if sm % 12 == 0:
		var u_tag: float = float(d["U"])
		for o: Dictionary in RegelnDaten.kunden(s):
			var gruppe: String = String(RegelnDaten.ARTEN[o["k"]].get("g", ""))
			var fak: float = (1.08 if u_tag < 0.5 else 1.03) if gruppe == "Wohnen" else 1.05
			o["mw"] = RegelnLand.runde_stellen(float(o["mw"]) * fak, 2)
			if RegelnR2.ist_r2(s):
				o["abschalt_jahr"] = 0
		ev.append({"t": "wachs"})

	var ort_liste: Array = sites.values()
	var own: Array = s["own"]
	for o: Dictionary in ort_liste:
		if o.has("due") and int(o["due"]) != 0 and sm >= int(o["due"]):
			s["cash"] = float(s["cash"]) - 150.0
			if RegelnR2.ist_r2(s):
				RegelnAuftraege.vermerke_anschluss(s, o, false)
				st["ansehen"] = RegelnLand.runde_stellen(RegelnLand.clamp64(float(st.get("ansehen", 100.0)) - 5.0, 0.0, 100.0), 1)
			if bool(o.get("req", 0)):
				RegelnBauen.reisse_ab(s, o)
			else:
				o.erase("due")
				o.erase("auftrag_angenommen")
			ev.append({"t": "weg", "n": o["n"]})
		if String(RegelnDaten.ARTEN[o["k"]]["t"]) == "c" and not bool(o.get("on", 0)) and o.has("m") and int(o["m"]) == sm and own.has(o["f"]):
			ev.append({"t": "ask", "id": o["id"]})

	var ask_neu: Array = []
	for q: Dictionary in s["ask"]:
		if int(q["until"]) > sm:
			ask_neu.append(q)
	s["ask"] = ask_neu
	var max_ask: bool = (RegelnAuftraege.offene_anzahl(s) < 3 and ask_neu.size() < 1 and not RegelnNotfall.hat_anfragen_stopp(s)) if RegelnR2.ist_r2(s) else (ask_neu.size() < 2)
	if sm >= int(s["nq"]) and max_ask:
		var q_neu: Dictionary = RegelnBauen.anfrage_erzeugen(s)
		if not q_neu.is_empty():
			if RegelnR2.ist_r2(s):
				var abst: int = RegelnAuftraege.anfrage_abstand(s)
				s["nq"] = sm + abst + int(floor(RegelnLand.zufall(s) * 2.0))
			else:
				s["nq"] = sm + 3 + int(floor(RegelnLand.zufall(s) * 3.0))
			ev.append({"t": "anfrage", "id": q_neu["id"]})
		else:
			s["nq"] = sm + 1

	# Alterung, Betriebserfahrung und altersbedingte Ausfaelle (nur Regelwerk 2)
	if RegelnR2.ist_r2(s):
		var hat_w: bool = false
		var hat_s: bool = false
		var hat_g: bool = false
		var hat_k: bool = false
		var hat_b: bool = false
		var alter_schritt: float = 0.7 if RegelnDaten.hat_faehigkeit(s, "wartung") else 1.0
		var up_fak: float = RegelnR2.unterhalt_faktor(s)
		# Runde 5 Abschnitt 5: Hoechstens 1 Schaden im selben Monat (ausser bei schwerem Sturm)
		var hatte_sturm_schaden: bool = hit is Dictionary and not ((hit as Dictionary).get("ids", []) as Array).is_empty()
		var defekt_diesen_monat: bool = false
		for id_s: String in sites:
			var o_a: Dictionary = sites[id_s]
			var t_a: Dictionary = RegelnDaten.ARTEN[o_a["k"]]
			if String(t_a["t"]) != "g" or bool(t_a.get("priv", 0)):
				continue
			if String(o_a["st"]) == "defekt":
				o_a["st"] = "ok"
			elif String(o_a["st"]) == "ok":
				var src_a: String = String(t_a.get("src", ""))
				if src_a == "wind":
					hat_w = true
				elif src_a == "solar":
					hat_s = true
				elif src_a == "gas" and String(o_a["k"]) != "alt":
					hat_g = true
				elif src_a == "kohle" or src_a == "braun":
					hat_k = true
				elif src_a == "bat" or src_a == "psw":
					hat_b = true
				if RegelnParks.ist_park(o_a):
					if RegelnParks.zaehle_zellen(o_a, "ok") <= 0:
						continue
					for zc: Dictionary in o_a["zellen"]:
						if String(zc.get("st", "")) == "ok":
							zc["alter"] = float(zc.get("alter", 0.0)) + alter_schritt
				o_a["alter"] = float(o_a.get("alter", 0.0)) + alter_schritt
				var z_a: Dictionary = RegelnR2.zustand(s, o_a)
				var rest_m: int = int(z_a.get("monate_rest", 999))
				if rest_m <= 24 and not bool(o_a.get("alter_gewarnt", 0)):
					o_a["alter_gewarnt"] = 1
					ev.append({"t": "alter_hinweis", "id": id_s, "monate_rest": rest_m})
				if o_a.has("mod_geplant") and int(o_a["mod_geplant"]) <= sm:
					if RegelnR2.modernisiere(s, o_a):
						o_a.erase("mod_geplant")
						ev.append({"t": "mod_gestartet", "id": id_s})
						continue
					else:
						ev.append({"t": "mod_verschoben", "id": id_s})
				var ris: float = float(z_a["ausfall_risiko"])
				# Keine zufaelligen Defekte im ersten Jahr, waehrend der Einfuehrung, bei Sturmschaden oder nach bereits 1 Defekt
				var schutz_anfang: bool = sm < 12 or int(s.get("tut", 0)) > 0
				if not schutz_anfang and not hatte_sturm_schaden and not defekt_diesen_monat and ris > 0.0 and RegelnLand.zufall(s) < ris:
					o_a["st"] = "defekt"
					defekt_diesen_monat = true
					var not_kosten: float = float(t_a.get("up", 10.0)) * 3.0 * up_fak
					s["cash"] = float(s["cash"]) - not_kosten
					st["ausfaelle"] = int(st.get("ausfaelle", 0)) + 1
					ev.append({"t": "defekt", "id": id_s, "c": not_kosten})
		if hat_w:
			st["wind_monate"] = int(st.get("wind_monate", 0)) + 1
		if hat_s:
			st["solar_monate"] = int(st.get("solar_monate", 0)) + 1
		if hat_g:
			st["gas_monate"] = int(st.get("gas_monate", 0)) + 1
		if hat_k:
			st["kohle_monate"] = int(st.get("kohle_monate", 0)) + 1
		if hat_b:
			st["bat_monate"] = int(st.get("bat_monate", 0)) + 1

	if RegelnR2.ist_r2(s):
		for o_r: Dictionary in RegelnDaten.kunden(s):
			var af_r: int = int(o_r.get("ausfaelle", 0))
			if af_r > 0:
				var rm: int = int(o_r.get("ruhe_monate", 0)) + 1
				if rm >= 12:
					o_r["ausfaelle"] = af_r - 1
					o_r["ruhe_monate"] = 0
				else:
					o_r["ruhe_monate"] = rm
	verbinde_kunden(s, ev)
	st["orte"] = RegelnDaten.kunden(s).size()
	ziele_pruefen(s, ev)
	if RegelnR2.ist_r2(s):
		RegelnIdeen.bereinige_vertraege(s)
		RegelnIdeen.aktualisiere_wunsch(s, d, ev)
		RegelnR2.aktualisiere_reserve_mangel(s, ev)

	# Leitungsalter, chronische Ueberlastung & Ereignis leitung_knapp (ab 80 % im Monatsschnitt der Spitzenstunde)
	if RegelnR2.ist_r2(s):
		var d_line_m: Array = d.get("line", [])
		var line_sp_mix: Array = d_monat.get("line_spitze_mix", [])
		var knappe_ev: Array[Dictionary] = []
		for li_m: int in range(lines_arr.size()):
			var l_m: Dictionary = lines_arr[li_m]
			if String(l_m.get("st", "")) != "ok":
				continue
			l_m["alter"] = float(l_m.get("alter", 0.0)) + 1.0
			var cap_m: float = RegelnNetzwerk.leitungs_kapazitaet(s, l_m, false)
			var max_fl: float = 0.0
			if li_m < line_sp_mix.size():
				max_fl = float(line_sp_mix[li_m])
			elif li_m < d_line_m.size():
				for fv: float in d_line_m[li_m]:
					max_fl = maxf(max_fl, absf(fv))
			var ausl_m: float = max_fl / cap_m if cap_m > 0.0 else 0.0
			if ausl_m >= 0.80:
				knappe_ev.append({
					"t": "leitung_knapp",
					"id": int(l_m["id"]),
					"a": String(l_m["a"]),
					"b": String(l_m["b"]),
					"belegt": RegelnLand.runde_stellen(max_fl, 1),
					"platz": RegelnLand.runde_stellen(cap_m, 1),
					"auslastung": RegelnLand.runde_stellen(ausl_m, 3),
				})
			if ausl_m >= 0.90:
				l_m["ueberlast_monate"] = float(l_m.get("ueberlast_monate", 0.0)) + 1.0
			elif ausl_m < 0.70 and float(l_m.get("ueberlast_monate", 0.0)) > 0.0:
				l_m["ueberlast_monate"] = maxf(0.0, float(l_m.get("ueberlast_monate", 0.0)) - 0.25)
		knappe_ev.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return float(x["auslastung"]) > float(y["auslastung"])
		)
		for ke: Dictionary in knappe_ev:
			ev.append(ke)

	if RegelnR2.ist_r2(s):
		var st_naechst: int = int(s.get("naechster_sturm", 31))
		if sm >= 24 and (s["lines"] as Array).size() > 1:
			if st_naechst - sm == 2:
				ev.append({"t": "warn"})
			elif st_naechst - sm == 1:
				ev.append({"t": "warn_nah"})
	elif sm % 12 == 5 and (s["lines"] as Array).size() > 1:
		ev.append({"t": "warn"})
	if float(s["cash"]) < RegelnR2.pleite_grenze(s):
		s["over"] = 1
		ev.append({"t": "over"})
	s["wx"] = wetter(s, sm)
	if bool((s["wx"] as Dictionary).get("hitze", 0)):
		ev.append({"t": "hitze"})
	if RegelnR2.ist_r2(s):
		RegelnProtokoll.notiere_monat(s, ev)
		var nf_vor: Variant = s.get("notfall", null)
		if not RegelnNotfall.sturm_notfall_fortsetzen(s, nf_vor, sm):
			s["notfall"] = null
			if not bool(s.get("over", 0)):
				RegelnNotfall.pruefe(s)
	return ev


static func neues_spiel(seed_wert: int = 1, regelwerk: int = 1, schwierigkeit: String = "normal") -> Dictionary:
	var k: Dictionary = RegelnLand.karte()
	var start_geld: float = 3600.0
	if regelwerk >= 2:
		var sd: Dictionary = RegelnR2.SCHWIERIGKEITEN.get(schwierigkeit, RegelnR2.SCHWIERIGKEITEN["normal"])
		start_geld = float(sd["start_cash"])
	var s: Dictionary = {
		"v": 1,
		"regelwerk": regelwerk,
		"rs": RegelnLand.to_i32(seed_wert),
		"m": 0,
		"h": 7,
		"cash": start_geld,
		"sites": {},
		"lines": [],
		"proj": [],
		"loans": [],
		"soc": {},
		"rule": {"imp": 1, "bat": 1},
		"nl": 1,
		"own": [String(k["start"])],
		"hist": [],
		"over": 0,
		"hit": null,
		"ask": [],
		"nq": 7,
		"sk": {},
		"pt": 0,
		"ms": {},
		"px": {"gas": 98, "kohle": 68},
		"vt": {},
		"kris": 0,
		"st": {"orte": 0, "mw": 0.0, "ruhe": 0, "best": 0, "gruen": 0.0, "sturm": 0, "anf": 0},
		"tut": 0,
	}
	if regelwerk >= 2:
		s["px"]["oel"] = 132
		s["schwierigkeit"] = schwierigkeit if RegelnR2.SCHWIERIGKEITEN.has(schwierigkeit) else "normal"
		s["bereitschaft"] = 0
		s["notfall"] = null
		s["vorsorge"] = RegelnNotfall.standard_vorsorge()
		s["plan"] = {"bau": [], "abriss": []}
		s["gruppen"] = []
		s["naechster_sturm"] = 31
		s["letztes_ereignis_quartal"] = -10
		s["nq"] = 11
		s["st"]["stuerme"] = 0
		s["st"]["modernisiert"] = 0
		s["st"]["ausgebaut"] = 0
		s["st"]["krisen"] = 0
		s["st"]["ausfaelle"] = 0
		s["st"]["ansehen"] = 100.0
		s["st"]["notfaelle_ausfall"] = 0
		s["st"]["notfall_fenster_gesehen"] = 0
		s["st"]["notfall_fenster_anzahl"] = 0
		s["st"]["notfall_ursache_monat"] = {}
		s["st"]["pt_verlauf"] = []
		s["st"]["pt_wartend"] = []
		s["st"]["reserve_mangel_monate"] = 0
		s["st"]["reserve_defizit_mw"] = 0.0
		s["liefervertraege"] = []
		s["lieferausfaelle"] = {}
		s["roh_hist"] = {}
	var sites: Dictionary = s["sites"]
	for o: Dictionary in k["orte"]:
		var kopie: Dictionary = o.duplicate(true)
		kopie["st"] = "ok"
		if regelwerk >= 2:
			var t: Dictionary = RegelnDaten.ARTEN[kopie["k"]]
			kopie["stufe"] = int(t.get("stufe", 1))
			if String(t["t"]) == "g" and not bool(t.get("priv", 0)):
				kopie["alter"] = 58.0 if String(kopie["k"]) == "alt" else 0.0
				kopie["mod"] = 0
		sites[String(kopie["id"])] = kopie
	if regelwerk >= 2:
		RegelnHandel.stelle_netzanschluss_sicher(s)
	s["wx"] = wetter(s, 0)
	return s
