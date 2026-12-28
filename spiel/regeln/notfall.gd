# Runde 5 Abschnitt 3: Stromausfall ist ein Notfall.
# Reichen eigene Kraftwerke, Speicher und Import nicht (>= 0,2 MW fuer >= 1 Stunde),
# wird einmal je Notfall s["notfall"] gesetzt. Wahl: Notstrom (sehr teuer, sofort,
# begrenzte Menge) oder Kunden abschalten (hohe Entschaedigung, Vertrauensverlust,
# wiederholte Ausfaelle fuehren zu Kuendigung und auf Hart zu Lizenzverlust).
class_name RegelnNotfall
extends RefCounted

const SCHWELLE_MW: float = 0.2
const NOTSTROM_GRUNDKOSTEN: float = 65.0
const NOTSTROM_PREIS_MWH: float = 480.0
const ENTSCHAEDIGUNG_FAKTOR: float = 2.5
const LIZENZ_WARNUNG_HART: int = 3
const LIZENZ_VERLUST_HART: int = 5
const ABSCHALT_RABATT: float = 0.12
const ABSCHALT_FREI_JAHR: int = 4

# Zentrale Schwellen fuer dauerhaften Mangel je Schwierigkeit (Monate am Stueck).
const MANGEL_SCHWELLEN: Dictionary = {
	"entspannt": {"rabatt": 5, "keine_anfragen": 9, "warnung": 13, "kuendigung": 18, "rabatt_faktor": 0.10},
	"normal": {"rabatt": 3, "keine_anfragen": 5, "warnung": 7, "kuendigung": 9, "rabatt_faktor": 0.18},
	"hart": {"rabatt": 1, "keine_anfragen": 3, "warnung": 4, "kuendigung": 6, "rabatt_faktor": 0.35},
}


static func mangel_schwellen(s: Dictionary) -> Dictionary:
	var schw: String = String(s.get("schwierigkeit", "normal"))
	if MANGEL_SCHWELLEN.has(schw):
		return MANGEL_SCHWELLEN[schw]
	return MANGEL_SCHWELLEN["normal"]


static func standard_vorsorge() -> Dictionary:
	return {"notstrom": true, "grenze": 200.0, "reihenfolge": []}


static func vorsorge_holen(s: Dictionary) -> Dictionary:
	var v: Variant = s.get("vorsorge", null)
	if v is Dictionary:
		return v
	return standard_vorsorge()


static func setze_vorsorge(s: Dictionary, werte: Dictionary) -> Dictionary:
	var akt: Dictionary = vorsorge_holen(s).duplicate(true)
	if werte.has("notstrom"):
		akt["notstrom"] = bool(werte["notstrom"])
	if werte.has("grenze"):
		akt["grenze"] = maxf(0.0, float(werte["grenze"]))
	if werte.has("reihenfolge") and werte["reihenfolge"] is Array:
		var neu_r: Array[String] = []
		for item: Variant in werte["reihenfolge"]:
			var id_s: String = String(item)
			if not id_s.is_empty() and not neu_r.has(id_s):
				neu_r.append(id_s)
		akt["reihenfolge"] = neu_r
	s["vorsorge"] = akt
	return akt


static func darf_abschaltvertrag(s: Dictionary, ort_id: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if not RegelnIdeen.aktiv("abschaltvertrag"):
		return "grund.idee_aus"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return "grund.anderer_ort"
	var o: Dictionary = sites[ort_id]
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	if String(t["t"]) != "c" or String(t.get("g", "")) == "Wohnen":
		return "grund.nicht_abschaltbar"
	if not bool(o.get("on", 0)):
		return "grund.ort_nicht_angeschlossen"
	if float(o.get("mw", 0.0)) < 4.0:
		return "grund.zu_klein_abschaltvertrag"
	return ""


static func abschaltvertrag(s: Dictionary, ort_id: String, an: bool) -> bool:
	if an:
		if not darf_abschaltvertrag(s, ort_id).is_empty():
			return false
	else:
		if not RegelnR2.ist_r2(s):
			return false
		var sites_aus: Dictionary = s.get("sites", {})
		if not sites_aus.has(ort_id):
			return false
	var o: Dictionary = s["sites"][ort_id]
	o["abschaltbar"] = 1 if an else 0
	if an and not o.has("abschalt_jahr"):
		o["abschalt_jahr"] = 0
	return true


static func _ist_abschalt_frei(o: Dictionary) -> bool:
	return RegelnIdeen.aktiv("abschaltvertrag") and bool(o.get("abschaltbar", 0)) and int(o.get("abschalt_jahr", 0)) < ABSCHALT_FREI_JAHR


static func kunde_preis_faktor(s: Dictionary, o: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 1.0
	var fak: float = 1.0
	if RegelnIdeen.aktiv("abschaltvertrag") and bool(o.get("abschaltbar", 0)):
		fak *= (1.0 - ABSCHALT_RABATT)
	var mm: int = int(o.get("mangel_monate", 0))
	var ms: Dictionary = mangel_schwellen(s)
	if mm >= int(ms["rabatt"]):
		fak *= (1.0 - float(ms["rabatt_faktor"]))
	return fak


static func hat_anfragen_stopp(s: Dictionary) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	var grenze: int = int(mangel_schwellen(s)["keine_anfragen"])
	for o: Dictionary in RegelnDaten.kunden(s):
		if int(o.get("mangel_monate", 0)) >= grenze:
			return true
	return false


static func kuendigungsgrenze(s: Dictionary) -> int:
	match String(s.get("schwierigkeit", "normal")):
		"entspannt":
			return 5
		"hart":
			return 2
		_:
			return 4


static func notstrom_max_mw(s: Dictionary, peak_mw: float) -> float:
	var grenze: float = clampf(maxf(5.0, peak_mw * 0.35), 5.0, 28.0)
	if String(s.get("schwierigkeit", "normal")) == "hart":
		grenze = maxf(3.5, grenze * 0.8)
	return RegelnLand.runde_stellen(grenze, 1)


static func _sturm_offene_ids(s: Dictionary) -> Array[int]:
	var erg: Array[int] = []
	var gesehen: Dictionary = {}
	var hit: Variant = s.get("hit", null)
	if hit is Dictionary:
		for hid: Variant in (hit as Dictionary).get("ids", []):
			var hi: int = int(hid)
			if not gesehen.has(hi):
				gesehen[hi] = true
				erg.append(hi)
	for l: Dictionary in s.get("lines", []):
		if String(l.get("st", "")) == "aus":
			var li: int = int(l["id"])
			if not gesehen.has(li):
				gesehen[li] = true
				erg.append(li)
	erg.sort()
	return erg


static func sturm_notfall_fortsetzen(s: Dictionary, nf_v: Variant, sm: int) -> bool:
	# Nach einem Sturm gilt die erste Entscheidung mit Ursache "sturm" weiter,
	# solange mindestens eine derselben umgestuerzten Leitungen noch repariert wird.
	if not (nf_v is Dictionary):
		return false
	var nf: Dictionary = nf_v
	if String(nf.get("ursache", "")) != "sturm":
		return false
	var gemerkt: Array = nf.get("sturm_ids", [])
	if gemerkt.is_empty():
		return false
	var offen: Array[int] = _sturm_offene_ids(s)
	if offen.is_empty():
		return false
	var noch_da: Array[int] = []
	for lid: Variant in gemerkt:
		var li: int = int(lid)
		if offen.has(li):
			noch_da.append(li)
	if noch_da.is_empty():
		return false
	nf["monat"] = sm
	nf["sturm_ids"] = noch_da
	nf["ursache"] = "sturm"
	s["notfall"] = nf
	return true


static func _ermittle_ursache(s: Dictionary, peak_mw: float, d: Dictionary, von: int, bis: int) -> String:
	var load_arr: Array = d.get("load", [])
	var srv_arr: Array = d.get("srv", [])
	var h_max: int = clampi(von, 0, 23)
	var fehlt_max: float = 0.0
	var load_max: float = peak_mw
	for h: int in range(maxi(0, von), mini(24, bis)):
		if h < load_arr.size() and h < srv_arr.size():
			var fh: float = float(load_arr[h]) - float(srv_arr[h])
			if fh > fehlt_max:
				fehlt_max = fh
				h_max = h
				load_max = float(load_arr[h])

	# 1. Sturm / umgestuerzte Leitung zuerst kausal pruefen (gilt auch nach Mitternacht bei l.st == "aus")
	var sturm_ids: Array[int] = _sturm_offene_ids(s)
	if not sturm_ids.is_empty():
		var s_probe: Dictionary = s.duplicate(false)
		s_probe["hit"] = null
		var lines_probe: Array = []
		for l: Dictionary in s.get("lines", []):
			if String(l.get("st", "")) == "aus":
				var lk: Dictionary = l.duplicate(false)
				lk["st"] = "ok"
				lines_probe.append(lk)
			else:
				lines_probe.append(l)
		s_probe["lines"] = lines_probe
		var d_ohne_sturm: Dictionary = RegelnNetz.rechne_tag(s_probe, int(s.get("m", 0)), s.get("wx", {}), {"hours": [h_max]})
		var fehlt_ohne: float = float((d_ohne_sturm["load"] as Array)[h_max]) - float((d_ohne_sturm["srv"] as Array)[h_max])
		if fehlt_max - fehlt_ohne >= 0.1:
			return "sturm"

	# 2. Netzengpass VOR Wetter pruefen: waere trotz aktuellem Wetter genug Leistung + Import da, bremst das Netz
	var wx: Dictionary = s.get("wx", {})
	var flaute_wx: bool = bool(wx.get("calm", 0))
	var kap_roh: float = 0.0
	var sites: Dictionary = s.get("sites", {})
	var own: Array = s.get("own", [])
	var m: int = int(s.get("m", 0))
	var hat_netz_bonus: bool = false
	var hat_netz_ok: bool = false
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var tt: String = String(t["t"])
		var ost: String = String(o.get("st", ""))
		if tt == "n" and (ost == "ok" or ost == "umbau") and own.has(o["f"]):
			var ang: bool = false
			for l: Dictionary in RegelnDaten.leitungen_von(s, id):
				if String(l.get("st", "")) == "ok":
					ang = true
					break
			if ang:
				hat_netz_ok = true
				kap_roh += float(RegelnHandel.kapazitaet_knoten(s, o, flaute_wx, not hat_netz_bonus)["import"])
				hat_netz_bonus = true
		elif tt == "g" and ost == "ok":
			var src_g: String = String(t.get("src", ""))
			if src_g == "bat" or src_g == "psw":
				continue
			kap_roh += RegelnDaten.leistung(s, o, h_max, m, wx)
	if hat_netz_ok:
		kap_roh += RegelnHandel.vertrag_bonus_mw(s)

	if kap_roh >= load_max - 0.1:
		return "engpass"

	# 3. Flaute NUR, wenn kein Sturm herrscht, wirklich wenig Wind weht UND Windkraftwerke fuer die Luecke fehlen
	var wind_arr: Array = wx.get("wind", [])
	var w_h: float = float(wind_arr[h_max]) if h_max < wind_arr.size() else 0.45
	var ist_sturm_wx: bool = int(wx.get("storm", 0)) > 0
	var wirklich_wenig_wind: bool = not ist_sturm_wx and (w_h <= 0.18 or (flaute_wx and w_h <= 0.25))
	if wirklich_wenig_wind:
		var wind_norm_arr: Array[float] = []
		wind_norm_arr.resize(24)
		wind_norm_arr.fill(0.45)
		var wx_norm: Dictionary = {"wind": wind_norm_arr, "sun": float(wx.get("sun", 0.75)), "cold": float(wx.get("cold", 1.0))}
		var wind_verlust: float = 0.0
		for id: String in sites:
			var o: Dictionary = sites[id]
			if String(o.get("st", "")) != "ok":
				continue
			var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
			if String(t["t"]) == "g" and String(t.get("src", "")) == "wind":
				var l_jetzt: float = RegelnDaten.leistung(s, o, h_max, m, wx)
				var l_norm: float = RegelnDaten.leistung(s, o, h_max, m, wx_norm)
				wind_verlust += maxf(0.0, l_norm - l_jetzt)
		if wind_verlust >= 0.2 and (kap_roh + wind_verlust >= load_max - 0.1 or wind_verlust >= fehlt_max * 0.4):
			return "flaute"

	# 4. Hitze NUR, wenn Hitze herrscht und Kuehlwasser-/Wasserkraftwerke dadurch Leistung verlieren
	if bool(wx.get("hitze", 0)):
		var wx_kuehl: Dictionary = wx.duplicate(false)
		wx_kuehl.erase("hitze")
		var hitze_verlust: float = 0.0
		for id: String in sites:
			var o: Dictionary = sites[id]
			if String(o.get("st", "")) != "ok":
				continue
			var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
			if String(t["t"]) == "g" and (String(t.get("src", "")) == "wasser" or bool(t.get("ww", 0))):
				hitze_verlust += maxf(0.0, RegelnDaten.leistung(s, o, h_max, m, wx_kuehl) - RegelnDaten.leistung(s, o, h_max, m, wx))
		if hitze_verlust >= 0.2:
			return "hitze"

	return "ueberlast"


static func pruefe(s: Dictionary, d_vorgabe: Dictionary = {}) -> Variant:
	# Nur in Regelwerk 2 und nicht waehrend aktiver Einfuehrung (tut > 0)
	if not RegelnR2.ist_r2(s):
		return null
	if int(s.get("tut", 0)) > 0:
		s["notfall"] = null
		return null
	if bool(s.get("over", 0)):
		return s.get("notfall", null)

	var sm: int = int(s.get("m", 0))
	var akt: Variant = s.get("notfall", null)
	if akt is Dictionary:
		var akt_d: Dictionary = akt
		if String(akt_d.get("ursache", "")) == "sturm" and not (akt_d.get("sturm_ids", []) as Array).is_empty():
			if sturm_notfall_fortsetzen(s, akt_d, sm):
				return akt_d
		elif int(akt_d.get("monat", -1)) == sm:
			# Einmal entscheiden je Notfall, nicht jede Stunde neu ausloesen
			return akt_d

	var d: Dictionary = d_vorgabe if not d_vorgabe.is_empty() else RegelnNetz.heute(s)
	var load_arr: Array = d.get("load", [])
	var srv_arr: Array = d.get("srv", [])
	if load_arr.size() < 24 or srv_arr.size() < 24:
		s["notfall"] = null
		return null

	var von: int = -1
	var bis: int = -1
	var max_fehlt: float = 0.0
	var fehlt_mwh: float = 0.0
	var peak_mw: float = 0.0
	var betr_stunden: int = 0

	for h: int in range(24):
		var lv: float = float(load_arr[h])
		if lv > peak_mw:
			peak_mw = lv
	# Mindestens 0,2 MW und mindestens 3 % der Netzspitze fuer mindestens 1 volle Stunde (selten, aber ernst)
	var schwelle_eff: float = maxf(SCHWELLE_MW, peak_mw * 0.03)
	for h: int in range(24):
		var lv: float = float(load_arr[h])
		var sv: float = float(srv_arr[h])
		var fh: float = lv - sv
		if fh >= schwelle_eff:
			betr_stunden += 1
			fehlt_mwh += fh
			if von < 0:
				von = h
			bis = h + 1
			if fh > max_fehlt:
				max_fehlt = fh

	# Kurze Schwankungen unter 0,2 MW oder unter einer vollen Stunde loesen nichts aus
	if betr_stunden < 1 or max_fehlt < schwelle_eff:
		s["notfall"] = null
		return null

	var orte: Array[String] = []
	var cust: Dictionary = d.get("cust", {})
	for cid: String in cust:
		var la: Array = cust[cid]["l"]
		var sa: Array = cust[cid]["s"]
		var hat_ausfall: bool = false
		for h: int in range(von, mini(24, bis)):
			if float(la[h]) - float(sa[h]) >= 0.15:
				hat_ausfall = true
				break
		if hat_ausfall:
			orte.append(cid)
	orte.sort()

	var ursache: String = _ermittle_ursache(s, peak_mw, d, von, bis)
	var nf: Dictionary = {
		"ursache": ursache,
		"fehlt_mw": RegelnLand.runde_stellen(max_fehlt, 2),
		"fehlt_mwh": RegelnLand.runde_stellen(fehlt_mwh, 2),
		"von": von,
		"bis": bis,
		"orte": orte,
		"peak_mw": RegelnLand.runde_stellen(peak_mw, 2),
		"monat": sm,
		"entschieden": false,
		"automatisch": false,
		"gebucht": false,
		"wahl": "",
		"notstrom_kosten": 0.0,
		"entschaedigung": 0.0,
		"abgeschaltet": [],
	}
	if ursache == "sturm":
		nf["sturm_ids"] = _sturm_offene_ids(s)
	s["notfall"] = nf
	_pruefe_vorsorge_automatik(s, nf)
	return nf


static func _waehle_abschalt_orte_vorsorge(s: Dictionary, nf: Dictionary, abs_d: Dictionary) -> Array[String]:
	var benoetigt: float = float(abs_d["benoetigt_mw"])
	var opt_map: Dictionary = {}
	for oe: Dictionary in abs_d["orte"]:
		opt_map[String(oe["id"])] = oe
	var sites: Dictionary = s.get("sites", {})
	var vors: Dictionary = vorsorge_holen(s)
	var gewaehlt: Array[String] = []
	var ges_mw: float = 0.0

	# 1. Zuerst Grossbetriebe mit freiem Abschaltvertrag
	for oe: Dictionary in abs_d["orte"]:
		var oid: String = String(oe["id"])
		if sites.has(oid) and _ist_abschalt_frei(sites[oid]):
			gewaehlt.append(oid)
			ges_mw += float(oe["mw"])
			if ges_mw >= benoetigt - 0.05:
				return gewaehlt

	# 2. Danach die vom Spieler festgelegte Reihenfolge in s.vorsorge.reihenfolge
	for r_v: Variant in vors.get("reihenfolge", []):
		var oid: String = String(r_v)
		if opt_map.has(oid) and not gewaehlt.has(oid):
			gewaehlt.append(oid)
			ges_mw += float((opt_map[oid] as Dictionary)["mw"])
			if ges_mw >= benoetigt - 0.05:
				return gewaehlt

	# 3. Danach betroffene Orte, zuletzt restliche Kunden nach Last
	for cid: Variant in nf.get("orte", []):
		var cstr: String = String(cid)
		if opt_map.has(cstr) and not gewaehlt.has(cstr):
			gewaehlt.append(cstr)
			ges_mw += float((opt_map[cstr] as Dictionary)["mw"])
			if ges_mw >= benoetigt - 0.05:
				return gewaehlt
	for oe: Dictionary in abs_d["orte"]:
		var oid: String = String(oe["id"])
		if not gewaehlt.has(oid):
			gewaehlt.append(oid)
			ges_mw += float(oe["mw"])
			if ges_mw >= benoetigt - 0.05:
				break
	return gewaehlt


static func _pruefe_vorsorge_automatik(s: Dictionary, nf: Dictionary) -> void:
	# Das Notfallfenster kommt nur beim ersten Mal, wenn die Grenze nicht reicht
	# oder ein Kunde sonst kuendigt. Fuer dieselbe Ursache hoechstens einmal im Jahr.
	if not RegelnIdeen.aktiv("vorsorge"):
		return
	var st: Dictionary = s.get("st", {})
	var sm: int = int(s.get("m", 0))
	var ursache: String = String(nf.get("ursache", "ueberlast"))
	var gesehen: bool = int(st.get("notfall_fenster_gesehen", 0)) > 0
	if not gesehen:
		# Allererstes Mal: Fenster zeigen
		return

	var u_map: Dictionary = st.get("notfall_ursache_monat", {}) if st.get("notfall_ursache_monat", null) is Dictionary else {}
	var ursache_gesperrt: bool = u_map.has(ursache) and (sm - int(u_map[ursache])) < 12

	var opt: Dictionary = optionen(s)
	var ns: Dictionary = opt["notstrom"]
	var abs_d: Dictionary = opt["abschalten"]
	var vors: Dictionary = vorsorge_holen(s)
	var will_ns: bool = bool(vors.get("notstrom", true))
	var grenze: float = float(vors.get("grenze", 200.0))
	var ns_moeglich: bool = bool(ns["moeglich"])
	var ns_kosten: float = float(ns["kosten"])

	# 1. Reicht Notstrom innerhalb der Grenze? -> automatisch Notstrom ohne Fenster!
	if will_ns and ns_moeglich and ns_kosten <= grenze + 0.01:
		nf["entschieden"] = true
		nf["automatisch"] = true
		nf["wahl"] = "notstrom"
		nf["notstrom_kosten"] = ns_kosten
		return

	# 2. Pruefen, wen Abschalten treffen wuerde und ob jemand sonst kuendigt
	var gewaehlt: Array[String] = _waehle_abschalt_orte_vorsorge(s, nf, abs_d)
	var kg: int = kuendigungsgrenze(s)
	var sites: Dictionary = s.get("sites", {})
	var kuendigt_jemand: bool = false
	for cid: String in gewaehlt:
		if sites.has(cid):
			var o: Dictionary = sites[cid]
			if not _ist_abschalt_frei(o) and int(o.get("ausfaelle", 0)) + 1 >= kg:
				kuendigt_jemand = true
				break

	# Wenn die Grenze nicht reicht oder ein Kunde sonst kuendigt (und Ursache nicht im selben Jahr schon kam): Fenster zeigen!
	if not ursache_gesperrt and (kuendigt_jemand or (will_ns and (not ns_moeglich or ns_kosten > grenze + 0.01))):
		return

	# Sonst automatisch nach Vorsorge handeln (Notstrom falls moeglich & gewuenscht, sonst Abschalten nach Reihenfolge)
	if will_ns and ns_moeglich and kuendigt_jemand:
		nf["entschieden"] = true
		nf["automatisch"] = true
		nf["wahl"] = "notstrom"
		nf["notstrom_kosten"] = ns_kosten
		return

	nf["entschieden"] = true
	nf["automatisch"] = true
	nf["wahl"] = "abschalten"
	nf["abgeschaltet"] = gewaehlt


static func buche_automatisch(s: Dictionary, nf: Dictionary, ev_aus: Array = []) -> void:
	if bool(nf.get("gebucht", false)):
		return
	var wahl: String = String(nf.get("wahl", ""))
	if wahl == "notstrom":
		var kosten: float = float(nf.get("notstrom_kosten", 0.0))
		s["cash"] = float(s["cash"]) - kosten
		nf["gebucht"] = true
		ev_aus.append({"t": "notfall_notstrom", "kosten": kosten, "mw": float(nf.get("fehlt_mw", 0.0)), "automatisch": true})
	elif wahl == "abschalten":
		var orte: Array = nf.get("abgeschaltet", [])
		nf["entschieden"] = false
		entscheide(s, "abschalten", orte, ev_aus, true)
		nf["automatisch"] = true


static func _entschaedigung_fuer_ort(s: Dictionary, o: Dictionary, von: int, bis: int, ist_sturm: bool) -> float:
	var m: int = int(s.get("m", 0))
	var kaelte: float = float((s.get("wx", {}) as Dictionary).get("cold", 1.0))
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var basis_pr: float = float(o["pr"]) if (o.has("pr") and float(o["pr"]) != 0.0) else float(t["pr"])
	var pr_eff: float = basis_pr * RegelnR2.kundenpreis_faktor(s)
	var mwh_fenster: float = 0.0
	for h: int in range(maxi(0, von), mini(24, bis)):
		mwh_fenster += RegelnDaten.bedarf(s, o, m, h, kaelte)
	var tage_fak: float = 1.5 if ist_sturm else 3.0
	var schw_e: String = String(s.get("schwierigkeit", "normal"))
	var diff_e: float = 0.55 if schw_e == "entspannt" else (0.85 if schw_e == "normal" else 1.0)
	var betrag: float = mwh_fenster * tage_fak * pr_eff * ENTSCHAEDIGUNG_FAKTOR * diff_e * 0.001
	return float(RegelnLand.js_round(maxf(25.0, betrag) / 5.0) * 5)


static func optionen(s: Dictionary) -> Dictionary:
	if not RegelnR2.ist_r2(s):
		return {"aktiv": false, "notstrom": {"moeglich": false, "grund": "grund.nur_regelwerk2", "max_mw": 0.0, "kosten": 0.0}, "abschalten": {"benoetigt_mw": 0.0, "orte": []}}
	var nf_v: Variant = s.get("notfall", null)
	if not (nf_v is Dictionary):
		return {"aktiv": false, "notstrom": {"moeglich": false, "grund": "grund.kein_notfall", "max_mw": 0.0, "kosten": 0.0}, "abschalten": {"benoetigt_mw": 0.0, "orte": []}}

	var nf: Dictionary = nf_v
	var fehlt_mw: float = float(nf.get("fehlt_mw", 0.0))
	var fehlt_mwh: float = float(nf.get("fehlt_mwh", fehlt_mw))
	var peak_mw: float = float(nf.get("peak_mw", fehlt_mw))
	var von: int = int(nf.get("von", 17))
	var bis: int = int(nf.get("bis", 21))
	var ist_sturm: bool = String(nf.get("ursache", "")) == "sturm"

	var max_mw: float = notstrom_max_mw(s, peak_mw)
	var tage_fak: float = 1.5 if ist_sturm else 3.0
	var schw_nf: String = String(s.get("schwierigkeit", "normal"))
	var diff_fak: float = 0.55 if schw_nf == "entspannt" else (0.85 if schw_nf == "normal" else 1.0)
	var kosten_ns: float = float(RegelnLand.js_round((NOTSTROM_GRUNDKOSTEN * diff_fak + fehlt_mwh * tage_fak * NOTSTROM_PREIS_MWH * 0.001 * diff_fak) / 10.0) * 10)
	var ns_moeglich: bool = fehlt_mw <= max_mw + 0.01
	var ns_grund: String = "" if ns_moeglich else "grund.notstrom_zu_klein"

	var kg: int = kuendigungsgrenze(s)
	var orte_liste: Array[Dictionary] = []
	var m: int = int(s.get("m", 0))
	var kaelte: float = float((s.get("wx", {}) as Dictionary).get("cold", 1.0))
	var spitzen_h: int = clampi((von + bis) / 2, 0, 23)
	for o: Dictionary in RegelnDaten.kunden(s):
		var oid: String = String(o["id"])
		var last_mw: float = 0.0
		for h: int in range(maxi(0, von), mini(24, bis)):
			last_mw = maxf(last_mw, RegelnDaten.bedarf(s, o, m, h, kaelte))
		if last_mw <= 0.01:
			last_mw = RegelnDaten.bedarf(s, o, m, spitzen_h, kaelte)
		orte_liste.append({
			"id": oid,
			"name": String(o.get("n", oid)),
			"mw": RegelnLand.runde_stellen(last_mw, 2),
			"entschaedigung": 0.0 if _ist_abschalt_frei(o) else _entschaedigung_fuer_ort(s, o, von, bis, ist_sturm),
			"ausfaelle_bisher": int(o.get("ausfaelle", 0)),
			"kuendigt_bei": kg,
			"abschaltbar": _ist_abschalt_frei(o),
		})
	orte_liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["mw"]) > float(b["mw"])
	)

	return {
		"aktiv": true,
		"notfall": nf,
		"notstrom": {
			"moeglich": ns_moeglich,
			"grund": ns_grund,
			"max_mw": max_mw,
			"kosten": kosten_ns,
			"preis_mwh": NOTSTROM_PREIS_MWH,
		},
		"abschalten": {
			"benoetigt_mw": fehlt_mw,
			"orte": orte_liste,
		},
	}


static func entscheide(s: Dictionary, wahl: String, orte: Array = [], ev_aus: Array = [], ist_automatisch: bool = false) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	var nf_v: Variant = s.get("notfall", null)
	if not (nf_v is Dictionary):
		return false
	var nf: Dictionary = nf_v
	if bool(nf.get("gebucht", false)):
		return false
	if bool(nf.get("entschieden", false)) and not bool(nf.get("automatisch", false)):
		return false

	var opt: Dictionary = optionen(s)
	var st_merke: Dictionary = s["st"]
	if not ist_automatisch:
		st_merke["notfall_fenster_gesehen"] = 1
		st_merke["notfall_fenster_anzahl"] = int(st_merke.get("notfall_fenster_anzahl", 0)) + 1
		if not st_merke.has("notfall_ursache_monat") or not (st_merke["notfall_ursache_monat"] is Dictionary):
			st_merke["notfall_ursache_monat"] = {}
		(st_merke["notfall_ursache_monat"] as Dictionary)[String(nf.get("ursache", "ueberlast"))] = int(s.get("m", 0))

	if wahl == "notstrom":
		var ns: Dictionary = opt["notstrom"]
		if not bool(ns["moeglich"]):
			return false
		var kosten: float = float(ns["kosten"])
		s["cash"] = float(s["cash"]) - kosten
		nf["entschieden"] = true
		nf["automatisch"] = ist_automatisch
		nf["gebucht"] = true
		nf["wahl"] = "notstrom"
		nf["notstrom_kosten"] = kosten
		ev_aus.append({"t": "notfall_notstrom", "kosten": kosten, "mw": float(nf["fehlt_mw"])})
		return true

	if wahl == "abschalten":
		var abs_d: Dictionary = opt["abschalten"]
		var benoetigt: float = float(abs_d["benoetigt_mw"])
		var opt_map: Dictionary = {}
		for oe: Dictionary in abs_d["orte"]:
			opt_map[String(oe["id"])] = oe

		var gewaehlt: Array[String] = []
		if orte.is_empty():
			gewaehlt = _waehle_abschalt_orte_vorsorge(s, nf, abs_d)
		else:
			var ges_mw: float = 0.0
			var alle_mw: float = 0.0
			for oe: Dictionary in abs_d["orte"]:
				alle_mw += float(oe["mw"])
			for cid: Variant in orte:
				var cstr: String = String(cid)
				if opt_map.has(cstr) and not gewaehlt.has(cstr):
					gewaehlt.append(cstr)
					ges_mw += float((opt_map[cstr] as Dictionary)["mw"])
			if gewaehlt.is_empty():
				return false
			if ges_mw < minf(benoetigt, alle_mw) - 0.05:
				return false

		var sites: Dictionary = s["sites"]
		var st: Dictionary = s["st"]
		var kg: int = kuendigungsgrenze(s)
		var ges_entsch: float = 0.0
		var straf_anzahl: int = 0
		for cid: String in gewaehlt:
			if not sites.has(cid):
				continue
			var o: Dictionary = sites[cid]
			if _ist_abschalt_frei(o):
				# Abschaltvertrag: ohne Strafe, ohne Ausfallzaehler, bis 4x pro Jahr
				o["abschalt_jahr"] = int(o.get("abschalt_jahr", 0)) + 1
				continue
			straf_anzahl += 1
			var entsch: float = float((opt_map[cid] as Dictionary)["entschaedigung"])
			ges_entsch += entsch
			var neu_ausf: int = int(o.get("ausfaelle", 0)) + 1
			o["ausfaelle"] = neu_ausf
			o["ruhe_monate"] = 0
			if neu_ausf >= kg:
				o["on"] = 0
				o["gekuendigt"] = 1
				ev_aus.append({"t": "kunde_kuendigt", "id": cid, "n": String(o.get("n", cid)), "ausfaelle": neu_ausf})

		s["cash"] = float(s["cash"]) - ges_entsch
		if straf_anzahl > 0:
			var ansehen_abzug: float = minf(24.0, float(straf_anzahl) * 8.0)
			st["ansehen"] = RegelnLand.runde_stellen(RegelnLand.clamp64(float(st.get("ansehen", 100.0)) - ansehen_abzug, 0.0, 100.0), 1)
			var nf_anz: int = int(st.get("notfaelle_ausfall", 0)) + 1
			st["notfaelle_ausfall"] = nf_anz
			if String(s.get("schwierigkeit", "normal")) == "hart":
				if nf_anz >= LIZENZ_VERLUST_HART:
					s["over"] = 1
					s["over_grund"] = "lizenz_verlust"
					ev_aus.append({"t": "lizenz_verlust", "anzahl": nf_anz})
				elif nf_anz >= LIZENZ_WARNUNG_HART:
					st["lizenz_warnung"] = 1
					ev_aus.append({"t": "lizenz_warnung", "anzahl": nf_anz, "grenze": LIZENZ_VERLUST_HART})
		ev_aus.append({"t": "notfall_abgeschaltet", "orte": gewaehlt, "entschaedigung": ges_entsch})

		nf["entschieden"] = true
		nf["automatisch"] = ist_automatisch
		nf["gebucht"] = true
		nf["wahl"] = "abschalten"
		nf["abgeschaltet"] = gewaehlt
		nf["entschaedigung"] = ges_entsch
		return true

	return false


# --- Runde 6 Abschnitt 3: Dauerhafter Mangel & Folgen ---

static func _engpass_leitung_fuer_ort(s: Dictionary, ort_id: String, d: Dictionary) -> int:
	var lines: Array = s.get("lines", [])
	var d_line: Array = d.get("line", [])
	var sp: Array = RegelnDaten.spannungen_fuer(s)
	var best_lid: int = -1
	var best_ausl: float = 0.0
	for li: int in range(lines.size()):
		var l: Dictionary = lines[li]
		if String(l["a"]) != ort_id and String(l["b"]) != ort_id:
			continue
		if String(l["st"]) == "aus":
			return int(l["id"])
		if String(l["st"]) != "ok" or li >= d_line.size():
			continue
		var cap: float = float(sp[int(l["v"])]["cap"])
		var max_f: float = 0.0
		for fv: float in d_line[li]:
			max_f = maxf(max_f, absf(fv))
		var ausl: float = max_f / cap if cap > 0.0 else 0.0
		if ausl > best_ausl:
			best_ausl = ausl
			best_lid = int(l["id"])
	return best_lid if best_ausl >= 0.85 else -1


static func _mangel_stufen(s: Dictionary, monate: int) -> Dictionary:
	var ms: Dictionary = mangel_schwellen(s)
	var r_s: int = int(ms["rabatt"])
	var k_s: int = int(ms["keine_anfragen"])
	var w_s: int = int(ms["warnung"])
	var q_s: int = int(ms["kuendigung"])
	var folge: String = ""
	var naechste: String = "rabatt"
	var in_m: int = maxi(1, r_s - monate)
	if monate >= w_s:
		folge = "warnung"
		naechste = "kuendigung"
		in_m = maxi(1, q_s - monate)
	elif monate >= k_s:
		folge = "keine_anfragen"
		naechste = "warnung"
		in_m = maxi(1, w_s - monate)
	elif monate >= r_s:
		folge = "rabatt"
		naechste = "keine_anfragen"
		in_m = maxi(1, k_s - monate)
	return {"folge": folge, "naechste_folge": naechste, "in_monaten": in_m}


static func mangel(s: Dictionary, d_vorgabe: Dictionary = {}) -> Array:
	var erg: Array = []
	if not RegelnR2.ist_r2(s):
		return erg
	var sm: int = int(s.get("m", 0))
	var d: Dictionary = d_vorgabe if not d_vorgabe.is_empty() else RegelnNetz.heute(s)
	var cust: Dictionary = d.get("cust", {})
	var nf_v: Variant = s.get("notfall", null)
	var nf_u: String = String((nf_v as Dictionary).get("ursache", "engpass")) if nf_v is Dictionary else "engpass"
	for o: Dictionary in RegelnDaten.kunden(s):
		var oid: String = String(o["id"])
		var mm: int = int(o.get("mangel_monate", 0))
		var jetzt_fehlt: bool = false
		if cust.has(oid):
			var la: Array = cust[oid]["l"]
			var sa: Array = cust[oid]["s"]
			for h: int in range(24):
				if float(la[h]) - float(sa[h]) >= 0.15:
					jetzt_fehlt = true
					break
		if mm <= 0 and not jetzt_fehlt:
			continue
		var seit: int = int(o.get("mangel_seit", sm))
		var ursache: String = String(o.get("mangel_ursache", nf_u))
		var lid: int = int(o.get("mangel_leitung", _engpass_leitung_fuer_ort(s, oid, d)))
		if lid < 0 and jetzt_fehlt:
			lid = _engpass_leitung_fuer_ort(s, oid, d)
		var stufen: Dictionary = _mangel_stufen(s, mm)
		erg.append({
			"ort": oid,
			"seit": seit,
			"ursache": ursache,
			"leitung": lid,
			"folge": String(stufen["folge"]),
			"naechste_folge": String(stufen["naechste_folge"]),
			"in_monaten": int(stufen["in_monaten"]),
		})
	erg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["in_monaten"]) < int(b["in_monaten"])
	)
	return erg


static func buche_mangel_monat(s: Dictionary, d: Dictionary, nf_v: Variant, ev_aus: Array) -> void:
	if not RegelnR2.ist_r2(s):
		return
	var sm: int = int(s.get("m", 0))
	var ms: Dictionary = mangel_schwellen(s)
	var w_s: int = int(ms["warnung"])
	var q_s: int = int(ms["kuendigung"])
	var cust: Dictionary = d.get("cust", {})
	var notstrom_deckt: bool = (nf_v is Dictionary) and String((nf_v as Dictionary).get("wahl", "")) == "notstrom"
	var abgeschaltet: Array = (nf_v as Dictionary).get("abgeschaltet", []) if nf_v is Dictionary else []
	var nf_u: String = String((nf_v as Dictionary).get("ursache", "engpass")) if nf_v is Dictionary else "engpass"
	for o: Dictionary in RegelnDaten.kunden(s):
		var oid: String = String(o["id"])
		var fehlt_ort: bool = false
		if cust.has(oid):
			var la: Array = cust[oid]["l"]
			var sa: Array = cust[oid]["s"]
			for h: int in range(24):
				if float(la[h]) - float(sa[h]) >= 0.15:
					fehlt_ort = true
					break
		if abgeschaltet.has(oid) and not _ist_abschalt_frei(o):
			fehlt_ort = true
		if notstrom_deckt and not abgeschaltet.has(oid):
			fehlt_ort = false
		if fehlt_ort:
			var mm_neu: int = int(o.get("mangel_monate", 0)) + 1
			if mm_neu == 1:
				o["mangel_seit"] = sm
			o["mangel_monate"] = mm_neu
			o["mangel_ursache"] = nf_u
			o["mangel_leitung"] = _engpass_leitung_fuer_ort(s, oid, d)
			if mm_neu == w_s:
				ev_aus.append({"t": "mangel_warnung", "id": oid, "n": String(o.get("n", oid)), "in_monaten": q_s - mm_neu})
			elif mm_neu >= q_s:
				o["on"] = 0
				o["gekuendigt"] = 1
				ev_aus.append({"t": "kunde_kuendigt", "id": oid, "n": String(o.get("n", oid)), "grund": "mangel"})
		else:
			var mm_alt: int = int(o.get("mangel_monate", 0))
			if mm_alt > 0:
				var mm_neu: int = maxi(0, mm_alt - 1)
				o["mangel_monate"] = mm_neu
				if mm_neu == 0:
					o.erase("mangel_seit")
					o.erase("mangel_ursache")
					o.erase("mangel_leitung")


# --- Runde 5 Abschnitt 6: Ereignisse fuer diesen Spieler erklaeren ---

static func ereignisinfo(s: Dictionary, id: String) -> Dictionary:
	# Liefert {wirkung_monat, dauer, ursachen, massnahmen} berechnet auf dem echten Netz dieses Spielers.
	# wirkung_monat in Tsd. EUR (negativ = Mehrkosten/Ergebnisverlust pro Monat).
	var m: int = int(s.get("m", 0))
	var wx_basis: Dictionary = {
		"wind": (s.get("wx", {}) as Dictionary).get("wind", []).duplicate(),
		"sun": float((s.get("wx", {}) as Dictionary).get("sun", 0.75)),
		"cold": 1.0,
	}
	if (wx_basis["wind"] as Array).size() < 24:
		var wa: Array[float] = []
		wa.resize(24)
		wa.fill(0.45)
		wx_basis["wind"] = wa

	var s_norm: Dictionary = s.duplicate(false)
	s_norm["kris"] = 0
	s_norm["hit"] = null
	var px_norm: Dictionary = (s.get("px", {"gas": 98, "kohle": 68, "oel": 132}) as Dictionary).duplicate()
	if int(s.get("kris", 0)) > 0:
		px_norm["gas"] = 98
		px_norm["kohle"] = 68
		px_norm["oel"] = 132
	s_norm["px"] = px_norm
	s_norm["wx"] = wx_basis
	var d_norm: Dictionary = RegelnNetz.rechne_tag(s_norm, m, wx_basis)
	var pf_norm: float = RegelnFinanzlage.ergebnis_aus_mix(s_norm, d_norm) if RegelnR2.ist_r2(s_norm) else RegelnNetz.ergebnis(s_norm, d_norm)

	var wirkung: float = 0.0
	var dauer: int = 1
	var ursachen: Array[String] = []
	var massnahmen: Array[String] = []

	match id:
		"krise":
			dauer = maxi(1, int(s.get("kris", 0))) if int(s.get("kris", 0)) > 0 else 5
			var s_k: Dictionary = s_norm.duplicate(false)
			s_k["kris"] = dauer
			s_k["px"] = {"gas": 185, "kohle": 84, "oel": 175}
			var d_k: Dictionary = RegelnNetz.rechne_tag(s_k, m, wx_basis)
			var pf_k: float = RegelnFinanzlage.ergebnis_aus_mix(s_k, d_k) if RegelnR2.ist_r2(s_k) else RegelnNetz.ergebnis(s_k, d_k)
			wirkung = pf_k - pf_norm
			ursachen = ["ereignis.ursache.gaspreis"]
			if float(d_k["impc"]) > float(d_norm["impc"]) + 1.0:
				ursachen.append("ereignis.ursache.importpreis")
			massnahmen = ["ereignis.massnahme.brennstoffvertrag", "ereignis.massnahme.gasspeicher", "ereignis.massnahme.erneuerbare"]

		"hitze":
			dauer = 1
			var wx_h: Dictionary = wx_basis.duplicate(true)
			wx_h["hitze"] = 1
			wx_h["sun"] = 1.0
			var d_h: Dictionary = RegelnNetz.rechne_tag(s_norm, m, wx_h)
			var pf_h: float = RegelnFinanzlage.ergebnis_aus_mix(s_norm, d_h) if RegelnR2.ist_r2(s_norm) else RegelnNetz.ergebnis(s_norm, d_h)
			wirkung = pf_h - pf_norm
			ursachen = ["ereignis.ursache.wasser_niedrig", "ereignis.ursache.kuehlwasser"]
			massnahmen = ["ereignis.massnahme.solar_speicher", "ereignis.massnahme.netzanschluss"]

		"kaelte":
			dauer = 1
			var wx_c: Dictionary = wx_basis.duplicate(true)
			wx_c["cold"] = 1.15
			var m_wi: int = 10 if RegelnDaten.jahreszeit(m) != 3 else m
			var d_c0: Dictionary = RegelnNetz.rechne_tag(s_norm, m_wi, wx_basis)
			var pf_c0: float = RegelnFinanzlage.ergebnis_aus_mix(s_norm, d_c0) if RegelnR2.ist_r2(s_norm) else RegelnNetz.ergebnis(s_norm, d_c0)
			var d_c: Dictionary = RegelnNetz.rechne_tag(s_norm, m_wi, wx_c)
			var pf_c: float = RegelnFinanzlage.ergebnis_aus_mix(s_norm, d_c) if RegelnR2.ist_r2(s_norm) else RegelnNetz.ergebnis(s_norm, d_c)
			wirkung = pf_c - pf_c0
			ursachen = ["ereignis.ursache.heizbedarf", "ereignis.ursache.importspitze"]
			massnahmen = ["ereignis.massnahme.reserve_ausbauen", "ereignis.massnahme.importvertrag"]

		"sturm":
			dauer = 1
			var gef: Array = RegelnR2.gefaehrdet(s)
			var lines_ok: int = gef.size()
			var fak_st: float = 0.5 if RegelnDaten.hat_faehigkeit(s, "sturm") else 1.0
			var erwartete_treffer: int = maxi(1, RegelnLand.js_round((1.0 + float(lines_ok) / 14.0) * fak_st)) if lines_ok >= 2 else 0
			var rep_sum: float = 0.0
			var hat_krit: bool = false
			for gi: int in range(mini(erwartete_treffer, gef.size())):
				var lid: int = int((gef[gi] as Dictionary)["id"])
				if not ((gef[gi] as Dictionary).get("dunkel", []) as Array).is_empty():
					hat_krit = true
				for l: Dictionary in s.get("lines", []):
					if int(l["id"]) == lid:
						rep_sum += RegelnBauen.reparaturkosten(l, s)
						break
			var ausfall_schaetz: float = 65.0 * float(erwartete_treffer) if hat_krit else 15.0 * float(erwartete_treffer)
			wirkung = -(rep_sum + ausfall_schaetz)
			ursachen = ["ereignis.ursache.freileitungen"]
			if hat_krit:
				ursachen.append("ereignis.ursache.keine_redundanz")
			massnahmen = ["ereignis.massnahme.bereitschaft", "ereignis.massnahme.verstaerken", "ereignis.massnahme.ringnetz"]

		"flaute":
			dauer = 1
			var wx_f: Dictionary = wx_basis.duplicate(true)
			wx_f["calm"] = 1
			var wf: Array[float] = []
			wf.resize(24)
			wf.fill(0.03)
			wx_f["wind"] = wf
			var d_f: Dictionary = RegelnNetz.rechne_tag(s_norm, m, wx_f)
			var pf_f: float = RegelnFinanzlage.ergebnis_aus_mix(s_norm, d_f) if RegelnR2.ist_r2(s_norm) else RegelnNetz.ergebnis(s_norm, d_f)
			wirkung = pf_f - pf_norm
			ursachen = ["ereignis.ursache.wind_fehlt", "ereignis.ursache.import_teuer"]
			massnahmen = ["ereignis.massnahme.speicher_gas", "ereignis.massnahme.importvertrag"]

		_:
			return {"wirkung_monat": 0.0, "dauer": 0, "ursachen": [], "massnahmen": []}

	return {
		"wirkung_monat": RegelnLand.runde_stellen(wirkung, 1),
		"dauer": dauer,
		"ursachen": ursachen,
		"massnahmen": massnahmen,
	}
