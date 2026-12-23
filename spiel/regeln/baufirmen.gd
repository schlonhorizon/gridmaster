# Baufirmen und Bauvertraege (Abschnitt 6).
# Vier klar getrennte Vertragsarten (im Spiel immer "Baufirma", nie "EPC"):
# - eigen:   Eigene Trupps (Standard, guenstig, nutzt nur eigene Bautrupps)
# - rundum:  Rundum-Paket (12 Monate Festpreis, puenktlich, baut ohne eigenen Trupp)
# - projekt: Projektfirma (je Bauwerk dazubuchen, etwas teurer, schneller)
# - billig:  Billiganbieter (guenstiger, 30 % Risiko fuer Verzug oder Nachforderung)
class_name RegelnBaufirmen
extends RefCounted

const ANGEBOTE: Array = [
	{
		"id": "eigen",
		"name": "Eigene Trupps",
		"preisfaktor": 1.00,
		"tempo": 1.00,
		"risiko": 0.00,
		"laufzeit": 0,
		"skill": "",
		"text": "Günstig, nutzt nur eigene Bautrupps.",
	},
	{
		"id": "rundum",
		"name": "Rundum-Paket",
		"preisfaktor": 1.32,
		"tempo": 1.00,
		"risiko": 0.00,
		"laufzeit": 12,
		"skill": "baufirmen_sk",
		"text": "12 Monate Festpreis, pünktlich, baut ohne eigenen Trupp.",
	},
	{
		"id": "projekt",
		"name": "Projektfirma",
		"preisfaktor": 1.18,
		"tempo": 1.40,
		"risiko": 0.00,
		"laufzeit": 1,
		"skill": "baufirmen_sk",
		"text": "Für das nächste Bauwerk: etwas teurer, schneller fertig.",
	},
	{
		"id": "billig",
		"name": "Billiganbieter",
		"preisfaktor": 0.84,
		"tempo": 0.90,
		"risiko": 0.30,
		"laufzeit": 6,
		"skill": "baufirmen_sk",
		"text": "Günstiger, kann sich verspäten oder nachfordern.",
	},
]


static func _suche(id: String) -> Dictionary:
	for a: Dictionary in ANGEBOTE:
		if String(a["id"]) == id:
			return a
	return ANGEBOTE[0]


static func aktiv_id(s: Dictionary) -> String:
	if not RegelnR2.ist_r2(s):
		return "eigen"
	var bf: Variant = s.get("baufirma", null)
	if bf is Dictionary:
		var bid: String = String((bf as Dictionary).get("id", "eigen"))
		if bid == "rundum" or bid == "projekt" or bid == "billig":
			return bid
	return "eigen"


static func rest_monate(s: Dictionary) -> int:
	var bf: Variant = s.get("baufirma", null)
	if bf is Dictionary:
		return int((bf as Dictionary).get("rest", 0))
	return 0


static func preisfaktor(s: Dictionary) -> float:
	if not RegelnR2.ist_r2(s):
		return 1.0
	var bid: String = aktiv_id(s)
	if bid == "eigen":
		return 1.0
	return float(_suche(bid)["preisfaktor"])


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
		erg.append({
			"id": aid,
			"name": String(a["name"]),
			"preisfaktor": float(a["preisfaktor"]),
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
	var gefunden: bool = false
	var eintrag: Dictionary = {}
	for a: Dictionary in ANGEBOTE:
		if String(a["id"]) == id:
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
	if id == "eigen":
		s["baufirma"] = {"id": "eigen", "rest": 0}
		return true
	var a: Dictionary = _suche(id)
	s["baufirma"] = {
		"id": id,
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


static func markiere_projekt(s: Dictionary, p: Dictionary) -> void:
	if not RegelnR2.ist_r2(s):
		return
	var bid: String = aktiv_id(s)
	if bid == "rundum":
		p["truppfrei"] = 1
		p["baufirma"] = "rundum"
	elif bid == "projekt":
		p["baufirma"] = "projekt"
		# Projektfirma gilt fuer ein Bauwerk und kehrt danach auf Eigene Trupps zurueck
		s["baufirma"] = {"id": "eigen", "rest": 0}
	elif bid == "billig":
		p["billig"] = 1
		p["baufirma"] = "billig"


static func pruefe_monat(s: Dictionary, ev: Array) -> void:
	if not RegelnR2.ist_r2(s):
		return
	# Risiko-Pruefung fuer laufende Billiganbieter-Projekte (max. einmal je Baustelle)
	for p: Dictionary in s["proj"]:
		if int(p.get("billig", 0)) != 0 and int(p.get("billig_geprueft", 0)) == 0:
			p["billig_geprueft"] = 1
			if RegelnLand.zufall(s) < 0.30:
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
		var bid: String = String((bf as Dictionary).get("id", "eigen"))
		if bid == "rundum" or bid == "billig":
			var r_neu: int = int((bf as Dictionary).get("rest", 0)) - 1
			if r_neu <= 0:
				s["baufirma"] = {"id": "eigen", "rest": 0}
				ev.append({"t": "bauvertrag_ende", "id": bid})
			else:
				(bf as Dictionary)["rest"] = r_neu
