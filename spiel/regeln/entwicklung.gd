# Regelwerk 2: Verzweigter Entwicklungsbaum (44 Faehigkeiten) und R2-Meilensteine.
class_name RegelnEntwicklung
extends RefCounted

const BAUM: Array = [
	# --- Bau (7) ---
	{"id": "crew2", "n": "Zweiter Bautrupp", "d": "Zwei Baustellen gleichzeitig.", "abt": "Bau", "zweig": "Bau", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bautrupp", "x": 1.0, "y": 0.0},
	{"id": "fertig", "n": "Fertigteile", "d": "Bauten ab 2 Monaten sind einen Monat schneller.", "abt": "Bau", "zweig": "Bau", "c": 1, "kosten": 1, "eltern": ["crew2"], "bedingung": {}, "symbol": "fertig", "x": 0.0, "y": 1.0},
	{"id": "bauplanung", "n": "Bauplanung", "d": "Alle Baukosten sinken dauerhaft um 10 %.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["crew2"], "bedingung": {}, "symbol": "klemmbrett", "x": 2.0, "y": 1.0},
	{"id": "crew3", "n": "Dritter Bautrupp", "d": "Drei Baustellen gleichzeitig.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["fertig"], "bedingung": {}, "symbol": "bautrupp", "x": 0.0, "y": 2.0},
	{"id": "umbau", "n": "Schnellausbau", "d": "Ausbau und Modernisieren 1 Monat schneller und 15 % günstiger.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["bauplanung"], "bedingung": {}, "symbol": "baustelle", "x": 2.0, "y": 2.0},
	{"id": "crew4", "n": "Vierter Bautrupp", "d": "Vier Baustellen gleichzeitig.", "abt": "Bau", "zweig": "Bau", "c": 3, "kosten": 3, "eltern": ["crew3"], "bedingung": {}, "symbol": "bautrupp", "x": 0.0, "y": 3.0},
	{"id": "wartung", "n": "Vorbeugende Wartung", "d": "Alle Kraftwerke altern 30 % langsamer.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["umbau"], "bedingung": {"art": "alter_ort"}, "symbol": "fertig", "x": 2.0, "y": 3.0},

	# --- Netz (8) ---
	{"id": "trafo", "n": "Starke Trafos", "d": "Umspannwerke schaffen die Hälfte mehr.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": [], "bedingung": {}, "symbol": "uw", "x": 0.5, "y": 0.0},
	{"id": "sturm", "n": "Sturmfeste Masten", "d": "Stürme reißen nur noch halb so viele Leitungen um.", "abt": "Netz", "zweig": "Netz", "c": 1, "kosten": 1, "eltern": [], "bedingung": {"art": "sturm_erlebt"}, "symbol": "sturm", "x": 3.0, "y": 0.0},
	{"id": "hv", "n": "380 kV", "d": "Höchstspannung und Großumspannwerke.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["trafo"], "bedingung": {}, "symbol": "uw3", "x": 0.0, "y": 1.0},
	{"id": "verlust", "n": "Verlustarme Seile", "d": "Leitungsverluste sinken um 30 %.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["trafo"], "bedingung": {}, "symbol": "leitung", "x": 1.2, "y": 1.0},
	{"id": "verstaerkung", "n": "Hochlast-Verstärkung", "d": "Verstärkte Leitungen tragen 15 % mehr Leistung.", "abt": "Netz", "zweig": "Netz", "c": 1, "kosten": 1, "eltern": ["sturm"], "bedingung": {}, "symbol": "leitung", "x": 2.4, "y": 1.0},
	{"id": "auto", "n": "Störungsdienst", "d": "Umgestürzte Leitungen werden sofort ohne Bautrupp repariert.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["sturm"], "bedingung": {}, "symbol": "sturm", "x": 3.6, "y": 1.0},
	{"id": "leittechnik", "n": "Digitale Leittechnik", "d": "110- und 380-kV-Leitungen tragen 15 % mehr Leistung.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["hv", "verlust"], "bedingung": {}, "symbol": "netzplan", "x": 0.6, "y": 2.0},
	{"id": "smartgrid", "n": "Laststeuerung", "d": "Abendspitzen der Kunden sinken um 6 %.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["leittechnik"], "bedingung": {}, "symbol": "netzplan", "x": 0.6, "y": 3.0},

	# --- Erzeugung: Erneuerbar (14) ---
	{"id": "rotor1", "n": "Rotoren I", "d": "Deine Windparks liefern 15 % mehr Strom.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 0.0},
	{"id": "solar_m", "n": "Mittlere Solarparks", "d": "Schaltet 14-MW-Solarparks und Ausbau frei.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "solar", "x": 2.0, "y": 0.0},
	{"id": "bat", "n": "Batteriespeicher", "d": "Kleine Speicher (6 MW / 24 MWh) für den Abend.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bat", "x": 4.0, "y": 0.0},
	{"id": "wind_m", "n": "Mittlere Windparks", "d": "Schaltet 16-MW-Windparks und Ausbau frei.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": ["rotor1"], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 1.0},
	{"id": "solar_g", "n": "Große Solarparks", "d": "30-MW-Solarparks und +12 % Ertrag durch Bifazialmodule.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["solar_m"], "bedingung": {}, "symbol": "solar", "x": 2.0, "y": 1.0},
	{"id": "wasser_m", "n": "Mittlere Wasserkraft", "d": "Schaltet 24-MW-Wasserkraftwerke frei.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["solar_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "wasser", "x": 3.0, "y": 1.0},
	{"id": "bat_m", "n": "Mittlere Speicher", "d": "110-kV-Speicher mit 16 MW / 64 MWh.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bat"], "bedingung": {}, "symbol": "bat", "x": 4.0, "y": 1.0},
	{"id": "rotor2", "n": "Rotoren II", "d": "Weitere +15 % Windleistung auf allen eigenen Parks.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["wind_m"], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 2.0},
	{"id": "off", "n": "Wind auf See", "d": "40-MW-Windparks im Meer bauen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["wind_m"], "bedingung": {}, "symbol": "off", "x": 1.0, "y": 2.0},
	{"id": "wasser_g", "n": "Große Wasserkraft", "d": "48-MW-Speicherkraftwerke am Bergfluss.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["wasser_m"], "bedingung": {}, "symbol": "wasser", "x": 3.0, "y": 2.0},
	{"id": "bat_g", "n": "Großspeicher", "d": "40 MW / 160 MWh und 94 % Ladewirkungsgrad für alle Speicher.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bat_m"], "bedingung": {}, "symbol": "bat", "x": 4.0, "y": 2.0},
	{"id": "wind_g", "n": "Große Windparks", "d": "36-MW-Windparks für 110 kV.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["rotor2"], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 3.0},
	{"id": "rotor3", "n": "Rotoren III", "d": "Nochmals +15 % Windleistung durch Hochleistungstürme.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wind_g"], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 4.0},
	{"id": "off_g", "n": "Große Seewindparks", "d": "90-MW-Offshore-Cluster für 110 oder 380 kV.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["off", "wind_g"], "bedingung": {}, "symbol": "off", "x": 1.0, "y": 4.0},

	# --- Erzeugung: Klassisch (8) ---
	{"id": "gasturbine1", "n": "Gasturbinen I", "d": "Gaskraftwerke liefern 12 % mehr Leistung bei gleichem Brennstoff.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "gas", "x": 1.0, "y": 0.0},
	{"id": "gas_m", "n": "Mittlere Gaskraftwerke", "d": "28-MW-Gaskraftwerke für 110 kV und Ausbau.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 1, "kosten": 1, "eltern": ["gasturbine1"], "bedingung": {}, "symbol": "gas", "x": 1.0, "y": 1.0},
	{"id": "gasturbine2", "n": "GuD-Turbinen", "d": "18 % weniger Gasverbrauch und CO₂ bei allen Gaskraftwerken.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gas_m"], "bedingung": {}, "symbol": "gas", "x": 0.0, "y": 2.0},
	{"id": "kohle_g", "n": "Großkraftwerke Kohle", "d": "Schaltet große Stein- (70 MW) und Braunkohleblöcke (80 MW) frei.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gas_m"], "bedingung": {}, "symbol": "kohle", "x": 1.2, "y": 2.0},
	{"id": "atom", "n": "Kernkraft", "d": "90-MW-Kernkraftwerke bauen.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gas_m"], "bedingung": {}, "symbol": "atom", "x": 2.5, "y": 2.0},
	{"id": "gas_g", "n": "Große Gaskraftwerke", "d": "60-MW-GuD-Anlagen für 110 oder 380 kV.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gasturbine2"], "bedingung": {}, "symbol": "gas", "x": 0.0, "y": 3.0},
	{"id": "abscheidung", "n": "CO₂-Abscheidung", "d": "Senkt CO₂-Kosten aller fossilen Kraftwerke um 40 %.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gasturbine2", "kohle_g"], "bedingung": {"art": "co2_hoch", "v": 45}, "symbol": "braun", "x": 1.2, "y": 3.0},
	{"id": "atom_g", "n": "Doppelreaktor", "d": "180-MW-Kernkraftwerke für 380 kV.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["atom"], "bedingung": {}, "symbol": "atom", "x": 2.5, "y": 3.0},

	# --- Handel (7) ---
	{"id": "boerse", "n": "Börsenzugang", "d": "14 €/MWh besserer Preis bei Import und Export.", "abt": "Handel", "zweig": "Handel", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "geld", "x": 0.5, "y": 0.0},
	{"id": "bank", "n": "Gute Bonität", "d": "Doppelter Bankkredit, bis zu 4 Kredite, niedrigere Zinsen.", "abt": "Handel", "zweig": "Handel", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "firma", "x": 2.5, "y": 0.0},
	{"id": "vertrag", "n": "Brennstoffverträge", "d": "Gas- oder Kohlepreis ein Jahr festschreiben.", "abt": "Handel", "zweig": "Handel", "c": 1, "kosten": 1, "eltern": ["boerse"], "bedingung": {}, "symbol": "klemmbrett", "x": 0.0, "y": 1.0},
	{"id": "investoren", "n": "Private Investoren", "d": "Schaltet fremde Wind- und Solarparks als Anfragen frei.", "abt": "Handel", "zweig": "Handel", "c": 1, "kosten": 1, "eltern": ["boerse"], "bedingung": {}, "symbol": "anfrage", "x": 1.2, "y": 1.0},
	{"id": "anleihe_sk", "n": "Anleihen", "d": "Große, endfällige Unternehmensanleihen ausgeben.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["bank"], "bedingung": {"art": "mw", "v": 20}, "symbol": "geld", "x": 2.0, "y": 1.0},
	{"id": "foerderung_sk", "n": "Förderprogramme", "d": "15 % Baurabatt auf Erneuerbare und günstige Förderkredite.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["bank"], "bedingung": {}, "symbol": "geld", "x": 3.2, "y": 1.0},
	{"id": "ruf", "n": "Guter Ruf", "d": "Doppelte Anschlussprämien bei neuen Kunden.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["investoren"], "bedingung": {}, "symbol": "fertig", "x": 1.2, "y": 2.0},
]

const MEILENSTEINE_R2: Array = [
	{"id": "licht", "n": "Licht an", "d": "Altdorf versorgen"},
	{"id": "drei", "n": "Drei Kunden", "d": "3 Kunden am Netz"},
	{"id": "uw", "n": "Hochspannung", "d": "2 Umspannwerke mit 110 kV verbinden"},
	{"id": "f3", "n": "Expansion", "d": "3 Felder besitzen"},
	{"id": "mw10", "n": "10 Megawatt", "d": "10 MW Spitze versorgen"},
	{"id": "ruhe", "n": "Verlässlich", "d": "6 Monate ohne Ausfall"},
	{"id": "anf", "n": "Gute Nachbarn", "d": "2 Anfragen erfüllen"},
	{"id": "sturm", "n": "Sturmerprobt", "d": "Einen Sturm ohne Ausfall überstehen"},
	{"id": "mw25", "n": "25 Megawatt", "d": "25 MW Spitze versorgen"},
	{"id": "ausbau1", "n": "Wachstum vor Ort", "d": "Ein Kraftwerk am Standort ausbauen"},
	{"id": "mod1", "n": "Generalüberholt", "d": "Ein gealtertes Kraftwerk modernisieren"},
	{"id": "bat1", "n": "Strom auf Vorrat", "d": "Einen Batteriespeicher ans Netz bringen"},
	{"id": "mw40", "n": "40 Megawatt", "d": "40 MW Spitze versorgen"},
	{"id": "gruen50", "n": "Halb grün", "d": "Einen Monat mit 50 % Erneuerbaren, ab 10 MW"},
	{"id": "gruen", "n": "Grüner Monat", "d": "Einen Monat mit 70 % Erneuerbaren, ab 10 MW"},
	{"id": "f7", "n": "Regionalversorger", "d": "7 Felder besitzen"},
	{"id": "mw60", "n": "60 Megawatt", "d": "60 MW Spitze versorgen"},
	{"id": "anf5", "n": "Gefragter Partner", "d": "5 Anfragen erfüllen"},
	{"id": "jahr", "n": "Ein Jahr Licht", "d": "12 Monate ohne Ausfall"},
	{"id": "off1", "n": "Auf hoher See", "d": "Einen Windpark auf See betreiben"},
	{"id": "hv_leitung", "n": "Höchstspannung", "d": "Eine 380-kV-Leitung in Betrieb nehmen"},
	{"id": "mw90", "n": "90 Megawatt", "d": "90 MW Spitze versorgen"},
	{"id": "f12", "n": "Landesnetz", "d": "12 Felder besitzen"},
	{"id": "mw120", "n": "120 Megawatt", "d": "120 MW Spitze versorgen"},
	{"id": "ruhe24", "n": "Fels in der Brandung", "d": "24 Monate ohne Ausfall"},
	{"id": "mw180", "n": "180 Megawatt", "d": "180 MW Spitze versorgen"},
	{"id": "alle", "n": "Ganzes Land", "d": "Alle Felder besitzen"},
]


static func knoten(k: String) -> Dictionary:
	for x: Dictionary in BAUM:
		if String(x["id"]) == k:
			return x
	return {}


static func gruppiert() -> Dictionary:
	var erg: Dictionary = {"Bau": [], "Netz": [], "Erzeugung": [], "Handel": []}
	for x: Dictionary in BAUM:
		var abt: String = String(x["abt"])
		(erg[abt] as Array).append(x)
	return erg


static func bedingung_erfuellt(s: Dictionary, bed: Dictionary) -> bool:
	if bed.is_empty():
		return true
	var art: String = String(bed.get("art", ""))
	match art:
		"sturm_erlebt":
			return int(s["st"].get("stuerme", 0)) >= 1
		"alter_ort":
			var sites: Dictionary = s["sites"]
			for id: String in sites:
				var o: Dictionary = sites[id]
				var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
				if String(t["t"]) == "g" and not bool(t.get("priv", 0)):
					if float(RegelnR2.zustand(s, o)["wert"]) < 0.75:
						return true
			return false
		"co2_hoch":
			return RegelnR2.co2_preis(s) >= float(bed.get("v", 45.0))
		"mw":
			return float(s["st"]["mw"]) >= float(bed.get("v", 20.0))
		"feld_typ":
			var felder: Dictionary = RegelnLand.karte()["felder"]
			var gesucht: String = String(bed.get("v", ""))
			for fid: String in s["own"]:
				if String(felder[fid]["t"]) == gesucht:
					return true
			return false
		_:
			return true


static func darf_lernen_r2(s: Dictionary, k: String) -> String:
	var x: Dictionary = knoten(k)
	if x.is_empty():
		return "grund.unbekannte_faehigkeit"
	if RegelnDaten.hat_faehigkeit(s, k):
		return "grund.schon_gelernt"
	for elter_id: String in x["eltern"]:
		if not RegelnDaten.hat_faehigkeit(s, elter_id):
			var elter: Dictionary = knoten(elter_id)
			return "grund.erst_faehigkeit|%s" % String(elter.get("n", elter_id))
	var bed: Dictionary = x["bedingung"]
	if not bedingung_erfuellt(s, bed):
		var art: String = String(bed.get("art", ""))
		if bed.has("v"):
			return "grund.bedingung_skill|%s|%s" % [art, str(bed["v"])]
		return "grund.bedingung_skill|%s" % art
	var kosten: int = int(x["c"])
	if int(s["pt"]) < kosten:
		return "grund.punkte_noetig|%d" % kosten
	return ""


static func lerne_r2(s: Dictionary, k: String) -> bool:
	if not darf_lernen_r2(s, k).is_empty():
		return false
	var x: Dictionary = knoten(k)
	s["pt"] = int(s["pt"]) - int(x["c"])
	(s["sk"] as Dictionary)[k] = 1
	return true


static func ziel_erfuellt_r2(s: Dictionary, id: String, feld_anzahl: int) -> bool:
	var st: Dictionary = s["st"]
	match id:
		"ausbau1":
			return int(st.get("ausgebaut", 0)) >= 1
		"mod1":
			return int(st.get("modernisiert", 0)) >= 1
		"bat1":
			for o: Dictionary in RegelnDaten.alle_orte(s, "g"):
				if String(RegelnDaten.ARTEN[o["k"]].get("src", "")) == "bat" and not RegelnDaten.leitungen_von(s, String(o["id"])).is_empty():
					return true
			return false
		"mw40":
			return float(st["mw"]) >= 40.0
		"gruen50":
			return float(st["gruen"]) >= 0.5 and float(st["mw"]) >= 10.0
		"anf5":
			return int(st["anf"]) >= 5
		"off1":
			for o: Dictionary in RegelnDaten.alle_orte(s, "g"):
				if String(RegelnDaten.ARTEN[o["k"]].get("modell", "")) == "off" and not RegelnDaten.leitungen_von(s, String(o["id"])).is_empty():
					return true
			return false
		"hv_leitung":
			for l: Dictionary in s["lines"]:
				if int(l["v"]) == 2 and String(l["st"]) == "ok":
					return true
			return false
		"mw90":
			return float(st["mw"]) >= 90.0
		"ruhe24":
			return int(st["ruhe"]) >= 24
		"mw180":
			return float(st["mw"]) >= 180.0
		_:
			return RegelnDaten.ziel_erfuellt(s, id, feld_anzahl)
