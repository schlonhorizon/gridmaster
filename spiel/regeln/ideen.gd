# Eigene Ideen fuer Regelwerk 2, einzeln schaltbar ueber spiel/daten/ideen.json:
# 1. wetterbericht: 3-Monats-Wettervorhersage ohne Veraenderung des Zufallsstroms.
# 2. grosskunden_vertraege: 12-Monats-Liefervertraege (+12 % Preis, 2x Ausfallstrafe).
# 3. buergermeister_wuensche: Konkrete Stadtwuensche mit Praemie bei Erfuellung.
class_name RegelnIdeen
extends RefCounted

const PFAD: String = "res://daten/ideen.json"

static var _cache: Dictionary = {}
static var _geladen: bool = false
static var _test_ueberschreibung: Dictionary = {}


static func _lade() -> void:
	if _geladen:
		return
	_geladen = true
	_cache = {
		"wetterbericht": true,
		"grosskunden_vertraege": true,
		"buergermeister_wuensche": true,
		"projektkredit_p90": true,
		"vorsorge": true,
		"abschaltvertrag": true,
		"doppel_stromkreis": true,
		"erdkabel": true,
		"entlastung": true,
		"planungsmodus": true,
	}
	if not FileAccess.file_exists(PFAD):
		return
	var txt: String = FileAccess.get_file_as_string(PFAD)
	if txt.is_empty():
		return
	var json: JSON = JSON.new()
	if json.parse(txt) == OK and json.data is Dictionary:
		var d: Dictionary = json.data
		for k: String in d:
			_cache[String(k)] = bool(d[k])


static func aktiv(name: String) -> bool:
	if _test_ueberschreibung.has(name):
		return bool(_test_ueberschreibung[name])
	_lade()
	return bool(_cache.get(name, true))


static func setze_test_schalter(werte: Dictionary) -> void:
	# Nur fuer automatische Tests (leeres Dictionary hebt Ueberschreibung auf).
	_test_ueberschreibung = werte.duplicate()


# --- Idee 1: 3-Monats-Wetterbericht ---

static func _simuliere_monat_wetter(probe_s: Dictionary, m: int) -> Dictionary:
	return RegelnAblauf.wetter(probe_s, m)


static func wetterbericht(s: Dictionary) -> Array:
	if not RegelnR2.ist_r2(s) or not aktiv("wetterbericht"):
		return []
	# Eigene Kopie von rs nutzen, damit s["rs"] niemals veraendert wird.
	var probe: Dictionary = {"rs": int(s["rs"])}
	var basis_m: int = int(s["m"])
	var sicherheiten: Array[float] = [0.90, 0.72, 0.55]
	var erg: Array = []
	for step: int in range(3):
		var zm: int = basis_m + step + 1
		var wx: Dictionary = _simuliere_monat_wetter(probe, zm)
		var w_arr: Array = wx["wind"]
		var w_sum: float = 0.0
		for v: float in w_arr:
			w_sum += v
		var w_avg: float = w_sum / 24.0
		var w_tendenz: String = "schwach" if w_avg < 0.30 else ("stark" if w_avg > 0.52 else "mittel")
		var sun_val: float = float(wx["sun"])
		var s_tendenz: String = "wenig" if sun_val < 0.72 else ("viel" if sun_val > 0.88 else "mittel")
		var hinweis: String = ""
		if bool(wx.get("storm", 0)):
			hinweis = "sturm"
		elif bool(wx.get("calm", 0)):
			hinweis = "flaute"
		elif bool(wx.get("hitze", 0)):
			hinweis = "hitze"
		erg.append({
			"m": zm,
			"monat": RegelnDaten.MONATE[zm % 12],
			"jahreszeit": RegelnDaten.JAHRESZEITEN[RegelnDaten.jahreszeit(zm)],
			"wind_mittel": RegelnLand.runde_stellen(w_avg, 2),
			"wind_tendenz": w_tendenz,
			"sonne": RegelnLand.runde_stellen(sun_val, 2),
			"sonne_tendenz": s_tendenz,
			"hinweis": hinweis,
			"sicherheit": sicherheiten[step],
		})
	return erg


# --- Idee 2: Langfristige Grosskunden-Vertraege ---

static func grosskunden_angebote(s: Dictionary) -> Array:
	if not RegelnR2.ist_r2(s) or not aktiv("grosskunden_vertraege"):
		return []
	var laufend: Dictionary = s.get("gvertraege", {})
	var sm: int = int(s["m"])
	var erg: Array = []
	for o: Dictionary in RegelnDaten.kunden(s):
		var id: String = String(o["id"])
		if float(o["mw"]) < 4.0:
			continue
		if laufend.has(id) and int((laufend[id] as Dictionary).get("bis", 0)) > sm:
			continue
		erg.append({
			"id": id,
			"name": String(o.get("n", id)),
			"mw": float(o["mw"]),
			"laufzeit": 12,
			"preis_bonus": 0.12,
			"strafe_faktor": 2.0,
		})
	return erg


static func darf_grosskunden_vertrag(s: Dictionary, id: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if not aktiv("grosskunden_vertraege"):
		return "grund.idee_aus"
	var sites: Dictionary = s["sites"]
	if not sites.has(id):
		return "grund.kein_grosskunde"
	var o: Dictionary = sites[id]
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	if String(t["t"]) != "c" or not bool(o.get("on", 0)) or float(o["mw"]) < 4.0:
		return "grund.kein_grosskunde"
	var laufend: Dictionary = s.get("gvertraege", {})
	if laufend.has(id) and int((laufend[id] as Dictionary).get("bis", 0)) > int(s["m"]):
		return "grund.vertrag_laeuft"
	return ""


static func schliesse_grosskunden_vertrag(s: Dictionary, id: String) -> bool:
	if not darf_grosskunden_vertrag(s, id).is_empty():
		return false
	if not s.has("gvertraege"):
		s["gvertraege"] = {}
	(s["gvertraege"] as Dictionary)[id] = {
		"bis": int(s["m"]) + 12,
		"bonus": 0.12,
		"strafe_fak": 2.0,
	}
	return true


static func vertrag_fuer_kunde(s: Dictionary, id: String) -> Dictionary:
	if not RegelnR2.ist_r2(s) or not aktiv("grosskunden_vertraege"):
		return {}
	var laufend: Dictionary = s.get("gvertraege", {})
	if not laufend.has(id):
		return {}
	var v: Dictionary = laufend[id]
	if int(v.get("bis", 0)) <= int(s["m"]):
		return {}
	return v


static func bereinige_vertraege(s: Dictionary) -> void:
	if not s.has("gvertraege"):
		return
	var laufend: Dictionary = s["gvertraege"]
	var sm: int = int(s["m"])
	var weg: Array[String] = []
	for id: String in laufend:
		if int((laufend[id] as Dictionary).get("bis", 0)) <= sm:
			weg.append(id)
	for id: String in weg:
		laufend.erase(id)


# --- Idee 3: Buergermeister mit Wuenschen ---

static func buergermeister_wunsch(s: Dictionary) -> Dictionary:
	if not RegelnR2.ist_r2(s) or not aktiv("buergermeister_wuensche"):
		return {}
	var w: Variant = s.get("wunsch", null)
	if w is Dictionary and not (w as Dictionary).is_empty():
		return w
	return {}


static func _staedte_am_netz(s: Dictionary) -> Array:
	var erg: Array = []
	for o: Dictionary in RegelnDaten.kunden(s):
		var k: String = String(o["k"])
		if k == "dorf" or k == "kstadt" or k == "stadt" or k == "gstadt":
			erg.append(o)
	return erg


static func _erzeuge_wunsch(s: Dictionary) -> Dictionary:
	var staedte: Array = _staedte_am_netz(s)
	if staedte.is_empty():
		return {}
	var sm: int = int(s["m"])
	var idx: int = (sm + staedte.size()) % staedte.size()
	var ort: Dictionary = staedte[idx]
	var oid: String = String(ort["id"])
	var oname: String = String(ort.get("n", oid))
	var st: Dictionary = s.get("st", {})
	var art_idx: int = int(sm / 12) % 3

	# Nur Ziele vergeben, die zum Stand des Spielers passen und erreichbar sind
	if art_idx == 1 and sm >= 12:
		return {
			"id": "w_%d" % sm,
			"art": "gruen_anteil",
			"ort": oid,
			"ort_name": oname,
			"status": "neu",
			"ziel": 55,
			"fortschritt": 0,
			"laufzeit": 48,
			"bis": sm + 12,
			"belohnung": 850.0,
			"folge": 0.0,
		}
	if art_idx == 2 and int(st.get("stuerme", 0)) >= 1:
		var hat_unverst: bool = false
		for l: Dictionary in RegelnDaten.leitungen_von(s, oid):
			if String(l["st"]) == "ok" and not bool(l.get("verstaerkt", 0)):
				hat_unverst = true
				break
		if hat_unverst:
			return {
				"id": "w_%d" % sm,
				"art": "leitung_sturm",
				"ort": oid,
				"ort_name": oname,
				"status": "neu",
				"ziel": 1,
				"fortschritt": 0,
				"laufzeit": 36,
				"bis": sm + 12,
				"belohnung": 650.0,
				"folge": 0.0,
			}
	var ziel_m: int = 12 if sm >= 24 else 6
	var lauf_m: int = 48 if ziel_m >= 12 else 36
	return {
		"id": "w_%d" % sm,
		"art": "ohne_ausfall",
		"ort": oid,
		"ort_name": oname,
		"status": "neu",
		"ziel": ziel_m,
		"fortschritt": 0,
		"laufzeit": lauf_m,
		"bis": sm + 12,
		"belohnung": 750.0 if ziel_m >= 12 else 600.0,
		"folge": 0.0,
	}


static func aktualisiere_wunsch(s: Dictionary, d: Dictionary, ev: Array) -> void:
	if not RegelnR2.ist_r2(s) or not aktiv("buergermeister_wuensche"):
		return
	var sm: int = int(s["m"])
	var w_var: Variant = s.get("wunsch", null)
	if w_var is Dictionary and not (w_var as Dictionary).is_empty():
		var w: Dictionary = w_var
		var wst: String = String(w.get("status", "laeuft"))
		var art: String = String(w["art"])
		var oid: String = String(w["ort"])
		var erfuellt: bool = false
		if art == "ohne_ausfall":
			var cust: Dictionary = d.get("cust", {})
			var ausfall_ort: bool = false
			if cust.has(oid):
				var la: Array = cust[oid]["l"]
				var sa: Array = cust[oid]["s"]
				for h: int in range(24):
					if float(la[h]) - float(sa[h]) > 0.05:
						ausfall_ort = true
						break
			if not ausfall_ort and (s["sites"] as Dictionary).has(oid) and bool(s["sites"][oid].get("on", 0)):
				w["fortschritt"] = int(w["fortschritt"]) + 1
			else:
				w["fortschritt"] = 0
			erfuellt = int(w["fortschritt"]) >= int(w["ziel"])
		elif art == "gruen_anteil":
			# In Runde 4 (Abschnitt 3) wird der 12-Monats-Schnitt fuer diesen Ort benutzt, sonst Netz-Anteil
			var ort_hist: Array = (s.get("sites", {}).get(oid, {}) as Dictionary).get("gruen_hist", [])
			var g_anteil: float = float((s["st"] as Dictionary).get("gruen", 0.0))
			if not ort_hist.is_empty():
				var g_sum: float = 0.0
				for v: Variant in ort_hist:
					g_sum += float(v)
				g_anteil = g_sum / float(ort_hist.size())
			var g_proz: int = int(round(g_anteil * 100.0))
			w["fortschritt"] = g_proz
			erfuellt = g_proz >= int(w["ziel"]) and (ort_hist.is_empty() or ort_hist.size() >= 12)
		elif art == "leitung_sturm":
			var hat_verst: bool = false
			for l: Dictionary in RegelnDaten.leitungen_von(s, oid):
				if String(l["st"]) == "ok" and bool(l.get("verstaerkt", 0)):
					hat_verst = true
					break
			w["fortschritt"] = 1 if hat_verst else 0
			erfuellt = hat_verst

		if erfuellt:
			var bel: float = float(w["belohnung"])
			s["cash"] = float(s["cash"]) + bel
			s["st"]["wuensche"] = int((s["st"] as Dictionary).get("wuensche", 0)) + 1
			s["st"]["ansehen"] = RegelnLand.runde_stellen(RegelnLand.clamp64(float((s["st"] as Dictionary).get("ansehen", 100.0)) + 5.0, 0.0, 100.0), 1)
			RegelnAuftraege.vermerke_wunsch(s, w, true)
			ev.append({"t": "wunsch_erfuellt", "id": String(w["id"]), "ort": oid, "b": bel})
			s["wunsch"] = null
		elif sm >= int(w["bis"]):
			if wst == "laeuft":
				var folge_c: float = float(w.get("folge", 150.0))
				s["cash"] = float(s["cash"]) - folge_c
				s["st"]["ansehen"] = RegelnLand.runde_stellen(RegelnLand.clamp64(float((s["st"] as Dictionary).get("ansehen", 100.0)) - 6.0, 0.0, 100.0), 1)
				RegelnAuftraege.vermerke_wunsch(s, w, false)
			s["wunsch"] = null
	elif sm >= 6 and sm % 12 == 6 and RegelnAuftraege.offene_anzahl(s) < 3:
		var neu: Dictionary = _erzeuge_wunsch(s)
		if not neu.is_empty():
			s["wunsch"] = neu
			ev.append({"t": "wunsch_neu", "id": String(neu["id"]), "ort": String(neu["ort"]), "art": String(neu["art"])})
