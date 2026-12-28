# Rohstoffe & Lager (Runde 7): Brennstofflager, Lieferanten, Saisonpreise, Zuordnung & Engpaesse.
# Keine Strecken auf der Karte: Entfernung kostet Geld bis zur Reichweite (60 km).
# Reihenfolge: Lager (nach Vorrang in ziele) -> begrenzter Direktkauf mit Aufschlag (ohne Lager).
# Verkaufspreis liegt immer strikt unter effektivem Einkaufspreis (kein Arbitrage-Gewinn).
class_name RegelnRohstoffe
extends RefCounted

const LISTE: Array[String] = ["braunkohle", "steinkohle", "gas", "oel"]
const REGELN: Array[String] = ["nichts", "ueberschuss", "alles"]
const QUELLE_ZU_ROH: Dictionary = {
	"braun": "braunkohle",
	"kohle": "steinkohle",
	"gas": "gas",
	"oel": "oel",
}
const REICHWEITE: float = 60.0
const DIREKT_AUFSCHLAG: float = 0.15
const HANDVORRAT_MONATE: float = 0.35

# Begrenzter Direktkauf je Brennstoff (MWh/Monat): kein unbegrenztes Nachkaufen mehr.
# Altdorfs Startkraftwerk (3 MW, max. 2160 MWh/Monat) liegt selbst in einer Krise darunter.
const DIREKT_GRENZE_NORMAL: Dictionary = {
	"gas": 14000.0,
	"steinkohle": 22000.0,
	"braunkohle": 24000.0,
	"oel": 12000.0,
}
const DIREKT_GRENZE_KRISE: Dictionary = {
	"gas": 5200.0,
	"steinkohle": 4000.0,
	"braunkohle": 4000.0,
	"oel": 2500.0,
}

# Typische mittlere Monatsauslastung fuer Bedarfs- und Reserveschaetzung
const TYP_LAST: Dictionary = {
	"gas": 0.45,
	"kohle": 0.60,
	"braun": 0.65,
	"oel": 0.20,
}
const WINTER_LAST: Dictionary = {
	"gas": 0.45,
	"kohle": 0.55,
	"braun": 0.60,
	"oel": 0.20,
}

# Transportkosten in EUR je MWh und km (kein Weg auf der Karte)
const TRANSPORT_SATZ: Dictionary = {
	"gas": 0.14,
	"steinkohle": 0.18,
	"braunkohle": 0.34,
	"oel": 0.16,
}

# Erfundene Lieferanten je Brennstoff (keine echten Laender oder Firmen)
const LIEFERANTEN_KATALOG: Dictionary = {
	"gas": [
		{"id": "gas_nord", "name": "Nordgas Kontor", "preis_fak": 0.96, "menge_max": 24000.0, "zuverlaessig": 0.94, "hafen": false},
		{"id": "gas_ost", "name": "Fernleitung Ost", "preis_fak": 0.88, "menge_max": 32000.0, "zuverlaessig": 0.82, "hafen": false},
		{"id": "gas_see", "name": "Küstengas Kontor", "preis_fak": 1.05, "menge_max": 28000.0, "zuverlaessig": 0.98, "hafen": false},
	],
	"steinkohle": [
		{"id": "kohle_tal", "name": "Bergland Kohlehandel", "preis_fak": 0.98, "menge_max": 28000.0, "zuverlaessig": 0.93, "hafen": false},
		{"id": "kohle_bahn", "name": "Schienenkohle Süd", "preis_fak": 0.92, "menge_max": 24000.0, "zuverlaessig": 0.85, "hafen": false},
		{"id": "kohle_see", "name": "Seehandel Nord", "preis_fak": 0.82, "menge_max": 45000.0, "zuverlaessig": 0.96, "hafen": true},
	],
	"braunkohle": [
		{"id": "braun_revier", "name": "Revierkontor Mitte", "preis_fak": 0.97, "menge_max": 30000.0, "zuverlaessig": 0.92, "hafen": false},
		{"id": "braun_mulde", "name": "Mulde Grubenhandel", "preis_fak": 0.91, "menge_max": 24000.0, "zuverlaessig": 0.84, "hafen": false},
	],
	"oel": [
		{"id": "oel_kueste", "name": "Küstentank Kontor", "preis_fak": 0.95, "menge_max": 20000.0, "zuverlaessig": 0.95, "hafen": false},
		{"id": "oel_raff", "name": "Raffinerie Werk Nord", "preis_fak": 0.89, "menge_max": 24000.0, "zuverlaessig": 0.86, "hafen": false},
	],
}


# --- Grundfunktionen: Kalender, Saisonpreise, Lager-Typen ---

static func kalender_monat(m: int) -> int:
	# Spielmonat 0 = Maerz (3), 1 = April (4), ..., 7 = Oktober (10), 10 = Januar (1), 11 = Februar (2)
	return ((m % 12) + 2) % 12 + 1


static func ist_im_fuellfenster(km: int, ab: int, bis: int) -> bool:
	var a: int = clampi(ab, 1, 12)
	var b: int = clampi(bis, 1, 12)
	if a <= b:
		return km >= a and km <= b
	return km >= a or km <= b


static func _rest_monate_im_fenster(km: int, ab: int, bis: int) -> int:
	var a: int = clampi(ab, 1, 12)
	var b: int = clampi(bis, 1, 12)
	if not ist_im_fuellfenster(km, a, b):
		return 0
	if km <= b:
		return (b - km) + 1
	return (12 - km) + b + 1


static func saison_preis_faktor(m: int, rohstoff: String) -> float:
	# Januar (km=1) teuer, Juli (km=7) guenstig. Gas schwankt stark, Kohle/Oel moderat.
	var km: int = kalender_monat(m)
	var phase: float = cos(float(km - 1) * PI / 6.0)
	match rohstoff:
		"gas":
			return 1.0 + 0.28 * phase
		"steinkohle":
			return 1.0 + 0.14 * phase
		"braunkohle":
			return 1.0 + 0.08 * phase
		"oel":
			return 1.0 + 0.15 * phase
		_:
			return 1.0


static func ist_lager(k: String) -> bool:
	if not RegelnDaten.ARTEN.has(k):
		return false
	return bool(RegelnDaten.ARTEN[k].get("lager", 0))


static func ist_kohlelager(k: String) -> bool:
	return k == "lager_k" or k == "lager_k_m" or k == "lager_k_g"


static func lager_roh_erlaubt(k: String) -> Array[String]:
	if ist_kohlelager(k):
		return ["steinkohle", "braunkohle"]
	if k.begins_with("lager_g"):
		return ["gas"]
	if k.begins_with("lager_o"):
		return ["oel"]
	return []


static func kraftwerk_roh(o: Dictionary) -> String:
	var t: Dictionary = RegelnDaten.ARTEN.get(String(o.get("k", "")), {})
	if String(t.get("t", "")) != "g":
		return ""
	var src: String = String(t.get("src", ""))
	return String(QUELLE_ZU_ROH.get(src, ""))


static func transport_satz(roh: String) -> float:
	return float(TRANSPORT_SATZ.get(roh, 0.16))


static func standard_regel(s: Dictionary, rohstoff: String) -> String:
	var regeln: Dictionary = s.get("roh_regel", {})
	var r: String = String(regeln.get(rohstoff, "ueberschuss"))
	return r if REGELN.has(r) else "ueberschuss"


static func setze_rohstoffhandel(s: Dictionary, rohstoff: String, regel: String) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	if not LISTE.has(rohstoff) or not REGELN.has(regel):
		return false
	if not s.has("roh_regel") or not (s["roh_regel"] is Dictionary):
		s["roh_regel"] = {}
	(s["roh_regel"] as Dictionary)[rohstoff] = regel
	return true


static func hafen_kapazitaet(s: Dictionary) -> float:
	var kap: float = 0.0
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) == "ok" and String(o.get("k", "")) == "kohlehafen":
			kap += float(RegelnDaten.ARTEN["kohlehafen"]["kap"])
	return kap


static func lager_kapazitaet(s: Dictionary, rohstoff: String) -> float:
	var kap: float = 0.0
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var k: String = String(o.get("k", ""))
		if ist_lager(k) and lager_roh(o) == rohstoff:
			kap += float(RegelnDaten.ARTEN[k]["kap"])
	return kap


static func marktpreis(s: Dictionary, rohstoff: String) -> float:
	var px: Dictionary = s.get("px", {"gas": 98, "kohle": 68, "oel": 132})
	match rohstoff:
		"braunkohle":
			return 46.0
		"steinkohle":
			return float(px.get("kohle", 68))
		"gas":
			return float(px.get("gas", 98))
		"oel":
			return float(px.get("oel", 132))
		_:
			return 0.0


static func tagespreis(s: Dictionary, rohstoff: String, m_vorgabe: int = -1, mit_hafen: bool = false) -> float:
	var m_eff: int = m_vorgabe if m_vorgabe >= 0 else int(s.get("m", 0))
	var basis: float = marktpreis(s, rohstoff)
	if RegelnR2.ist_r2(s):
		var sf: float = saison_preis_faktor(m_eff, rohstoff)
		if rohstoff == "gas" and int(s.get("kris", 0)) > 0:
			# Kein Dreifach-Aufschlag aus Gaskrise + Wintersaison + Direktaufschlag
			sf = minf(sf, 1.05)
			if String(s.get("schwierigkeit", "normal")) == "entspannt":
				basis = minf(basis, 138.0)
		basis *= sf
	if mit_hafen and rohstoff == "steinkohle":
		basis *= 0.85
	return RegelnLand.runde_stellen(basis, 1)


static func einkaufspreis(s: Dictionary, rohstoff: String, mit_hafen: bool = false) -> float:
	var vt: Dictionary = s.get("vt", {})
	var basis: float = tagespreis(s, rohstoff, -1, false)
	if rohstoff == "steinkohle" and vt.has("kohle"):
		basis = float(vt["kohle"]["p"])
	elif rohstoff == "gas" and vt.has("gas"):
		basis = float(vt["gas"]["p"])
	if mit_hafen and rohstoff == "steinkohle":
		basis *= 0.85
	return RegelnLand.runde_stellen(basis, 1)


static func verkaufspreis(s: Dictionary, rohstoff: String, mit_hafen: bool = false) -> float:
	# Verkaufspreis folgt Marktpreis, liegt aber IMMER strikt unter jedem moeglichen Einkaufspreis.
	var m_p: float = tagespreis(s, rohstoff, -1, false)
	var min_einkauf: float = minf(einkaufspreis(s, rohstoff, false), einkaufspreis(s, rohstoff, true))
	var roh_v: float = m_p * (0.78 if (mit_hafen and rohstoff == "steinkohle") else 0.68)
	return RegelnLand.runde_stellen(minf(roh_v, min_einkauf * 0.92), 1)


# --- Lager-Initialisierung & Voreinstellungen ---

static func lager_roh(o: Dictionary) -> String:
	var k: String = String(o.get("k", ""))
	if o.has("roh") and LISTE.has(String(o["roh"])):
		var r: String = String(o["roh"])
		if lager_roh_erlaubt(k).has(r):
			return r
	var t: Dictionary = RegelnDaten.ARTEN.get(k, {})
	return String(t.get("roh", "steinkohle"))


static func auto_roh_fuer_lager(s: Dictionary, k: String, x: float, z: float) -> String:
	if not ist_kohlelager(k):
		return String(RegelnDaten.ARTEN[k].get("roh", "gas"))
	var best_braun: float = 1e9
	var best_stein: float = 1e9
	var sites: Dictionary = s.get("sites", {})
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) == "bau":
			continue
		var r_kw: String = kraftwerk_roh(o)
		var r_foerd: String = ""
		var t_o: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t_o["t"]) == "r" and t_o.has("foerd"):
			r_foerd = String(o.get("roh", t_o.get("roh", "")))
		var dist: float = RegelnLand.hypot(float(o["x"]) - x, float(o["z"]) - z)
		if dist <= REICHWEITE:
			if r_kw == "braunkohle" or r_foerd == "braunkohle":
				best_braun = minf(best_braun, dist)
			if r_kw == "steinkohle" or r_foerd == "steinkohle":
				best_stein = minf(best_stein, dist)
	if best_braun < best_stein:
		return "braunkohle"
	if best_stein < 1e8:
		return "steinkohle"
	var vk: Dictionary = RegelnLand.vorkommen(x, z)
	if float(vk.get("braunkohle", 0.0)) >= 0.30 and float(vk.get("braunkohle", 0.0)) >= float(vk.get("steinkohle", 0.0)):
		return "braunkohle"
	return "steinkohle"


static func _standard_bezug(s: Dictionary, roh: String, x: float, z: float) -> Array:
	var bezug: Array = []
	var sites: Dictionary = s.get("sites", {})
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) == "r" and t.has("foerd"):
			var f_roh: String = String(o.get("roh", t.get("roh", "")))
			if f_roh == roh and RegelnLand.hypot(float(o["x"]) - x, float(o["z"]) - z) <= REICHWEITE:
				bezug.append({"art": "foerderung", "id": sid, "anteil": 1.0})
	bezug.append({"art": "tagespreis", "id": "", "anteil": 1.0})
	return bezug


static func initialisiere_lager(s: Dictionary, o: Dictionary) -> void:
	var k: String = String(o.get("k", ""))
	if not ist_lager(k):
		return
	var rx: float = float(o.get("x", 0.0))
	var rz: float = float(o.get("z", 0.0))
	if not o.has("roh") or not lager_roh_erlaubt(k).has(String(o["roh"])):
		o["roh"] = auto_roh_fuer_lager(s, k, rx, rz)
	if not o.has("stand"):
		o["stand"] = 0.0
	if not o.has("einstandspreis"):
		o["einstandspreis"] = marktpreis(s, String(o["roh"]))
	if not o.has("ziele") or not (o["ziele"] is Array):
		o["ziele"] = []
	if not o.has("bezug") or not (o["bezug"] is Array):
		o["bezug"] = _standard_bezug(s, String(o["roh"]), rx, rz)
	if not o.has("fuellen") or not (o["fuellen"] is Dictionary):
		o["fuellen"] = {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25}
	elif not (o["fuellen"] as Dictionary).has("not"):
		(o["fuellen"] as Dictionary)["not"] = 0.25
	if not o.has("stand_hist") or not (o["stand_hist"] is Array):
		o["stand_hist"] = []


static func lager_fertig(s: Dictionary, o: Dictionary) -> void:
	# Wird beim Fertigstellen einer Lager-Baustelle gerufen:
	# Ist der Bau im Winter fertig und Tagespreis aktiv, kauft es einen kleinen Startpuffer (30%),
	# damit bestehende Kraftwerke nicht ploetzlich trockenlaufen.
	initialisiere_lager(s, o)
	var k: String = String(o["k"])
	var roh: String = lager_roh(o)
	var kap: float = float(RegelnDaten.ARTEN[k]["kap"])
	var fuellen: Dictionary = o.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10})
	var km: int = kalender_monat(int(s.get("m", 0)))
	if float(o.get("stand", 0.0)) > 0.01:
		return
	var hat_tagespreis: bool = false
	for b_v: Variant in o.get("bezug", []):
		if b_v is Dictionary and String((b_v as Dictionary).get("art", "")) == "tagespreis":
			hat_tagespreis = true
			break
	if not hat_tagespreis:
		return
	var ziel_mwh: float = kap * (float(fuellen.get("ziel", 0.9)) * 0.45 if ist_im_fuellfenster(km, int(fuellen.get("ab", 4)), int(fuellen.get("bis", 10))) else 0.30)
	var preis: float = tagespreis(s, roh, int(s.get("m", 0)), hafen_kapazitaet(s) > 0.0)
	var kosten_tsd: float = ziel_mwh * preis * 0.001
	if float(s.get("cash", 0.0)) >= kosten_tsd + 200.0:
		s["cash"] = float(s["cash"]) - kosten_tsd
		o["stand"] = RegelnLand.runde_stellen(ziel_mwh, 1)


static func _effektive_ziele_ids(s: Dictionary, o: Dictionary) -> Array[String]:
	var roh: String = lager_roh(o)
	var sites: Dictionary = s.get("sites", {})
	var lx: float = float(o["x"])
	var lz: float = float(o["z"])
	var manuell: bool = bool(o.get("ziele_manuell", 0))
	var roh_ziele: Array = o.get("ziele", [])
	if manuell or not roh_ziele.is_empty():
		var erg_m: Array[String] = []
		for zid_v: Variant in roh_ziele:
			var zid: String = String(zid_v)
			if not sites.has(zid) or erg_m.has(zid):
				continue
			var kw: Dictionary = sites[zid]
			if String(kw.get("st", "")) != "ok":
				continue
			if kraftwerk_roh(kw) != roh:
				continue
			if RegelnLand.hypot(float(kw["x"]) - lx, float(kw["z"]) - lz) <= REICHWEITE + 0.01:
				erg_m.append(zid)
		return erg_m

	# Automatische Voreinstellung: naechste passende Kraftwerke in Reichweite
	var kand: Array[Dictionary] = []
	for sid: String in sites:
		var kw: Dictionary = sites[sid]
		if String(kw.get("st", "")) != "ok":
			continue
		if kraftwerk_roh(kw) != roh:
			continue
		var dist: float = RegelnLand.hypot(float(kw["x"]) - lx, float(kw["z"]) - lz)
		if dist <= REICHWEITE + 0.01:
			kand.append({"id": sid, "d": dist})
	kand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var dd: float = float(a["d"]) - float(b["d"])
		if absf(dd) > 1e-6:
			return dd < 0.0
		return String(a["id"]) < String(b["id"])
	)
	var erg: Array[String] = []
	for k_e: Dictionary in kand:
		erg.append(String(k_e["id"]))
	return erg


# --- Lieferanten, Vertraege und Ausfaelle ---

static func _lieferant_eintrag(lid: String) -> Dictionary:
	for roh: String in LIEFERANTEN_KATALOG:
		for l_d: Dictionary in LIEFERANTEN_KATALOG[roh]:
			if String(l_d["id"]) == lid:
				var kopie: Dictionary = l_d.duplicate()
				kopie["roh"] = roh
				return kopie
	return {}


static func hat_lieferausfall(s: Dictionary, roh: String) -> bool:
	var ausf: Dictionary = s.get("lieferausfaelle", {})
	for lid: String in ausf:
		var a_d: Variant = ausf[lid]
		if a_d is Dictionary and String((a_d as Dictionary).get("roh", "")) == roh and int((a_d as Dictionary).get("monate", 0)) > 0:
			return true
	return false


static func lieferant_ausfall_monate(s: Dictionary, lid: String) -> int:
	var ausf: Dictionary = s.get("lieferausfaelle", {})
	if ausf.has(lid) and ausf[lid] is Dictionary:
		return maxi(0, int((ausf[lid] as Dictionary).get("monate", 0)))
	return 0


static func _aktiver_liefervertrag_fuer(s: Dictionary, lid: String) -> Variant:
	for v_v: Variant in s.get("liefervertraege", []):
		if v_v is Dictionary:
			var vd: Dictionary = v_v
			if String(vd.get("lieferant", "")) == lid and int(vd.get("rest_monate", 0)) > 0:
				return vd
	return null


const LAUFZEIT_RABATT: Dictionary = {
	1: 1.00,
	3: 0.97,
	5: 0.95,
}


static func _laufzeit_rabatt(jahre: int) -> float:
	if LAUFZEIT_RABATT.has(jahre):
		return float(LAUFZEIT_RABATT[jahre])
	return 1.0


static func _aktueller_lieferanten_preis(s: Dictionary, lid: String, roh: String, jahre: int = 1) -> float:
	var r2: bool = RegelnR2.ist_r2(s)
	var hat_hafen: bool = hafen_kapazitaet(s) > 0.0
	var hat_vt_skill: bool = r2 and RegelnDaten.hat_faehigkeit(s, "vertrag")
	var basis_p: float = marktpreis(s, roh)
	var jahre_eff: int = jahre if LAUFZEIT_RABATT.has(jahre) else 1
	for vorl: Dictionary in LIEFERANTEN_KATALOG.get(roh, []):
		if String(vorl["id"]) == lid:
			var braucht_hafen: bool = bool(vorl.get("hafen", false))
			var p_fak: float = float(vorl["preis_fak"])
			if roh == "steinkohle" and hat_hafen and not braucht_hafen:
				p_fak *= 0.90
			if hat_vt_skill:
				p_fak *= 0.92
			var angebot_p: float = RegelnLand.runde_stellen(basis_p * p_fak, 1)
			return RegelnLand.runde_stellen(angebot_p * _laufzeit_rabatt(jahre_eff), 1)
	return RegelnLand.runde_stellen(basis_p * _laufzeit_rabatt(jahre_eff), 1)


static func _ruhiger_monat_verbrauch(s: Dictionary, roh: String) -> float:
	# Empfohlene Vertragsmenge: Verbrauch eines ruhigen Monats der letzten 12 (25.-Perzentil),
	# statt Spitzen- oder Vormonat. So fallen moeglichst wenig 15-%-Gebuehren fuer ungenutzte Mengen an.
	var hist_map: Dictionary = s.get("roh_verbrauch_hist", {})
	var raw_h: Array = hist_map.get(roh, []) if hist_map.has(roh) and hist_map[roh] is Array else []
	var werte: Array[float] = []
	for v_v: Variant in raw_h:
		var fv: float = float(v_v)
		if fv > 1.0:
			werte.append(fv)
	var roh_rat: float = 0.0
	if werte.size() >= 3:
		werte.sort()
		var idx: int = int(floor(float(werte.size() - 1) * 0.25))
		roh_rat = werte[idx]
	else:
		var sites: Dictionary = s.get("sites", {})
		for sid: String in sites:
			var o: Dictionary = sites[sid]
			if String(o.get("st", "")) == "ok" and kraftwerk_roh(o) == roh:
				roh_rat += _kraftwerk_bedarf_schaetzung(s, o, false) * 0.78
	if roh_rat <= 1.0:
		return 0.0
	if roh_rat >= 500.0:
		return RegelnLand.js_round(roh_rat / 100.0) * 100.0
	return RegelnLand.js_round(roh_rat / 10.0) * 10.0


static func lieferanten(s: Dictionary, roh: String) -> Array:
	var erg: Array = []
	if not LIEFERANTEN_KATALOG.has(roh):
		return erg
	var r2: bool = RegelnR2.ist_r2(s)
	var hat_hafen: bool = hafen_kapazitaet(s) > 0.0
	var hat_vt_skill: bool = r2 and RegelnDaten.hat_faehigkeit(s, "vertrag")
	var basis_p: float = marktpreis(s, roh)
	var sm: int = int(s.get("m", 0))
	var hat_akt_vt: bool = false
	for v_chk: Variant in s.get("liefervertraege", []):
		if v_chk is Dictionary and String((v_chk as Dictionary).get("roh", "")) == roh and int((v_chk as Dictionary).get("rest_monate", 0)) > 0:
			hat_akt_vt = true
			break
	var vt_rest_map: Dictionary = {}
	if r2 and hat_akt_vt:
		var d_vt: Dictionary = RegelnFinanzlage.monatsmix(s)
		var sim_vt: Dictionary = _simuliere_monat(s, d_vt, false, [])
		vt_rest_map = sim_vt.get("vertrag_rest", {})

	for vorl: Dictionary in LIEFERANTEN_KATALOG[roh]:
		var lid: String = String(vorl["id"])
		var braucht_hafen: bool = bool(vorl.get("hafen", false))
		var ausf_m: int = lieferant_ausfall_monate(s, lid)
		var grund: String = ""
		if not r2:
			grund = "grund.nur_regelwerk2"
		elif braucht_hafen and not hat_hafen:
			grund = "grund.braucht_kohlehafen"
		elif ausf_m > 0:
			grund = "grund.lieferausfall"
		var p_fak: float = float(vorl["preis_fak"])
		if roh == "steinkohle" and hat_hafen and not braucht_hafen:
			p_fak *= 0.90
		if hat_vt_skill:
			p_fak *= 0.92
		var angebot_p: float = RegelnLand.runde_stellen(basis_p * p_fak, 1)
		var laufzeiten: Array = []
		for j_opt: int in [1, 3, 5]:
			laufzeiten.append({
				"jahre": j_opt,
				"preis": RegelnLand.runde_stellen(angebot_p * _laufzeit_rabatt(j_opt), 1),
			})
		var menge_max: float = float(vorl["menge_max"])
		if roh == "steinkohle" and hat_hafen and not braucht_hafen:
			menge_max *= 1.35
		var vt_raw: Variant = _aktiver_liefervertrag_fuer(s, lid)
		var vt_out: Variant = null
		if vt_raw is Dictionary:
			var vd: Dictionary = vt_raw
			var vid_a: String = String(vd["id"])
			var rest_m: int = int(vd["rest_monate"])
			var p_akt: float = float(vd["preis"])
			var ungenutzt: float = maxf(0.0, float(vt_rest_map.get(vid_a, 0.0)))
			var ungenutzt_kosten: float = ungenutzt * p_akt * 0.15 * 0.001
			vt_out = {
				"id": vid_a,
				"roh": String(vd["roh"]),
				"menge": float(vd["menge"]),
				"preis": p_akt,
				"rest_monate": rest_m,
				"ende_monat": int(vd.get("ende_monat", sm + rest_m)),
				"jahre": int(vd.get("jahre", 1)),
				"verlaengern": bool(vd.get("verlaengern", true)),
				"zu_viel_mwh": RegelnLand.runde_stellen(ungenutzt, 1),
				"zu_viel_kosten": RegelnLand.runde_stellen(ungenutzt_kosten, 1),
			}
		erg.append({
			"id": lid,
			"name": String(vorl["name"]),
			"preis": float((vt_raw as Dictionary)["preis"]) if vt_raw is Dictionary else angebot_p,
			"laufzeiten": laufzeiten,
			"menge_max": RegelnLand.runde_stellen(menge_max, 0),
			"zuverlaessig": float(vorl["zuverlaessig"]),
			"vertrag": vt_out,
			"grund": grund,
			"ausfall_monate": ausf_m,
		})
	return erg


static func schliesse_liefervertrag(s: Dictionary, lieferant: String, roh: String, menge: float, jahre: int = 1, verlaengern: bool = true) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if bool(s.get("over", 0)):
		return "grund.spiel_beendet"
	if not LIEFERANTEN_KATALOG.has(roh):
		return "grund.rohstoff_ungueltig"
	var jahre_eff: int = jahre if LAUFZEIT_RABATT.has(jahre) else 1
	var liste: Array = lieferanten(s, roh)
	var eintrag: Dictionary = {}
	for l_d: Dictionary in liste:
		if String(l_d["id"]) == lieferant:
			eintrag = l_d
			break
	if eintrag.is_empty():
		return "grund.unbekannter_lieferant"
	var grund: String = String(eintrag.get("grund", ""))
	if not grund.is_empty():
		return grund
	if eintrag.get("vertrag", null) != null:
		return "grund.vertrag_laeuft"
	var max_m: float = float(eintrag["menge_max"])
	if menge <= 0.0 or menge > max_m + 0.1:
		return "grund.menge_ungueltig"
	if not s.has("liefervertraege") or not (s["liefervertraege"] is Array):
		s["liefervertraege"] = []
	var nl: int = int(s.get("nl", 1))
	s["nl"] = nl + 1
	var vid: String = "lv_%s_%d" % [lieferant, nl]
	var preis_eff: float = RegelnLand.runde_stellen(float(eintrag["preis"]) * _laufzeit_rabatt(jahre_eff), 1)
	var monate_ges: int = jahre_eff * 12
	var sm: int = int(s.get("m", 0))
	(s["liefervertraege"] as Array).append({
		"id": vid,
		"lieferant": lieferant,
		"name": String(eintrag["name"]),
		"roh": roh,
		"menge": RegelnLand.runde_stellen(menge, 1),
		"preis": preis_eff,
		"rest_monate": monate_ges,
		"ende_monat": sm + monate_ges,
		"jahre": jahre_eff,
		"verlaengern": verlaengern,
	})
	return ""


static func setze_vertrag(s: Dictionary, id: String, werte: Dictionary) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if not s.has("liefervertraege") or not (s["liefervertraege"] is Array):
		return "grund.unbekannter_vertrag"
	for v_v: Variant in s["liefervertraege"]:
		if not (v_v is Dictionary):
			continue
		var vd: Dictionary = v_v
		if String(vd.get("id", "")) == id or String(vd.get("lieferant", "")) == id:
			if werte.has("verlaengern"):
				vd["verlaengern"] = bool(werte["verlaengern"])
			return ""
	return "grund.unbekannter_vertrag"


static func kuendigungskosten(s: Dictionary, id: String) -> float:
	if not RegelnR2.ist_r2(s):
		return 0.0
	for v_v: Variant in s.get("liefervertraege", []):
		if not (v_v is Dictionary):
			continue
		var vd: Dictionary = v_v
		if String(vd.get("id", "")) == id or String(vd.get("lieferant", "")) == id:
			var geb_mon: float = float(vd.get("menge", 0.0)) * float(vd.get("preis", 0.0)) * 0.15 * 0.001
			return RegelnLand.runde_stellen(geb_mon * 3.0, 1)
	return 0.0


static func vertrag_vorschau(s: Dictionary, lieferant: String, roh: String, menge: float, jahre: int = 1) -> Dictionary:
	var jahre_eff: int = jahre if LAUFZEIT_RABATT.has(jahre) else 1
	var preis_vt: float = _aktueller_lieferanten_preis(s, lieferant, roh, jahre_eff)
	var m_eff: float = maxf(0.0, menge)
	var geb_mon: float = m_eff * preis_vt * 0.15 * 0.001
	var menge_rat: float = _ruhiger_monat_verbrauch(s, roh)

	var sm: int = int(s.get("m", 0))
	var km_akt: int = kalender_monat(sm)
	var hat_hafen: bool = hafen_kapazitaet(s) > 0.0
	var aufschlag: float = _direkt_aufschlag_fuer(s)
	var kap_roh: float = lager_kapazitaet(s, roh)
	var hat_lager: bool = kap_roh > 0.1
	var stand_start: float = 0.0
	var not_sum: float = 0.0
	var sites: Dictionary = s.get("sites", {})
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) == "ok" and ist_lager(String(o["k"])) and lager_roh(o) == roh:
			var kl: float = float(RegelnDaten.ARTEN[o["k"]]["kap"])
			stand_start += clampf(float(o.get("stand", 0.0)), 0.0, kl)
			var fl: Dictionary = o.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25})
			not_sum += kl * clampf(float(fl.get("not", 0.25)), 0.0, 1.0)

	# Aktuellen realen Monatsverbrauch dieses Brennstoffs ermitteln (inkl. alt-Anteil fuer Direktaufschlag)
	var d_akt: Dictionary = RegelnFinanzlage.monatsmix(s) if RegelnR2.ist_r2(s) else RegelnBilanz._heute_gecached(s)
	var verb_akt: float = 0.0
	var verb_alt_akt: float = 0.0
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) == "ok" and kraftwerk_roh(o) == roh:
			var v_o: float = _kraftwerk_bedarf_aus_d(s, o, d_akt)
			verb_akt += v_o
			if String(o["k"]) == "alt":
				verb_alt_akt += v_o
	if verb_akt <= 1.0:
		for sid: String in sites:
			var o: Dictionary = sites[sid]
			if String(o.get("st", "")) == "ok" and kraftwerk_roh(o) == roh:
				var v_s: float = _kraftwerk_bedarf_schaetzung(s, o, false)
				verb_akt += v_s
				if String(o["k"]) == "alt":
					verb_alt_akt += v_s

	var alt_anteil: float = clampf(verb_alt_akt / maxf(1.0, verb_akt), 0.0, 1.0) if verb_akt > 1.0 else 0.0
	var saison_akt: float = 1.0 + 0.22 * cos(float(km_akt - 1) * PI / 6.0)
	var basis_verb: float = (verb_akt / maxf(0.5, saison_akt)) if verb_akt > 1.0 else m_eff
	# Effektive Direktaufschlag-Quote (alt zahlt keinen Aufschlag)
	var eff_auf: float = aufschlag * (1.0 - alt_anteil)

	# Krisen-Zielpreis wie in RegelnAblauf (5 Monate Krise, z.B. Gas 185 EUR/MWh)
	var kris_basis: float = marktpreis(s, roh)
	match roh:
		"gas":
			kris_basis = maxf(kris_basis, 185.0)
		"steinkohle":
			kris_basis = maxf(kris_basis, 84.0)
		"oel":
			kris_basis = maxf(kris_basis, 175.0)
		_:
			pass

	var kosten_j: float = 0.0
	var tag_j: float = 0.0
	var krise_j: float = 0.0

	var stand_vt: float = stand_start
	var stand_tp: float = stand_start
	var stand_kr: float = stand_start

	# 12 Monate vorwaerts vergleichen: (A) mit Vertrag, (B) zum Tagespreis ohne Vertrag, (C) 5-Monats-Krise ohne Vertrag
	for step: int in range(12):
		var m_sim: int = sm + step
		var km_s: int = kalender_monat(m_sim)
		var saison_l: float = 1.0 + 0.22 * cos(float(km_s - 1) * PI / 6.0)
		var verb_m: float = basis_verb * saison_l
		var p_tag: float = tagespreis(s, roh, m_sim, hat_hafen)
		var ist_sommer: bool = ist_im_fuellfenster(km_s, 4, 10)
		var ist_krise_monat: bool = step < 5
		var p_kr: float = p_tag
		if ist_krise_monat:
			var sf_k: float = minf(saison_preis_faktor(m_sim, roh), 1.05) if roh == "gas" else saison_preis_faktor(m_sim, roh)
			p_kr = kris_basis * sf_k * (0.85 if (hat_hafen and roh == "steinkohle") else 1.0)

		# (A) Mit Vertrag (Menge m_eff zum Festpreis preis_vt, 15 % auf ungenutzte Menge)
		var abg_vt: float = 0.0
		var kauf_tag_vt: float = 0.0
		if hat_lager:
			var platz_vt: float = maxf(0.0, kap_roh + verb_m - stand_vt)
			var in_lager_vt: float = minf(m_eff, platz_vt)
			var vt_rest_a: float = m_eff - in_lager_vt
			var sperre_a: float = minf(stand_vt, not_sum)
			var abgebbar_a: float = maxf(0.0, stand_vt + in_lager_vt - sperre_a)
			var aus_lager_a: float = minf(verb_m, abgebbar_a)
			var verb_rest_a: float = maxf(0.0, verb_m - aus_lager_a)
			var direkt_vt_a: float = minf(verb_rest_a, vt_rest_a)
			abg_vt = in_lager_vt + direkt_vt_a
			var rest_dir_a: float = maxf(0.0, verb_rest_a - direkt_vt_a)
			stand_vt = clampf(stand_vt + in_lager_vt - aus_lager_a, 0.0, kap_roh)
			# Im Sommer fuellt das Lager Rest bis Ziel zum Tagespreis
			if ist_sommer:
				var ziel_vt: float = kap_roh * 0.90
				var rest_f: int = _rest_monate_im_fenster(km_s, 4, 10)
				var aufb_a: float = maxf(0.0, ziel_vt - stand_vt) / float(maxi(1, rest_f))
				stand_vt = clampf(stand_vt + aufb_a, 0.0, kap_roh)
				kauf_tag_vt += aufb_a * p_tag * 0.001
			kauf_tag_vt += rest_dir_a * p_tag * (1.0 + eff_auf) * 0.001
		else:
			abg_vt = minf(m_eff, verb_m)
			var rest_dir_b: float = maxf(0.0, verb_m - abg_vt)
			kauf_tag_vt += rest_dir_b * p_tag * (1.0 + eff_auf) * 0.001
		var ungen_a: float = maxf(0.0, m_eff - abg_vt)
		kosten_j += (abg_vt + ungen_a * 0.15) * preis_vt * 0.001 + kauf_tag_vt

		# (B) Ohne Vertrag zum Tagespreis
		if hat_lager:
			var sperre_b: float = minf(stand_tp, not_sum)
			var kauf_b: float = 0.0
			if ist_sommer:
				var rest_fb: int = _rest_monate_im_fenster(km_s, 4, 10)
				var aufb_b: float = maxf(0.0, kap_roh * 0.90 - stand_tp) / float(maxi(1, rest_fb))
				kauf_b = minf(aufb_b + verb_m, maxf(0.0, kap_roh + verb_m - stand_tp))
			var abgebbar_b: float = maxf(0.0, stand_tp + kauf_b - sperre_b)
			var aus_lager_b: float = minf(verb_m, abgebbar_b)
			var rest_dir_tp: float = maxf(0.0, verb_m - aus_lager_b)
			stand_tp = clampf(stand_tp + kauf_b - aus_lager_b, 0.0, kap_roh)
			tag_j += (kauf_b * p_tag + rest_dir_tp * p_tag * (1.0 + eff_auf)) * 0.001
		else:
			tag_j += verb_m * p_tag * (1.0 + eff_auf) * 0.001

		# (C) Ohne Vertrag mit 5-Monats-Krise
		if hat_lager:
			var sperre_c: float = 0.0 if ist_krise_monat else minf(stand_kr, not_sum)
			var kauf_c: float = 0.0
			if ist_sommer:
				var rest_fc: int = _rest_monate_im_fenster(km_s, 4, 10)
				var aufb_c: float = maxf(0.0, kap_roh * 0.90 - stand_kr) / float(maxi(1, rest_fc))
				kauf_c = minf(aufb_c + verb_m, maxf(0.0, kap_roh + verb_m - stand_kr))
				if ist_krise_monat:
					kauf_c *= 0.50
			var abgebbar_c: float = maxf(0.0, stand_kr + kauf_c - sperre_c)
			var aus_lager_c: float = minf(verb_m, abgebbar_c)
			var rest_dir_kr: float = maxf(0.0, verb_m - aus_lager_c)
			stand_kr = clampf(stand_kr + kauf_c - aus_lager_c, 0.0, kap_roh)
			krise_j += (kauf_c * p_kr + rest_dir_kr * p_kr * (1.0 + eff_auf)) * 0.001
		else:
			krise_j += verb_m * p_kr * (1.0 + eff_auf) * 0.001

	# Bestandsveraenderung am Jahresende bewerten (sonst verfaelscht ein volleres Endlager den Kostenvergleich)
	var p_ende: float = tagespreis(s, roh, sm + 11, hat_hafen)
	kosten_j -= (stand_vt - stand_start) * p_ende * 0.001
	tag_j -= (stand_tp - stand_start) * p_ende * 0.001
	krise_j -= (stand_kr - stand_start) * p_ende * 0.001

	return {
		"kosten_jahr": RegelnLand.runde_stellen(maxf(0.0, kosten_j), 1),
		"tagespreis_jahr": RegelnLand.runde_stellen(maxf(0.0, tag_j), 1),
		"krise_jahr": RegelnLand.runde_stellen(maxf(0.0, krise_j), 1),
		"gebuehr_monat": RegelnLand.runde_stellen(geb_mon, 1),
		"menge_rat": RegelnLand.runde_stellen(menge_rat, 0),
	}


static func kuendige_liefervertrag(s: Dictionary, id: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if not s.has("liefervertraege") or not (s["liefervertraege"] is Array):
		return "grund.unbekannter_vertrag"
	var kosten: float = kuendigungskosten(s, id)
	var neu: Array = []
	var gefunden: bool = false
	for v_v: Variant in s["liefervertraege"]:
		if not (v_v is Dictionary):
			continue
		var vd: Dictionary = v_v
		if not gefunden and (String(vd.get("id", "")) == id or String(vd.get("lieferant", "")) == id):
			gefunden = true
			continue
		neu.append(vd)
	if not gefunden:
		return "grund.unbekannter_vertrag"
	s["liefervertraege"] = neu
	if kosten > 0.0:
		s["cash"] = float(s.get("cash", 0.0)) - kosten
	return ""


# --- Foerderung & Dorfunzufriedenheit ---

static func foerderung_ort(s: Dictionary, o: Dictionary, buchen: bool = false) -> float:
	if String(o.get("st", "")) != "ok":
		return 0.0
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	if String(t["t"]) != "r" or not t.has("foerd"):
		return 0.0
	if String(o["k"]) == "tagebau" and RegelnParks.ist_park(o):
		return RegelnParks.tagebau_foerderung_ort(s, o, buchen)
	var q_val: float = clampf(float(o.get("q", 0.75)), 0.30, 1.0)
	return float(t["foerd"]) * q_val


static func foerderung_map(s: Dictionary) -> Dictionary:
	var erg: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) != "r" or not t.has("foerd"):
			continue
		var roh: String = String(o.get("roh", t.get("roh", "")))
		if not erg.has(roh):
			continue
		erg[roh] = float(erg[roh]) + foerderung_ort(s, o, false)
	return erg


static func dorf_zufriedenheit_faktor(s: Dictionary, kunde: Dictionary) -> float:
	# Tagebau, Bergwerk und Gasfoerderung machen Doerfer/Kleinstaedte in < 20 km unzufrieden (-5 %).
	var kk: String = String(kunde["k"])
	if kk != "dorf" and kk != "kstadt":
		return 1.0
	var kx: float = float(kunde["x"])
	var kz: float = float(kunde["z"])
	var sites: Dictionary = s.get("sites", {})
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if bool(t.get("unzufrieden", 0)):
			if RegelnLand.hypot(float(o["x"]) - kx, float(o["z"]) - kz) < 20.0:
				return 0.95
	return 1.0


static func transportkosten(s: Dictionary, d: Dictionary) -> float:
	# Berechnet Transportkosten in Tsd. EUR/Monat (Lager->Kraftwerk, Foerderung->Lager, bzw. Fallback Foerderung->Kraftwerk in Reichweite).
	if not RegelnR2.ist_r2(s):
		return 0.0
	var sim: Dictionary = _simuliere_monat(s, d, false, [])
	return float(sim["transport"])


# --- Zentrale Brennstoff- & Lager-Simulation ---

static func _kraftwerk_bedarf_schaetzung(s: Dictionary, o: Dictionary, fuer_winter: bool = false) -> float:
	var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
	var src: String = String(t.get("src", ""))
	var mw: float = float(o["mw"]) if (o.has("mw") and float(o["mw"]) != 0.0) else float(t.get("mw", 0.0))
	var z_fak: float = float(RegelnR2.zustand(s, o)["leistung_fak"]) if RegelnR2.ist_r2(s) else 1.0
	var gas_fak: float = 1.12 if (RegelnR2.ist_r2(s) and src == "gas" and String(o["k"]) != "alt" and RegelnDaten.hat_faehigkeit(s, "gasturbine1")) else 1.0
	var last_f: float = float(WINTER_LAST.get(src, 0.45)) if fuer_winter else float(TYP_LAST.get(src, 0.45))
	var nom: float = mw * z_fak * gas_fak * 24.0 * 30.0 * last_f
	if not fuer_winter and o.has("letzter_verbrauch") and float(o["letzter_verbrauch"]) > 1.0:
		return maxf(float(o["letzter_verbrauch"]), nom * 0.5)
	return nom


static func _kraftwerk_bedarf_aus_d(s: Dictionary, o: Dictionary, d: Dictionary) -> float:
	var id: String = String(o["id"])
	var gen_d: Dictionary = d.get("gen", {})
	if gen_d.has(id):
		var sum_tag: float = 0.0
		for v: float in gen_d[id]:
			sum_tag += v
		return sum_tag * 30.0
	return 0.0


static func _lager_zuordnung_info(s: Dictionary) -> Dictionary:
	# Liefert pro Lager die effektiven Ziele, pro Kraftwerk die zugeordneten Lager und alle aktiven Lager.
	var sites: Dictionary = s.get("sites", {})
	var lager_ids: Array[String] = []
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) == "ok" and ist_lager(String(o["k"])):
			lager_ids.append(sid)
	lager_ids.sort()

	var ziele_je_lager: Dictionary = {}
	var lager_je_kw: Dictionary = {}
	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var z_ids: Array[String] = _effektive_ziele_ids(s, lo)
		ziele_je_lager[lid] = z_ids
		for kw_id: String in z_ids:
			if not lager_je_kw.has(kw_id):
				lager_je_kw[kw_id] = []
			(lager_je_kw[kw_id] as Array).append(lid)
	return {
		"lager_ids": lager_ids,
		"ziele_je_lager": ziele_je_lager,
		"lager_je_kw": lager_je_kw,
	}


static func _berechne_lager_zugaenge(s: Dictionary, lager_ids: Array[String], buchen: bool, abgang_map: Dictionary = {}) -> Dictionary:
	# Berechnet fuer jedes Lager den moeglichen Monatszugang aus foerderung, vertrag und tagespreis
	# sowie die dabei anfallenden Einkaufs- und Transportkosten (Tsd. EUR) und Foerder-Ueberschuesse.
	var sites: Dictionary = s.get("sites", {})
	var m_akt: int = int(s.get("m", 0))
	var km_akt: int = kalender_monat(m_akt)
	var hat_hafen: bool = hafen_kapazitaet(s) > 0.0

	# 1. Verfuegbare eigene Foerderung je Foerderort
	var foerd_rest: Dictionary = {}
	var foerd_roh: Dictionary = {}
	var foerd_ges: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) == "r" and t.has("foerd"):
			var r_f: String = String(o.get("roh", t.get("roh", "")))
			var menge_f: float = foerderung_ort(s, o, buchen)
			foerd_rest[sid] = menge_f
			foerd_roh[sid] = r_f
			if foerd_ges.has(r_f):
				foerd_ges[r_f] = float(foerd_ges[r_f]) + menge_f

	# 2. Aktive Liefervertraege (nur wenn Lieferant nicht im Ausfall!)
	var vertrag_rest: Dictionary = {}
	var vertrag_start: Dictionary = {}
	var vertrag_info: Dictionary = {}
	for v_v: Variant in s.get("liefervertraege", []):
		if not (v_v is Dictionary):
			continue
		var vd: Dictionary = v_v
		if int(vd.get("rest_monate", 0)) <= 0:
			continue
		var vid: String = String(vd["id"])
		var lid_sup: String = String(vd["lieferant"])
		var ausf: int = lieferant_ausfall_monate(s, lid_sup)
		var liefer_menge: float = 0.0 if ausf > 0 else float(vd["menge"])
		vertrag_rest[vid] = liefer_menge
		vertrag_start[vid] = liefer_menge
		vertrag_info[vid] = vd

	# 3. Pro Lager Eingaenge nach bezug-Liste sammeln
	var zugang_je_lager: Dictionary = {}
	var einkauf_kosten_je_lager: Dictionary = {}
	var vertrag_kosten_je_lager: Dictionary = {}
	var transport_in_je_lager: Dictionary = {}
	var tages_einkauf_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var vertrag_einkauf_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var foerd_genutzt_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}

	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var roh: String = lager_roh(lo)
		var kap: float = float(RegelnDaten.ARTEN[lo["k"]]["kap"])
		var stand: float = clampf(float(lo.get("stand", 0.0)), 0.0, kap)
		var fuellen: Dictionary = lo.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10})
		var ziel_mwh: float = clampf(float(fuellen.get("ziel", 0.9)), 0.0, 1.0) * kap
		var im_fenster: bool = ist_im_fuellfenster(km_akt, int(fuellen.get("ab", 4)), int(fuellen.get("bis", 10)))
		var bezug_liste: Array = lo.get("bezug", [{"art": "tagespreis", "id": "", "anteil": 1.0}])
		var zugang: float = 0.0
		var eink_tsd: float = 0.0
		var vt_eink_tsd: float = 0.0
		var transp_tsd: float = 0.0
		var erw_abg_l: float = maxf(0.0, float(abgang_map.get(lid, 0.0)))
		var platz_gesamt: float = maxf(0.0, kap + erw_abg_l - stand)

		# a) Explizite Foerderung in bezug (nur innerhalb REICHWEITE)
		for b_v: Variant in bezug_liste:
			if not (b_v is Dictionary):
				continue
			var bd: Dictionary = b_v
			if String(bd.get("art", "")) != "foerderung":
				continue
			var fid: String = String(bd.get("id", ""))
			if not foerd_rest.has(fid) or String(foerd_roh[fid]) != roh:
				continue
			var fo: Dictionary = sites[fid]
			var dist_f: float = RegelnLand.abstand(lo, fo)
			if dist_f > REICHWEITE + 0.01:
				continue
			var ant: float = clampf(float(bd.get("anteil", 1.0)), 0.0, 1.0)
			var wunsch: float = float(foerd_rest[fid]) * ant
			var genommen: float = minf(wunsch, platz_gesamt)
			if genommen > 0.0:
				foerd_rest[fid] = float(foerd_rest[fid]) - genommen
				zugang += genommen
				platz_gesamt -= genommen
				foerd_genutzt_je_roh[roh] = float(foerd_genutzt_je_roh[roh]) + genommen
				transp_tsd += genommen * dist_f * transport_satz(roh) * 0.001

		# b) Explizite Vertraege in bezug
		for b_v: Variant in bezug_liste:
			if not (b_v is Dictionary):
				continue
			var bd: Dictionary = b_v
			if String(bd.get("art", "")) != "vertrag":
				continue
			var bid: String = String(bd.get("id", ""))
			var ant: float = clampf(float(bd.get("anteil", 1.0)), 0.0, 1.0)
			for vid: String in vertrag_rest:
				var vd: Dictionary = vertrag_info[vid]
				if String(vd["roh"]) != roh:
					continue
				if vid != bid and String(vd["lieferant"]) != bid:
					continue
				var wunsch_v: float = float(vertrag_rest[vid]) * ant
				var genommen_v: float = minf(wunsch_v, platz_gesamt)
				if genommen_v > 0.0:
					vertrag_rest[vid] = float(vertrag_rest[vid]) - genommen_v
					zugang += genommen_v
					vt_eink_tsd += genommen_v * float(vd["preis"]) * 0.001
					platz_gesamt -= genommen_v
					vertrag_einkauf_je_roh[roh] = float(vertrag_einkauf_je_roh[roh]) + genommen_v

		# c) Automatische Aufnahme freier eigener Foerderung im Umkreis (wenn bezug Standard/Tagespreis enthaelt)
		var hat_tagespreis: bool = false
		for b_v: Variant in bezug_liste:
			if b_v is Dictionary and String((b_v as Dictionary).get("art", "")) == "tagespreis":
				hat_tagespreis = true
				break
		if hat_tagespreis and platz_gesamt > 0.0:
			for fid: String in foerd_rest:
				if String(foerd_roh[fid]) != roh or float(foerd_rest[fid]) <= 0.01:
					continue
				var fo: Dictionary = sites[fid]
				var dist_f: float = RegelnLand.abstand(lo, fo)
				if dist_f > REICHWEITE + 0.01:
					continue
				var genommen_auto: float = minf(float(foerd_rest[fid]), platz_gesamt)
				if genommen_auto > 0.0:
					foerd_rest[fid] = float(foerd_rest[fid]) - genommen_auto
					zugang += genommen_auto
					platz_gesamt -= genommen_auto
					foerd_genutzt_je_roh[roh] = float(foerd_genutzt_je_roh[roh]) + genommen_auto
					transp_tsd += genommen_auto * dist_f * transport_satz(roh) * 0.001

		# d) Noch nicht zugewiesene Vertragsmenge desselben Rohstoffs aufnehmen
		for vid: String in vertrag_rest:
			if platz_gesamt <= 0.01:
				break
			var vd: Dictionary = vertrag_info[vid]
			if String(vd["roh"]) != roh or float(vertrag_rest[vid]) <= 0.01:
				continue
			var genommen_vr: float = minf(float(vertrag_rest[vid]), platz_gesamt)
			if genommen_vr > 0.0:
				vertrag_rest[vid] = float(vertrag_rest[vid]) - genommen_vr
				zugang += genommen_vr
				vt_eink_tsd += genommen_vr * float(vd["preis"]) * 0.001
				platz_gesamt -= genommen_vr
				vertrag_einkauf_je_roh[roh] = float(vertrag_einkauf_je_roh[roh]) + genommen_vr

		# e) Tagespreis-Einkauf im Fuellfenster bis ziel_mwh: gleichmaessig ueber Restmonate im Fenster strecken,
		# nie ueber kap + tatsaechlichen Monatsabgang hinaus kaufen, und bei tiefer Kassennot nur laufenden Abgang decken.
		if hat_tagespreis and im_fenster:
			var stand_nach_fest: float = stand + zugang
			var rest_m: int = _rest_monate_im_fenster(km_akt, int(fuellen.get("ab", 4)), int(fuellen.get("bis", 10)))
			var aufbau_offen: float = maxf(0.0, minf(kap, ziel_mwh) - stand_nach_fest)
			var wunsch_aufbau: float = (aufbau_offen / float(maxi(1, rest_m))) if float(s.get("cash", 0.0)) >= -400.0 else 0.0
			var wunsch_ges: float = wunsch_aufbau + erw_abg_l
			var max_mit_abg: float = maxf(0.0, kap + erw_abg_l - stand_nach_fest)
			var fehlt_bis_ziel: float = minf(wunsch_ges, max_mit_abg)
			var tages_anteil: float = 0.0
			var hat_andere_quelle: bool = false
			for b_v: Variant in bezug_liste:
				if not (b_v is Dictionary):
					continue
				var b_art: String = String((b_v as Dictionary).get("art", ""))
				if b_art == "tagespreis":
					tages_anteil = maxf(tages_anteil, clampf(float((b_v as Dictionary).get("anteil", 1.0)), 0.0, 1.0))
				elif b_art == "foerderung":
					var f_id_b: String = String((b_v as Dictionary).get("id", ""))
					if foerd_roh.has(f_id_b) and String(foerd_roh[f_id_b]) == roh:
						hat_andere_quelle = true
				elif b_art == "vertrag":
					var v_id_b: String = String((b_v as Dictionary).get("id", ""))
					for vid_chk: String in vertrag_info:
						var vd_chk: Dictionary = vertrag_info[vid_chk]
						if String(vd_chk["roh"]) == roh and (vid_chk == v_id_b or String(vd_chk["lieferant"]) == v_id_b) and float(vertrag_start.get(vid_chk, 0.0)) > 0.01:
							hat_andere_quelle = true
							break
			# Ist der Tagespreis die einzige aktive Quelle, bremst ein Anteil unter 100 % das Fuellen nicht.
			var eff_tages_anteil: float = 1.0 if (not hat_andere_quelle and tages_anteil > 0.0) else tages_anteil
			var max_monat_kauf: float = (erw_abg_l + kap * 0.50) * eff_tages_anteil
			var ist_engpass: bool = (roh == "gas" and int(s.get("kris", 0)) > 0) or hat_lieferausfall(s, roh)
			if ist_engpass:
				max_monat_kauf *= 0.50
			var kauf_mwh: float = minf(fehlt_bis_ziel, max_monat_kauf)
			if kauf_mwh > 0.01:
				var p_tag: float = tagespreis(s, roh, m_akt, hat_hafen)
				zugang += kauf_mwh
				eink_tsd += kauf_mwh * p_tag * 0.001
				tages_einkauf_je_roh[roh] = float(tages_einkauf_je_roh[roh]) + kauf_mwh

		zugang_je_lager[lid] = zugang
		einkauf_kosten_je_lager[lid] = eink_tsd
		vertrag_kosten_je_lager[lid] = vt_eink_tsd
		transport_in_je_lager[lid] = transp_tsd

	# Vertragskosten: 100 % fuer tatsaechlich abgenommene Menge + 15 % Bereitschaftsgebuehr auf ungenutzte Vertragsmenge
	var vertrag_kosten_fix_tsd: float = 0.0
	for vid_c: String in vertrag_start:
		var m_start: float = float(vertrag_start[vid_c])
		if m_start <= 0.01:
			continue
		var m_rest: float = float(vertrag_rest.get(vid_c, 0.0))
		var m_gen: float = maxf(0.0, m_start - m_rest)
		var p_vt: float = float((vertrag_info[vid_c] as Dictionary)["preis"])
		vertrag_kosten_fix_tsd += (m_gen + m_rest * 0.15) * p_vt * 0.001

	return {
		"zugang_je_lager": zugang_je_lager,
		"einkauf_kosten_je_lager": einkauf_kosten_je_lager,
		"vertrag_kosten_je_lager": vertrag_kosten_je_lager,
		"transport_in_je_lager": transport_in_je_lager,
		"vertrag_kosten_fix_tsd": vertrag_kosten_fix_tsd,
		"foerd_rest": foerd_rest,
		"foerd_roh": foerd_roh,
		"foerd_ges": foerd_ges,
		"foerd_genutzt_je_roh": foerd_genutzt_je_roh,
		"tages_einkauf_je_roh": tages_einkauf_je_roh,
		"vertrag_einkauf_je_roh": vertrag_einkauf_je_roh,
		"vertrag_rest": vertrag_rest,
		"vertrag_start": vertrag_start,
		"vertrag_info": vertrag_info,
	}


static func _direkt_grenze_normal_fuer(s: Dictionary, roh: String) -> float:
	var basis: float = float(DIREKT_GRENZE_NORMAL.get(roh, 14000.0))
	if String(s.get("schwierigkeit", "normal")) == "entspannt":
		return basis * 1.8
	return basis


static func _direkt_grenze_krise_fuer(s: Dictionary, roh: String) -> float:
	var basis: float = float(DIREKT_GRENZE_KRISE.get(roh, 4000.0))
	if String(s.get("schwierigkeit", "normal")) == "entspannt":
		return basis * 2.2
	return basis


static func _direkt_aufschlag_fuer(s: Dictionary) -> float:
	if String(s.get("schwierigkeit", "normal")) == "entspannt":
		return 0.08
	return DIREKT_AUFSCHLAG


static func _notvorrat_sperre(s: Dictionary, lo: Dictionary, roh: String) -> float:
	# Notvorrat (fuellen.not, Standard 25 %) wird nur bei Gaskrise oder Lieferausfall freigegeben.
	var ist_notfall: bool = (roh == "gas" and int(s.get("kris", 0)) > 0) or hat_lieferausfall(s, roh)
	if ist_notfall:
		return 0.0
	var kap: float = float(RegelnDaten.ARTEN[lo["k"]]["kap"])
	var fuellen: Dictionary = lo.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25})
	var not_ant: float = clampf(float(fuellen.get("not", 0.25)), 0.0, 1.0)
	var stand_alt: float = maxf(0.0, float(lo.get("stand", 0.0)))
	return minf(stand_alt, kap * not_ant)


static func kraftwerk_faktoren(s: Dictionary) -> Dictionary:
	# Liefert fuer jedes fossile Kraftwerk den verfuegbaren Leistungsfaktor 0.0..1.0 fuer diesen Monat.
	# In Regelwerk 1 immer 1.0 (unveraendert).
	var erg: Dictionary = {}
	if not RegelnR2.ist_r2(s):
		return erg
	var sites: Dictionary = s.get("sites", {})
	var zuord: Dictionary = _lager_zuordnung_info(s)
	var lager_ids: Array[String] = zuord["lager_ids"]
	var ziele_je_lager: Dictionary = zuord["ziele_je_lager"]
	var lager_je_kw: Dictionary = zuord["lager_je_kw"]

	# Geschaetzter Monatsbedarf je fossilem Kraftwerk (vorab fuer abgang_erw_map)
	var bedarf_kw: Dictionary = {}
	var gedeckt_kw: Dictionary = {}
	var kw_ohne_lager: Dictionary = {"braunkohle": [], "steinkohle": [], "gas": [], "oel": []}
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var roh: String = kraftwerk_roh(o)
		if roh.is_empty():
			continue
		var bed: float = _kraftwerk_bedarf_schaetzung(s, o, false)
		bedarf_kw[sid] = bed
		gedeckt_kw[sid] = 0.0
		if not lager_je_kw.has(sid):
			(kw_ohne_lager[roh] as Array).append(sid)

	var abgang_erw_k: Dictionary = {}
	var verb_offen_k: Dictionary = bedarf_kw.duplicate()
	for lid_p: String in lager_ids:
		var sum_abg_p: float = 0.0
		for kw_id_p: String in ziele_je_lager[lid_p]:
			var off_p: float = float(verb_offen_k.get(kw_id_p, 0.0))
			if off_p > 0.01:
				sum_abg_p += off_p
				verb_offen_k[kw_id_p] = 0.0
		abgang_erw_k[lid_p] = sum_abg_p

	var zugaenge: Dictionary = _berechne_lager_zugaenge(s, lager_ids, false, abgang_erw_k)
	var zugang_map: Dictionary = zugaenge["zugang_je_lager"]

	# 1. Lager verteilen ihren abgabefaehigen Bestand (abzueglich Notvorrat in Normalmonaten) + Zugang nach Vorrang
	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var roh_l: String = lager_roh(lo)
		var sperre: float = _notvorrat_sperre(s, lo, roh_l)
		var verf: float = maxf(0.0, float(lo.get("stand", 0.0)) + float(zugang_map.get(lid, 0.0)) - sperre)
		for kw_id: String in ziele_je_lager[lid]:
			if verf <= 0.01:
				break
			var offen: float = maxf(0.0, float(bedarf_kw.get(kw_id, 0.0)) - float(gedeckt_kw.get(kw_id, 0.0)))
			var gib: float = minf(offen, verf)
			gedeckt_kw[kw_id] = float(gedeckt_kw.get(kw_id, 0.0)) + gib
			verf -= gib

	# 2. Restliche freie Vertragsmenge beliefert passende Kraftwerke auch ohne Lager direkt
	var vt_rest: Dictionary = zugaenge["vertrag_rest"]
	var vt_info: Dictionary = zugaenge["vertrag_info"]
	for vid: String in vt_rest:
		var v_m: float = float(vt_rest[vid])
		if v_m <= 0.01:
			continue
		var v_roh: String = String((vt_info[vid] as Dictionary)["roh"])
		for kw_id: String in bedarf_kw:
			if v_m <= 0.01:
				break
			if kraftwerk_roh(sites[kw_id]) != v_roh:
				continue
			var offen_v: float = maxf(0.0, float(bedarf_kw[kw_id]) - float(gedeckt_kw[kw_id]))
			if offen_v <= 0.01:
				continue
			var gib_v: float = minf(offen_v, v_m)
			gedeckt_kw[kw_id] = float(gedeckt_kw[kw_id]) + gib_v
			v_m -= gib_v

	# 3. Kraftwerke OHNE Lager (und Restbedarf bei Lagern mit Bezug) kaufen direkt bis zur Direktgrenze
	for roh: String in LISTE:
		var liste: Array = kw_ohne_lager[roh]
		liste.sort_custom(func(a: String, b: String) -> bool:
			var ba: float = float(bedarf_kw.get(a, 0.0))
			var bb: float = float(bedarf_kw.get(b, 0.0))
			if absf(ba - bb) > 1e-6:
				return ba < bb
			return a < b
		)
		var ist_engpass: bool = (roh == "gas" and int(s.get("kris", 0)) > 0) or hat_lieferausfall(s, roh)
		var pool: float = _direkt_grenze_krise_fuer(s, roh) if ist_engpass else _direkt_grenze_normal_fuer(s, roh)
		for kw_id: String in liste:
			var offen_o: float = maxf(0.0, float(bedarf_kw[kw_id]) - float(gedeckt_kw[kw_id]))
			var gib_d: float = minf(offen_o, pool)
			gedeckt_kw[kw_id] = float(gedeckt_kw[kw_id]) + gib_d
			pool = maxf(0.0, pool - gib_d)
		# Falls noch Direkt-Kontingent frei ist, duerfen Kraftwerke mit Lager (sofern Bezug nicht bewusst geleert)
		# fehlende Restmengen direkt zukaufen — ein leeres Lager steht nie schlechter als gar kein Lager.
		if pool > 0.1:
			var mit_lager: Array[String] = []
			for kw_id: String in bedarf_kw:
				if lager_je_kw.has(kw_id) and kraftwerk_roh(sites[kw_id]) == roh:
					mit_lager.append(kw_id)
			mit_lager.sort_custom(func(a: String, b: String) -> bool:
				var ba: float = float(bedarf_kw.get(a, 0.0))
				var bb: float = float(bedarf_kw.get(b, 0.0))
				if absf(ba - bb) > 1e-6:
					return ba < bb
				return a < b
			)
			for kw_id: String in mit_lager:
				var offen_l: float = maxf(0.0, float(bedarf_kw[kw_id]) - float(gedeckt_kw[kw_id]))
				if offen_l <= 0.1:
					continue
				var darf_direkt: bool = false
				for lid_k: Variant in lager_je_kw[kw_id]:
					var lo_k: Dictionary = sites[String(lid_k)]
					var bz_k: Array = lo_k.get("bezug", [])
					if not bz_k.is_empty():
						darf_direkt = true
						break
				if not darf_direkt:
					continue
				var gib_fb: float = minf(offen_l, pool)
				gedeckt_kw[kw_id] = float(gedeckt_kw[kw_id]) + gib_fb
				pool = maxf(0.0, pool - gib_fb)

	for kw_id: String in bedarf_kw:
		var bed: float = float(bedarf_kw[kw_id])
		if bed <= 1e-6:
			erg[kw_id] = 1.0
		else:
			var fak: float = clampf(float(gedeckt_kw[kw_id]) / bed, 0.0, 1.0)
			erg[kw_id] = 0.0 if fak < 0.02 else fak
	return erg


static func kraftwerk_faktor(s: Dictionary, o: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 1.0
	var roh: String = kraftwerk_roh(o)
	if roh.is_empty():
		return 1.0
	var map: Dictionary = kraftwerk_faktoren(s)
	return float(map.get(String(o.get("id", "")), 1.0))


static func reserve_faktoren(s: Dictionary) -> Dictionary:
	# Normale Winter-Reserve: Vorrat im Lager plus normaler Direktkauf.
	# Ein leeres Lager macht die Reserve nie kleiner als gar kein Lager;
	# Liefervertraege aendern Kosten und Krisenreserve, nie die normale Reserve.
	var erg: Dictionary = {}
	if not RegelnR2.ist_r2(s):
		return erg
	var sites: Dictionary = s.get("sites", {})
	var zuord: Dictionary = _lager_zuordnung_info(s)
	var lager_ids: Array[String] = zuord["lager_ids"]
	var ziele_je_lager: Dictionary = zuord["ziele_je_lager"]

	var winter_bedarf: Dictionary = {}
	var gedeckt_res: Dictionary = {}
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var roh: String = kraftwerk_roh(o)
		if roh.is_empty():
			continue
		winter_bedarf[sid] = _kraftwerk_bedarf_schaetzung(s, o, true)
		gedeckt_res[sid] = 0.0

	# 1. Vorhandener Lagerbestand nach Vorrang verteilen
	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var stand: float = maxf(0.0, float(lo.get("stand", 0.0)))
		for kw_id: String in ziele_je_lager[lid]:
			if stand <= 0.01:
				break
			var offen: float = maxf(0.0, float(winter_bedarf.get(kw_id, 0.0)) - float(gedeckt_res.get(kw_id, 0.0)))
			var gib: float = minf(offen, stand)
			gedeckt_res[kw_id] = float(gedeckt_res.get(kw_id, 0.0)) + gib
			stand -= gib

	# 2. Normaler Direktkauf fuer alle verbleibenden Bedarfe (mit oder ohne Lager, kleine/alt zuerst)
	for roh: String in LISTE:
		var liste: Array[String] = []
		for kid: String in winter_bedarf:
			if kraftwerk_roh(sites[kid]) == roh:
				liste.append(kid)
		if liste.is_empty():
			continue
		liste.sort_custom(func(a: String, b: String) -> bool:
			var ba: float = float(winter_bedarf.get(a, 0.0))
			var bb: float = float(winter_bedarf.get(b, 0.0))
			if absf(ba - bb) > 1e-6:
				return ba < bb
			return a < b
		)
		var sicher_pool: float = _direkt_grenze_normal_fuer(s, roh)
		for kw_id: String in liste:
			var offen: float = maxf(0.0, float(winter_bedarf[kw_id]) - float(gedeckt_res[kw_id]))
			var gib_s: float = minf(offen, sicher_pool)
			gedeckt_res[kw_id] = float(gedeckt_res[kw_id]) + gib_s
			sicher_pool = maxf(0.0, sicher_pool - gib_s)

	for kw_id: String in winter_bedarf:
		var wb: float = float(winter_bedarf[kw_id])
		if wb <= 1e-6:
			erg[kw_id] = 1.0
		else:
			erg[kw_id] = clampf(float(gedeckt_res[kw_id]) / wb, 0.0, 1.0)
	return erg


static func krisenreserve_info(s: Dictionary) -> Dictionary:
	# Winter-Gaskrisen-Reserve: Lagerbestand (inkl. Notvorrat) + aktive Liefervertraege + Krisen-Direktkauf.
	var faktoren: Dictionary = {}
	if not RegelnR2.ist_r2(s):
		return {"faktoren": faktoren, "fehlt_mwh": 0.0, "lager_reicht_monate": 0.0}
	var sites: Dictionary = s.get("sites", {})
	var zuord: Dictionary = _lager_zuordnung_info(s)
	var lager_ids: Array[String] = zuord["lager_ids"]
	var ziele_je_lager: Dictionary = zuord["ziele_je_lager"]

	var winter_bedarf: Dictionary = {}
	var gedeckt_kr: Dictionary = {}
	var bedarf_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var stand_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var roh: String = kraftwerk_roh(o)
		if roh.is_empty():
			continue
		var wb: float = _kraftwerk_bedarf_schaetzung(s, o, true)
		winter_bedarf[sid] = wb
		gedeckt_kr[sid] = 0.0
		bedarf_je_roh[roh] = float(bedarf_je_roh[roh]) + wb

	# 1. Gesamter Lagerbestand (inkl. Notvorrat) nach Vorrang
	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var r_l: String = lager_roh(lo)
		var stand: float = maxf(0.0, float(lo.get("stand", 0.0)))
		stand_je_roh[r_l] = float(stand_je_roh[r_l]) + stand
		for kw_id: String in ziele_je_lager[lid]:
			if stand <= 0.01:
				break
			var offen: float = maxf(0.0, float(winter_bedarf.get(kw_id, 0.0)) - float(gedeckt_kr.get(kw_id, 0.0)))
			var gib: float = minf(offen, stand)
			gedeckt_kr[kw_id] = float(gedeckt_kr.get(kw_id, 0.0)) + gib
			stand -= gib

	# 2. Aktive Liefervertraege (gelten in einer Krise weiter, solange Lieferant nicht im Ausfall)
	var vt_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	for v_v: Variant in s.get("liefervertraege", []):
		if not (v_v is Dictionary):
			continue
		var vd: Dictionary = v_v
		if int(vd.get("rest_monate", 0)) <= 0:
			continue
		if lieferant_ausfall_monate(s, String(vd.get("lieferant", ""))) > 0:
			continue
		var r_v: String = String(vd.get("roh", ""))
		if vt_je_roh.has(r_v):
			vt_je_roh[r_v] = float(vt_je_roh[r_v]) + maxf(0.0, float(vd.get("menge", 0.0)))

	# 3. Vertraege + Krisen-Direktkauf auf verbleibende Bedarfe verteilen (kleine/alt zuerst)
	for roh: String in LISTE:
		var liste: Array[String] = []
		for kid: String in winter_bedarf:
			if kraftwerk_roh(sites[kid]) == roh:
				liste.append(kid)
		if liste.is_empty():
			continue
		liste.sort_custom(func(a: String, b: String) -> bool:
			var ba: float = float(winter_bedarf.get(a, 0.0))
			var bb: float = float(winter_bedarf.get(b, 0.0))
			if absf(ba - bb) > 1e-6:
				return ba < bb
			return a < b
		)
		var sicher_pool: float = float(vt_je_roh[roh]) + _direkt_grenze_krise_fuer(s, roh)
		for kw_id: String in liste:
			var offen: float = maxf(0.0, float(winter_bedarf[kw_id]) - float(gedeckt_kr[kw_id]))
			var gib_s: float = minf(offen, sicher_pool)
			gedeckt_kr[kw_id] = float(gedeckt_kr[kw_id]) + gib_s
			sicher_pool = maxf(0.0, sicher_pool - gib_s)

	var fehlt_mwh: float = 0.0
	for kw_id: String in winter_bedarf:
		var wb: float = float(winter_bedarf[kw_id])
		var ged: float = float(gedeckt_kr[kw_id])
		fehlt_mwh += maxf(0.0, wb - ged)
		if wb <= 1e-6:
			faktoren[kw_id] = 1.0
		else:
			faktoren[kw_id] = clampf(ged / wb, 0.0, 1.0)

	# Wie viele Krisen-Wintermonate der aktuelle Bestand (schwerpunktmaessig Gas) reicht
	var ziel_roh_liste: Array[String] = []
	if float(bedarf_je_roh["gas"]) > 0.1:
		ziel_roh_liste.append("gas")
	else:
		ziel_roh_liste.append_array(LISTE)
	var stand_sum: float = 0.0
	var bed_sum: float = 0.0
	var sicher_sum: float = 0.0
	for r_z: String in ziel_roh_liste:
		var b_r: float = float(bedarf_je_roh[r_z])
		if b_r <= 0.1:
			continue
		stand_sum += float(stand_je_roh[r_z])
		bed_sum += b_r
		sicher_sum += float(vt_je_roh[r_z]) + _direkt_grenze_krise_fuer(s, r_z)
	var netto_krise: float = maxf(0.0, bed_sum - sicher_sum)
	var reicht_mon: float = 0.0
	if stand_sum > 0.1:
		if netto_krise > 0.1:
			reicht_mon = minf(99.0, stand_sum / netto_krise)
		elif bed_sum > 0.1:
			reicht_mon = minf(99.0, stand_sum / bed_sum)

	return {
		"faktoren": faktoren,
		"fehlt_mwh": fehlt_mwh,
		"lager_reicht_monate": reicht_mon,
	}


static func _simuliere_monat(s: Dictionary, d: Dictionary, buchen: bool, ev: Array) -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	var m_akt: int = int(s.get("m", 0))
	var hat_hafen: bool = hafen_kapazitaet(s) > 0.0
	var zuord: Dictionary = _lager_zuordnung_info(s)
	var lager_ids: Array[String] = zuord["lager_ids"]
	var ziele_je_lager: Dictionary = zuord["ziele_je_lager"]
	var lager_je_kw: Dictionary = zuord["lager_je_kw"]

	# Tatsaechlicher Monatsverbrauch je fossilem Kraftwerk aus d.gen (vor Lager-Zugaengen bestimmen, damit kein Ueberkauf entsteht)
	var verbrauch_kw: Dictionary = {}
	var d_fuel_kw_tsd: float = 0.0
	var verbrauch_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var kw_ids_fossil: Array[String] = []
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) != "ok":
			continue
		var roh: String = kraftwerk_roh(o)
		if roh.is_empty():
			continue
		kw_ids_fossil.append(sid)
		var verb: float = _kraftwerk_bedarf_aus_d(s, o, d)
		verbrauch_kw[sid] = verb
		verbrauch_je_roh[roh] = float(verbrauch_je_roh[roh]) + verb
		var mc_o: float = RegelnDaten.brennstoff_kosten_je_mwh(s, o)
		d_fuel_kw_tsd += verb * mc_o * 0.001
		if buchen and verb > 0.1:
			o["letzter_verbrauch"] = RegelnLand.runde_stellen(verb, 1)

	# Erwarteten Abgang je Lager aus den tatsaechlichen Kraftwerksverbraeuchen ableiten (ohne Doppelzaehlung)
	var abgang_erw_map: Dictionary = {}
	var verb_offen_pre: Dictionary = verbrauch_kw.duplicate()
	for lid_p: String in lager_ids:
		var sum_abg_p: float = 0.0
		for kw_id_p: String in ziele_je_lager[lid_p]:
			var off_p: float = float(verb_offen_pre.get(kw_id_p, 0.0))
			if off_p > 0.01:
				sum_abg_p += off_p
				verb_offen_pre[kw_id_p] = 0.0
		abgang_erw_map[lid_p] = sum_abg_p

	var zugaenge: Dictionary = _berechne_lager_zugaenge(s, lager_ids, buchen, abgang_erw_map)
	var zugang_map: Dictionary = zugaenge["zugang_je_lager"]
	var eink_lager_map: Dictionary = zugaenge["einkauf_kosten_je_lager"]
	var vt_lager_map: Dictionary = zugaenge["vertrag_kosten_je_lager"]
	var transp_in_map: Dictionary = zugaenge["transport_in_je_lager"]

	# 1. Lager beliefern ihre zugeordneten Kraftwerke in Vorrang-Reihenfolge
	var stand_neu: Dictionary = {}
	var abgang_je_lager: Dictionary = {}
	var ziele_details_je_lager: Dictionary = {}
	var gedeckt_aus_lager: Dictionary = {}
	var transport_out_tsd: float = 0.0
	var transport_in_tsd: float = 0.0

	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var roh: String = lager_roh(lo)
		var kap: float = float(RegelnDaten.ARTEN[lo["k"]]["kap"])
		var verf_ges: float = maxf(0.0, float(lo.get("stand", 0.0)) + float(zugang_map.get(lid, 0.0)))
		var sperre: float = _notvorrat_sperre(s, lo, roh)
		var abgebbar: float = maxf(0.0, verf_ges - sperre)
		var abg: float = 0.0
		var z_det: Array[Dictionary] = []
		transport_in_tsd += float(transp_in_map.get(lid, 0.0))

		for kw_id: String in ziele_je_lager[lid]:
			var kw: Dictionary = sites[kw_id]
			var km: float = RegelnLand.abstand(lo, kw)
			var offen: float = maxf(0.0, float(verbrauch_kw.get(kw_id, 0.0)) - float(gedeckt_aus_lager.get(kw_id, 0.0)))
			var gib: float = minf(offen, abgebbar)
			var weg_tsd: float = gib * km * transport_satz(roh) * 0.001
			abgebbar -= gib
			abg += gib
			transport_out_tsd += weg_tsd
			gedeckt_aus_lager[kw_id] = float(gedeckt_aus_lager.get(kw_id, 0.0)) + gib
			z_det.append({
				"id": kw_id,
				"menge": RegelnLand.runde_stellen(gib, 1),
				"km": RegelnLand.runde_stellen(km, 1),
				"weg_eur": RegelnLand.runde_stellen(weg_tsd, 2),
			})
		stand_neu[lid] = clampf(verf_ges - abg, 0.0, kap)
		abgang_je_lager[lid] = abg
		ziele_details_je_lager[lid] = z_det

	# 1b. Freie Vertragsmenge beliefert passende Kraftwerke direkt (auch ohne Lager, spart Direktaufschlag)
	var vertrag_rest_sim: Dictionary = (zugaenge["vertrag_rest"] as Dictionary).duplicate()
	var vertrag_start_sim: Dictionary = zugaenge.get("vertrag_start", {})
	var vertrag_info_sim: Dictionary = zugaenge["vertrag_info"]
	var vertrag_eink: Dictionary = (zugaenge["vertrag_einkauf_je_roh"] as Dictionary).duplicate()
	var gedeckt_aus_vertrag: Dictionary = {}
	var kw_fuer_vt: Array[String] = kw_ids_fossil.duplicate()
	# Kraftwerke mit Direktaufschlag zuerst (alt zum Schluss), damit der Vertrag moeglichst viel Aufschlag spart
	kw_fuer_vt.sort_custom(func(a: String, b: String) -> bool:
		var a_alt: int = 1 if String(sites[a]["k"]) == "alt" else 0
		var b_alt: int = 1 if String(sites[b]["k"]) == "alt" else 0
		if a_alt != b_alt:
			return a_alt < b_alt
		return a < b
	)
	for vid_d: String in vertrag_rest_sim:
		var v_rest: float = float(vertrag_rest_sim[vid_d])
		if v_rest <= 0.01:
			continue
		var v_roh: String = String((vertrag_info_sim[vid_d] as Dictionary)["roh"])
		for kw_id: String in kw_fuer_vt:
			if v_rest <= 0.01:
				break
			if kraftwerk_roh(sites[kw_id]) != v_roh:
				continue
			var offen_v: float = maxf(0.0, float(verbrauch_kw[kw_id]) - float(gedeckt_aus_lager.get(kw_id, 0.0)) - float(gedeckt_aus_vertrag.get(kw_id, 0.0)))
			if offen_v <= 0.01:
				continue
			var gib_v: float = minf(offen_v, v_rest)
			gedeckt_aus_vertrag[kw_id] = float(gedeckt_aus_vertrag.get(kw_id, 0.0)) + gib_v
			v_rest -= gib_v
			vertrag_eink[v_roh] = float(vertrag_eink[v_roh]) + gib_v
		vertrag_rest_sim[vid_d] = v_rest

	# 2. Direktkauf fuer verbleibenden Bedarf (Tagespreis + Aufschlag)
	var direkt_kw: Dictionary = {}
	var direkt_einkauf_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var direkt_kosten_tsd: float = 0.0
	for kw_id: String in kw_ids_fossil:
		var verb: float = float(verbrauch_kw[kw_id])
		var aus_lg: float = float(gedeckt_aus_lager.get(kw_id, 0.0))
		var aus_vt: float = float(gedeckt_aus_vertrag.get(kw_id, 0.0))
		var rest: float = maxf(0.0, verb - aus_lg - aus_vt)
		direkt_kw[kw_id] = rest
		if rest > 0.01:
			var kw: Dictionary = sites[kw_id]
			var roh: String = kraftwerk_roh(kw)
			var p_dir: float = tagespreis(s, roh, m_akt, hat_hafen) * (1.0 + _direkt_aufschlag_fuer(s))
			if String(kw["k"]) == "alt":
				# Altdorfs Startkraftwerk bleibt im Startfeld planbar, spuert aber eine Gaskrise
				p_dir = RegelnDaten.brennstoff_kosten_je_mwh(s, kw)
			direkt_kosten_tsd += rest * p_dir * 0.001
			direkt_einkauf_je_roh[roh] = float(direkt_einkauf_je_roh[roh]) + rest

	# 3. Ueberschuss aus eigener Foerderung verkaufen (nach roh_regel)
	var verkauf_je_roh: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	var verkauf_tsd: float = 0.0
	var foerd_rest: Dictionary = zugaenge["foerd_rest"]
	var foerd_roh: Dictionary = zugaenge["foerd_roh"]
	var hafen_rest: float = hafen_kapazitaet(s)
	for fid: String in foerd_rest:
		var ueb: float = float(foerd_rest[fid])
		if ueb <= 0.01:
			continue
		var r_f: String = String(foerd_roh[fid])
		var regel: String = standard_regel(s, r_f)
		if regel == "ueberschuss" or regel == "alles":
			verkauf_je_roh[r_f] = float(verkauf_je_roh[r_f]) + ueb
	for r: String in LISTE:
		var vk_m: float = float(verkauf_je_roh[r])
		if vk_m > 0.01:
			var p_vk_in: float = verkaufspreis(s, r, false)
			var p_vk_ex: float = verkaufspreis(s, r, true)
			if r == "steinkohle" and hat_hafen and hafen_rest > 0.0:
				var h_aus: float = minf(vk_m, hafen_rest)
				hafen_rest -= h_aus
				verkauf_tsd += h_aus * p_vk_ex * 0.001 + (vk_m - h_aus) * p_vk_in * 0.001
			else:
				verkauf_tsd += vk_m * p_vk_in * 0.001

	# 4. Tatsaechliche Brennstoffausgaben zusammenfassen & Einstandswert fuer faire Gewinnsteuer
	var lager_kauf_tsd: float = 0.0
	var lager_vt_geliefert_tsd: float = 0.0
	var lager_verbrauch_einstand_tsd: float = 0.0
	var einstand_neu: Dictionary = {}
	for lid: String in lager_ids:
		var lo: Dictionary = sites[lid]
		var roh_e: String = lager_roh(lo)
		var stand_alt: float = maxf(0.0, float(lo.get("stand", 0.0)))
		var p_alt: float = float(lo.get("einstandspreis", marktpreis(s, roh_e)))
		var zug_l: float = float(zugang_map.get(lid, 0.0))
		var eink_l: float = float(eink_lager_map.get(lid, 0.0))
		var vt_l: float = float(vt_lager_map.get(lid, 0.0))
		lager_kauf_tsd += eink_l
		lager_vt_geliefert_tsd += vt_l
		var ges_mwh: float = stand_alt + zug_l
		var p_mix: float = ((stand_alt * p_alt + (eink_l + vt_l) * 1000.0) / ges_mwh) if ges_mwh > 0.1 else p_alt
		einstand_neu[lid] = p_mix
		lager_verbrauch_einstand_tsd += float(abgang_je_lager.get(lid, 0.0)) * p_mix * 0.001
	# Vertragskosten nach Lager- UND Direktbelieferung berechnen (100 % abgenommen + 15 % auf ungenutzte Menge)
	var vertrag_kauf_tsd: float = 0.0
	for vid_c: String in vertrag_start_sim:
		var m_start_c: float = float(vertrag_start_sim[vid_c])
		if m_start_c <= 0.01:
			continue
		var m_rest_c: float = float(vertrag_rest_sim.get(vid_c, 0.0))
		var m_gen_c: float = maxf(0.0, m_start_c - m_rest_c)
		var p_vt_c: float = float((vertrag_info_sim[vid_c] as Dictionary)["preis"])
		vertrag_kauf_tsd += (m_gen_c + m_rest_c * 0.15) * p_vt_c * 0.001
	var echte_brenn_ausgaben_tsd: float = lager_kauf_tsd + vertrag_kauf_tsd + direkt_kosten_tsd
	# Anpassung gegenueber d["fuels"] (in d["fuels"] wurden d_fuel_kw_tsd gebucht)
	var ersparnis_tsd: float = d_fuel_kw_tsd - echte_brenn_ausgaben_tsd
	var transport_ges_tsd: float = transport_in_tsd + transport_out_tsd
	# Steuer-Korrektur: nur echte Bestandsveraenderung (Einkauf + gelieferte Vertragsmenge minus Einstandswert des Verbrauchs)
	var steuer_korrektur: float = (lager_kauf_tsd + lager_vt_geliefert_tsd) - lager_verbrauch_einstand_tsd

	# 5. Beim Buchen: Lagerstaende, Historie & Ereignisse schreiben
	if buchen:
		var vorrat_sum: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
		for lid: String in lager_ids:
			var lo: Dictionary = sites[lid]
			var roh: String = lager_roh(lo)
			var kap: float = float(RegelnDaten.ARTEN[lo["k"]]["kap"])
			var st_n: float = RegelnLand.runde_stellen(float(stand_neu[lid]), 1)
			lo["stand"] = st_n
			lo["einstandspreis"] = RegelnLand.runde_stellen(float(einstand_neu.get(lid, marktpreis(s, roh))), 2)
			vorrat_sum[roh] = float(vorrat_sum[roh]) + st_n
			if not lo.has("stand_hist") or not (lo["stand_hist"] is Array):
				lo["stand_hist"] = []
			var sh: Array = lo["stand_hist"]
			sh.append(st_n)
			if sh.size() > 12:
				lo["stand_hist"] = sh.slice(sh.size() - 12)
			var abg_l: float = float(abgang_je_lager.get(lid, 0.0))
			var reicht_l: float = (st_n / abg_l) if abg_l > 0.1 else (99.0 if st_n > 0.1 else 0.0)
			if abg_l > 0.1 and (reicht_l < 1.5 or (kap > 0.0 and st_n / kap < 0.15 and reicht_l < 2.5)):
				var leer_m: int = m_akt + maxi(1, int(ceil(reicht_l))) if st_n > 0.1 else m_akt
				ev.append({
					"t": "vorrat_knapp",
					"lager": lid,
					"name": String(lo.get("n", lid)),
					"reicht_monate": RegelnLand.runde_stellen(reicht_l, 1),
					"anteil": RegelnLand.runde_stellen(st_n / kap if kap > 0.0 else 0.0, 3),
					"leer_im": leer_m,
				})
		s["vorrat"] = vorrat_sum
		if not s.has("roh_hist") or not (s["roh_hist"] is Dictionary):
			s["roh_hist"] = {}
		var rh: Dictionary = s["roh_hist"]
		if not s.has("roh_verbrauch_hist") or not (s["roh_verbrauch_hist"] is Dictionary):
			s["roh_verbrauch_hist"] = {}
		var rvh: Dictionary = s["roh_verbrauch_hist"]
		for r: String in LISTE:
			if not rh.has(r) or not (rh[r] is Array):
				rh[r] = []
			var arr_r: Array = rh[r]
			arr_r.append(RegelnLand.runde_stellen(float(vorrat_sum[r]), 1))
			if arr_r.size() > 12:
				rh[r] = arr_r.slice(arr_r.size() - 12)
			if not rvh.has(r) or not (rvh[r] is Array):
				rvh[r] = []
			var arr_v: Array = rvh[r]
			arr_v.append(RegelnLand.runde_stellen(float(verbrauch_je_roh[r]), 1))
			if arr_v.size() > 12:
				rvh[r] = arr_v.slice(arr_v.size() - 12)

		# Ereignis fuer Kraftwerke ohne ausreichenden Brennstoff
		var kw_fak: Dictionary = kraftwerk_faktoren(s)
		for kw_id: String in kw_ids_fossil:
			var fak_k: float = float(kw_fak.get(kw_id, 1.0))
			if fak_k < 0.95:
				var kw: Dictionary = sites[kw_id]
				ev.append({
					"t": "kraftwerk_ohne_brennstoff",
					"ort": kw_id,
					"name": String(kw.get("n", kw_id)),
					"roh": kraftwerk_roh(kw),
					"faktor": RegelnLand.runde_stellen(fak_k, 2),
				})

	# 6. Aggregierte Details je Brennstoff (kompatibel zu Regeln.rohstoffe(s))
	var vorrat_ansicht: Dictionary = {"braunkohle": 0.0, "steinkohle": 0.0, "gas": 0.0, "oel": 0.0}
	for lid: String in lager_ids:
		var r_l: String = lager_roh(sites[lid])
		vorrat_ansicht[r_l] = float(vorrat_ansicht[r_l]) + float(stand_neu[lid])

	var foerd_ges_map: Dictionary = zugaenge["foerd_ges"]
	var tages_eink: Dictionary = zugaenge["tages_einkauf_je_roh"]
	var details: Dictionary = {}
	for r: String in LISTE:
		var verb_r: float = float(verbrauch_je_roh[r])
		var vorr_r: float = float(vorrat_ansicht[r])
		var reicht_r: float = (vorr_r / verb_r) if verb_r > 1e-6 else (99.0 if vorr_r > 0.0 else 0.0)
		var eink_ges: float = float(tages_eink[r]) + float(vertrag_eink[r]) + float(direkt_einkauf_je_roh[r])
		details[r] = {
			"foerderung": RegelnLand.runde_stellen(float(foerd_ges_map[r]), 1),
			"verbrauch": RegelnLand.runde_stellen(verb_r, 1),
			"vorrat": RegelnLand.runde_stellen(vorr_r, 1),
			"reicht_monate": RegelnLand.runde_stellen(reicht_r, 1),
			"preis": tagespreis(s, r, m_akt, hat_hafen),
			"einkauf": RegelnLand.runde_stellen(eink_ges, 1),
			"verkauf": RegelnLand.runde_stellen(float(verkauf_je_roh[r]), 1),
			"verkaufspreis": verkaufspreis(s, r, hat_hafen),
			"regel": standard_regel(s, r),
		}

	return {
		"details": details,
		"ersparnis": ersparnis_tsd,
		"verkauf_erloes": verkauf_tsd,
		"transport": transport_ges_tsd,
		"netto": ersparnis_tsd + verkauf_tsd - transport_ges_tsd,
		"steuer_korrektur": steuer_korrektur,
		"zugang_je_lager": zugang_map,
		"abgang_je_lager": abgang_je_lager,
		"stand_neu": stand_neu,
		"ziele_details_je_lager": ziele_details_je_lager,
		"verbrauch_kw": verbrauch_kw,
		"gedeckt_aus_lager": gedeckt_aus_lager,
		"gedeckt_aus_vertrag": gedeckt_aus_vertrag,
		"vertrag_rest": vertrag_rest_sim,
		"direkt_kw": direkt_kw,
		"lager_je_kw": lager_je_kw,
	}


static func berechne_monat(s: Dictionary, d: Dictionary, buchen: bool = false, ev: Array = []) -> Dictionary:
	return _simuliere_monat(s, d, buchen, ev)


static func monat_fortschreiben(s: Dictionary, ev: Array) -> void:
	# Vertraege und Ausfaelle um 1 Monat fortschreiben, neue Ausfaelle pruefen.
	if not RegelnR2.ist_r2(s):
		return
	var sm_now: int = int(s.get("m", 0))
	var hat_hafen_now: bool = hafen_kapazitaet(s) > 0.0
	# 1. Liefervertraege (Hinweis 2 Monate vorher + automatische Verlaengerung zum aktuellen Preis)
	if s.has("liefervertraege") and s["liefervertraege"] is Array:
		var neu_vt: Array = []
		for v_v: Variant in s["liefervertraege"]:
			if not (v_v is Dictionary):
				continue
			var vd: Dictionary = v_v
			var r_n: int = int(vd.get("rest_monate", 0)) - 1
			vd["rest_monate"] = r_n
			var lid_v: String = String(vd.get("lieferant", ""))
			var roh_v: String = String(vd.get("roh", ""))
			var jahre_v: int = int(vd.get("jahre", 1))
			var verl_v: bool = bool(vd.get("verlaengern", true))
			var p_alt: float = float(vd.get("preis", 0.0))
			var p_neu: float = _aktueller_lieferanten_preis(s, lid_v, roh_v, jahre_v)
			if r_n == 2:
				ev.append({
					"t": "liefervertrag_bald",
					"id": String(vd.get("id", "")),
					"lieferant": lid_v,
					"name": String(vd.get("name", lid_v)),
					"roh": roh_v,
					"preis_alt": p_alt,
					"preis_neu": p_neu,
					"verlaengern": verl_v,
					"ende_monat": int(vd.get("ende_monat", sm_now + r_n)),
				})
			if r_n > 0:
				neu_vt.append(vd)
			else:
				var l_info: Dictionary = _lieferant_eintrag(lid_v)
				var hafen_ok: bool = (not bool(l_info.get("hafen", false))) or hat_hafen_now
				if verl_v and hafen_ok:
					var mon_neu: int = maxi(1, jahre_v) * 12
					vd["preis"] = p_neu
					vd["rest_monate"] = mon_neu
					vd["ende_monat"] = sm_now + mon_neu
					neu_vt.append(vd)
					ev.append({
						"t": "liefervertrag_verlaengert",
						"id": String(vd.get("id", "")),
						"lieferant": lid_v,
						"name": String(vd.get("name", lid_v)),
						"roh": roh_v,
						"preis_alt": p_alt,
						"preis_neu": p_neu,
						"jahre": jahre_v,
						"ende_monat": sm_now + mon_neu,
					})
				else:
					ev.append({
						"t": "liefervertrag_ende",
						"id": String(vd.get("id", "")),
						"lieferant": lid_v,
						"name": String(vd.get("name", lid_v)),
						"roh": roh_v,
					})
		s["liefervertraege"] = neu_vt

	# 2. Bestehende Ausfaelle herunterzaehlen
	if not s.has("lieferausfaelle") or not (s["lieferausfaelle"] is Dictionary):
		s["lieferausfaelle"] = {}
	var ausf: Dictionary = s["lieferausfaelle"]
	var ausf_keys: Array = ausf.keys()
	for lid: String in ausf_keys:
		var ad: Variant = ausf[lid]
		if not (ad is Dictionary):
			ausf.erase(lid)
			continue
		var m_rest: int = int((ad as Dictionary).get("monate", 0)) - 1
		if m_rest <= 0:
			ausf.erase(lid)
		else:
			(ad as Dictionary)["monate"] = m_rest

	# 3. Neue Lieferausfaelle ab Jahr 2 (m >= 12), hoechstens 1 pro Quartal (nicht im ersten Jahr)
	var sm: int = int(s.get("m", 0))
	if sm < 12 or not ausf.is_empty():
		return
	var quartal_id: int = int(sm / 3)
	if int(s.get("letztes_ereignis_quartal", -10)) == quartal_id:
		return

	# Nur relevante Brennstoffe pruefen (mind. 1 aktives Kraftwerk oder aktiver Liefervertrag)
	var genutzte_roh: Dictionary = {}
	for sid: String in s.get("sites", {}):
		var o: Dictionary = s["sites"][sid]
		if String(o.get("st", "")) == "ok":
			var rk: String = kraftwerk_roh(o)
			if not rk.is_empty() and String(o["k"]) != "alt":
				genutzte_roh[rk] = true
	for v_v: Variant in s.get("liefervertraege", []):
		if v_v is Dictionary and int((v_v as Dictionary).get("rest_monate", 0)) > 0:
			genutzte_roh[String((v_v as Dictionary).get("roh", ""))] = true

	if genutzte_roh.is_empty():
		return

	for roh: String in LISTE:
		if not genutzte_roh.has(roh):
			continue
		for vorl: Dictionary in LIEFERANTEN_KATALOG[roh]:
			var lid: String = String(vorl["id"])
			var zuv: float = float(vorl["zuverlaessig"])
			var hat_vt: bool = _aktiver_liefervertrag_fuer(s, lid) != null
			var chance: float = (1.0 - zuv) * (0.18 if hat_vt else 0.05)
			if RegelnLand.zufall(s) < chance:
				var dauer: int = 2 + int(floor(RegelnLand.zufall(s) * 3.0))
				ausf[lid] = {"roh": roh, "monate": dauer}
				s["letztes_ereignis_quartal"] = quartal_id
				ev.append({
					"t": "lieferausfall",
					"lieferant": lid,
					"name": String(vorl["name"]),
					"roh": roh,
					"monate": dauer,
				})
				return


# --- Oeffentliche Abfrage- und Steuerfunktionen (Runde 7) ---

static func _berechne_leer_im(s: Dictionary, stand: float, zugang: float, abgang: float) -> int:
	var sm: int = int(s.get("m", 0))
	if abgang <= 0.1:
		return -1
	if stand <= 0.1 and zugang < abgang:
		return sm
	var netto_abgang: float = abgang - zugang
	if netto_abgang <= 0.1:
		return -1
	var mon: int = maxi(1, int(ceil(stand / netto_abgang)))
	return sm + mon if mon <= 24 else -1


static func lager(s: Dictionary) -> Array:
	var erg: Array = []
	var sites: Dictionary = s.get("sites", {})
	var d: Dictionary = RegelnFinanzlage.monatsmix(s) if RegelnR2.ist_r2(s) else RegelnBilanz._heute_gecached(s)
	var sim: Dictionary = _simuliere_monat(s, d, false, [])
	var zugang_map: Dictionary = sim["zugang_je_lager"]
	var abgang_map: Dictionary = sim["abgang_je_lager"]
	var ziele_det_map: Dictionary = sim["ziele_details_je_lager"]

	var ids: Array[String] = []
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if ist_lager(String(o.get("k", ""))):
			ids.append(sid)
	ids.sort()

	for lid: String in ids:
		var o: Dictionary = sites[lid]
		initialisiere_lager(s, o)
		var roh: String = lager_roh(o)
		var kap: float = float(RegelnDaten.ARTEN[o["k"]]["kap"])
		var stand: float = clampf(float(o.get("stand", 0.0)), 0.0, kap)
		var anteil: float = stand / kap if kap > 0.0 else 0.0
		var zug: float = float(zugang_map.get(lid, 0.0))
		var abg: float = float(abgang_map.get(lid, 0.0))
		var reicht: float = (stand / abg) if abg > 0.1 else (99.0 if stand > 0.1 else 0.0)
		var leer_im: int = _berechne_leer_im(s, stand, zug, abg)
		var z_det: Array = ziele_det_map.get(lid, [])
		var f_out: Dictionary = (o.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25}) as Dictionary).duplicate(true)
		if not f_out.has("not"):
			f_out["not"] = 0.25
		var dir_auf_tsd: float = 0.0
		var direkt_map: Dictionary = sim.get("direkt_kw", {})
		var dir_mwh_l: float = 0.0
		for z_e: Variant in z_det:
			if z_e is Dictionary:
				dir_mwh_l += float(direkt_map.get(String((z_e as Dictionary).get("id", "")), 0.0))
		if dir_mwh_l > 0.1:
			dir_auf_tsd = dir_mwh_l * tagespreis(s, roh, int(s.get("m", 0)), hafen_kapazitaet(s) > 0.0) * _direkt_aufschlag_fuer(s) * 0.001
		erg.append({
			"id": lid,
			"name": String(o.get("n", lid)),
			"roh": roh,
			"kap": kap,
			"stand": RegelnLand.runde_stellen(stand, 1),
			"anteil": RegelnLand.runde_stellen(anteil, 3),
			"zugang": RegelnLand.runde_stellen(zug, 1),
			"abgang": RegelnLand.runde_stellen(abg, 1),
			"reicht_monate": RegelnLand.runde_stellen(reicht, 1),
			"leer_im": leer_im,
			"ziele": z_det,
			"bezug": (o.get("bezug", []) as Array).duplicate(true),
			"fuellen": f_out,
			"reichweite": REICHWEITE,
			"direkt_aufschlag_tsd": RegelnLand.runde_stellen(dir_auf_tsd, 1),
		})
	return erg


static func setze_lager(s: Dictionary, id: String, werte: Dictionary) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(id):
		return "grund.kein_lager"
	var o: Dictionary = sites[id]
	var k: String = String(o.get("k", ""))
	if not ist_lager(k):
		return "grund.kein_lager"
	initialisiere_lager(s, o)

	# 1. Optional: Rohstoff beim Kohlelager wechseln (steinkohle <-> braunkohle)
	if werte.has("roh"):
		var neu_roh: String = String(werte["roh"])
		if not lager_roh_erlaubt(k).has(neu_roh):
			return "grund.rohstoff_ungueltig"
		if neu_roh != lager_roh(o):
			o["roh"] = neu_roh
			o["stand"] = 0.0
			o["ziele"] = []
			o["ziele_manuell"] = 0
			o["bezug"] = _standard_bezug(s, neu_roh, float(o["x"]), float(o["z"]))

	var roh: String = lager_roh(o)
	var lx: float = float(o["x"])
	var lz: float = float(o["z"])

	# 2. Ziele pruefen und uebernehmen (Reihenfolge = Vorrang)
	if werte.has("ziele"):
		if not (werte["ziele"] is Array):
			return "grund.ungueltig"
		var neu_ziele: Array[String] = []
		for zid_v: Variant in werte["ziele"]:
			var zid: String = String(zid_v)
			if neu_ziele.has(zid):
				continue
			if not sites.has(zid):
				return "grund.anderer_ort"
			var kw: Dictionary = sites[zid]
			if kraftwerk_roh(kw) != roh:
				return "grund.rohstoff_passt_nicht"
			if RegelnLand.hypot(float(kw["x"]) - lx, float(kw["z"]) - lz) > REICHWEITE + 0.01:
				return "grund.zu_weit_lager"
			neu_ziele.append(zid)
		o["ziele"] = neu_ziele
		o["ziele_manuell"] = 0 if bool(werte.get("auto", false)) else 1

	# 3. Bezug pruefen und uebernehmen
	if werte.has("bezug"):
		if not (werte["bezug"] is Array):
			return "grund.ungueltig"
		var neu_bezug: Array = []
		for b_v: Variant in werte["bezug"]:
			if not (b_v is Dictionary):
				return "grund.ungueltig"
			var bd: Dictionary = b_v
			var art: String = String(bd.get("art", ""))
			var bid: String = String(bd.get("id", ""))
			var ant: float = clampf(float(bd.get("anteil", 1.0)), 0.0, 1.0)
			if art == "foerderung":
				if not sites.has(bid):
					return "grund.anderer_ort"
				var fo: Dictionary = sites[bid]
				var ft: Dictionary = RegelnDaten.ARTEN[fo["k"]]
				if String(ft["t"]) != "r" or not ft.has("foerd"):
					return "grund.ungueltig"
				if String(fo.get("roh", ft.get("roh", ""))) != roh:
					return "grund.rohstoff_passt_nicht"
				if RegelnLand.hypot(float(fo["x"]) - lx, float(fo["z"]) - lz) > REICHWEITE + 0.01:
					return "grund.zu_weit_lager"
			elif art == "vertrag":
				var gefunden: bool = false
				for v_v: Variant in s.get("liefervertraege", []):
					if v_v is Dictionary:
						var vd: Dictionary = v_v
						if String(vd.get("roh", "")) == roh and (String(vd.get("id", "")) == bid or String(vd.get("lieferant", "")) == bid):
							gefunden = true
							break
				if not gefunden:
					var l_info: Dictionary = _lieferant_eintrag(bid)
					if l_info.is_empty() or String(l_info["roh"]) != roh:
						return "grund.unbekannter_vertrag"
			elif art == "tagespreis":
				bid = ""
			else:
				return "grund.ungueltig"
			neu_bezug.append({"art": art, "id": bid, "anteil": RegelnLand.runde_stellen(ant, 2)})
		o["bezug"] = neu_bezug

	# 4. Fuellziel und Fuellmonate
	if werte.has("fuellen"):
		if not (werte["fuellen"] is Dictionary):
			return "grund.ungueltig"
		var fd: Dictionary = werte["fuellen"]
		var alt_f: Dictionary = o.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25})
		o["fuellen"] = {
			"ziel": RegelnLand.runde_stellen(clampf(float(fd.get("ziel", alt_f.get("ziel", 0.9))), 0.0, 1.0), 2),
			"ab": clampi(int(fd.get("ab", alt_f.get("ab", 4))), 1, 12),
			"bis": clampi(int(fd.get("bis", alt_f.get("bis", 10))), 1, 12),
			"not": RegelnLand.runde_stellen(clampf(float(fd.get("not", alt_f.get("not", 0.25))), 0.0, 1.0), 2),
		}

	return ""


static func lager_vorschau(s: Dictionary, k: String, x: float, z: float) -> Dictionary:
	if not ist_lager(k):
		return {"ziele": [], "km": 0.0, "reicht_monate": 0.0, "spart_monat": 0.0, "spart_jahr": 0.0}
	var t: Dictionary = RegelnDaten.ARTEN[k]
	var kap: float = float(t["kap"])
	var roh: String = auto_roh_fuer_lager(s, k, x, z)
	var sites: Dictionary = s.get("sites", {})
	var kand: Array[Dictionary] = []
	for sid: String in sites:
		var o: Dictionary = sites[sid]
		if String(o.get("st", "")) == "bau":
			continue
		if kraftwerk_roh(o) != roh:
			continue
		var dist: float = RegelnLand.hypot(float(o["x"]) - x, float(o["z"]) - z)
		if dist <= REICHWEITE + 0.01:
			kand.append({"id": sid, "km": dist, "bedarf": _kraftwerk_bedarf_schaetzung(s, o, true)})
	kand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["km"]) < float(b["km"])
	)
	var ziele_ids: Array[String] = []
	var bedarf_sum: float = 0.0
	var km_gew: float = 0.0
	for e: Dictionary in kand:
		ziele_ids.append(String(e["id"]))
		var b_e: float = float(e["bedarf"])
		bedarf_sum += b_e
		km_gew += float(e["km"]) * b_e
	var km_schnitt: float = (km_gew / bedarf_sum) if bedarf_sum > 1e-6 else 0.0
	var reicht: float = (kap / bedarf_sum) if bedarf_sum > 1e-6 else 0.0

	# Geschaetzte Jahresersparnis (Tsd. EUR/Jahr) bei Sommerfuellung + Wegfall Direktaufschlag vs. Direktkauf
	var spart_jahr: float = 0.0
	if bedarf_sum > 1e-6:
		var basis_p: float = marktpreis(s, roh)
		var sommer_p: float = basis_p * saison_preis_faktor(4, roh) # Juli
		var aufschlag_f: float = _direkt_aufschlag_fuer(s)
		var winter_dir_p: float = basis_p * (1.0 + (saison_preis_faktor(10, roh) - 1.0) * 0.55) * (1.0 + aufschlag_f)
		var weg_mwh: float = km_schnitt * transport_satz(roh)
		var winter_aus_lager: float = minf(bedarf_sum * 5.0, kap * 0.65)
		var sommer_durch_lager: float = bedarf_sum * 7.0
		var up_fak: float = RegelnR2.unterhalt_faktor(s) if RegelnR2.ist_r2(s) else 1.0
		var up_lager: float = float(t.get("up", 16.0)) * up_fak
		spart_jahr = (
			winter_aus_lager * (winter_dir_p - sommer_p - weg_mwh)
			+ sommer_durch_lager * maxf(0.0, sommer_p * aufschlag_f - weg_mwh)
		) * 0.001 - up_lager * 12.0

	return {
		"ziele": ziele_ids,
		"km": RegelnLand.runde_stellen(km_schnitt, 1),
		"reicht_monate": RegelnLand.runde_stellen(reicht, 1),
		"spart_monat": RegelnLand.runde_stellen(spart_jahr / 12.0, 1),
		"spart_jahr": RegelnLand.runde_stellen(spart_jahr, 1),
		"roh": roh,
		"reichweite": REICHWEITE,
	}


static func versorgung(s: Dictionary, kraftwerk_id: String) -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	if not sites.has(kraftwerk_id):
		return {"roh": "", "lager": [], "bedarf": 0.0, "gedeckt": 0.0, "direkt": 0.0, "reicht_monate": 0.0, "grund": "grund.anderer_ort"}
	var o: Dictionary = sites[kraftwerk_id]
	var roh: String = kraftwerk_roh(o)
	if roh.is_empty():
		return {"roh": "", "lager": [], "bedarf": 0.0, "gedeckt": 0.0, "direkt": 0.0, "reicht_monate": 0.0, "grund": ""}

	var d: Dictionary = RegelnFinanzlage.monatsmix(s) if RegelnR2.ist_r2(s) else RegelnBilanz._heute_gecached(s)
	var sim: Dictionary = _simuliere_monat(s, d, false, [])
	var lager_je_kw: Dictionary = sim["lager_je_kw"]
	var lg_ids: Array = lager_je_kw.get(kraftwerk_id, [])
	var lg_out: Array[String] = []
	var vorrat_sum: float = 0.0
	for lid_v: Variant in lg_ids:
		var lid: String = String(lid_v)
		lg_out.append(lid)
		if sites.has(lid):
			vorrat_sum += float(sites[lid].get("stand", 0.0))

	var kw_fak: float = kraftwerk_faktor(s, o)
	var verbrauch_ist: float = float((sim["verbrauch_kw"] as Dictionary).get(kraftwerk_id, 0.0))
	var bedarf_schaetz: float = _kraftwerk_bedarf_schaetzung(s, o, false)
	var bedarf: float = maxf(verbrauch_ist, bedarf_schaetz) if kw_fak < 0.99 else verbrauch_ist
	var aus_lager: float = float((sim["gedeckt_aus_lager"] as Dictionary).get(kraftwerk_id, 0.0))
	var aus_vertrag: float = float((sim.get("gedeckt_aus_vertrag", {}) as Dictionary).get(kraftwerk_id, 0.0))
	var direkt: float = float((sim["direkt_kw"] as Dictionary).get(kraftwerk_id, 0.0))
	var gedeckt: float = aus_lager + aus_vertrag + direkt
	if verbrauch_ist < 0.1 and kw_fak > 0.0:
		# Kraftwerk steht nur aus Lastgruenden still, waere aber versorgt
		bedarf = bedarf_schaetz
		if lg_out.is_empty():
			direkt = bedarf * kw_fak
			gedeckt = direkt
		else:
			gedeckt = minf(bedarf, vorrat_sum)
			direkt = 0.0

	var reicht: float = 0.0
	if bedarf > 0.1:
		if not lg_out.is_empty():
			reicht = vorrat_sum / bedarf
		elif kw_fak >= 0.95:
			reicht = HANDVORRAT_MONATE
	elif vorrat_sum > 0.1:
		reicht = 99.0

	var grund: String = ""
	if kw_fak < 0.05:
		grund = "grund.kein_brennstoff"
	elif kw_fak < 0.95:
		grund = "grund.direktkauf_begrenzt" if lg_out.is_empty() else "grund.vorrat_knapp"
	elif not lg_out.is_empty() and reicht < 1.5 and bedarf > 0.1:
		grund = "grund.vorrat_knapp"
	elif lg_out.is_empty():
		grund = "grund.kein_lager"

	return {
		"roh": roh,
		"lager": lg_out,
		"bedarf": RegelnLand.runde_stellen(bedarf, 1),
		"gedeckt": RegelnLand.runde_stellen(gedeckt, 1),
		"direkt": RegelnLand.runde_stellen(direkt, 1),
		"reicht_monate": RegelnLand.runde_stellen(reicht, 1),
		"grund": grund,
	}


static func vorrat_verlauf(s: Dictionary, roh: String, id: String = "") -> Dictionary:
	var sites: Dictionary = s.get("sites", {})
	var sm: int = int(s.get("m", 0))
	var gew_raw: Array = []
	var kap: float = 0.0
	var stand_start: float = 0.0
	var relevante_lager: Array[Dictionary] = []

	if not id.is_empty():
		if sites.has(id) and ist_lager(String(sites[id]["k"])):
			var lo: Dictionary = sites[id]
			initialisiere_lager(s, lo)
			roh = lager_roh(lo)
			kap = float(RegelnDaten.ARTEN[lo["k"]]["kap"])
			stand_start = clampf(float(lo.get("stand", 0.0)), 0.0, kap)
			gew_raw = (lo.get("stand_hist", []) as Array).duplicate()
			relevante_lager.append(lo)
	else:
		var rh: Dictionary = s.get("roh_hist", {})
		gew_raw = (rh.get(roh, []) as Array).duplicate()
		for sid: String in sites:
			var o: Dictionary = sites[sid]
			if String(o.get("st", "")) == "ok" and ist_lager(String(o["k"])) and lager_roh(o) == roh:
				initialisiere_lager(s, o)
				var kl: float = float(RegelnDaten.ARTEN[o["k"]]["kap"])
				kap += kl
				stand_start += clampf(float(o.get("stand", 0.0)), 0.0, kl)
				relevante_lager.append(o)

	# Genau 12 historische Werte (aeltester zuerst, vorn mit 0.0 auffuellen)
	var gewesen: Array[float] = []
	var pad: int = maxi(0, 12 - gew_raw.size())
	for _i: int in range(pad):
		gewesen.append(0.0)
	var start_i: int = maxi(0, gew_raw.size() - 12)
	for i: int in range(start_i, gew_raw.size()):
		gewesen.append(RegelnLand.runde_stellen(float(gew_raw[i]), 1))

	# 12 Monate voraussimulieren (Saisonbedarf, Fuellfenster, feste Foerderung & laufende Vertraege)
	var d: Dictionary = RegelnFinanzlage.monatsmix(s) if RegelnR2.ist_r2(s) else RegelnBilanz._heute_gecached(s)
	var sim: Dictionary = _simuliere_monat(s, d, false, [])
	var abg_map: Dictionary = sim["abgang_je_lager"]
	var basis_abg: float = 0.0
	var foerd_mon: float = 0.0
	for lo: Dictionary in relevante_lager:
		var lid: String = String(lo["id"])
		var abg_l: float = float(abg_map.get(lid, 0.0))
		if abg_l <= 0.1:
			# Falls Kraftwerk gerade stillsteht, typischen Bedarf der Ziele ansetzen
			for zid: String in _effektive_ziele_ids(s, lo):
				abg_l += _kraftwerk_bedarf_schaetzung(s, sites[zid], false)
		basis_abg += abg_l
		for b_v: Variant in lo.get("bezug", []):
			if b_v is Dictionary and String((b_v as Dictionary).get("art", "")) == "foerderung":
				var fid: String = String((b_v as Dictionary).get("id", ""))
				if sites.has(fid) and String(sites[fid].get("st", "")) == "ok":
					foerd_mon += foerderung_ort(s, sites[fid], false) * clampf(float((b_v as Dictionary).get("anteil", 1.0)), 0.0, 1.0)

	var voraus: Array[float] = []
	var cur: float = stand_start
	var leer_im: int = -1
	for step: int in range(12):
		var m_sim: int = sm + step
		var km_sim: int = kalender_monat(m_sim)
		# Saisonale Bedarfsmodulation (Winter hoeher, Sommer niedriger)
		var saison_last: float = 1.0 + 0.22 * cos(float(km_sim - 1) * PI / 6.0)
		var abg_m: float = basis_abg * saison_last
		var zug_m: float = foerd_mon

		# Laufende Liefervertraege in diesem Zukunftsmonat
		for v_v: Variant in s.get("liefervertraege", []):
			if v_v is Dictionary:
				var vd: Dictionary = v_v
				if String(vd.get("roh", "")) == roh and int(vd.get("rest_monate", 0)) > step:
					var ausf_v: int = lieferant_ausfall_monate(s, String(vd.get("lieferant", "")))
					if step >= ausf_v:
						var ant_v: float = (1.0 / float(relevante_lager.size())) if (not id.is_empty() and not relevante_lager.is_empty()) else 1.0
						zug_m += float(vd["menge"]) * ant_v

		# Tagespreis-Fuellung fuer jedes beteiligte Lager im Fuellfenster
		var not_boden: float = 0.0
		for lo: Dictionary in relevante_lager:
			var kl: float = float(RegelnDaten.ARTEN[lo["k"]]["kap"])
			var fl: Dictionary = lo.get("fuellen", {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25})
			not_boden += kl * clampf(float(fl.get("not", 0.25)), 0.0, 1.0)
			var hat_tp: bool = false
			for b_v: Variant in lo.get("bezug", []):
				if b_v is Dictionary and String((b_v as Dictionary).get("art", "")) == "tagespreis":
					hat_tp = true
					break
			if hat_tp and ist_im_fuellfenster(km_sim, int(fl.get("ab", 4)), int(fl.get("bis", 10))):
				var ziel_sum: float = kl * clampf(float(fl.get("ziel", 0.9)), 0.0, 1.0)
				var anteil_l: float = kl / kap if kap > 0.0 else 1.0
				var rest_f: int = _rest_monate_im_fenster(km_sim, int(fl.get("ab", 4)), int(fl.get("bis", 10)))
				var cur_l: float = cur * anteil_l + zug_m * anteil_l
				var abg_l_m: float = abg_m * anteil_l
				var aufbau_m: float = maxf(0.0, ziel_sum - cur_l) / float(maxi(1, rest_f))
				zug_m += minf(aufbau_m + abg_l_m, abg_l_m + kl * 0.50)

		var sperre_sim: float = minf(cur, not_boden)
		var abg_eff: float = minf(abg_m, maxf(0.0, cur + zug_m - sperre_sim))
		cur = clampf(cur + zug_m - abg_eff, 0.0, kap)
		voraus.append(RegelnLand.runde_stellen(cur, 1))
		if leer_im < 0 and cur <= sperre_sim + 0.1 and abg_m > 0.1 and cur <= 0.1:
			leer_im = m_sim

	return {
		"gewesen": gewesen,
		"voraus": voraus,
		"kap": kap,
		"leer_im": leer_im,
	}


static func uebersicht(s: Dictionary, d_tag: Dictionary = {}) -> Dictionary:
	var d: Dictionary = d_tag if not d_tag.is_empty() else (RegelnFinanzlage.monatsmix(s) if RegelnR2.ist_r2(s) else RegelnBilanz._heute_gecached(s))
	return berechne_monat(s, d, false)["details"]
