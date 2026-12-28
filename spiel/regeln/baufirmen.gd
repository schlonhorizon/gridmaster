# Baufirmen mit Namen, Charakter, Spezialgebiet, Ruf und Stammkunden-Rabatt.
# Im Spiel immer "Baufirma", nie "EPC".
# Vertragsarten:
# - eigen:   Eigene Trupps (Standard, guenstig, nutzt nur eigene Bautrupps)
# - firma_1: Kempfer & Soehne Netzbau (Familienbetrieb, frueh verfuegbar, -15 % bei Leitungen, 1 Baustelle gleichzeitig)
# - rundum:  Hagenberg Kraftwerksbau (wappen: firma_2, 12 Mon. Festpreis, baut ohne eigenen Trupp, -10 % bei Grosskraftwerken)
# - projekt: Briesental Wind & Solar (wappen: firma_3, 1 Mon. schneller bei Erneuerbaren, lehnt Gas/Kohle/Oel ab)
# - billig:  Billig-Bau Zwickler (wappen: firma_4, guenstig 0,84x, 30 % Risiko auf Verzug oder Nachforderung)
class_name RegelnBaufirmen
extends RefCounted

const ANGEBOTE: Array = [
	{
		"id": "eigen",
		"name": "Eigene Trupps",
		"firma": "Eigene Trupps",
		"wappen": "",
		"spezialgebiet": "Alles",
		"staerken": ["Kein Aufpreis", "Baut jede Anlage"],
		"schwaechen": ["Nur eigene Bautrupps"],
		"basis_ruf": 75.0,
		"preisfaktor": 1.00,
		"tempo": 1.00,
		"risiko": 0.00,
		"laufzeit": 0,
		"skill": "",
		"text": "Du baust ohne Aufpreis, kannst aber nur deine eigenen Bautrupps einsetzen.",
	},
	{
		"id": "firma_1",
		"name": "Kempfer & Söhne Netzbau",
		"firma": "Kempfer & Söhne Netzbau",
		"wappen": "firma_1",
		"spezialgebiet": "Leitungen",
		"staerken": ["Pünktlich", "−15 % auf Leitungen", "Früh verfügbar"],
		"schwaechen": ["Nur eine fremde Baustelle gleichzeitig"],
		"basis_ruf": 78.0,
		"preisfaktor": 1.04,
		"tempo": 1.00,
		"risiko": 0.00,
		"laufzeit": 6,
		"skill": "",
		"text": "Der Familienbetrieb arbeitet pünktlich und baut Leitungen 15 % günstiger, übernimmt aber nur eine Baustelle gleichzeitig.",
	},
	{
		"id": "rundum",
		"name": "Hagenberg Kraftwerksbau",
		"firma": "Hagenberg Kraftwerksbau",
		"wappen": "firma_2",
		"spezialgebiet": "Großkraftwerke",
		"staerken": ["Alles aus einer Hand zum Festpreis", "Baut ohne eigenen Trupp", "−10 % bei Großkraftwerken"],
		"schwaechen": ["Teuer im Grundpreis", "12 Monate Bindung"],
		"basis_ruf": 82.0,
		"preisfaktor": 1.32,
		"tempo": 1.00,
		"risiko": 0.00,
		"laufzeit": 12,
		"skill": "baufirmen_sk",
		"text": "Baut zwölf Monate lang pünktlich ohne eigenen Trupp und gibt 10 % Rabatt auf Großkraftwerke, verlangt dafür aber einen höheren Grundpreis.",
	},
	{
		"id": "projekt",
		"name": "Briesental Wind & Solar",
		"firma": "Briesental Wind & Solar",
		"wappen": "firma_3",
		"spezialgebiet": "Wind & Sonne",
		"staerken": ["1 Monat schneller", "Erfahren bei Erneuerbaren", "Nur für ein Bauwerk"],
		"schwaechen": ["Lehnt Gas, Kohle und Öl ab", "Aufpreis je Projekt"],
		"basis_ruf": 80.0,
		"preisfaktor": 1.18,
		"tempo": 1.40,
		"risiko": 0.00,
		"laufzeit": 1,
		"skill": "baufirmen_sk",
		"text": "Der Spezialist für Wind und Sonne stellt Anlagen einen Monat schneller fertig, lehnt aber Gas-, Kohle- und Ölkraftwerke ab.",
	},
	{
		"id": "billig",
		"name": "Billig-Bau Zwickler",
		"firma": "Billig-Bau Zwickler",
		"wappen": "firma_4",
		"spezialgebiet": "Günstigbau",
		"staerken": ["−16 % Baukosten", "Baut alles"],
		"schwaechen": ["Oft verspätet", "Manchmal Nachforderungen"],
		"basis_ruf": 52.0,
		"preisfaktor": 0.84,
		"tempo": 0.90,
		"risiko": 0.30,
		"laufzeit": 6,
		"skill": "baufirmen_sk",
		"text": "Baut 16 % günstiger als eigene Trupps, liefert aber oft verspätet oder stellt nachträgliche Forderungen.",
	},
]

const FOSSIL_QUELLEN: Array[String] = ["gas", "kohle", "braun", "oel"]


static func _normalisiere_id(id: String) -> String:
	match id:
		"firma_2":
			return "rundum"
		"firma_3":
			return "projekt"
		"firma_4":
			return "billig"
		_:
			return id


static func _suche(id: String) -> Dictionary:
	var norm: String = _normalisiere_id(id)
	for a: Dictionary in ANGEBOTE:
		if String(a["id"]) == norm:
			return a
	return ANGEBOTE[0]


static func _ruf_eintrag(s: Dictionary, id: String, anlegen: bool = false) -> Dictionary:
	var norm: String = _normalisiere_id(id)
	var basis: float = float(_suche(norm).get("basis_ruf", 75.0))
	if not s.has("baufirmen_ruf"):
		if not anlegen:
			return {"ruf": basis, "auftraege": 0}
		s["baufirmen_ruf"] = {}
	var ruf_dict: Dictionary = s["baufirmen_ruf"]
	if not ruf_dict.has(norm):
		if not anlegen:
			return {"ruf": basis, "auftraege": 0}
		ruf_dict[norm] = {"ruf": basis, "auftraege": 0}
	return ruf_dict[norm]


static func ruf_von(s: Dictionary, id: String) -> float:
	return float(_ruf_eintrag(s, id, false).get("ruf", 75.0))


static func stammkunden_rabatt(s: Dictionary, id: String) -> float:
	var norm: String = _normalisiere_id(id)
	if norm == "eigen":
		return 0.0
	var e: Dictionary = _ruf_eintrag(s, norm, false)
	var auftr: int = int(e.get("auftraege", 0))
	var ruf: float = float(e.get("ruf", 75.0))
	if auftr >= 8 and ruf >= 70.0:
		return 0.10
	if auftr >= 3 and ruf >= 60.0:
		return 0.05
	return 0.0


static func aktiv_id(s: Dictionary) -> String:
	if not RegelnR2.ist_r2(s):
		return "eigen"
	var bf: Variant = s.get("baufirma", null)
	if bf is Dictionary:
		var bid: String = _normalisiere_id(String((bf as Dictionary).get("id", "eigen")))
		if bid == "firma_1" or bid == "rundum" or bid == "projekt" or bid == "billig":
			return bid
	return "eigen"


static func rest_monate(s: Dictionary) -> int:
	var bf: Variant = s.get("baufirma", null)
	if bf is Dictionary:
		return int((bf as Dictionary).get("rest", 0))
	return 0


static func preisfaktor(s: Dictionary, k: String = "", ist_leitung: bool = false) -> float:
	if not RegelnR2.ist_r2(s):
		return 1.0
	var bid: String = aktiv_id(s)
	if bid == "eigen":
		return 1.0
	var basis: float = float(_suche(bid)["preisfaktor"])
	if bid == "firma_1" and ist_leitung:
		basis = 0.85
	elif bid == "rundum" and not k.is_empty() and RegelnDaten.ARTEN.has(k):
		var t_r: Dictionary = RegelnDaten.ARTEN[k]
		if String(t_r.get("t", "")) == "g" and int(t_r.get("stufe", 1)) >= 2:
			basis *= 0.90
	elif bid == "projekt" and not k.is_empty() and RegelnDaten.ARTEN.has(k):
		var t_p: Dictionary = RegelnDaten.ARTEN[k]
		if String(t_p.get("b", "")) == "Erneuerbar":
			basis = 1.12
	var rabatt: float = stammkunden_rabatt(s, bid)
	return basis * (1.0 - rabatt)


static func darf_bauen_mit_firma(s: Dictionary, k: String) -> String:
	if not RegelnR2.ist_r2(s):
		return ""
	if aktiv_id(s) == "projekt" and RegelnDaten.ARTEN.has(k):
		var src: String = String(RegelnDaten.ARTEN[k].get("src", ""))
		if FOSSIL_QUELLEN.has(src):
			return "grund.baufirma_kein_fossil"
	return ""


static func bauzeit_anpassen(s: Dictionary, monate: int) -> int:
	if not RegelnR2.ist_r2(s):
		return monate
	if aktiv_id(s) == "projekt" and monate > 1:
		return monate - 1
	return monate


static func angebote(s: Dictionary) -> Array:
	var akt: String = aktiv_id(s)
	var rest: int = rest_monate(s)
	var frei_fremd: bool = RegelnR2.ist_r2(s) and RegelnDaten.hat_faehigkeit(s, "baufirmen_sk")
	var erg: Array = []
	for a: Dictionary in ANGEBOTE:
		var aid: String = String(a["id"])
		var sk: String = String(a["skill"])
		var frei: bool = sk.is_empty() or frei_fremd
		var e_ruf: Dictionary = _ruf_eintrag(s, aid, false)
		var rabatt: float = stammkunden_rabatt(s, aid)
		var eff_fak: float = RegelnLand.runde_stellen(float(a["preisfaktor"]) * (1.0 - rabatt), 2)
		erg.append({
			"id": aid,
			"name": String(a["name"]),
			"firma": String(a["firma"]),
			"wappen": String(a["wappen"]),
			"spezialgebiet": String(a["spezialgebiet"]),
			"staerken": (a["staerken"] as Array).duplicate(),
			"schwaechen": (a["schwaechen"] as Array).duplicate(),
			"ruf": RegelnLand.runde_stellen(float(e_ruf.get("ruf", 75.0)), 1),
			"auftraege": int(e_ruf.get("auftraege", 0)),
			"rabatt": rabatt,
			"preisfaktor": eff_fak,
			"tempo": float(a["tempo"]),
			"risiko": float(a["risiko"]),
			"laufzeit": int(a["laufzeit"]),
			"text": String(a["text"]),
			"aktiv": aid == akt,
			"rest_monate": rest if aid == akt else 0,
			"freigeschaltet": frei,
		})
	return erg


static func darf_bauvertrag(s: Dictionary, id: String) -> String:
	if not RegelnR2.ist_r2(s):
		return "grund.nur_regelwerk2"
	if bool(s.get("over", 0)):
		return "grund.spiel_beendet"
	var norm: String = _normalisiere_id(id)
	var gefunden: bool = false
	var eintrag: Dictionary = {}
	for a: Dictionary in ANGEBOTE:
		if String(a["id"]) == norm:
			gefunden = true
			eintrag = a
			break
	if not gefunden:
		return "grund.unbekannte_baufirma"
	var sk: String = String(eintrag["skill"])
	if not sk.is_empty() and not RegelnDaten.hat_faehigkeit(s, sk):
		return "grund.braucht_faehigkeit|%s" % sk
	return ""


static func schliesse_bauvertrag(s: Dictionary, id: String) -> bool:
	if not darf_bauvertrag(s, id).is_empty():
		return false
	var norm: String = _normalisiere_id(id)
	if norm == "eigen":
		s["baufirma"] = {"id": "eigen", "rest": 0}
		return true
	var a: Dictionary = _suche(norm)
	s["baufirma"] = {
		"id": norm,
		"rest": int(a["laufzeit"]),
	}
	return true


static func kuendige_bauvertrag(s: Dictionary) -> bool:
	if not RegelnR2.ist_r2(s):
		return false
	if aktiv_id(s) == "eigen":
		return false
	s["baufirma"] = {"id": "eigen", "rest": 0}
	return true


static func _aktive_baustellen_firma(s: Dictionary, bid: String) -> int:
	var n: int = 0
	for p: Dictionary in s.get("proj", []):
		if String(p.get("baufirma", "")) == bid and int(p.get("truppfrei", 0)) != 0:
			n += 1
	return n


static func markiere_projekt(s: Dictionary, p: Dictionary) -> void:
	if not RegelnR2.ist_r2(s):
		return
	var bid: String = aktiv_id(s)
	if bid == "firma_1":
		p["baufirma"] = "firma_1"
		# Familienbetrieb schafft genau eine fremde Baustelle gleichzeitig.
		if _aktive_baustellen_firma(s, "firma_1") == 0:
			p["truppfrei"] = 1
	elif bid == "rundum":
		p["truppfrei"] = 1
		p["baufirma"] = "rundum"
	elif bid == "projekt":
		p["baufirma"] = "projekt"
		# Spezialist gilt fuer ein Bauwerk und kehrt danach auf Eigene Trupps zurueck
		s["baufirma"] = {"id": "eigen", "rest": 0}
	elif bid == "billig":
		p["billig"] = 1
		p["baufirma"] = "billig"


static func baustelle_fertig(s: Dictionary, p: Dictionary) -> void:
	if not RegelnR2.ist_r2(s):
		return
	var bid: String = _normalisiere_id(String(p.get("baufirma", "")))
	if bid.is_empty() or bid == "eigen":
		return
	var e: Dictionary = _ruf_eintrag(s, bid, true)
	e["auftraege"] = int(e.get("auftraege", 0)) + 1
	if int(p.get("verzug", 0)) == 0:
		e["ruf"] = minf(100.0, float(e.get("ruf", 75.0)) + 3.0)


static func pruefe_monat(s: Dictionary, ev: Array) -> void:
	if not RegelnR2.ist_r2(s):
		return
	# Risiko-Pruefung fuer laufende Billiganbieter-Projekte (max. einmal je Baustelle)
	for p: Dictionary in s["proj"]:
		if int(p.get("billig", 0)) != 0 and int(p.get("billig_geprueft", 0)) == 0:
			p["billig_geprueft"] = 1
			if RegelnLand.zufall(s) < 0.30:
				p["verzug"] = 1
				var e_b: Dictionary = _ruf_eintrag(s, "billig", true)
				e_b["ruf"] = maxf(10.0, float(e_b.get("ruf", 52.0)) - 8.0)
				if RegelnLand.zufall(s) < 0.55:
					p["left"] = int(p["left"]) + 1
					p["of"] = int(p["of"]) + 1
					ev.append({"t": "bau_verzug", "id": p["id"]})
				else:
					var nachf: float = float(RegelnLand.js_round(float(p.get("c", 0.0)) * 0.15 / 5.0) * 5)
					if nachf > 0.0:
						s["cash"] = float(s["cash"]) - nachf
						ev.append({"t": "bau_nachforderung", "id": p["id"], "c": nachf})

	# Laufzeit befristeter Bauvertraege herunterzaehlen
	var bf: Variant = s.get("baufirma", null)
	if bf is Dictionary:
		var bid: String = _normalisiere_id(String((bf as Dictionary).get("id", "eigen")))
		if bid == "firma_1" or bid == "rundum" or bid == "billig":
			var r_neu: int = int((bf as Dictionary).get("rest", 0)) - 1
			if r_neu <= 0:
				s["baufirma"] = {"id": "eigen", "rest": 0}
				ev.append({"t": "bauvertrag_ende", "id": bid})
			else:
				(bf as Dictionary)["rest"] = r_neu
