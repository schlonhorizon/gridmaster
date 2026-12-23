# Prueflauf fuer die Spielregeln.
# Aufruf: godot --headless --path spiel -s res://tests/pruefe.gd
extends SceneTree

var _fehler: int = 0
var _ok: int = 0


func _initialize() -> void:
	Regeln.lade_karte("buchtal")
	_pruefe_geruest()
	_pruefe_land()
	_pruefe_bauen()
	print("Ergebnis: %d OK, %d Fehler" % [_ok, _fehler])
	quit(1 if _fehler > 0 else 0)


func _bericht(name: String, erfolg: bool, detail: String = "") -> void:
	if erfolg:
		_ok += 1
		print("OK      %s%s" % [name, (" (" + detail + ")") if not detail.is_empty() else ""])
	else:
		_fehler += 1
		print("FEHLER  %s%s" % [name, (": " + detail) if not detail.is_empty() else ""])


func _lade_json(pfad: String) -> Variant:
	var text: String = FileAccess.get_file_as_string(pfad)
	assert(not text.is_empty(), "Datei nicht lesbar: " + pfad)
	return JSON.parse_string(text)


func _pruefe_geruest() -> void:
	var k: Dictionary = Regeln.karte()
	var hat_felder: bool = k.has("felder") and (k["felder"] as Dictionary).size() == 5
	_bericht("Geruest: Karte buchtal geladen", hat_felder, "%d Felder" % (k.get("felder", {}) as Dictionary).size())

	var arten: Dictionary = Regeln.arten()
	var alle_haben_t: bool = arten.size() == 28
	for schluessel: String in arten:
		if not (arten[schluessel] as Dictionary).has("t"):
			alle_haben_t = false
	_bericht("Geruest: Stammdaten arten", alle_haben_t, "%d Arten" % arten.size())

	var sp: Array = Regeln.spannungen()
	_bericht("Geruest: Stammdaten spannungen", sp.size() == 3, "%d Ebenen" % sp.size())

	var fi: Dictionary = Regeln.firma()
	var sk_anz: int = 0
	for abt: String in fi:
		sk_anz += (fi[abt] as Array).size()
	_bericht("Geruest: Stammdaten firma", fi.size() == 4 and sk_anz == 16, "%d Abteilungen, %d Faehigkeiten" % [fi.size(), sk_anz])

	var ms: Array = Regeln.meilensteine()
	_bericht("Geruest: Stammdaten meilensteine", ms.size() == 16, "%d Meilensteine" % ms.size())

	var funktionen: Array[String] = [
		"lade_karte", "karte", "neues_spiel", "monat_weiter", "heute", "ausblick",
		"kritisch", "ergebnis", "hoehe", "feld_bei", "fluss_abstand", "gelaende",
		"wind", "sonne", "einrasten", "darf_bauen", "baue", "plane_leitung",
		"baue_leitung", "repariere", "nimm_zurueck", "reisse_ab", "darf_feld",
		"kaufe_feld", "antworte", "darf_lernen", "lerne", "kredit", "vertrag",
		"sturm", "arten", "spannungen", "firma", "meilensteine", "bautrupps",
		"spitze", "kosten_je_mwh", "bilanz", "vorschau"
	]
	var vorhanden: Dictionary = {}
	var skript: Script = load("res://regeln/regeln.gd")
	for m: Dictionary in skript.get_script_method_list():
		vorhanden[String(m["name"])] = true
	var fehlend: Array[String] = []
	for fn: String in funktionen:
		if not vorhanden.has(fn):
			fehlend.append(fn)
	_bericht("Geruest: Alle Vertragsfunktionen vorhanden", fehlend.is_empty(), ", ".join(fehlend))


func _pruefe_land() -> void:
	# Zufallsgenerator pruefen (32-Bit mit Vorzeichen, gegen Verlauf 77 Monat 0 -> 10 Aufrufe, Monat 1 -> 16 Aufrufe)
	var z_stand: Dictionary = {"rs": 77}
	var z_werte: Array[float] = []
	for i: int in range(10):
		z_werte.append(RegelnLand.zufall(z_stand))
	var rs_10: int = int(z_stand["rs"])
	for i: int in range(6):
		z_werte.append(RegelnLand.zufall(z_stand))
	var rs_16: int = int(z_stand["rs"])
	var werte_ok: bool = (
		absf(z_werte[0] - 0.425601355731) < 1e-9
		and absf(z_werte[1] - 0.042219757801) < 1e-9
		and absf(z_werte[4] - 0.115762632340) < 1e-9
		and absf(z_werte[9] - 0.180746881524) < 1e-9
	)
	var z_ok: bool = rs_10 == 1135789023 and rs_16 == -759717987 and werte_ok
	for v: float in z_werte:
		if v < 0.0 or v >= 1.0:
			z_ok = false
	_bericht("Land: 32-Bit-Zufall rs und Werte exakt", z_ok, "rs10=%d, rs16=%d, r0=%.9f" % [rs_10, rs_16, z_werte[0]])

	var proben: Array = _lade_json("res://tests/pruefdaten/land.json")
	var tol: float = 0.0001
	var max_hoehe: float = 0.0
	var max_fluss: float = 0.0
	var max_wind: float = 0.0
	var max_sonne: float = 0.0
	var max_raster: float = 0.0
	var feld_fehler: int = 0
	var erster_fehler: String = ""

	for p: Dictionary in proben:
		var x: float = float(p["x"])
		var z: float = float(p["z"])

		var f_ist: Variant = Regeln.feld_bei(x, z)
		var f_soll: Variant = p["feld"]
		if f_ist != f_soll:
			feld_fehler += 1
			if erster_fehler.is_empty():
				erster_fehler = "feld(%.2f,%.2f): ist=%s soll=%s" % [x, z, str(f_ist), str(f_soll)]

		var dh: float = absf(Regeln.hoehe(x, z) - float(p["hoehe"]))
		if dh > max_hoehe:
			max_hoehe = dh
		var df: float = absf(Regeln.fluss_abstand(x, z) - float(p["fluss"]))
		if df > max_fluss:
			max_fluss = df
		var dw: float = absf(Regeln.wind(x, z) - float(p["wind"]))
		if dw > max_wind:
			max_wind = dw
		var ds: float = absf(Regeln.sonne(x, z) - float(p["sonne"]))
		if ds > max_sonne:
			max_sonne = ds
		var r_ist: Array = Regeln.einrasten(x, z)
		var r_soll: Array = p["raster"]
		var dr: float = maxf(absf(float(r_ist[0]) - float(r_soll[0])), absf(float(r_ist[1]) - float(r_soll[1])))
		if dr > max_raster:
			max_raster = dr

	_bericht("Land: feld_bei (%d Proben)" % proben.size(), feld_fehler == 0, erster_fehler if feld_fehler > 0 else "0 Abweichungen")
	_bericht("Land: hoehe", max_hoehe <= tol, "max=%.7f" % max_hoehe)
	_bericht("Land: fluss_abstand", max_fluss <= tol, "max=%.7f" % max_fluss)
	_bericht("Land: wind", max_wind <= tol, "max=%.7f" % max_wind)
	_bericht("Land: sonne", max_sonne <= tol, "max=%.7f" % max_sonne)
	_bericht("Land: einrasten", max_raster <= tol, "max=%.7f" % max_raster)


func _satz_zu_schluessel(satz: String) -> String:
	if satz.is_empty():
		return ""
	match satz:
		"Das Feld gehört dir noch nicht":
			return "grund.feld_fremd"
		"Nur im Meer":
			return "grund.nur_meer"
		"Nur direkt am Fluss":
			return "grund.nur_fluss"
		"Nur am Fluss in den Bergen oder im Kessel":
			return "grund.nur_fluss_berg"
		"Nicht im Wasser":
			return "grund.nicht_wasser"
		"Zu nah am Fluss":
			return "grund.zu_nah_fluss"
		"Nur im Kohlerevier":
			return "grund.nur_kohle"
		"Braucht Fluss oder Küste in der Nähe":
			return "grund.braucht_wasser"
		"Zieh auf einen anderen Ort":
			return "grund.anderer_ort"
		"Unterschiedliche Spannung: Dazwischen gehört ein Umspannwerk":
			return "grund.spannung_ungleich"
		"Dafür brauchst du „380 kV“ aus dem Firmenplan":
			return "grund.braucht_hv"
		"Mehr als zwei Leitungen passen hier nicht":
			return "grund.max_leitungen"
		"Spiel beendet":
			return "grund.spiel_beendet"
		"Reparatur läuft":
			return "grund.reparatur_laeuft"
		"Gehört dir":
			return "grund.feld_eigen"
		"Grenzt noch nicht an dein Gebiet":
			return "grund.kein_nachbar"
		"Bedingung noch nicht erfüllt":
			return "grund.bedingung_offen"
		"Schon da":
			return "grund.schon_gelernt"
	if satz.begins_with("Zu nah an "):
		return "grund.zu_nah|" + satz.substr(10)
	if satz.begins_with("Reserviert für "):
		return "grund.reserviert|" + satz.substr(15)
	if satz.begins_with("Dir fehlen ") and satz.ends_with(" Tsd. €"):
		return "grund.kein_geld|" + satz.substr(11, satz.length() - 18)
	if satz.begins_with("Zu weit: "):
		var rest: String = satz.substr(9)
		var teile1: PackedStringArray = rest.split(" reicht ")
		var teile2: PackedStringArray = teile1[1].split(" km, das sind ")
		return "grund.zu_weit|%s|%s|%s" % [teile1[0], teile2[0], teile2[1]]
	return "UNBEKANNT:" + satz


func _pruefe_bauen() -> void:
	var faelle: Array[String] = [
		"77_m3", "77_m14", "77_m30", "77_m50",
		"231_m3", "231_m14", "231_m30", "231_m50",
	]
	var bau_gesamt: int = 0
	var bau_fehler: int = 0
	var bau_erst: String = ""
	var leit_gesamt: int = 0
	var leit_fehler: int = 0
	var leit_erst: String = ""

	for fall: String in faelle:
		var s: Dictionary = _lade_json("res://tests/pruefdaten/stand_%s.json" % fall)
		var r: Dictionary = _lade_json("res://tests/pruefdaten/rechnung_%s.json" % fall)

		for bp: Dictionary in r["bauplaetze"]:
			bau_gesamt += 1
			var ist: String = Regeln.darf_bauen(s, String(bp["k"]), float(bp["x"]), float(bp["z"]))
			var soll: String = _satz_zu_schluessel(String(bp["grund"]))
			if ist != soll:
				bau_fehler += 1
				if bau_erst.is_empty():
					bau_erst = "%s (%s %.2f,%.2f): ist='%s' soll='%s' (orig='%s')" % [fall, bp["k"], float(bp["x"]), float(bp["z"]), ist, soll, bp["grund"]]

		for lp: Dictionary in r["leitungsplaene"]:
			leit_gesamt += 1
			var p_ist: Dictionary = Regeln.plane_leitung(s, String(lp["a"]), String(lp["b"]))
			var p_soll: Dictionary = lp["plan"]
			var e_ist: String = String(p_ist.get("e", ""))
			var e_soll: String = _satz_zu_schluessel(String(p_soll.get("e", "")))
			var stimmt: bool = e_ist == e_soll
			if stimmt and p_soll.has("v"):
				if int(p_ist.get("v", -1)) != int(p_soll["v"]):
					stimmt = false
				elif absf(float(p_ist.get("d", -1.0)) - float(p_soll["d"])) > 0.001:
					stimmt = false
				elif absf(float(p_ist.get("c", -1.0)) - float(p_soll["c"])) > 0.001:
					stimmt = false
				elif int(p_ist.get("mon", -1)) != int(p_soll["mon"]):
					stimmt = false
				elif int(p_ist.get("n", -1)) != int(p_soll["n"]):
					stimmt = false
			if not stimmt:
				leit_fehler += 1
				if leit_erst.is_empty():
					leit_erst = "%s (%s->%s): ist=%s soll=%s (e_soll='%s')" % [fall, lp["a"], lp["b"], str(p_ist), str(p_soll), e_soll]

	_bericht("Bauen: darf_bauen (%d Proben)" % bau_gesamt, bau_fehler == 0, bau_erst if bau_fehler > 0 else "0 Abweichungen")
	_bericht("Bauen: plane_leitung (%d Proben)" % leit_gesamt, leit_fehler == 0, leit_erst if leit_fehler > 0 else "0 Abweichungen")
