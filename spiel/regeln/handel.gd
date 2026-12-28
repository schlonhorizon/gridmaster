# Runde 5 Abschnitt 1: Netzanschluss von Anfang an, Importvertraege, Aussenhandel und Abregelung.
# Gilt ausschliesslich fuer Regelwerk 2; Regelwerk 1 bleibt unveraendert.
class_name RegelnHandel
extends RefCounted

const IMPORTVERTRAEGE: Array = [
	{
		"id": "verbund_klein",
		"name": "Nachbarverbund 3 MW",
		"mw": 3.0,
		"preis": 165.0,
		"grundgebuehr": 12.0,
		"laufzeit": 12,
		"skill": "",
		"text": "Sichert dir zwölf Monate lang 3 MW zusätzlichen Import zum festen Preis von 165 €/MWh.",
	},
	{
		"id": "landesnetz_mittel",
		"name": "Landesnetz 6 MW",
		"mw": 6.0,
		"preis": 155.0,
		"grundgebuehr": 24.0,
		"laufzeit": 12,
		"skill": "boerse",
		"text": "Sichert dir zwölf Monate lang 6 MW zusätzlichen Import zum festen Preis von 155 €/MWh.",
	},
	{
		"id": "winter_reserve",
		"name": "Reservevertrag 10 MW",
		"mw": 10.0,
		"preis": 175.0,
		"grundgebuehr": 38.0,
		"laufzeit": 12,
		"skill": "vertrag",
		"text": "Sichert dir zwölf Monate lang 10 MW zusätzliche Importreserve zum festen Preis von 175 €/MWh.",
	},
]

const ABREGELN_RAENGE: Array[String] = ["zuerst", "normal", "zuletzt"]


static func ist_netzanschluss_art(k: String) -> bool:
	return k == "netz" or k == "netz_m" or k == "netz_g" or k == "grenz"


static func _finde_startplatz(s: Dictionary) -> Array[float]:
	var karte: Dictionary = RegelnLand.karte()
	var start_f: String = String(karte.get("start", "alt"))
	var felder: Dictionary = karte["felder"]
	var f_data: Dictionary = felder[start_f]
	var fx: float = float(f_data["x"])
	var fz: float = float(f_data["z"])
	var sites: Dictionary = s["sites"]
	var ref_x: float = float(sites["akw"]["x"]) if sites.has("akw") else fx
	var ref_z: float = float(sites["akw"]["z"]) if sites.has("akw") else fz

	var best_x: float = 0.0
	var best_z: float = 0.0
	var best_score: float = -1e18
	var gefunden: bool = false

	var kf: float = RegelnLand.karten_faktor()
	var such_r: int = int(ceil(32.0 * kf))
	var schritt: int = maxi(2, int(round(2.0 * kf)))
	var min_d_akw: float = 8.5 * kf
	var max_d_akw: float = 18.5 * kf
	var ziel_d_akw: float = 13.0 * kf

	# Am aeusseren Rand des Startfelds in 20-kV-Reichweite zum alten Kraftwerk suchen
	for dx_i: int in range(-such_r, such_r + 1, schritt):
		for dz_i: int in range(-such_r, such_r + 1, schritt):
			var pos: Array = RegelnLand.einrasten(fx + float(dx_i), fz + float(dz_i))
			var rx: float = float(pos[0])
			var rz: float = float(pos[1])
			var fb: Variant = RegelnLand.feld_bei(rx, rz)
			if not (fb is String) or String(fb) != start_f:
				continue
			var y: float = RegelnLand.hoehe(rx, rz)
			if y < -1.0:
				continue
			if RegelnLand.fluss_abstand(rx, rz) < 6.0:
				continue
			var d_akw: float = RegelnLand.hypot(rx - ref_x, rz - ref_z)
			if d_akw < min_d_akw or d_akw > max_d_akw:
				continue
			var zu_nah: bool = false
			var r_netz: float = float(RegelnDaten.ARTEN["netz"]["r"])
			for sid: String in sites:
				var o: Dictionary = sites[sid]
				var r_o: float = float(RegelnDaten.ARTEN[o["k"]]["r"])
				if RegelnLand.hypot(float(o["x"]) - rx, float(o["z"]) - rz) < (r_netz + r_o) * 1.05:
					zu_nah = true
					break
			if zu_nah:
				continue
			# Moeglichst nah am West-/Nordrand des Startfelds (Kartenrand), gut erreichbar ab akw
			var rand_dist: float = RegelnLand.hypot(rx - fx, rz - fz)
			var west_bonus: float = maxf(0.0, ref_x - rx) * 0.6
			var score: float = rand_dist + west_bonus - absf(d_akw - ziel_d_akw) * 0.4
			if not gefunden or score > best_score:
				gefunden = true
				best_score = score
				best_x = rx
				best_z = rz
	if gefunden:
		return [best_x, best_z]
	return []


static func stelle_netzanschluss_sicher(s: Dictionary) -> void:
	# Setzt in R2 (bei Neustart oder Laden eines alten Spielstands) den kleinen Start-Netzanschluss im Startfeld.
	if not RegelnR2.ist_r2(s):
		return
	var sites: Dictionary = s.get("sites", {})
	for sid: String in sites:
		var k: String = String((sites[sid] as Dictionary).get("k", ""))
		if k == "netz" or k == "netz_m" or k == "netz_g":
			s["netz_migriert"] = 1
			return
	if bool(s.get("netz_migriert", 0)):
		return
	var platz: Array[float] = _finde_startplatz(s)
	if platz.is_empty():
		s["netz_migriert"] = 1
		return
	var rx: float = platz[0]
	var rz: float = platz[1]
	var start_f: String = String(RegelnLand.karte().get("start", "alt"))
	var nid: String = "netz_start"
	sites[nid] = {
		"id": nid,
		"k": "netz",
		"f": start_f,
		"n": "Netzanschluss",
		"x": rx,
		"z": rz,
		"st": "ok",
		"m": 0,
		"stufe": 1,
	}
	# Mit dem alten Kraftwerk (oder dem naechsten passenden Knoten im Startfeld) per 20-kV-Leitung verbinden
	var ziel_id: String = ""
	if sites.has("akw") and String(sites["akw"].get("st", "")) == "ok":
		ziel_id = "akw"
	else:
		var best_d: float = float(RegelnDaten.spannungen_fuer(s)[0]["max"])
		for sid: String in sites:
			if sid == nid:
				continue
			var o: Dictionary = sites[sid]
			var lv: Array = RegelnDaten.ARTEN[o["k"]]["lv"]
			if String(o.get("st", "")) == "ok" and lv.has(0):
				var dd: float = RegelnLand.hypot(float(o["x"]) - rx, float(o["z"]) - rz)
				if dd < best_d:
					best_d = dd
					ziel_id = sid
	if not ziel_id.is_empty():
		var nl: int = int(s.get("nl", 1))
		s["nl"] = nl + 1
		var d_km: float = RegelnLand.runde_stellen(RegelnLand.abstand(sites[nid], sites[ziel_id]), 1)
		(s["lines"] as Array).append({
			"id": nl,
			"a": nid,
			"b": ziel_id,
			"v": 0,
			"d": d_km,
			"st": "ok",
			"n": 0,
		})
	s["netz_migriert"] = 1


static func _handel_bonus_mw(s: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 0.0
	var bonus: float = 0.0
	if RegelnDaten.hat_faehigkeit(s, "boerse"):
		bonus += 2.0
	if RegelnDaten.hat_faehigkeit(s, "hafenhandel"):
		bonus += 2.0
	return bonus


static func vertrag_bonus_mw(s: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 0.0
	var summe: float = 0.0
	for v: Variant in s.get("importvertraege", []):
		if v is Dictionary and int((v as Dictionary).get("rest", 0)) > 0:
			summe += float((v as Dictionary).get("mw", 0.0))
	return summe


static func vertrag_grundgebuehr(s: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 0.0
	var summe: float = 0.0
	for v: Variant in s.get("importvertraege", []):
		if v is Dictionary and int((v as Dictionary).get("rest", 0)) > 0:
			summe += float((v as Dictionary).get("grundgebuehr", 0.0))
	return summe


static func aktive_importvertraege(s: Dictionary) -> Array[Dictionary]:
	var erg: Array[Dictionary] = []
	if not RegelnR2.ist_r2(s):
		return erg
	for v: Variant in s.get("importvertraege", []):
		if v is Dictionary and int((v as Dictionary).get("rest", 0)) > 0:
			erg.append(v as Dictionary)
	return erg


static func kapazitaet_knoten(s: Dictionary, o: Dictionary, flaute: bool = false, mit_bonus: bool = false) -> Dictionary:
	var k: String = String(o["k"])
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var imp_mw: float = float(t.get("mw", 25.0))
	var exp_mw: float = float(t.get("exp_mw", imp_mw))
	if RegelnR2.ist_r2(s):
		if mit_bonus:
			var b: float = _handel_bonus_mw(s)
			imp_mw += b
			exp_mw += b
		if flaute and k == "grenz":
			imp_mw *= 0.80
	elif flaute:
		imp_mw *= 0.70
	return {"import": imp_mw, "export": exp_mw}


static func netzanschluss(s: Dictionary) -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	var own: Array = s.get("own", [])
	var wege: Array[Dictionary] = []
	var imp_ges: float = 0.0
	var exp_ges: float = 0.0
	var start_netz: Dictionary = {}
	var bonus_vergeben: bool = false

	for id: String in sites:
		var o: Dictionary = sites[id]
		var k: String = String(o["k"])
		var t: Dictionary = RegelnDaten.ARTEN[k]
		if String(t["t"]) != "n":
			continue
		if (k == "netz" or k == "netz_m" or k == "netz_g") and start_netz.is_empty():
			start_netz = o
		var ost_n: String = String(o.get("st", ""))
		if (ost_n != "ok" and ost_n != "umbau") or not own.has(o["f"]):
			continue
		var angeschlossen: bool = false
		for l: Dictionary in RegelnDaten.leitungen_von(s, id):
			if String(l.get("st", "")) == "ok":
				angeschlossen = true
				break
		if not angeschlossen:
			continue
		var kap: Dictionary = kapazitaet_knoten(s, o, false, not bonus_vergeben)
		bonus_vergeben = true
		var imp_w: float = float(kap["import"])
		var exp_w: float = float(kap["export"])
		imp_ges += imp_w
		exp_ges += exp_w
		wege.append({
			"id": id,
			"name": String(o.get("n", t["art"])),
			"import": RegelnLand.runde_stellen(imp_w, 1),
			"export": RegelnLand.runde_stellen(exp_w, 1),
		})

	# Laufende Importvertraege als eigene Wege/Kapazitaet ausweisen (nur wenn mindestens ein Netzanschluss aktiv ist)
	if not wege.is_empty():
		for v: Dictionary in aktive_importvertraege(s):
			var vmw: float = float(v["mw"])
			imp_ges += vmw
			wege.append({
				"id": String(v["id"]),
				"name": String(v["name"]),
				"import": RegelnLand.runde_stellen(vmw, 1),
				"export": 0.0,
			})

	var ausbau: Dictionary = {"moeglich": false, "grund": "grund.kein_ausbau", "kosten": 0.0, "import": 0.0, "export": 0.0}
	if not start_netz.is_empty():
		var t_alt: Dictionary = RegelnDaten.ARTEN[start_netz["k"]]
		var ziel_k: String = String(t_alt.get("naechste", ""))
		if not ziel_k.is_empty():
			var t_neu: Dictionary = RegelnDaten.ARTEN[ziel_k]
			var grund: String = RegelnR2.darf_ausbauen(s, start_netz)
			ausbau = {
				"moeglich": grund.is_empty(),
				"grund": grund,
				"kosten": RegelnR2.ausbaukosten(s, start_netz),
				"import": float(t_neu["mw"]),
				"export": float(t_neu.get("exp_mw", t_neu["mw"])),
				"ort_id": String(start_netz["id"]),
				"ziel": ziel_k,
			}

	return {
		"import_max": RegelnLand.runde_stellen(imp_ges, 1),
		"export_max": RegelnLand.runde_stellen(exp_ges, 1),
		"wege": wege,
		"ausbau": ausbau,
	}


static func importvertraege(s: Dictionary) -> Array[Dictionary]:
	var erg: Array[Dictionary] = []
	var r2: bool = RegelnR2.ist_r2(s)
	var aktiv_map: Dictionary = {}
	for v: Dictionary in aktive_importvertraege(s):
		aktiv_map[String(v["id"])] = int(v["rest"])
	for vorl: Dictionary in IMPORTVERTRAEGE:
		var vid: String = String(vorl["id"])
		var sk: String = String(vorl["skill"])
		var frei: bool = r2 and (sk.is_empty() or RegelnDaten.hat_faehigkeit(s, sk))
		var rest: int = int(aktiv_map.get(vid, 0))
		erg.append({
			"id": vid,
			"name": String(vorl["name"]),
			"mw": float(vorl["mw"]),
			"preis": float(vorl["preis"]),
			"grundgebuehr": float(vorl["grundgebuehr"]),
			"laufzeit": int(vorl["laufzeit"]),
			"text": String(vorl["text"]),
			"aktiv": rest > 0,
			"rest_monate": rest,
			"freigeschaltet": frei,
		})
	return erg


static func darf_importvertrag(s: Dictionary, id: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if bool(s.get("over", 0)):
		return "grund.spiel_beendet"
	var vorl: Dictionary = {}
	for v: Dictionary in IMPORTVERTRAEGE:
		if String(v["id"]) == id:
			vorl = v
			break
	if vorl.is_empty():
		return "grund.unbekannter_vertrag"
	var sk: String = String(vorl["skill"])
	if not sk.is_empty() and not RegelnDaten.hat_faehigkeit(s, sk):
		return "grund.braucht_faehigkeit|%s" % sk
	for akt: Dictionary in aktive_importvertraege(s):
		if String(akt["id"]) == id:
			return "grund.vertrag_laeuft"
	return ""


static func schliesse_importvertrag(s: Dictionary, id: String) -> bool:
	if not darf_importvertrag(s, id).is_empty():
		return false
	var vorl: Dictionary = {}
	for v: Dictionary in IMPORTVERTRAEGE:
		if String(v["id"]) == id:
			vorl = v
			break
	if not s.has("importvertraege") or not (s["importvertraege"] is Array):
		s["importvertraege"] = []
	(s["importvertraege"] as Array).append({
		"id": id,
		"name": String(vorl["name"]),
		"mw": float(vorl["mw"]),
		"preis": float(vorl["preis"]),
		"grundgebuehr": float(vorl["grundgebuehr"]),
		"rest": int(vorl["laufzeit"]),
	})
	return true


static func buche_monat(s: Dictionary, ev: Array) -> void:
	if not RegelnR2.ist_r2(s):
		return
	if not s.has("importvertraege") or not (s["importvertraege"] is Array):
		return
	var neu: Array = []
	for v: Variant in s["importvertraege"]:
		if not (v is Dictionary):
			continue
		var vd: Dictionary = v
		var r_neu: int = int(vd.get("rest", 0)) - 1
		vd["rest"] = r_neu
		if r_neu > 0:
			neu.append(vd)
		else:
			ev.append({"t": "importvertrag_ende", "id": String(vd.get("id", "")), "name": String(vd.get("name", ""))})
	s["importvertraege"] = neu


static func setze_abregelung(s: Dictionary, ort_id: String, rang: String) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	if not ABREGELN_RAENGE.has(rang):
		return false
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(ort_id):
		return false
	var o: Dictionary = sites[ort_id]
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var src: String = String(t.get("src", ""))
	if String(t["t"]) != "g" or src == "bat" or src == "psw":
		return false
	o["abregeln"] = rang
	return true


static func abregelung_kosten_offset(o: Dictionary) -> float:
	# Nicht-negative Sortier-Offsets fuer den Min-Cost-Flow (zuletzt = 0.0, normal = 6.0, zuerst = 14.0).
	# Gross genug, um Leitungsverlust-Unterschiede (~1-4) sicher zu ueberstimmen, aber deutlich unter Export/Speicher.
	match String(o.get("abregeln", "normal")):
		"zuletzt":
			return 0.0
		"zuerst":
			return 14.0
		_:
			return 6.0
