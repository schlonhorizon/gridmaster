# Leistungsbilanz und schnelle Vorschau fuer die Oberflaeche.
class_name RegelnBilanz
extends RefCounted

const _PROFILE_NAMEN: Array[String] = ["hh", "stadt", "band", "tag", "flug"]
static var _solar_jahresmittel: float = -1.0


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
		var imp: float = float(t["mw"]) * 0.7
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
