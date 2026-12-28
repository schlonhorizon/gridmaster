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
	_pruefe_netz_und_tag()
	_pruefe_verlauf()
	_pruefe_bilanz_und_vorschau()
	_pruefe_tempo()
	_pruefe_r2_groessen()
	_pruefe_r2_zeit_und_alterung()
	_pruefe_r2_entwicklung()
	_pruefe_r2_finanzierung()
	_pruefe_r2_verlauf_und_sturm()
	_pruefe_r2_ideen()
	_pruefe_r3_fehler_und_anzeige()
	_pruefe_r3_rohstoffe_und_bauwerke()
	_pruefe_r3_umwelt_und_szenarien()
	_pruefe_r3_baufirmen()
	_pruefe_r4_geld_ruhig()
	_pruefe_r4_auftraege()
	_pruefe_r4_oekostrom()
	_pruefe_r4_abzweig_umwandeln_abriss()
	_pruefe_r4_ruhiger_anfang()
	_pruefe_r4_projektkredit()
	_pruefe_r4_baufirmen()
	_pruefe_r4_kleinigkeiten()
	_pruefe_r5_import_und_abregelung()
	_pruefe_r5_stromdaten_und_ertrag()
	_pruefe_r5_notfall()
	_pruefe_r5_einfuehrung()
	_pruefe_r5_weniger_auf_einmal()
	_pruefe_r5_ereignis_und_p90()
	_pruefe_r5_notfall_feinschliff()
	_pruefe_r6_abschnitt1()
	_pruefe_r6_abschnitt2()
	_pruefe_r6_abschnitt3()
	_pruefe_r6_abschnitt4()
	_pruefe_r6_abschnitt5()
	_pruefe_r6_abschnitt6()
	_pruefe_r7_abschnitt1()
	_pruefe_r7_abschnitt2()
	_pruefe_r7_abschnitt3()
	_pruefe_r7_abschnitt4()
	_pruefe_r9_abschnitt4()
	_pruefe_r9_abschnitt5()
	_pruefe_r9_abschnitt6()
	_pruefe_r9_abschnitt7()
	_pruefe_r9_abschnitt2()
	_pruefe_r9_abschnitt10()
	_pruefe_r9_abschnitt11_12()
	_pruefe_menue_technik()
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
	var alle_haben_t: bool = arten.size() >= 28
	var r1_anz: int = 0
	for schluessel: String in arten:
		var a: Dictionary = arten[schluessel]
		if not a.has("t"):
			alle_haben_t = false
		if int(a.get("rw", 1)) == 1:
			r1_anz += 1
	_bericht("Geruest: Stammdaten arten", alle_haben_t and r1_anz == 28, "%d Arten (%d R1)" % [arten.size(), r1_anz])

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


func _pruefe_netz_und_tag() -> void:
	var faelle: Array[String] = [
		"77_m3", "77_m14", "77_m30", "77_m50",
		"231_m3", "231_m14", "231_m30", "231_m50",
	]
	var tol: float = 0.001
	var stunden_felder: Array[String] = [
		"load", "srv", "exp", "chg", "lost", "loss", "soc",
		"solar", "wind", "wasser", "atom", "braun", "kohle", "bat", "gas", "imp",
	]
	var skalar_felder: Array[String] = [
		"rev", "fuels", "impc", "ppa", "expr", "comp", "lossc", "E", "U", "green",
	]

	for fall: String in faelle:
		var s: Dictionary = _lade_json("res://tests/pruefdaten/stand_%s.json" % fall)
		var r: Dictionary = _lade_json("res://tests/pruefdaten/rechnung_%s.json" % fall)

		# 1. heute
		var d_ist: Dictionary = Regeln.heute(s)
		var d_soll: Dictionary = r["heute"]
		var max_abw: float = 0.0
		var erst_abw: String = ""

		for fk: String in skalar_felder:
			var abw: float = absf(float(d_ist[fk]) - float(d_soll[fk]))
			if abw > max_abw:
				max_abw = abw
			if abw > tol and erst_abw.is_empty():
				erst_abw = "skalar %s: ist=%.6f soll=%.6f" % [fk, float(d_ist[fk]), float(d_soll[fk])]

		for fk: String in stunden_felder:
			var arr_ist: Array = d_ist[fk]
			var arr_soll: Array = d_soll[fk]
			for h: int in range(24):
				var abw: float = absf(float(arr_ist[h]) - float(arr_soll[h]))
				if abw > max_abw:
					max_abw = abw
				if abw > tol and erst_abw.is_empty():
					erst_abw = "stunde %s[%d]: ist=%.6f soll=%.6f" % [fk, h, float(arr_ist[h]), float(arr_soll[h])]

		var cust_soll: Dictionary = d_soll["cust"]
		var cust_ist: Dictionary = d_ist["cust"]
		for cid: String in cust_soll:
			if not cust_ist.has(cid):
				if erst_abw.is_empty():
					erst_abw = "kunde fehlt: " + cid
				max_abw = maxf(max_abw, 999.0)
				continue
			for sub: String in ["l", "s"]:
				var a1: Array = cust_ist[cid][sub]
				var a2: Array = cust_soll[cid][sub]
				for h: int in range(24):
					var abw: float = absf(float(a1[h]) - float(a2[h]))
					if abw > max_abw:
						max_abw = abw
					if abw > tol and erst_abw.is_empty():
						erst_abw = "cust %s.%s[%d]: ist=%.6f soll=%.6f" % [cid, sub, h, float(a1[h]), float(a2[h])]

		_bericht("Netz heute %s" % fall, max_abw <= tol, erst_abw if max_abw > tol else "max=%.6f" % max_abw)

		# 2. ausblick
		var a_ist: Dictionary = Regeln.ausblick(s)
		var a_soll: Dictionary = r["ausblick"]
		var a_abw: float = maxf(
			absf(float(a_ist["safe"]) - float(a_soll["safe"])),
			absf(float(a_ist["sure"]) - float(a_soll["sure"]))
		)
		var a_erst: String = ""
		if int(a_ist["peak"]["m"]) != int(a_soll["peak"]["m"]) or int(a_ist["peak"]["h"]) != int(a_soll["peak"]["h"]):
			a_abw = 999.0
			a_erst = "peak m/h: ist=%s soll=%s" % [str(a_ist["peak"]), str(a_soll["peak"])]
		else:
			a_abw = maxf(a_abw, absf(float(a_ist["peak"]["load"]) - float(a_soll["peak"]["load"])))
		for mi: int in range(12):
			var m1: Dictionary = a_ist["mon"][mi]
			var m2: Dictionary = a_soll["mon"][mi]
			if int(m1["m"]) != int(m2["m"]) or int(m1["ph"]) != int(m2["ph"]):
				a_abw = 999.0
				if a_erst.is_empty():
					a_erst = "mon[%d] m/ph" % mi
			for k_m: String in ["pk", "sure", "exp"]:
				var abw_m: float = absf(float(m1[k_m]) - float(m2[k_m]))
				if abw_m > a_abw:
					a_abw = abw_m
				if abw_m > tol and a_erst.is_empty():
					a_erst = "mon[%d].%s: ist=%.6f soll=%.6f" % [mi, k_m, float(m1[k_m]), float(m2[k_m])]
		_bericht("Netz ausblick %s" % fall, a_abw <= tol, a_erst if a_abw > tol else "max=%.6f" % a_abw)

		# 3. kritisch
		var k_ist: Dictionary = Regeln.kritisch(s)
		var k_soll: Dictionary = r["kritisch"]
		var k_ok: bool = k_ist.size() == k_soll.size()
		var k_erst: String = ""
		if not k_ok:
			k_erst = "anzahl ist=%d soll=%d" % [k_ist.size(), k_soll.size()]
		for lid_str: String in k_soll:
			var lid: int = int(lid_str)
			if not k_ist.has(lid):
				k_ok = false
				if k_erst.is_empty():
					k_erst = "leitung %d fehlt" % lid
				continue
			var l_ist: Array = (k_ist[lid] as Array).duplicate()
			var l_soll: Array = (k_soll[lid_str] as Array).duplicate()
			l_ist.sort()
			l_soll.sort()
			if l_ist != l_soll:
				k_ok = false
				if k_erst.is_empty():
					k_erst = "leitung %d: ist=%s soll=%s" % [lid, str(l_ist), str(l_soll)]
		_bericht("Netz kritisch %s" % fall, k_ok, k_erst if not k_ok else "%d Leitungen" % k_ist.size())


func _finde_leitung(s: Dictionary, lid: int) -> Dictionary:
	for l: Dictionary in s["lines"]:
		if int(l["id"]) == lid:
			return l
	return {}


func _fuehre_aktion_aus(s: Dictionary, akt: Dictionary) -> void:
	var fn: String = String(akt["f"])
	var a: Array = akt["a"]
	match fn:
		"place":
			Regeln.baue(s, String(a[0]), float(a[1]), float(a[2]))
		"buildLine":
			var wunsch: int = int(a[2]) if (a.size() >= 3 and a[2] != null) else -1
			Regeln.baue_leitung(s, String(a[0]), String(a[1]), wunsch)
		"fix":
			var arg0: Dictionary = a[0]
			var l: Dictionary = _finde_leitung(s, int(arg0["leitung"]))
			Regeln.repariere(s, l)
		"cancel":
			Regeln.nimm_zurueck(s, a[0])
		"scrap":
			var arg0: Dictionary = a[0]
			if arg0.has("leitung"):
				Regeln.reisse_ab(s, _finde_leitung(s, int(arg0["leitung"])))
			else:
				Regeln.reisse_ab(s, arg0)
		"loan":
			Regeln.kredit(s)
		"deal":
			Regeln.vertrag(s, String(a[0]))
		"buyField":
			Regeln.kaufe_feld(s, String(a[0]))
		"answer":
			var platz: int = int(a[1]) if (a.size() >= 2 and a[1] != null) else -1
			Regeln.antworte(s, String(a[0]), platz)
		"learn":
			Regeln.lerne(s, String(a[0]))
		_:
			assert(false, "Unbekannte Aktion im Verlauf: " + fn)


func _pruefe_verlauf() -> void:
	var tol: float = 0.001
	for seed_nr: int in [77, 231]:
		var daten: Dictionary = _lade_json("res://tests/pruefdaten/verlauf_%d.json" % seed_nr)
		Regeln.lade_karte(String(daten["karte"]))
		var s: Dictionary = Regeln.neues_spiel(int(daten["seed"]))
		var monate: Array = daten["monate"]
		var fehler_detail: String = ""
		var max_cash_abw: float = 0.0
		var max_tag_abw: float = 0.0

		for mi: int in range(monate.size()):
			var schritt: Dictionary = monate[mi]
			for akt: Dictionary in schritt["akt"]:
				_fuehre_aktion_aus(s, akt)
			var d_tag: Dictionary = Regeln.heute(s)
			var ev: Array = Regeln.monat_weiter(s)
			var danach: Dictionary = schritt["danach"]
			var tag_soll: Dictionary = schritt["tag"]

			# Tageswerte vergleichen
			for tk: String in ["E", "U", "rev", "fuels", "impc", "expr", "comp", "lossc"]:
				var abw: float = absf(float(d_tag[tk]) - float(tag_soll[tk]))
				if abw > max_tag_abw:
					max_tag_abw = abw
				if abw > tol and fehler_detail.is_empty():
					fehler_detail = "Monat %d tag.%s: ist=%.6f soll=%.6f" % [mi, tk, float(d_tag[tk]), float(tag_soll[tk])]

			# Zustand nach Monatswechsel vergleichen
			var cash_abw: float = absf(float(s["cash"]) - float(danach["cash"]))
			if cash_abw > max_cash_abw:
				max_cash_abw = cash_abw
			if int(s["m"]) != int(danach["m"]) and fehler_detail.is_empty():
				fehler_detail = "Monat %d m: ist=%d soll=%d" % [mi, int(s["m"]), int(danach["m"])]
			elif int(s["rs"]) != int(danach["rs"]) and fehler_detail.is_empty():
				fehler_detail = "Monat %d rs: ist=%d soll=%d" % [mi, int(s["rs"]), int(danach["rs"])]
			elif cash_abw > tol and fehler_detail.is_empty():
				fehler_detail = "Monat %d cash: ist=%.6f soll=%.6f" % [mi, float(s["cash"]), float(danach["cash"])]
			elif int(s["st"]["orte"]) != int(danach["orte"]) and fehler_detail.is_empty():
				fehler_detail = "Monat %d orte: ist=%d soll=%d" % [mi, int(s["st"]["orte"]), int(danach["orte"])]
			elif absf(float(s["st"]["mw"]) - float(danach["mw"])) > tol and fehler_detail.is_empty():
				fehler_detail = "Monat %d mw: ist=%.6f soll=%.6f" % [mi, float(s["st"]["mw"]), float(danach["mw"])]
			elif int(s["st"]["ruhe"]) != int(danach["ruhe"]) and fehler_detail.is_empty():
				fehler_detail = "Monat %d ruhe: ist=%d soll=%d" % [mi, int(s["st"]["ruhe"]), int(danach["ruhe"])]
			elif int(s["pt"]) != int(danach["pt"]) and fehler_detail.is_empty():
				fehler_detail = "Monat %d pt: ist=%d soll=%d" % [mi, int(s["pt"]), int(danach["pt"])]
			elif (s["lines"] as Array).size() != int(danach["leitungen"]) and fehler_detail.is_empty():
				fehler_detail = "Monat %d leitungen: ist=%d soll=%d" % [mi, (s["lines"] as Array).size(), int(danach["leitungen"])]

			var anf_ist: Array = []
			for q: Dictionary in s["ask"]:
				anf_ist.append(String(q["id"]))
			if anf_ist != danach["anfragen"] and fehler_detail.is_empty():
				fehler_detail = "Monat %d anfragen: ist=%s soll=%s" % [mi, str(anf_ist), str(danach["anfragen"])]

			var ziele_ist: Array = s["ms"].keys()
			if ziele_ist != danach["ziele"] and fehler_detail.is_empty():
				fehler_detail = "Monat %d ziele: ist=%s soll=%s" % [mi, str(ziele_ist), str(danach["ziele"])]

			var ev_ist: Array = []
			for e: Dictionary in ev:
				ev_ist.append(String(e["t"]))
			if ev_ist != danach["ereignisse"] and fehler_detail.is_empty():
				fehler_detail = "Monat %d ereignisse: ist=%s soll=%s" % [mi, str(ev_ist), str(danach["ereignisse"])]

			# Hinweis: pruefdaten.js speicherte px als Referenz (Endwert in Monat 59)
			if mi == monate.size() - 1 and fehler_detail.is_empty():
				var px_soll: Dictionary = danach["px"]
				if int(s["px"]["gas"]) != int(px_soll["gas"]) or int(s["px"]["kohle"]) != int(px_soll["kohle"]):
					fehler_detail = "Monat %d px: ist=%s soll=%s" % [mi, str(s["px"]), str(px_soll)]

			if not fehler_detail.is_empty():
				break

		_bericht(
			"Verlauf %d (%d Monate)" % [seed_nr, monate.size()],
			fehler_detail.is_empty(),
			fehler_detail if not fehler_detail.is_empty() else "max_cash=%.6f, max_tag=%.6f" % [max_cash_abw, max_tag_abw]
		)


func _pruefe_bilanz_und_vorschau() -> void:
	Regeln.lade_karte("buchtal")
	var s50: Dictionary = _lade_json("res://tests/pruefdaten/stand_77_m50.json")
	var r50: Dictionary = _lade_json("res://tests/pruefdaten/rechnung_77_m50.json")
	var b: Dictionary = Regeln.bilanz(s50, 12.0)

	# 1. Konsistenz mit ausblick und Grundbeziehungen
	var a_soll: Dictionary = r50["ausblick"]
	var ok_konsistenz: bool = (
		absf(float(b["kommt_an"]) - float(a_soll["safe"])) < 0.001
		and absf(float(b["bedarf_max"]) - float(a_soll["peak"]["load"])) < 0.001
		and int(b["monat"]) == int(a_soll["peak"]["m"])
		and int(b["stunde"]) == int(a_soll["peak"]["h"])
		and float(b["sicher"]) <= float(b["mittel"]) + 1e-9
		and float(b["mittel"]) <= float(b["hoechstens"]) + 1e-9
		and float(b["bedarf_mittel"]) <= float(b["bedarf_max"]) + 1e-9
		and float(b["bedarf_jetzt"]) > 0.0
	)
	_bericht(
		"Bilanz: Konsistenz mit ausblick (stand_77_m50)",
		ok_konsistenz,
		"sicher=%.1f mittel=%.1f max=%.1f bedarf_max=%.1f kommt_an=%.1f bremst=%s" % [
			float(b["sicher"]), float(b["mittel"]), float(b["hoechstens"]),
			float(b["bedarf_max"]), float(b["kommt_an"]), str(b["netz_bremst"]),
		]
	)

	# 2. netz_bremst pruefen: wenn sicher >= bedarf_max aber Leitung ausfaellt
	var s_eng: Dictionary = s50.duplicate(true)
	s_eng["sites"]["test_gas"] = {"id": "test_gas", "k": "gas", "f": "alt", "n": "Testgas", "x": 0.0, "z": 0.0, "st": "ok", "m": 0, "mw": 20.0}
	s_eng["lines"].append({"id": 9999, "a": "test_gas", "b": "akw", "v": 0, "d": 5.0, "st": "ok", "n": 0})
	for l: Dictionary in s_eng["lines"]:
		if String(l["a"]) == "kessel" or String(l["b"]) == "kessel":
			l["st"] = "aus"
	var b_eng: Dictionary = Regeln.bilanz(s_eng, 19.0)
	var eng_ok: bool = (
		float(b_eng["sicher"]) >= float(b_eng["bedarf_max"])
		and float(b_eng["kommt_an"]) < float(b_eng["bedarf_max"]) - 1.0
		and bool(b_eng["netz_bremst"]) == true
	)
	_bericht("Bilanz: netz_bremst bei Leitungsausfall", eng_ok, "sicher=%.1f bedarf_max=%.1f kommt_an=%.1f bremst=%s" % [float(b_eng["sicher"]), float(b_eng["bedarf_max"]), float(b_eng["kommt_an"]), str(b_eng["netz_bremst"])])

	# 3. vorschau: bauen (Gas +12 sicher, Wind +mittel/+hoechstens), s unveraendert
	var vorher_json: String = JSON.stringify(s50)
	var v_gas: Dictionary = Regeln.vorschau(s50, {"art": "bauen", "k": "gas", "x": 0.0, "z": 0.0}, 12.0)
	var v_wind: Dictionary = Regeln.vorschau(s50, {"art": "bauen", "k": "wind", "x": 30.0, "z": -50.0}, 12.0)
	var v_bauen_ok: bool = (
		not v_gas.has("kommt_an")
		and absf((float(v_gas["sicher"]) - float(b["sicher"])) - 12.0) < 0.001
		and absf((float(v_gas["mittel"]) - float(b["mittel"])) - 12.0) < 0.001
		and absf((float(v_gas["hoechstens"]) - float(b["hoechstens"])) - 12.0) < 0.001
		and absf(float(v_wind["sicher"]) - float(b["sicher"])) < 0.001
		and float(v_wind["mittel"]) > float(b["mittel"])
		and float(v_wind["hoechstens"]) > float(v_wind["mittel"])
		and JSON.stringify(s50) == vorher_json
	)
	_bericht("Vorschau: bauen (gas & wind, unveraendert)", v_bauen_ok)

	# 4. vorschau: wartender Kunde (ort) und Anfrage (anfrage)
	var s_neu: Dictionary = Regeln.neues_spiel(77)
	var b0: Dictionary = Regeln.bilanz(s_neu, 19.0, false)
	var v_ort: Dictionary = Regeln.vorschau(s_neu, {"art": "ort", "id": "alt"}, 19.0)
	var erwart_alt_max: float = 2.0 * 1.35
	var v_ort_ok: bool = (
		absf(float(b0["bedarf_max"])) < 1e-6
		and absf(float(v_ort["bedarf_max"]) - erwart_alt_max) < 0.001
		and float(v_ort["bedarf_jetzt"]) > 0.0
		and not v_ort.has("kommt_an")
	)
	_bericht("Vorschau: wartender Kunde (ort)", v_ort_ok, "bedarf_max=%.2f" % float(v_ort["bedarf_max"]))

	s_neu["ask"].append({
		"id": "q99",
		"k": "fabrik",
		"n": "Testfabrik",
		"mw": 4.0,
		"until": 10,
		"spots": [{"x": 0.0, "z": 0.0, "f": "alt", "d": 10, "q": 0.0}],
	})
	var v_anf: Dictionary = Regeln.vorschau(s_neu, {"art": "anfrage", "id": "q99", "platz": 0}, 12.0)
	var v_anf_ok: bool = absf(float(v_anf["bedarf_max"]) - 4.0) < 0.001 and not v_anf.has("kommt_an")
	_bericht("Vorschau: Anfrage (anfrage)", v_anf_ok, "bedarf_max=%.2f" % float(v_anf["bedarf_max"]))

	# 5. Rechenzeit: bilanz (ohne kommt_an) und vorschau muessen unter 2 ms liegen
	var t0: int = Time.get_ticks_usec()
	for _i: int in range(50):
		Regeln.bilanz(s50, 12.0, false)
	var ms_bilanz: float = float(Time.get_ticks_usec() - t0) / 50000.0
	var t1: int = Time.get_ticks_usec()
	for _i: int in range(50):
		Regeln.vorschau(s50, {"art": "bauen", "k": "wind", "x": 30.0, "z": -50.0}, 12.0)
	var ms_vorschau: float = float(Time.get_ticks_usec() - t1) / 50000.0
	_bericht(
		"Bilanz & Vorschau Tempo (< 2 ms)",
		ms_bilanz < 2.0 and ms_vorschau < 2.0,
		"bilanz=%.3f ms, vorschau=%.3f ms" % [ms_bilanz, ms_vorschau]
	)


func _pruefe_tempo() -> void:
	Regeln.lade_karte("buchtal")
	var s50: Dictionary = _lade_json("res://tests/pruefdaten/stand_77_m50.json")
	# Aufwaermen
	Regeln.heute(s50)
	var zeiten: Array[float] = []
	for _i: int in range(5):
		var t0: int = Time.get_ticks_usec()
		Regeln.heute(s50)
		zeiten.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	zeiten.sort()
	var ms_heute: float = zeiten[2]
	var t1: int = Time.get_ticks_usec()
	Regeln.ausblick(s50)
	var ms_ausblick: float = float(Time.get_ticks_usec() - t1) / 1000.0
	var t2: int = Time.get_ticks_usec()
	Regeln.kritisch(s50)
	var ms_kritisch: float = float(Time.get_ticks_usec() - t2) / 1000.0
	_bericht(
		"Tempo: heute stand_77_m50 (< 60 ms)",
		ms_heute < 60.0,
		"heute=%.2f ms (Median), ausblick=%.2f ms, kritisch=%.2f ms" % [ms_heute, ms_ausblick, ms_kritisch]
	)


func _pruefe_r2_groessen() -> void:
	Regeln.lade_karte("buchtal")
	var s1: Dictionary = Regeln.neues_spiel(77, 1)
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	_bericht("R2 Groessen: regelwerk-Flag gesetzt", int(s1["regelwerk"]) == 1 and int(s2["regelwerk"]) == 2 and String(s2["schwierigkeit"]) == "normal")

	# R1 blockt R2-Groessen
	var grund_r1: String = Regeln.darf_bauen(s1, "wind_m", -17.6, -15.24)
	_bericht("R2 Groessen: R1 blockt wind_m", grund_r1 == "grund.nur_regelwerk2", grund_r1)

	# Groessen-Ketten vorhanden
	var gw: Array[String] = Regeln.groessen_fuer("wind")
	var gg: Array[String] = Regeln.groessen_fuer("gas")
	var gb: Array[String] = Regeln.groessen_fuer("bat")
	_bericht("R2 Groessen: Reihen vollstaendig", gw == ["wind", "wind_m", "wind_g"] and gg == ["gas", "gas_m", "gas_g"] and gb == ["bat", "bat_m", "bat_g"])

	# Bauen + Ausbauen am selben Platz (inkl. fehlender Leistung waehrend Umbau)
	s2["cash"] = 30000.0
	var o: Dictionary = Regeln.baue(s2, "wind", -17.6, -15.24)
	var gebaut: bool = not o.is_empty() and String(o["k"]) == "wind" and int(o["stufe"]) == 1
	# Bau fertigstellen (2 Monate)
	Regeln.monat_weiter(s2)
	Regeln.monat_weiter(s2)
	var ohne_skill: String = Regeln.darf_ausbauen(s2, o)
	s2["sk"]["wind_m"] = 1
	var kosten_ausbau: float = Regeln.ausbaukosten(s2, o)
	var erlaubt_m: String = Regeln.darf_ausbauen(s2, o)
	var ok_ausbau: bool = Regeln.baue_aus(s2, o)
	var waehrend_umbau: bool = String(o["st"]) == "umbau"
	# Waehrend Umbau keine Erzeugung (ausgeschlossen aus alle_orte)
	var hat_erzeuger_aktiv: bool = false
	for g_o: Dictionary in RegelnDaten.alle_orte(s2, "g"):
		if String(g_o["id"]) == String(o["id"]):
			hat_erzeuger_aktiv = true
	for _i: int in range(3):
		Regeln.monat_weiter(s2)
	var nach_umbau: bool = String(o["k"]) == "wind_m" and String(o["st"]) == "ok" and int(o["stufe"]) == 2
	_bericht(
		"R2 Groessen: Ausbau wind -> wind_m",
		gebaut and ohne_skill == "grund.braucht_faehigkeit|wind_m" and erlaubt_m.is_empty() and ok_ausbau and waehrend_umbau and not hat_erzeuger_aktiv and nach_umbau and kosten_ausbau > 0.0,
		"kosten=%.0f, stufe=%d" % [kosten_ausbau, int(o.get("stufe", 0))]
	)

	# Spannungspruefung beim Ausbau auf wind_g (braucht 110 kV, hat aber 20 kV-Leitung)
	s2["sk"]["wind_g"] = 1
	Regeln.baue_leitung(s2, String(o["id"]), "akw", 0)
	var g_spannung: String = Regeln.darf_ausbauen(s2, o)
	_bericht("R2 Groessen: Spannungskonflikt bei Ausbau erkannt", g_spannung == "grund.spannung_passt_nicht", g_spannung)


func _pruefe_r2_zeit_und_alterung() -> void:
	Regeln.lade_karte("buchtal")
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var c0: float = Regeln.baukosten_fuer(s2, "gas")
	var co2_0: float = Regeln.co2_preis(s2)
	var mc_gas_0: float = Regeln.kosten_je_mwh(s2, {"k": "gas"})
	s2["m"] = 60 # Jahr 5
	var c5: float = Regeln.baukosten_fuer(s2, "gas")
	var co2_5: float = Regeln.co2_preis(s2)
	var mc_gas_5: float = Regeln.kosten_je_mwh(s2, {"k": "gas"})
	var p_fak_0: float = RegelnR2.kundenpreis_faktor(Regeln.neues_spiel(77, 2, "normal"))
	var p_fak_5: float = RegelnR2.kundenpreis_faktor(s2)
	var bau_fak_5: float = RegelnR2.baukosten_faktor(s2)
	_bericht(
		"R2 Zeit: Baukosten und CO2 steigen schneller als Preise",
		c5 > c0 * 1.15 and co2_5 > co2_0 + 40.0 and mc_gas_5 > mc_gas_0 + 15.0 and bau_fak_5 > (p_fak_5 / p_fak_0),
		"gas_c=%.0f->%.0f co2=%.0f->%.0f" % [c0, c5, co2_0, co2_5]
	)

	# Alterung: akw startet alt (96 Mon.) -> Leistung sinkt, Unterhalt steigt, Modernisieren moeglich
	var akw: Dictionary = s2["sites"]["akw"]
	var z_alt: Dictionary = Regeln.zustand(s2, akw)
	var ok_alt: bool = float(z_alt["wert"]) < 0.65 and float(z_alt["leistung_fak"]) < 1.0 and float(z_alt["unterhalt_fak"]) > 1.0
	_bericht("R2 Alterung: Altes Kraftwerk verliert Leistung & kostet mehr", ok_alt, "wert=%.2f leist=%.2f up=%.2f" % [float(z_alt["wert"]), float(z_alt["leistung_fak"]), float(z_alt["unterhalt_fak"])])

	# Modernisieren: guenstiger als Neubau, aber max_wert dauerhaft auf 0.92 gedeckelt
	s2["cash"] = 10000.0
	var darf_m: String = Regeln.darf_modernisieren(s2, akw)
	var mod_ok: bool = Regeln.modernisiere(s2, akw)
	var im_umbau: bool = String(akw["st"]) == "umbau"
	Regeln.monat_weiter(s2)
	var z_neu: Dictionary = Regeln.zustand(s2, akw)
	var mod_fertig: bool = String(akw["st"]) == "ok" and int(z_neu["mod"]) == 1 and absf(float(z_neu["max_wert"]) - 0.92) < 0.001 and float(z_neu["wert"]) > 0.90
	var zu_frueh: String = Regeln.darf_modernisieren(s2, akw)
	_bericht("R2 Alterung: Modernisieren stellt Zustand her (Deckel 0.92)", darf_m.is_empty() and mod_ok and im_umbau and mod_fertig and zu_frueh == "grund.noch_neu", "max=%.2f" % float(z_neu["max_wert"]))


func _pruefe_r2_entwicklung() -> void:
	Regeln.lade_karte("buchtal")
	var baum: Array = Regeln.entwicklung()
	var ids: Dictionary = {}
	var struktur_ok: bool = baum.size() >= 45 and baum.size() <= 70
	var zweige: Dictionary = {}
	for k: Dictionary in baum:
		ids[String(k["id"])] = k
		zweige[String(k["zweig"])] = true
		for pflicht: String in ["id", "n", "d", "abt", "zweig", "kosten", "eltern", "bedingung", "symbol", "x", "y"]:
			if not k.has(pflicht):
				struktur_ok = false
	for k: Dictionary in baum:
		for e_id: String in k["eltern"]:
			if not ids.has(e_id):
				struktur_ok = false
	var hat_pfade: bool = zweige.has("Erneuerbar") and zweige.has("Klassisch") and zweige.has("Bau") and zweige.has("Netz") and zweige.has("Handel")
	_bericht("R2 Entwicklung: Baumstruktur & 45-70 Knoten", struktur_ok and hat_pfade, "%d Faehigkeiten, Zweige=%s" % [baum.size(), str(zweige.keys())])

	# Sichtbare Bedingung: sturm erst auf Ebene 2 (nach trafo) & nach 2 Stuermen mit Schaeden, kostet 2 Punkte
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2["pt"] = 10
	var vor_trafo: String = Regeln.darf_lernen(s2, "sturm")
	s2["sk"]["trafo"] = 1
	var vor_sturm: String = Regeln.darf_lernen(s2, "sturm")
	s2["st"]["sturm_schaden"] = 1
	var nach_einem: String = Regeln.darf_lernen(s2, "sturm")
	s2["st"]["sturm_schaden"] = 2
	var nach_zwei: String = Regeln.darf_lernen(s2, "sturm")
	var gelernt: bool = Regeln.lerne(s2, "sturm")
	_bericht("R2 Entwicklung: Sturmfeste Masten erst nach trafo & 2 Sturmschaeden", vor_trafo.begins_with("grund.erst_faehigkeit|") and vor_sturm == "grund.bedingung_skill|sturm_schaden|2" and nach_einem == "grund.bedingung_skill|sturm_schaden|2" and nach_zwei.is_empty() and gelernt, vor_sturm)

	# Verzweigung: Elternpflicht + mehrere Eltern + Erfahrungsbedingung (off_g braucht off, wind_g & 60 Wind-Monate)
	var braucht_eltern: String = Regeln.darf_lernen(s2, "off_g")
	s2["sk"]["off"] = 1
	var braucht_zweiten: String = Regeln.darf_lernen(s2, "off_g")
	s2["sk"]["wind_g"] = 1
	var braucht_erfahrung: String = Regeln.darf_lernen(s2, "off_g")
	s2["st"]["wind_monate"] = 60
	var frei_off_g: String = Regeln.darf_lernen(s2, "off_g")
	_bericht("R2 Entwicklung: Mehrfach-Eltern & Erfahrung (off_g)", braucht_eltern.begins_with("grund.erst_faehigkeit|") and braucht_zweiten.begins_with("grund.erst_faehigkeit|") and braucht_erfahrung == "grund.bedingung_skill|wind_monate|60" and frei_off_g.is_empty())

	# Private Investoren schaltet pw/ps frei
	var s_inv: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_inv["st"]["mw"] = 15.0
	var priv_ohne: int = 0
	for _i: int in range(40):
		s_inv["ask"] = []
		var q: Dictionary = RegelnBauen.anfrage_erzeugen(s_inv)
		if not q.is_empty() and (String(q["k"]) == "pw" or String(q["k"]) == "ps"):
			priv_ohne += 1
	s_inv["sk"]["investoren"] = 1
	var priv_mit: int = 0
	for _i: int in range(40):
		s_inv["ask"] = []
		var q: Dictionary = RegelnBauen.anfrage_erzeugen(s_inv)
		if not q.is_empty() and (String(q["k"]) == "pw" or String(q["k"]) == "ps"):
			priv_mit += 1
	_bericht("R2 Entwicklung: Private Investoren schaltet pw/ps frei", priv_ohne == 0 and priv_mit > 0, "ohne=%d mit=%d" % [priv_ohne, priv_mit])

	# Mehrstufige Rotoren I-III und Gasturbine I/II wirken spuerbar
	var s_eff: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var wx_test: Dictionary = {"wind": [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5], "sun": 0.8, "cold": 1.0}
	var w_ort: Dictionary = {"k": "wind", "q": 1.0, "alter": 0.0, "mod": 0}
	var w0: float = RegelnDaten.leistung(s_eff, w_ort, 12, 0, wx_test)
	s_eff["sk"]["rotor1"] = 1
	var w1: float = RegelnDaten.leistung(s_eff, w_ort, 12, 0, wx_test)
	s_eff["sk"]["rotor2"] = 1
	var w2: float = RegelnDaten.leistung(s_eff, w_ort, 12, 0, wx_test)
	s_eff["sk"]["rotor3"] = 1
	var w3: float = RegelnDaten.leistung(s_eff, w_ort, 12, 0, wx_test)
	var g_ort: Dictionary = {"k": "gas", "alter": 0.0, "mod": 0}
	var g0: float = RegelnDaten.leistung(s_eff, g_ort, 12, 0, wx_test)
	var gmc0: float = Regeln.kosten_je_mwh(s_eff, g_ort)
	s_eff["sk"]["gasturbine1"] = 1
	s_eff["sk"]["gasturbine2"] = 1
	var g1: float = RegelnDaten.leistung(s_eff, g_ort, 12, 0, wx_test)
	var gmc1: float = Regeln.kosten_je_mwh(s_eff, g_ort)
	_bericht(
		"R2 Entwicklung: Rotoren I-III und Gasturbinen wirken",
		w1 > w0 * 1.14 and w2 > w1 * 1.14 and w3 > w2 * 1.14 and g1 > g0 * 1.11 and gmc1 < gmc0 * 0.85,
		"wind=%.2f->%.2f gas=%.1f->%.1f mc=%.1f->%.1f" % [w0, w3, g0, g1, gmc0, gmc1]
	)


func _pruefe_r2_finanzierung() -> void:
	Regeln.lade_karte("buchtal")
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var bon0: Dictionary = Regeln.bonitaet(s2)
	var ang_bank: Dictionary = Regeln.kredit_angebot(s2, "bank")
	var ok_bank: bool = Regeln.kredit_aufnehmen(s2, "bank")
	_bericht("R2 Finanz: Bankkredit & Bonitaet", ok_bank and String(bon0["note"]) in ["A", "B", "C", "D", "E"] and float(ang_bank["zins"]) > 0.05, "note=%s zins=%.1f%%" % [bon0["note"], float(ang_bank["zins"]) * 100.0])

	# Projektkredit fuer ein Kraftwerk + Haftung bei Abriss (fertiges Kraftwerk)
	s2["cash"] = 10000.0
	var kw: Dictionary = Regeln.baue(s2, "gas", -17.6, -15.24)
	kw["st"] = "ok"
	s2["proj"] = []
	var ang_proj: Dictionary = Regeln.kredit_angebot(s2, "projekt", String(kw["id"]))
	var ok_proj: bool = Regeln.kredit_aufnehmen(s2, "projekt", String(kw["id"]))
	var doppelt: String = Regeln.darf_kredit(s2, "projekt", String(kw["id"]))
	var kasse_vor_abriss: float = float(s2["cash"])
	var kredite_vor: int = (s2["loans"] as Array).size()
	Regeln.reisse_ab(s2, kw)
	var haftung_ok: bool = (s2["loans"] as Array).size() == kredite_vor - 1 and float(s2["cash"]) < kasse_vor_abriss - 1000.0
	_bericht("R2 Finanz: Projektkredit guenstiger & Kraftwerk haftet", ok_proj and float(ang_proj["zins"]) < float(ang_bank["zins"]) and doppelt == "grund.bereits_verpfaendet" and haftung_ok)

	# Anleihe (endfaellig) und Foerderung (mit 10 % Zuschuss)
	var s3: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s3["cash"] = 10000.0
	var anl_gesperrt: String = Regeln.darf_kredit(s3, "anleihe")
	s3["sk"]["anleihe_sk"] = 1
	s3["sk"]["foerderung_sk"] = 1
	s3["st"]["mw"] = 25.0
	var ok_anl: bool = Regeln.kredit_aufnehmen(s3, "anleihe")
	var w_kw: Dictionary = Regeln.baue(s3, "wind", -17.6, -15.24)
	var ang_foerd: Dictionary = Regeln.kredit_angebot(s3, "foerderung", String(w_kw["id"]))
	var ok_foerd: bool = Regeln.kredit_aufnehmen(s3, "foerderung", String(w_kw["id"]))
	var zuschuss_ok: bool = float(ang_foerd["zuschuss"]) > 0.0 and float(ang_foerd["rest"]) < float(ang_foerd["betrag"])
	_bericht("R2 Finanz: Anleihe & Foerderung (mit Zuschuss)", anl_gesperrt == "grund.braucht_faehigkeit|anleihe_sk" and ok_anl and ok_foerd and zuschuss_ok)

	# Sondertilgung (teilweise & vollstaendig)
	s3["cash"] = 20000.0
	var rest_vor: float = float(s3["loans"][0]["rest"])
	var teil_ok: bool = Regeln.sondertilgung(s3, 0, 1000.0)
	var rest_nach_teil: float = float(s3["loans"][0]["rest"])
	var anzahl_vor_voll: int = (s3["loans"] as Array).size()
	var voll_ok: bool = Regeln.sondertilgung(s3, 0, -1.0)
	_bericht("R2 Finanz: Sondertilgung (Teil & Voll)", teil_ok and absf((rest_vor - rest_nach_teil) - 1000.0) < 0.01 and voll_ok and (s3["loans"] as Array).size() == anzahl_vor_voll - 1)

	# Bonitaet verschlechtert sich bei hohen Schulden + Verlusten + Ausfaellen
	var bon_gut: Dictionary = Regeln.bonitaet(s3)
	s3["cash"] = -500.0
	s3["loans"].append({"id": 999, "art": "bank", "c": 500.0, "n": 24, "rest": 12000.0, "zins": 0.12, "endfaellig": false, "ziel": ""})
	s3["hist"].append({"m": 1, "pf": -600, "E": 100.0, "U": 5.0, "cash": -500, "pk": 10.0})
	var bon_schlecht: Dictionary = Regeln.bonitaet(s3)
	_bericht("R2 Finanz: Bonitaet reagiert auf Schulden/Verluste/Ausfaelle", int(bon_schlecht["punkte"]) < int(bon_gut["punkte"]) - 20 and float(bon_schlecht["zins_aufschlag"]) > float(bon_gut["zins_aufschlag"]), "%s(%d) -> %s(%d)" % [bon_gut["note"], int(bon_gut["punkte"]), bon_schlecht["note"], int(bon_schlecht["punkte"])])


func _pruefe_r2_verlauf_und_sturm() -> void:
	Regeln.lade_karte("buchtal")
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	Regeln.baue_leitung(s2, "akw", "alt", 0)
	Regeln.monat_weiter(s2)
	Regeln.baue_leitung(s2, "alt", "muehl", 0)
	Regeln.monat_weiter(s2)
	var h_eintrag: Dictionary = s2["hist"][s2["hist"].size() - 1]
	var hat_hist_felder: bool = (
		h_eintrag.has("einnahmen")
		and h_eintrag.has("ausgaben")
		and h_eintrag.has("preise")
		and h_eintrag.has("bedarf_max")
		and h_eintrag.has("reserve")
		and float(h_eintrag["einnahmen"]["strom"]) > 0.0
		and float(h_eintrag["ausgaben"]["co2"]) > 0.0
		and float(h_eintrag["preise"]["kunde_avg"]) > 100.0
	)
	_bericht("R2 Verlauf: Einnahmen, Ausgaben, Preise, Bedarf & Reserve", hat_hist_felder, "kunde_avg=%.1f co2=%.1f" % [float(h_eintrag.get("preise", {}).get("kunde_avg", 0.0)), float(h_eintrag.get("ausgaben", {}).get("co2", 0.0))])

	# ertrag(s, o) fuer Kunde und Kraftwerk
	var d: Dictionary = Regeln.heute(s2)
	var e_kunde: Dictionary = Regeln.ertrag(s2, s2["sites"]["alt"], d)
	var e_kw: Dictionary = Regeln.ertrag(s2, s2["sites"]["akw"], d)
	var ertrag_ok: bool = (
		String(e_kunde["art"]) == "kunde" and float(e_kunde["netto"]) > 0.0
		and String(e_kw["art"]) == "erzeuger" and float(e_kw["co2"]) > 0.0 and float(e_kw["mwh_monat"]) > 0.0
		and String(e_kw["empfehlung"]) == "modernisieren"
	)
	_bericht("R2 Ertrag: Kunde & Kraftwerk (inkl. Empfehlung)", ertrag_ok, "alt_netto=%.1f akw_empf=%s" % [float(e_kunde["netto"]), String(e_kw["empfehlung"])])

	# Sturmvorsorge: Vorlauf, gefaehrdet, Leitung verstaerken, Bautrupp-Bereitschaft (R6: Sturm ab Jahr 3, Monat 31)
	s2["m"] = 30 # 1 Monat vor geplantem Sturm (Monat 31)
	var vorl: Dictionary = Regeln.sturm_vorlauf(s2)
	var gef_vor: Array = Regeln.gefaehrdet(s2)
	var l0: Dictionary = s2["lines"][0]
	var r_vor: float = 0.0
	for g: Dictionary in gef_vor:
		if int(g["id"]) == int(l0["id"]):
			r_vor = float(g["risiko"])
	var ok_verst: bool = Regeln.verstaerke_leitung(s2, l0)
	var gef_nach: Array = Regeln.gefaehrdet(s2)
	var r_nach: float = 0.0
	for g: Dictionary in gef_nach:
		if int(g["id"]) == int(l0["id"]):
			r_nach = float(g["risiko"])
	_bericht("R2 Sturm: Vorlauf & Leitungsverstaerkung senkt Risiko", bool(vorl["aktiv"]) and int(vorl["monate"]) == 1 and ok_verst and r_nach < r_vor * 0.5, "risiko=%.3f->%.3f" % [r_vor, r_nach])

	# Bereitschaft faengt Sturm-Treffer sofort ab (keine Leitung geht auf 'aus')
	s2["m"] = 7
	Regeln.sturm_bereitschaft(s2, 1)
	var hit_liste: Array = Regeln.sturm(s2, 16.0)
	var ber_ok: bool = not hit_liste.is_empty() and (s2["hit"]["sofort"] as Array).size() == 1 and (s2["hit"]["ids"] as Array).is_empty() and int(s2["bereitschaft"]) == 0
	_bericht("R2 Sturm: Bautrupp-Bereitschaft faengt Treffer sofort ab", ber_ok, "treffer=%d sofort=%d" % [hit_liste.size(), (s2["hit"]["sofort"] as Array).size()])


func _pruefe_menue_technik() -> void:
	Regeln.lade_karte("buchtal2")
	var tmp_dir: String = ProjectSettings.globalize_path("res://.godot/test_menue")
	if DirAccess.dir_exists_absolute(tmp_dir):
		for f: String in DirAccess.get_files_at(tmp_dir):
			DirAccess.remove_absolute(tmp_dir.path_join(f))
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	# 1. Spielstaende: Speichern, Laden, Autosave-Rotation, defekte Datei, Altversion gesperrt
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var daten: Dictionary = {"karte": "buchtal2", "firmenname": "Testnetz AG", "regelwerk": 2, "schwierigkeit": "normal", "s": s2}
	var sp_ok: bool = Spielstaende.speichere("slot_a", daten, null, false, tmp_dir)
	var gel: Dictionary = Spielstaende.lade("slot_a", tmp_dir)
	var auto1: String = Spielstaende.autosave(daten, null, tmp_dir)
	var auto2: String = Spielstaende.autosave(daten, null, tmp_dir)
	var auto3: String = Spielstaende.autosave(daten, null, tmp_dir)
	# Defekte Datei darf nicht abstuerzen
	var df: FileAccess = FileAccess.open(tmp_dir.path_join("kaputt.json"), FileAccess.WRITE)
	df.store_string("{kaputtes json!!!")
	df.close()
	var kaputt_erg: Dictionary = Spielstaende.lade("kaputt", tmp_dir)
	# Veralteter Spielstand (Version 2): wird als veraltet gemeldet, laedt nicht, laesst sich loeschen
	var alt_f: FileAccess = FileAccess.open(tmp_dir.path_join("alt_v2.json"), FileAccess.WRITE)
	alt_f.store_string(JSON.stringify({"version": 2, "id": "alt_v2", "firmenname": "Alt", "karte": "buchtal", "gespeichert_am": 9999999999, "s": s2}))
	alt_f.close()
	var alt_lade: Dictionary = Spielstaende.lade("alt_v2", tmp_dir)
	var alt_meta: Dictionary = Spielstaende.lade_meta("alt_v2", tmp_dir)
	var neuester_meta: Dictionary = Spielstaende.neuester(tmp_dir)
	var liste_erg: Array[Dictionary] = Spielstaende.liste(tmp_dir)
	var del_alt_ok: bool = Spielstaende.loesche("alt_v2", tmp_dir)
	var del_ok: bool = Spielstaende.loesche("slot_a", tmp_dir)
	_bericht(
		"Menue Spielstaende: Speichern/Laden/Autosave/Defekt/Altversion",
		sp_ok and String(gel.get("firmenname", "")) == "Testnetz AG" and auto1 == "auto_1" and auto2 == "auto_2" and auto3 == "auto_3"
			and kaputt_erg.is_empty() and alt_lade.is_empty() and bool(alt_meta.get("veraltet", false))
			and String(neuester_meta.get("id", "")) != "alt_v2" and liste_erg.size() == 5 and del_alt_ok and del_ok
	)

	# 2. Optionen: Speichern/Laden, Tonbusse, Steuerung
	var opt_pfad: String = tmp_dir.path_join("optionen.cfg")
	Optionen.lade(opt_pfad)
	Optionen.setze("oberflaeche", "ui_skala", 120)
	Optionen.setze("spiel", "autosave_abstand", 6)
	Optionen.setze("steuerung", "bauen", KEY_G)
	var opt_sp: bool = Optionen.speichere(opt_pfad)
	Optionen.lade(opt_pfad)
	Optionen.wende_an(null)
	var busse_ok: bool = AudioServer.get_bus_index("Musik") >= 0 and AudioServer.get_bus_index("Effekte") >= 0 and AudioServer.get_bus_index("Umgebung") >= 0
	var taste_ok: bool = int(Optionen.hole()["steuerung"]["bauen"]) == KEY_G and InputMap.has_action("bauen")
	Optionen.steuerung_zuruecksetzen()
	var reset_ok: bool = int(Optionen.hole()["steuerung"]["bauen"]) == KEY_B
	_bericht(
		"Menue Optionen: ConfigFile, Tonbusse & Tastenbelegung",
		opt_sp and int(Optionen.hole()["oberflaeche"]["ui_skala"]) == 120 and int(Optionen.hole()["spiel"]["autosave_abstand"]) == 6 and busse_ok and taste_ok and reset_ok
	)

	# 3. Szenen laden sauber (hauptmenue.tscn und pausemenue.tscn)
	var hm_scn: PackedScene = load("res://menue/hauptmenue.tscn")
	var pm_scn: PackedScene = load("res://menue/pausemenue.tscn")
	_bericht("Menue Szenen: hauptmenue.tscn & pausemenue.tscn ladbar", hm_scn != null and pm_scn != null)

	# Aufraeumen
	for f: String in DirAccess.get_files_at(tmp_dir):
		DirAccess.remove_absolute(tmp_dir.path_join(f))
	DirAccess.remove_absolute(tmp_dir)


func _pruefe_r2_ideen() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Wetterbericht: 3 Monate Vorschau, rs bleibt unveraendert, abschaltbar
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var rs_vorher: int = int(s2["rs"])
	RegelnIdeen.setze_test_schalter({"wetterbericht": true})
	var wb: Array = Regeln.wetterbericht(s2)
	var rs_gleich: bool = int(s2["rs"]) == rs_vorher
	var wb_ok: bool = wb.size() == 3 and String(wb[0]["monat"]).length() > 0 and float(wb[0]["sicherheit"]) > float(wb[2]["sicherheit"])
	RegelnIdeen.setze_test_schalter({"wetterbericht": false})
	var wb_aus: Array = Regeln.wetterbericht(s2)
	RegelnIdeen.setze_test_schalter({})
	_bericht("Idee Wetterbericht: 3-Monats-Vorhersage & abschaltbar", wb_ok and rs_gleich and wb_aus.is_empty(), "m1=%s wind=%s" % [String(wb[0]["monat"]), String(wb[0]["wind_tendenz"])])

	# 2. Grosskunden-Vertraege: +12 % Preis, 2x Strafe, abschaltbar
	var sv: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	sv["sites"]["alt"]["mw"] = 6.0
	sv["sites"]["alt"]["on"] = 1
	var l_gv: Dictionary = Regeln.baue_leitung(sv, "akw", "alt", 0)
	l_gv["st"] = "ok"
	RegelnIdeen.setze_test_schalter({"grosskunden_vertraege": true})
	var ang: Array = Regeln.grosskunden_angebote(sv)
	var d_vor: Dictionary = Regeln.heute(sv)
	var v_ok: bool = Regeln.schliesse_grosskunden_vertrag(sv, "alt")
	var d_nach: Dictionary = Regeln.heute(sv)
	var doppelt: String = Regeln.darf_grosskunden_vertrag(sv, "alt")
	RegelnIdeen.setze_test_schalter({"grosskunden_vertraege": false})
	var aus_grund: String = Regeln.darf_grosskunden_vertrag(sv, "alt")
	var ang_aus: Array = Regeln.grosskunden_angebote(sv)
	RegelnIdeen.setze_test_schalter({})
	var erloes_hoeher: bool = float(d_nach["rev"]) > float(d_vor["rev"]) * 1.10
	var strafe_hoeher: bool = float(d_nach["comp"]) > float(d_vor["comp"]) * 1.90 if float(d_vor["comp"]) > 0.01 else true
	_bericht("Idee Grosskunden-Vertrag: +12% Preis, 2x Strafe & abschaltbar", not ang.is_empty() and v_ok and doppelt == "grund.vertrag_laeuft" and erloes_hoeher and strafe_hoeher and aus_grund == "grund.idee_aus" and ang_aus.is_empty(), "rev=%.1f->%.1f" % [float(d_vor["rev"]), float(d_nach["rev"])])

	# 3. Buergermeister-Wuensche: Entsteht automatisch, zahlt Praemie bei Erfuellung, abschaltbar
	var sw: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	sw["cash"] = 20000.0
	Regeln.baue_leitung(sw, "akw", "alt", 0)
	sw["lines"][0]["st"] = "ok"
	sw["sites"]["alt"]["on"] = 1
	sw["m"] = 5
	RegelnIdeen.setze_test_schalter({"buergermeister_wuensche": true})
	Regeln.monat_weiter(sw)
	var w1: Dictionary = Regeln.buergermeister_wunsch(sw)
	var hat_wunsch: bool = not w1.is_empty() and String(w1["art"]) == "ohne_ausfall"
	# Wunsch auf schnelle Erfuellung pruefen (fortschritt = ziel - 1 -> 1 Monat ohne Ausfall)
	sw["sites"]["akw"]["alter"] = 0.0
	sw["wunsch"]["fortschritt"] = int(w1.get("ziel", 6)) - 1
	var cash_vor: float = float(sw["cash"])
	var ev_w: Array = Regeln.monat_weiter(sw)
	var erfuellt_ev: bool = false
	for e: Dictionary in ev_w:
		if String(e.get("t", "")) == "wunsch_erfuellt":
			erfuellt_ev = true
			break
	var praemie_da: bool = int(sw["st"].get("wuensche", 0)) >= 1 and float(sw["cash"]) > cash_vor
	RegelnIdeen.setze_test_schalter({"buergermeister_wuensche": false})
	sw["m"] = 17
	sw["wunsch"] = null
	Regeln.monat_weiter(sw)
	var w_aus: Dictionary = Regeln.buergermeister_wunsch(sw)
	RegelnIdeen.setze_test_schalter({})
	_bericht("Idee Buergermeister-Wuensche: Erzeugung, Praemie & abschaltbar", hat_wunsch and erfuellt_ev and praemie_da and w_aus.is_empty())


func _pruefe_r3_fehler_und_anzeige() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Reparieren sofort im Sturmmonat (s.hit) & Leitung danach direkt wieder ok
	var s1: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s1["cash"] = 10000.0
	var l0: Dictionary = Regeln.baue_leitung(s1, "akw", "alt", 0)
	var sp_st: Dictionary = RegelnBauen.ort_setzen(s1, "sp", float(s1["sites"]["akw"]["x"]) + 6.0, float(s1["sites"]["akw"]["z"]))
	var l1: Dictionary = Regeln.baue_leitung(s1, "akw", String(sp_st["id"]), 0)
	l0["st"] = "ok"
	l1["st"] = "ok"
	s1["proj"] = []
	s1["m"] = 7
	s1["wx"] = RegelnAblauf.wetter(s1, 7)
	var getroffen: Array = Regeln.sturm(s1, 16.0)
	var ziel_l: Dictionary = getroffen[0] if not getroffen.is_empty() else l0
	var darf_sofort: String = Regeln.darf_reparieren(s1, ziel_l)
	var doppel_grund: String = Regeln.darf_leitung(s1, String(ziel_l["a"]), String(ziel_l["b"]), int(ziel_l["v"]))
	var rep_ok: bool = Regeln.repariere(s1, ziel_l)
	Regeln.monat_weiter(s1)
	var wieder_ok: bool = String(ziel_l["st"]) == "ok"
	_bericht("R3 Fehler: Sofort-Reparatur in s.hit & Grund doppelte Leitung", not getroffen.is_empty() and darf_sofort.is_empty() and doppel_grund == "grund.leitung_umgestuerzt" and rep_ok and wieder_ok)

	# 2. Gebaeude auf Trasse verboten + neue Leitung umgeht Gebaeude mit l.weg
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2["cash"] = 20000.0
	s2["own"] = RegelnLand.feld_ids()
	var la: Dictionary = Regeln.baue_leitung(s2, "akw", "alt", 0)
	la["st"] = "ok"
	var ax: float = float(s2["sites"]["akw"]["x"])
	var az: float = float(s2["sites"]["akw"]["z"])
	var bx: float = float(s2["sites"]["alt"]["x"])
	var bz: float = float(s2["sites"]["alt"]["z"])
	var mx: float = (ax + bx) * 0.5
	var mz: float = (az + bz) * 0.5
	var auf_trasse: String = Regeln.darf_bauen(s2, "sp", mx, mz)
	# Hindernis genau zwischen zwei Schaltpunkten in der Mitte des Startfelds setzen
	var start_f: String = String(RegelnLand.karte()["start"])
	var tf: Dictionary = RegelnLand.karte()["felder"][start_f]
	var tx: float = float(tf["x"])
	var tz: float = float(tf["z"])
	var sp1: Dictionary = RegelnBauen.ort_setzen(s2, "uw", tx - 14.0, tz)
	var sp2: Dictionary = RegelnBauen.ort_setzen(s2, "uw", tx + 14.0, tz)
	RegelnBauen.ort_setzen(s2, "solar", tx, tz)
	var plan: Dictionary = Regeln.plane_leitung(s2, String(sp1["id"]), String(sp2["id"]), 1)
	var weg: Array = plan.get("weg", [])
	var gebaut: Dictionary = Regeln.baue_leitung(s2, String(sp1["id"]), String(sp2["id"]), 1)
	var umweg_ok: bool = not weg.is_empty() and weg.size() <= 3 and float(plan.get("d", 0.0)) > 28.0 and gebaut.has("weg")
	_bericht("R3 Fehler: Trassen-Sperre & Umgehung mit l.weg", auf_trasse == "grund.auf_leitung" and umweg_ok, "knicke=%d d=%.1f e=%s" % [weg.size(), float(plan.get("d", 0.0)), String(plan.get("e", ""))])

	# 3. Abschnitt 7: lage_jetzt, lage_schlimmste, stromhandel, rohstoffe + Cache-Tempo
	var s7: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s7["cash"] = 20000.0
	var l_a: Dictionary = Regeln.baue_leitung(s7, "akw", "alt", 0)
	l_a["st"] = "ok"
	s7["sites"]["alt"]["on"] = 1
	var lj: Dictionary = Regeln.lage_jetzt(s7, 19.0)
	var ls: Dictionary = Regeln.lage_schlimmste(s7)
	var sh: Dictionary = Regeln.stromhandel(s7)
	var rh: Dictionary = Regeln.rohstoffe(s7)
	var set_ok: bool = Regeln.setze_rohstoffhandel(s7, "gas", "nichts")
	var rh2: Dictionary = Regeln.rohstoffe(s7)
	var t0: int = Time.get_ticks_usec()
	for _i: int in range(50):
		Regeln.lage_jetzt(s7, 19.2)
		Regeln.lage_schlimmste(s7)
	var ms_je_aufruf: float = float(Time.get_ticks_usec() - t0) / 50000.0
	var felder_ok: bool = (
		lj.has("bedarf") and lj.has("geliefert") and lj.has("fehlt") and lj.has("quellen")
		and ls.has("monat") and ls.has("stunde") and ls.has("gesichert") and ls.has("bedarf") and ls.has("uebrig") and ls.has("quellen")
		and sh.has("angeschlossen") and sh.has("grenze_mw") and sh.has("import_mwh") and sh.has("export_mwh") and sh.has("kosten") and sh.has("erloes")
		and rh.has("gas") and (rh["gas"] as Dictionary).has("reicht_monate") and (rh["gas"] as Dictionary).has("verkaufspreis")
		and set_ok and String((rh2["gas"] as Dictionary)["regel"]) == "nichts"
	)
	_bericht("R3 Anzeige: lage_jetzt, lage_schlimmste, stromhandel & rohstoffe (<1ms)", felder_ok and ms_je_aufruf < 1.0, "%.3f ms/Aufruf" % ms_je_aufruf)


func _pruefe_r3_rohstoffe_und_bauwerke() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Vorkommen-Karte: Braunkohle im Kesselrevier (56,6), Waerme im Hochtal (24,54), Oel in der Bucht (-34,-54)
	var v_rev: Dictionary = RegelnLand.vorkommen(56.0, 6.0)
	var v_berg: Dictionary = RegelnLand.vorkommen(24.0, 54.0)
	var v_bucht: Dictionary = RegelnLand.vorkommen(-34.0, -54.0)
	var vork_ok: bool = (
		float(v_rev.get("braunkohle", 0.0)) >= 0.80
		and float(v_berg.get("waerme", 0.0)) >= 0.80
		and float(v_bucht.get("oel", 0.0)) >= 0.80
		and v_rev.has("steinkohle") and v_rev.has("gas")
	)
	_bericht("R3 Rohstoffe: Feste Vorkommen auf buchtal", vork_ok, "rev.braun=%.2f berg.waerme=%.2f bucht.oel=%.2f" % [float(v_rev["braunkohle"]), float(v_berg["waerme"]), float(v_bucht["oel"])])

	# 2. Neue Bauwerke: Standortregeln (bio, geo, oel, psw, tagebau, kohlehafen, lager_g)
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 60000.0
	s["own"] = RegelnLand.feld_ids()
	for sk_id: String in ["bio_sk", "geo_sk", "oel_sk", "psw_sk", "tagebau_sk", "bergwerk_sk", "gasfeld_sk", "bohrinsel_sk", "lager_sk", "hafenhandel", "bat_sk", "kohle_sk"]:
		s["sk"][sk_id] = 1
	# Geo ohne Waerme verboten, auf Waerme im Hochtal erlaubt
	var geo_falsch: String = Regeln.darf_bauen(s, "geo", 8.0, 8.0)
	var geo_ok_g: String = "nicht_gefunden"
	for gx: int in range(8, 44, 4):
		for gz: int in range(36, 68, 4):
			if Regeln.darf_bauen(s, "geo", float(gx), float(gz)).is_empty():
				geo_ok_g = ""
				break
		if geo_ok_g.is_empty():
			break
	# Tagebau auf Braunkohle im Kesselrevier erlaubt, sonst verboten
	var tb_falsch: String = Regeln.darf_bauen(s, "tagebau", 8.0, 8.0)
	var tb_ok_g: String = "nicht_gefunden"
	for gx: int in range(40, 72, 4):
		for gz: int in range(-12, 24, 4):
			if Regeln.darf_bauen(s, "tagebau", float(gx), float(gz)).is_empty():
				tb_ok_g = ""
				break
		if tb_ok_g.is_empty():
			break
	# PSW nur im Hochtal (G)
	var psw_falsch: String = Regeln.darf_bauen(s, "psw", 8.0, 8.0)
	var psw_ok_g: String = "nicht_gefunden"
	for gx: int in range(8, 48, 4):
		for gz: int in range(32, 68, 4):
			if Regeln.darf_bauen(s, "psw", float(gx), float(gz)).is_empty():
				psw_ok_g = ""
				break
		if psw_ok_g.is_empty():
			break
	# Kohlehafen nur an der Kueste (z < 0 in Hafenkueste)
	var hafen_falsch: String = Regeln.darf_bauen(s, "kohlehafen", 8.0, 8.0)
	var hafen_gefunden: bool = false
	var hx_f: float = 0.0
	var hz_f: float = 0.0
	for gx: int in range(0, 60, 4):
		for gz: int in range(-72, -16, 4):
			if Regeln.darf_bauen(s, "kohlehafen", float(gx), float(gz)).is_empty():
				hafen_gefunden = true
				hx_f = float(gx)
				hz_f = float(gz)
				break
		if hafen_gefunden:
			break
	_bericht(
		"R3 Bauwerke: Standortregeln fuer geo, tagebau, psw & kohlehafen",
		geo_falsch.begins_with("grund.kein_vorkommen") and geo_ok_g.is_empty()
		and tb_falsch.begins_with("grund.kein_vorkommen") and tb_ok_g.is_empty()
		and psw_falsch == "grund.nur_hochtal" and psw_ok_g.is_empty()
		and hafen_falsch == "grund.nur_kueste" and hafen_gefunden,
		"geo=%s tb=%s psw=%s hafen=(%.0f,%.0f)" % [geo_ok_g, tb_ok_g, psw_ok_g, hx_f, hz_f]
	)

	# 3. Anti-Arbitrage: Verkaufspreis liegt IMMER strikt unter Einkaufspreis (mit/ohne Hafen & Vertrag)
	var arb_ok: bool = true
	var s_arb: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	for kris_v: int in [0, 5]:
		s_arb["kris"] = kris_v
		s_arb["px"] = {"gas": 185 if kris_v > 0 else 80, "kohle": 95 if kris_v > 0 else 55, "oel": 175 if kris_v > 0 else 105}
		for mit_vt: bool in [false, true]:
			s_arb["vt"] = {"gas": {"p": 88, "n": 12}, "kohle": {"p": 58, "n": 12}} if mit_vt else {}
			for roh: String in RegelnRohstoffe.LISTE:
				var e_ohne: float = RegelnRohstoffe.einkaufspreis(s_arb, roh, false)
				var e_hafen: float = RegelnRohstoffe.einkaufspreis(s_arb, roh, true)
				var v_ohne: float = RegelnRohstoffe.verkaufspreis(s_arb, roh, false)
				var v_hafen: float = RegelnRohstoffe.verkaufspreis(s_arb, roh, true)
				if v_ohne >= e_ohne or v_ohne >= e_hafen or v_hafen >= e_ohne or v_hafen >= e_hafen:
					arb_ok = false
	_bericht("R3 Rohstoffe: Kein Arbitrage-Gewinn moeglich (Verkauf < Einkauf)", arb_ok)

	# 4. Reihenfolge (Foerderung -> Vorrat -> Einkauf), Transportkosten nach Entfernung & Dorfunzufriedenheit
	var s_r: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_r["cash"] = 50000.0
	s_r["own"] = RegelnLand.feld_ids()
	for sk_id: String in ["tagebau_sk", "lager_sk", "hafenhandel", "kohle_sk"]:
		s_r["sk"][sk_id] = 1
	var l_k: Dictionary = Regeln.baue_leitung(s_r, "akw", "alt", 0)
	l_k["st"] = "ok"
	s_r["sites"]["alt"]["on"] = 1
	var tb: Dictionary = RegelnBauen.ort_setzen(s_r, "tagebau", 56.0, 6.0)
	var lg: Dictionary = RegelnBauen.ort_setzen(s_r, "lager_k", 50.0, 6.0)
	var bk_nah: Dictionary = RegelnBauen.ort_setzen(s_r, "braun", 48.0, 12.0)
	var akw_x: float = float(s_r["sites"]["akw"]["x"])
	var akw_z: float = float(s_r["sites"]["akw"]["z"])
	var uw_n: Dictionary = RegelnBauen.ort_setzen(s_r, "uw", akw_x + 8.0, akw_z)
	var l_b1: Dictionary = Regeln.baue_leitung(s_r, String(bk_nah["id"]), String(uw_n["id"]), 1)
	var l_b2: Dictionary = Regeln.baue_leitung(s_r, String(uw_n["id"]), "akw", 0)
	l_b1["st"] = "ok"
	l_b2["st"] = "ok"
	s_r["proj"] = []
	var d_nah: Dictionary = Regeln.heute(s_r)
	var transp_nah: float = RegelnRohstoffe.transportkosten(s_r, d_nah)
	# Verschiebe Tagebau weiter weg (innerhalb 60-km-Lagerreichweite) -> Transportkosten steigen
	tb["x"] = 12.0
	tb["z"] = 6.0
	var transp_fern: float = RegelnRohstoffe.transportkosten(s_r, d_nah)
	# Monatswechsel fuellt Lager und/oder verkauft Ueberschuss, historischer Posten vorhanden
	tb["x"] = 56.0
	tb["z"] = 6.0
	Regeln.monat_weiter(s_r)
	var h_last: Dictionary = (s_r["hist"] as Array)[-1]
	var roh_erg: Dictionary = Regeln.rohstoffe(s_r)
	var br_det: Dictionary = roh_erg["braunkohle"]
	# Dorfunzufriedenheit: Tagebau < 20 km neben einem Dorf drueckt Zufriedenheit auf 0.95
	var dorf_ref: Dictionary = {}
	for id: String in s_r["sites"]:
		if String(s_r["sites"][id]["k"]) == "dorf":
			dorf_ref = s_r["sites"][id]
			break
	var zuf_ohne: float = RegelnRohstoffe.dorf_zufriedenheit_faktor(s_r, dorf_ref)
	tb["x"] = float(dorf_ref["x"]) + 5.0
	tb["z"] = float(dorf_ref["z"])
	var zuf_nah: float = RegelnRohstoffe.dorf_zufriedenheit_faktor(s_r, dorf_ref)
	var flow_ok: bool = (
		float(br_det["foerderung"]) > 0.0
		and (float(br_det["vorrat"]) > 0.0 or float(br_det["verkauf"]) > 0.0)
		and transp_fern > transp_nah and transp_nah > 0.0
		and h_last.has("rohstoffe")
		and zuf_nah < zuf_ohne
		and lg["st"] == "ok"
	)
	_bericht("R3 Rohstoffe: Foerderung/Lager/Verkauf, Transport & Dorfunzufriedenheit", flow_ok, "foerd=%.0f vorr=%.0f verk=%.0f transp=%.1f->%.1f" % [float(br_det["foerderung"]), float(br_det["vorrat"]), float(br_det["verkauf"]), transp_nah, transp_fern])


func _pruefe_r3_umwelt_und_szenarien() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Grenzwerte nach Schwierigkeit & Zeitverlauf
	var s_e: Dictionary = Regeln.neues_spiel(77, 2, "entspannt")
	var s_n: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var s_h: Dictionary = Regeln.neues_spiel(77, 2, "hart")
	var gw_e: float = float(Regeln.umwelt(s_e)["grenzwert"])
	var gw_n0: float = float(Regeln.umwelt(s_n)["grenzwert"])
	var gw_h0: float = float(Regeln.umwelt(s_h)["grenzwert"])
	s_n["m"] = 60
	var gw_n60: float = float(Regeln.umwelt(s_n)["grenzwert"])
	var gw_ok: bool = gw_e == 0.0 and gw_n0 > gw_h0 and gw_h0 > 0.0 and gw_n60 < gw_n0
	_bericht("R3 Umwelt: Grenzwerte nach Schwierigkeit & sinkend", gw_ok, "ent=%.2f norm=%.2f->%.2f hart=%.2f" % [gw_e, gw_n0, gw_n60, gw_h0])

	# 2. Ueberschreitung kostet Strafe, senkt Ansehen & steht im Verlauf s.hist
	var s_u: Dictionary = Regeln.neues_spiel(77, 2, "hart")
	s_u["cash"] = 30000.0
	s_u["own"] = RegelnLand.feld_ids()
	s_u["m"] = 36
	var l0: Dictionary = Regeln.baue_leitung(s_u, "akw", "alt", 0)
	l0["st"] = "ok"
	s_u["sites"]["alt"]["on"] = 1
	s_u["proj"] = []
	var u_vor: Dictionary = Regeln.umwelt(s_u)
	var ans_vor: float = float(u_vor["ansehen"])
	var ev_u: Array = Regeln.monat_weiter(s_u)
	var u_nach: Dictionary = Regeln.umwelt(s_u)
	var hat_ev: bool = false
	for e: Dictionary in ev_u:
		if String(e.get("t", "")) == "umwelt_strafe":
			hat_ev = true
			break
	var h_last: Dictionary = (s_u["hist"] as Array)[-1]
	var hist_ok: bool = h_last.has("umwelt") and float((h_last["ausgaben"] as Dictionary).get("umwelt", 0.0)) > 0.0
	var felder_ok: bool = u_vor.has("co2_monat") and u_vor.has("co2_je_mwh") and u_vor.has("anteil_erneuerbar") and u_vor.has("luft") and u_vor.has("grenzwert") and u_vor.has("ziel")
	_bericht(
		"R3 Umwelt: Strafe, Ansehen & Verlauf in s.hist",
		felder_ok and float(u_vor["strafe"]) > 0.0 and float(u_nach["ansehen"]) < ans_vor and hat_ev and hist_ok,
		"co2=%.2f gw=%.2f strafe=%.1f ans=%.0f->%.0f" % [float(u_vor["co2_je_mwh"]), float(u_vor["grenzwert"]), float(u_vor["strafe"]), ans_vor, float(u_nach["ansehen"])]
	)

	# 3. Szenarien laden sauber aus spiel/regeln/szenarien.json
	var sz: Array = Regeln.szenarien()
	var sz_ok: bool = sz.size() >= 3 and String((sz[0] as Dictionary).get("id", "")) == "nur_erneuerbar"
	_bericht("R3 Umwelt: Szenarien aus szenarien.json geladen", sz_ok, "%d Szenarien" % sz.size())


func _pruefe_r3_baufirmen() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 60000.0
	var ang0: Array = Regeln.baufirmen(s)
	var felder_ok: bool = ang0.size() >= 4
	for a: Dictionary in ang0:
		for k: String in ["id", "name", "preisfaktor", "tempo", "risiko", "laufzeit", "text"]:
			if not a.has(k):
				felder_ok = false
		if String(a["name"]).find("EPC") >= 0 or String(a["text"]).find("EPC") >= 0:
			felder_ok = false

	# Ohne Skill baufirmen_sk blockiert
	var blockiert: bool = not Regeln.schliesse_bauvertrag(s, "rundum")
	s["sk"]["baufirmen_sk"] = 1

	# Rundum-Paket: teurer (1.32x), baut ohne eigenen Trupp parallel
	var c_eigen: float = Regeln.baukosten_fuer(s, "wind")
	var rund_ok: bool = Regeln.schliesse_bauvertrag(s, "rundum")
	var c_rund: float = Regeln.baukosten_fuer(s, "wind")
	# Freie Bauplaetze im Startfeld suchen
	var plaetze: Array = []
	for gx: int in range(-18, 22, 6):
		for gz: int in range(-18, 22, 6):
			if Regeln.darf_bauen(s, "sp", float(gx), float(gz)).is_empty():
				plaetze.append([float(gx), float(gz)])
				if plaetze.size() >= 4:
					break
		if plaetze.size() >= 4:
			break
	var p1: Dictionary = Regeln.baue(s, "sp", float(plaetze[0][0]), float(plaetze[0][1]))
	var p2: Dictionary = Regeln.baue(s, "sp", float(plaetze[1][0]), float(plaetze[1][1]))
	var p3: Dictionary = Regeln.baue(s, "sp", float(plaetze[2][0]), float(plaetze[2][1]))
	Regeln.monat_weiter(s)
	# Alle 3 Baustellen mit 1 Monat Bauzeit trotz nur 1 Bautrupp gleichzeitig fertig!
	var alle_fertig: bool = String(p1.get("st", "")) == "ok" and String(p2.get("st", "")) == "ok" and String(p3.get("st", "")) == "ok"
	var kuend_ok: bool = Regeln.kuendige_bauvertrag(s)

	# Projektfirma: 1 Monat schneller, gilt fuer 1 Bauwerk
	var proj_ok: bool = Regeln.schliesse_bauvertrag(s, "projekt")
	var mon_proj: int = RegelnBauen.bauzeit(s, 3)
	var p_schnell: Dictionary = {}
	for gx: int in range(-18, 22, 4):
		for gz: int in range(-18, 22, 4):
			if Regeln.darf_bauen(s, "wind", float(gx), float(gz)).is_empty():
				p_schnell = Regeln.baue(s, "wind", float(gx), float(gz))
				break
		if not p_schnell.is_empty():
			break
	var zurueck_eigen: bool = RegelnBaufirmen.aktiv_id(s) == "eigen"

	# Billiganbieter: guenstiger (0.84x) & markiert Baustelle mit Risiko
	var billig_ok: bool = Regeln.schliesse_bauvertrag(s, "billig")
	var c_billig: float = Regeln.baukosten_fuer(s, "wind")
	_bericht(
		"R3 Baufirmen: 4 Vertragsarten, Freischaltung, Rundum-Paket, Projektfirma & Billiganbieter",
		felder_ok and blockiert and rund_ok and c_rund > c_eigen * 1.25 and alle_fertig and kuend_ok
		and proj_ok and mon_proj == 2 and not p_schnell.is_empty() and zurueck_eigen
		and billig_ok and c_billig < c_eigen * 0.90,
		"eigen=%.0f rundum=%.0f billig=%.0f" % [c_eigen, c_rund, c_billig]
	)

	# Alte Spielstaende (ohne R3-Felder: weg, vorrat, roh_regel, baufirma, ansehen, wind_monate) laden & laufen sauber
	var s_alt: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_alt.erase("vorrat")
	s_alt.erase("roh_regel")
	s_alt.erase("baufirma")
	(s_alt["px"] as Dictionary).erase("oel")
	(s_alt["st"] as Dictionary).erase("ansehen")
	(s_alt["st"] as Dictionary).erase("wind_monate")
	var l_alt: Dictionary = Regeln.baue_leitung(s_alt, "akw", "alt", 0)
	l_alt.erase("weg")
	l_alt["st"] = "ok"
	s_alt["sites"]["alt"]["on"] = 1
	s_alt["proj"] = []
	var d_alt: Dictionary = Regeln.heute(s_alt)
	var lj_alt: Dictionary = Regeln.lage_jetzt(s_alt, 12.0)
	var ls_alt: Dictionary = Regeln.lage_schlimmste(s_alt)
	var um_alt: Dictionary = Regeln.umwelt(s_alt)
	var rh_alt: Dictionary = Regeln.rohstoffe(s_alt)
	var bf_alt: Array = Regeln.baufirmen(s_alt)
	var sh_alt: Dictionary = Regeln.stromhandel(s_alt)
	Regeln.monat_weiter(s_alt)
	var alt_ok: bool = (
		d_alt.has("rev") and lj_alt.has("bedarf") and ls_alt.has("gesichert")
		and um_alt.has("co2_je_mwh") and rh_alt.has("gas") and bf_alt.size() >= 4
		and sh_alt.has("angeschlossen") and not l_alt.has("weg")
	)
	_bericht("R3 Kompatibilitaet: Alte Spielstaende ohne R3-Felder laufen fehlerfrei", alt_ok)


func _pruefe_r4_geld_ruhig() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Stabilitaet ohne Umbau/Sturm/Krise (kleines, mittleres und grosses profitables Netz):
	#    kein normaler Monat darf > 20 % vom Mittel der umliegenden 6 Monate (3 davor, 3 danach) abweichen
	var stufen_ok: bool = true
	var detail_teile: Array[String] = []
	for groesse_idx: int in range(3):
		var s: Dictionary = Regeln.neues_spiel(77 + groesse_idx * 13, 2, "normal")
		s["cash"] = 80000.0
		s["own"] = ["alt"] if groesse_idx == 0 else (["alt", "kueste"] if groesse_idx == 1 else RegelnLand.feld_ids())
		s["sites"]["akw"]["alter"] = 0.0
		var l0: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
		l0["st"] = "ok"
		s["proj"] = []
		s["sites"]["alt"]["on"] = 1
		s["sites"]["alt"]["mw"] = 2.0
		if groesse_idx == 0:
			var w0: Dictionary = RegelnBauen.ort_setzen(s, "wind", -14.0, -8.0)
			var b0: Dictionary = RegelnBauen.ort_setzen(s, "bio", -8.0, 12.0)
			for paar: Array in [[String(w0["id"]), "akw", 0], [String(b0["id"]), "alt", 0], ["alt", "saege", 0], ["alt", "muehl", 0]]:
				s["proj"] = []
				var l_add: Dictionary = Regeln.baue_leitung(s, String(paar[0]), String(paar[1]), int(paar[2]))
				if not l_add.is_empty():
					l_add["st"] = "ok"
			s["sites"]["saege"]["on"] = 1
			s["sites"]["muehl"]["on"] = 1
		if groesse_idx >= 1:
			var g1: Dictionary = RegelnBauen.ort_setzen(s, "gas", 8.0, -6.0)
			var w1: Dictionary = RegelnBauen.ort_setzen(s, "wind", -14.0, -8.0)
			var uw1: Dictionary = RegelnBauen.ort_setzen(s, "uw", -2.0, -2.0)
			var k1: Dictionary = RegelnBauen.ort_setzen(s, "kstadt", 4.0, 4.0)
			k1["mw"] = 12.0
			k1["on"] = 1
			for paar: Array in [
				[String(uw1["id"]), "akw", 0],
				[String(uw1["id"]), "alt", 0],
				[String(g1["id"]), String(uw1["id"]), 1],
				[String(w1["id"]), String(uw1["id"]), 0],
				[String(k1["id"]), String(uw1["id"]), 1],
			]:
				s["proj"] = []
				var l_add: Dictionary = Regeln.baue_leitung(s, String(paar[0]), String(paar[1]), int(paar[2]))
				if not l_add.is_empty():
					l_add["st"] = "ok"
		if groesse_idx >= 2:
			var gm: Dictionary = RegelnBauen.ort_setzen(s, "gas_m", 16.0, 6.0)
			var wm: Dictionary = RegelnBauen.ort_setzen(s, "wind_m", -16.0, 12.0)
			var uw2: Dictionary = RegelnBauen.ort_setzen(s, "uw", 6.0, 8.0)
			var k2: Dictionary = RegelnBauen.ort_setzen(s, "stadt", 12.0, -2.0)
			k2["mw"] = 20.0
			k2["on"] = 1
			for paar: Array in [
				[String(uw2["id"]), String(s["sites"].keys()[0]), 0],
				[String(gm["id"]), String(uw2["id"]), 1],
				[String(wm["id"]), String(uw2["id"]), 1],
				[String(k2["id"]), String(uw2["id"]), 1],
			]:
				s["proj"] = []
				var l_add: Dictionary = Regeln.baue_leitung(s, String(paar[0]), String(paar[1]), int(paar[2]))
				if not l_add.is_empty():
					l_add["st"] = "ok"
		s["proj"] = []
		var k_mw_fix: Dictionary = {}
		for kid: String in s["sites"]:
			if String(RegelnDaten.ARTEN[s["sites"][kid]["k"]]["t"]) == "c":
				k_mw_fix[kid] = float(s["sites"][kid].get("mw", 0.0))
		var pfs: Array[float] = []
		for _m: int in range(16):
			s["kris"] = 0
			s["px"] = {"gas": 98, "kohle": 68, "oel": 132}
			var wx_akt: Dictionary = s["wx"]
			wx_akt.erase("storm")
			wx_akt.erase("calm")
			wx_akt.erase("hitze")
			wx_akt["cold"] = 1.0
			var h_vor: int = (s["hist"] as Array).size()
			Regeln.monat_weiter(s)
			for id_g: String in s["sites"]:
				if s["sites"][id_g].has("alter"):
					s["sites"][id_g]["alter"] = 0.0
			# Kundenwachstum im Jahreswechsel fuer den Test konstant halten
			for kid: String in k_mw_fix:
				s["sites"][kid]["mw"] = k_mw_fix[kid]
			pfs.append(float((s["hist"][h_vor] as Dictionary)["pf"]))
		var max_abw: float = 0.0
		for i: int in range(3, pfs.size() - 3):
			var sum_umg: float = 0.0
			for j: int in range(i - 3, i + 4):
				if j != i:
					sum_umg += pfs[j]
			var mittel: float = sum_umg / 6.0
			if mittel <= 0.0:
				stufen_ok = false
			if absf(mittel) > 25.0:
				var abw: float = absf(pfs[i] - mittel) / absf(mittel)
				if abw > max_abw:
					max_abw = abw
		if max_abw > 0.20:
			stufen_ok = false
		detail_teile.append("g%d=%.1f%%" % [groesse_idx, max_abw * 100.0])
	_bericht("R4 Geld: Ruhige Monatsrechnung (klein/mittel/gross <= 20% Abweichung)", stufen_ok, ", ".join(detail_teile))

	# 2. geld_lage (mit Grund bei > 10% Abweichung), guv (1 & 12 Mon.), vermoegen & Tempo
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2["cash"] = 30000.0
	var g_kr: Dictionary = RegelnBauen.ort_setzen(s2, "gas", 10.0, -4.0)
	var l_a: Dictionary = Regeln.baue_leitung(s2, "akw", "alt", 0)
	var l_g: Dictionary = Regeln.baue_leitung(s2, String(g_kr["id"]), "akw", 0)
	l_a["st"] = "ok"
	l_g["st"] = "ok"
	s2["sites"]["alt"]["on"] = 1
	s2["sites"]["alt"]["mw"] = 8.0
	s2["proj"] = []
	Regeln.monat_weiter(s2)
	# Gaskrise ausloesen fuer klare >10% Abweichung im Folgemonat
	s2["kris"] = 5
	s2["px"]["gas"] = 185
	Regeln.monat_weiter(s2)
	s2["kris"] = 0
	s2["px"]["gas"] = 98
	var gl: Dictionary = Regeln.geld_lage(s2)
	var guv1: Dictionary = Regeln.guv(s2, 1)
	var guv12: Dictionary = Regeln.guv(s2, 12)
	var vm: Dictionary = Regeln.vermoegen(s2)
	var gl_ok: bool = (
		gl.has("erwartet") and gl.has("schnitt_12") and gl.has("letzter") and gl.has("gruende")
		and not (gl["gruende"] as Array).is_empty()
	)
	var guv_ok: bool = (
		guv1.has("einnahmen") and guv1.has("ausgaben") and guv1.has("ergebnis")
		and guv12.has("ergebnis") and not (guv1["einnahmen"] as Array).is_empty()
	)
	var vm_ok: bool = (
		vm.has("anlagen") and vm.has("kasse") and vm.has("schulden") and vm.has("eigenkapital")
		and absf(float(vm["anlagen"]) + float(vm["kasse"]) - float(vm["schulden"]) - float(vm["eigenkapital"])) < 0.2
	)
	_bericht(
		"R4 Geld: geld_lage (mit Grund), guv (1/12 Mon.) & vermoegen",
		gl_ok and guv_ok and vm_ok,
		"erw=%.0f letzter=%.0f gruende=%d ek=%.0f" % [float(gl["erwartet"]), float(gl["letzter"]), (gl["gruende"] as Array).size(), float(vm["eigenkapital"])]
	)


func _pruefe_r4_auftraege() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 30000.0
	s["st"]["mw"] = 12.0
	var l0: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	l0["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["proj"] = []

	# 1. Bauplatz-Frist 12 Monate, Anschluss-Frist 24 Monate, Ablehnen kostenlos
	var q: Dictionary = RegelnBauen.anfrage_erzeugen(s)
	var frist_bauplatz: int = int(q.get("until", 0)) - int(s["m"])
	var liste1: Array[Dictionary] = Regeln.auftraege(s)
	var hat_felder: bool = not liste1.is_empty()
	for a: Dictionary in liste1:
		for pflicht: String in ["id", "art", "ort", "k", "name", "status", "fortschritt", "ziel", "bis", "belohnung", "folge"]:
			if not a.has(pflicht):
				hat_felder = false
	var cash_vor_abl: float = float(s["cash"])
	var abl_ok: bool = Regeln.lehne_ab(s, String(q["id"]))
	var abl_gratis: bool = absf(float(s["cash"]) - cash_vor_abl) < 0.001

	# 2. Annehmen macht Bauplatz zu laufendem Anschluss mit 24 Monaten Frist und Folge
	var q2: Dictionary = RegelnBauen.anfrage_erzeugen(s)
	var ann_ok: bool = Regeln.nimm_an(s, String(q2["id"]))
	var liste2: Array[Dictionary] = Regeln.auftraege(s)
	var hat_laufend_24: bool = false
	for a: Dictionary in liste2:
		if String(a["art"]) == "anschluss" and String(a["status"]) == "laeuft" and int(a["bis"]) == int(s["m"]) + 24 and float(a["folge"]) > 0.0:
			hat_laufend_24 = true
			break

	# 3. Neues Feld staffelt Kunden nacheinander statt alle auf einmal
	s["st"]["orte"] = 5
	s["st"]["mw"] = 20.0
	s["m"] = 14
	var kauf_ok: bool = Regeln.kaufe_feld(s, "kueste")
	var kueste_ms: Array[int] = []
	for id_k: String in s["sites"]:
		var ok: Dictionary = s["sites"][id_k]
		if String(ok["f"]) == "kueste" and String(RegelnDaten.ARTEN[ok["k"]]["t"]) == "c":
			kueste_ms.append(int(ok.get("m", 0)))
	kueste_ms.sort()
	var gestaffelt: bool = kueste_ms.size() >= 2 and kueste_ms[-1] > kueste_ms[0]

	_bericht(
		"R4 Auftraege: Einheitliche Liste, 12/24 Mon. Fristen, kostenloses Ablehnen & Feld-Staffelung",
		frist_bauplatz == 12 and hat_felder and abl_ok and abl_gratis and ann_ok and hat_laufend_24 and kauf_ok and gestaffelt,
		"frist=%d kueste_m=%s" % [frist_bauplatz, str(kueste_ms)]
	)


func _pruefe_r4_oekostrom() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 30000.0
	var w1: Dictionary = RegelnBauen.ort_setzen(s, "wind", -14.0, -8.0)
	var l0: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	var l1: Dictionary = Regeln.baue_leitung(s, "alt", "muehl", 0)
	var l2: Dictionary = Regeln.baue_leitung(s, String(w1["id"]), "akw", 0)
	for lx: Dictionary in [l0, l1, l2]:
		lx["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["sites"]["muehl"]["on"] = 1
	s["sites"]["muehl"]["mw"] = 6.0
	s["proj"] = []

	# Altdorf auf Oekostrom setzen -> Altdorf wird zuerst bedient, Summe bekommt <= erzeugt
	var set_ok: bool = Regeln.setze_tarif(s, "alt", "gruen")
	var g1: Dictionary = Regeln.gruenstrom(s)
	var orte1: Dictionary = g1["orte"]
	var alt_ant: float = float((orte1["alt"] as Dictionary)["anteil"])
	var muehl_ant: float = float((orte1["muehl"] as Dictionary)["anteil"])
	var sum_bek: float = 0.0
	for oid: String in orte1:
		sum_bek += float((orte1[oid] as Dictionary)["bekommt"])
	var keine_doppelzaehlung: bool = sum_bek <= float(g1["erzeugt"]) + 0.5
	var prio_ok: bool = alt_ant >= muehl_ant and String(s["sites"]["alt"].get("tarif", "")) == "gruen"

	# Preis-Aufschlag bei voller Deckung vs. Malus bei Unterdeckung (Topf reicht nicht fuer beide)
	var pf_normal: float = Regeln.ergebnis(s, Regeln.heute(s))
	s["sites"]["alt"]["tarif"] = "normal"
	var pf_ohne_tarif: float = Regeln.ergebnis(s, Regeln.heute(s))
	# Jetzt nach Zuteilung Last stark erhoehen -> Unterdeckung senkt Ertrag
	Regeln.setze_tarif(s, "alt", "gruen")
	s["sites"]["alt"]["mw"] = 25.0
	var g_knapp: Dictionary = Regeln.gruenstrom(s)
	var knapp_anteil: float = float((g_knapp["orte"]["alt"] as Dictionary)["anteil"])
	var tarif_effekt_ok: bool = (pf_normal > pf_ohne_tarif if alt_ant >= 0.95 else true) and knapp_anteil < 0.95

	# Monatswechsel schreibt gruen_hist je Ort
	Regeln.monat_weiter(s)
	var hist_ok: bool = s["sites"]["alt"].has("gruen_hist") and (s["sites"]["alt"]["gruen_hist"] as Array).size() == 1
	_bericht(
		"R4 Oekostrom: Herkunftsnachweise, Vorrang fuer Gruen-Tarif, keine Doppelzaehlung & Jahresmittel",
		set_ok and keine_doppelzaehlung and prio_ok and tarif_effekt_ok and hist_ok,
		"erz=%.0f alt=%.0f%% muehl=%.0f%% knapp=%.0f%%" % [float(g1["erzeugt"]), alt_ant * 100.0, muehl_ant * 100.0, knapp_anteil * 100.0]
	)


func _pruefe_r4_abzweig_umwandeln_abriss() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 30000.0
	var l0: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	l0["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["proj"] = []

	# 1. Abzweigen von bestehender Leitung akw -> alt nach saege (ca. 19 km, passt fuer 20 kV)
	var mx: float = (float(s["sites"]["akw"]["x"]) + float(s["sites"]["alt"]["x"])) * 0.5
	var mz: float = (float(s["sites"]["akw"]["z"]) + float(s["sites"]["alt"]["z"])) * 0.5
	var plan: Dictionary = Regeln.plane_abzweig(s, int(l0["id"]), mx, mz, "saege")
	var erg: Dictionary = Regeln.baue_abzweig(s, int(l0["id"]), mx, mz, "saege")
	var abzw_id: String = String((erg.get("ort", {}) as Dictionary).get("id", ""))
	var abzw_ok: bool = (
		String(plan.get("e", "")).is_empty()
		and not abzw_id.is_empty()
		and String(s["sites"][abzw_id]["k"]) == "abzw"
		and (s["lines"] as Array).size() == 4
		and RegelnDaten.leitungen_von(s, abzw_id).size() == 3
	)

	# 2. Umwandeln: abzw -> uw am selben Platz, alle 3 Leitungen bleiben dran!
	var darf_u: String = Regeln.darf_umwandeln(s, abzw_id, "uw") if not abzw_id.is_empty() else "leer"
	var umw_ok: bool = Regeln.wandle_um(s, abzw_id, "uw") if not abzw_id.is_empty() else false
	Regeln.monat_weiter(s)
	Regeln.monat_weiter(s)
	var nach_umw: bool = not abzw_id.is_empty() and String(s["sites"][abzw_id]["k"]) == "uw" and String(s["sites"][abzw_id]["st"]) == "ok" and RegelnDaten.leitungen_von(s, abzw_id).size() == 3

	# 3. Abreissen geht immer (im Bau, mit Leitungen dran): gleicher Monat = 100 %, spaeter anteilig
	var cash_vor_bau: float = float(s["cash"])
	var g_bau: Dictionary = Regeln.baue(s, "gas", 6.0, 12.0)
	var l_bau: Dictionary = Regeln.baue_leitung(s, String(g_bau["id"]), "alt", 0)
	Regeln.reisse_ab(s, g_bau)
	var refund_100: bool = absf(float(s["cash"]) - cash_vor_bau) < 1.0 and not s["sites"].has(String(g_bau["id"])) and not l_bau.is_empty()

	# Im Folgemonat anteilige Erstattung (gas braucht 3 Mon., nach 1 Mon. Bau noch 2/3 uebrig)
	s["proj"] = []
	var g_bau2: Dictionary = Regeln.baue(s, "gas", 6.0, 12.0)
	var kosten_g2: float = Regeln.baukosten_fuer(s, "gas")
	Regeln.monat_weiter(s)
	var cash_vor_abriss2: float = float(s["cash"])
	Regeln.reisse_ab(s, g_bau2)
	var erstattung2: float = float(s["cash"]) - cash_vor_abriss2
	var refund_anteil: bool = erstattung2 > kosten_g2 * 0.50 and erstattung2 < kosten_g2 * 0.85

	_bericht(
		"R4 Leitungen: Abzweigen (abzw), Umwandeln (-> uw) & Abreissen (100% / anteilig)",
		abzw_ok and darf_u.is_empty() and umw_ok and nach_umw and refund_100 and refund_anteil,
		"e=%s umw=%s erst=%.0f/%.0f" % [String(plan.get("e", "")), String(s["sites"].get(abzw_id, {}).get("k", "")), erstattung2, kosten_g2]
	)


func _pruefe_r4_ruhiger_anfang() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 30000.0
	s["st"]["orte"] = 5
	s["st"]["mw"] = 20.0
	# Im ersten Jahr (m < 12) ist das zweite Feld sichtbar gesperrt
	s["m"] = 5
	var grund_j1: String = Regeln.darf_feld(s, "kueste")
	var kauf_j1: bool = Regeln.kaufe_feld(s, "kueste")
	# Ab Monat 12 darf das zweite Feld gekauft werden
	s["m"] = 12
	var grund_j2: String = Regeln.darf_feld(s, "kueste")
	var kauf_j2: bool = Regeln.kaufe_feld(s, "kueste")
	# Direkt danach (m=15) gilt der Feldkauf-Abstand (10 Mon. auf Normal)
	s["m"] = 15
	var grund_abstand: String = Regeln.darf_feld(s, "revier")
	var kauf_frueh: bool = Regeln.kaufe_feld(s, "revier")
	# Nach 10 Monaten (m=22) ist das naechste Feld wieder frei
	s["m"] = 22
	var grund_frei: String = Regeln.darf_feld(s, "revier")
	var kauf_frei: bool = Regeln.kaufe_feld(s, "revier")
	# Regelwerk 1 bleibt unveraendert (kein Jahr-2-Zwang)
	var s1: Dictionary = Regeln.neues_spiel(77, 1, "normal")
	s1["cash"] = 30000.0
	s1["st"]["orte"] = 5
	s1["m"] = 3
	var r1_frei: bool = Regeln.darf_feld(s1, "kueste").is_empty()
	_bericht(
		"R4 Anfang: Erstes Jahr auf Startfeld, danach Feldkauf-Abstand (R1 unveraendert)",
		grund_j1 == "grund.feld_erstes_jahr|7" and not kauf_j1 and grund_j2.is_empty() and kauf_j2 and grund_abstand == "grund.feld_abstand|7" and not kauf_frueh and grund_frei.is_empty() and kauf_frei and r1_frei,
		"j1=%s abst=%s" % [grund_j1, grund_abstand]
	)


func _pruefe_r4_projektkredit() -> void:
	Regeln.lade_karte("buchtal2")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 20000.0
	s["own"] = ["alt", "berg"]
	var gx: float = 9.0
	var gz: float = 18.0
	# 1. Gas mit Vertrag bekommt mehr als Gas ohne Vertrag und mehr LTV als Wind ohne
	var ang_gas_ohne: Dictionary = Regeln.projektangebot(s, "gas", gx, gz)
	s["vt"]["gas"] = {"p": 102, "n": 12}
	var ang_gas_mit: Dictionary = Regeln.projektangebot(s, "gas", gx, gz)
	var ang_wind: Dictionary = Regeln.projektangebot(s, "wind", gx, gz)
	# Wasser an markierter Wasserstelle (klein) im Hochtal pruefen
	var ang_wasser: Dictionary = {}
	for ws: Dictionary in Regeln.wasserstellen(s):
		if bool(ws["frei"]) and String(ws["groesse"]) == "wasser":
			ang_wasser = Regeln.projektangebot(s, "wasser", float(ws["x"]), float(ws["z"]))
			break
	var bank_a: Dictionary = Regeln.kredit_angebot(s, "bank")
	var ltv_gas_mit: float = float(ang_gas_mit["betrag"]) / Regeln.baukosten_fuer(s, "gas")
	var ltv_gas_ohne: float = float(ang_gas_ohne["betrag"]) / Regeln.baukosten_fuer(s, "gas")
	var ltv_wind: float = float(ang_wind["betrag"]) / Regeln.baukosten_fuer(s, "wind")
	var ltv_wasser: float = float(ang_wasser.get("betrag", 0.0)) / Regeln.baukosten_fuer(s, "wasser")
	var felder_ok: bool = true
	for pflicht: String in ["moeglich", "grund", "eigenanteil", "betrag", "zins", "laufzeit", "rate", "ertrag", "deckung"]:
		if not ang_gas_mit.has(pflicht):
			felder_ok = false
	var vergleich_ok: bool = (
		felder_ok
		and bool(ang_gas_mit["moeglich"]) and bool(ang_wasser.get("moeglich", false))
		and ltv_gas_mit > ltv_gas_ohne + 0.05
		and ltv_wasser > ltv_wind + 0.05
		and float(ang_gas_mit["deckung"]) >= 1.30
		and float(ang_gas_mit["zins"]) > float(bank_a["zins"])
		and int(ang_gas_mit["laufzeit"]) == 60
	)

	# 2. Bauen mit {"bezahlen": "projekt"}: Eigenanteil statt Vollpreis, +1 Monat Bauzeit, Kredit angelegt
	var cash_vor: float = float(s["cash"])
	var o_proj: Dictionary = Regeln.baue(s, "gas", gx, gz, {"bezahlen": "projekt"})
	var gezahlt: float = cash_vor - float(s["cash"])
	var bau_mon_norm: int = RegelnBauen.bauzeit(s, int(RegelnDaten.ARTEN["gas"]["mon"]))
	var bau_mon_proj: int = int((s["proj"][0] as Dictionary)["of"]) if not (s["proj"] as Array).is_empty() else 0
	var gebaut_ok: bool = (
		not o_proj.is_empty()
		and absf(gezahlt - float(ang_gas_mit["eigenanteil"])) < 1.0
		and bau_mon_proj == bau_mon_norm + 1
		and (s["loans"] as Array).size() == 1
		and bool((s["loans"][0] as Dictionary).get("projekt_neu", 0))
	)

	# 3. Traegt sich das Kraftwerk 6 Monate nicht (nicht angeschlossen -> 0 Ertrag), verwertet die Bank es OHNE Firmenhaftung
	o_proj["st"] = "ok"
	s["proj"] = []
	var verwertet_ev: bool = false
	var cash_nach_verwertung: float = 0.0
	var cash_vor_verwertung: float = 0.0
	for _i: int in range(8):
		cash_vor_verwertung = float(s["cash"])
		var evs: Array = Regeln.monat_weiter(s)
		for e: Dictionary in evs:
			if String(e.get("t", "")) == "projekt_verwertet":
				verwertet_ev = true
				cash_nach_verwertung = float(s["cash"])
				break
		if verwertet_ev:
			break
	# Keine Restschuld von ~1400 aus Firmenkasse abgezogen (nur normale Monatsrate/Fixkosten)
	var non_recourse_ok: bool = (
		verwertet_ev
		and not s["sites"].has(String(o_proj["id"]))
		and (s["loans"] as Array).is_empty()
		and (cash_vor_verwertung - cash_nach_verwertung) < 500.0
	)
	_bericht(
		"R4 Projektkredit: DSCR >= 1.3, Wasser/Gas+Vertrag > Wind, +1 Mon. & Non-Recourse-Verwertung",
		vergleich_ok and gebaut_ok and non_recourse_ok,
		"ltv gas+=%.0f%% gas-=%.0f%% wind=%.0f%% wasser=%.0f%% zins=%.1f%%" % [ltv_gas_mit * 100.0, ltv_gas_ohne * 100.0, ltv_wind * 100.0, ltv_wasser * 100.0, float(ang_gas_mit["zins"]) * 100.0]
	)


func _pruefe_r4_baufirmen() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 60000.0
	var firmen: Array = Regeln.baufirmen(s)
	var wappen_gef: Dictionary = {}
	var felder_ok: bool = true
	var frueh_frei: bool = false
	for f: Dictionary in firmen:
		for pflicht: String in ["firma", "wappen", "spezialgebiet", "staerken", "schwaechen", "ruf"]:
			if not f.has(pflicht):
				felder_ok = false
		if not String(f.get("wappen", "")).is_empty():
			wappen_gef[String(f["wappen"])] = true
			if bool(f.get("freigeschaltet", false)):
				frueh_frei = true
		if String(f.get("firma", "")).find("EPC") >= 0:
			felder_ok = false
	var alle_vier: bool = wappen_gef.has("firma_1") and wappen_gef.has("firma_2") and wappen_gef.has("firma_3") and wappen_gef.has("firma_4")

	# 1. firma_1 ist frueh ohne baufirmen_sk verfuegbar und spart 15 % bei Leitungen
	var c_leit_eigen: float = float(Regeln.plane_leitung(s, "akw", "alt", 0)["c"])
	var f1_ok: bool = Regeln.schliesse_bauvertrag(s, "firma_1")
	var c_leit_f1: float = float(Regeln.plane_leitung(s, "akw", "alt", 0)["c"])
	var f1_billiger: bool = f1_ok and c_leit_f1 < c_leit_eigen * 0.90

	# 2. firma_3 (Briesental Wind & Solar) lehnt fossiles Gaskraftwerk ab, erlaubt Wind
	s["sk"]["baufirmen_sk"] = 1
	var f3_ok: bool = Regeln.schliesse_bauvertrag(s, "firma_3")
	var gas_gesperrt: String = Regeln.darf_bauen(s, "gas", 6.0, 12.0)
	var wind_frei: String = Regeln.darf_bauen(s, "wind", 6.0, 12.0)

	# 3. Ruf steigt nach abgeschlossenen Baustellen und schaltet Stammkunden-Rabatt frei
	Regeln.schliesse_bauvertrag(s, "firma_1")
	var ruf0: float = RegelnBaufirmen.ruf_von(s, "firma_1")
	for _i: int in range(3):
		RegelnBaufirmen.baustelle_fertig(s, {"baufirma": "firma_1"})
	var ruf3: float = RegelnBaufirmen.ruf_von(s, "firma_1")
	var rabatt3: float = RegelnBaufirmen.stammkunden_rabatt(s, "firma_1")
	_bericht(
		"R4 Baufirmen: 4 Firmen mit Wappen/Charakter, fruehe Firma, kein Fossil bei Wind-Spezialist & Ruf/Rabatt",
		felder_ok and alle_vier and frueh_frei and f1_billiger and f3_ok and gas_gesperrt == "grund.baufirma_kein_fossil" and wind_frei.is_empty() and ruf3 > ruf0 and rabatt3 >= 0.05,
		"leit=%.0f->%.0f ruf=%.0f->%.0f rab=%.0f%%" % [c_leit_eigen, c_leit_f1, ruf0, ruf3, rabatt3 * 100.0]
	)


func _pruefe_r4_kleinigkeiten() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 30000.0
	var w1: Dictionary = RegelnBauen.ort_setzen(s, "wind", -14.0, -8.0)
	var b1: Dictionary = RegelnBauen.ort_setzen(s, "bat", -8.0, -14.0)
	var l0: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	var l1: Dictionary = Regeln.baue_leitung(s, String(w1["id"]), "akw", 0)
	var l2: Dictionary = Regeln.baue_leitung(s, String(b1["id"]), "akw", 0)
	for lx: Dictionary in [l0, l1, l2]:
		lx["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["proj"] = []

	# 1. spannweite(s) nach Absprache (Speicher verfaelscht sicher nicht, deckungsgleich mit lage_schlimmste)
	var sp: Dictionary = Regeln.spannweite(s)
	var ls: Dictionary = Regeln.lage_schlimmste(s)
	var erz: Dictionary = sp.get("erzeugung", {})
	var verb: Dictionary = sp.get("verbrauch", {})
	var orte: Array = sp.get("orte", [])
	var sp_ok: bool = (
		erz.has("sicher") and erz.has("schnitt") and erz.has("hoechst")
		and verb.has("mindest") and verb.has("schnitt") and verb.has("hoechst")
		and float(erz["sicher"]) <= float(erz["schnitt"]) and float(erz["schnitt"]) <= float(erz["hoechst"])
		and float(verb["mindest"]) <= float(verb["schnitt"]) and float(verb["schnitt"]) <= float(verb["hoechst"])
		and absf(float(erz["sicher"]) - float(ls["gesichert"])) < 0.05
		and orte.size() == 4
	)
	for oe: Dictionary in orte:
		for pflicht: String in ["id", "art", "mindest", "schnitt", "hoechst"]:
			if not oe.has(pflicht):
				sp_ok = false

	# 2. Jede Faehigkeit hat einen zweiten einfachen Erklaersatz (wirkung)
	var baum: Array = Regeln.entwicklung()
	var alle_wirkung: bool = baum.size() == 58
	var smart_ok: bool = false
	for sk: Dictionary in baum:
		if String(sk.get("wirkung", "")).length() < 15:
			alle_wirkung = false
		if String(sk.get("id", "")) == "smartgrid" and String(sk.get("wirkung", "")).find("17") >= 0:
			smart_ok = true

	# 3. Unerreichbare Meilensteine (f7, f12) fehlen auf Buchtal (5 Felder), erscheinen aber ab 12 Feldern
	var ms_buchtal: Array = Regeln.meilensteine(s)
	var hat_unmoeglich: bool = false
	for m_e: Dictionary in ms_buchtal:
		var mid: String = String(m_e["id"])
		if mid == "f7" or mid == "f12":
			hat_unmoeglich = true
	var ms_12: Array = RegelnEntwicklung.meilensteine_fuer_karte(12)
	var hat_12: bool = false
	for m_e2: Dictionary in ms_12:
		if String(m_e2["id"]) == "f12":
			hat_12 = true

	# 4. Eindeutige Namen auch nach Abriss und vielen Anfragen
	var p_a: Dictionary = RegelnBauen.ort_setzen(s, "sp", 2.0, -4.0)
	var p_b: Dictionary = RegelnBauen.ort_setzen(s, "sp", 8.0, -4.0)
	Regeln.reisse_ab(s, p_a)
	var p_c: Dictionary = RegelnBauen.ort_setzen(s, "sp", 2.0, -4.0)
	var namen_eindeutig: bool = String(p_b["n"]) != String(p_c["n"])
	s["st"]["mw"] = 20.0
	var gesehene_namen: Dictionary = {}
	for _i: int in range(12):
		var q_x: Dictionary = RegelnBauen.anfrage_erzeugen(s)
		if not q_x.is_empty():
			var qn: String = String(q_x["n"])
			if gesehene_namen.has(qn):
				namen_eindeutig = false
			gesehene_namen[qn] = true

	_bericht(
		"R4 Kleinigkeiten: spannweite, 58 Skill-Erklaersaetze, kartenabhaengige Meilensteine & eindeutige Namen",
		sp_ok and alle_wirkung and smart_ok and not hat_unmoeglich and hat_12 and namen_eindeutig,
		"erz=%.1f..%.1f verb=%.1f..%.1f ms=%d" % [float(erz["sicher"]), float(erz["hoechst"]), float(verb["mindest"]), float(verb["hoechst"]), ms_buchtal.size()]
	)


func _pruefe_r5_import_und_abregelung() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 30000.0

	# 1. Start-Netzanschluss steht im Startfeld und ist mit akw verbunden (4 MW Import, 5 MW Export)
	var na0: Dictionary = Regeln.netzanschluss(s)
	var hat_start_netz: bool = (
		s["sites"].has("netz_start")
		and absf(float(na0["import_max"]) - 4.0) < 0.05
		and absf(float(na0["export_max"]) - 5.0) < 0.05
		and (na0["wege"] as Array).size() == 1
		and (na0["ausbau"] as Dictionary).has("moeglich")
	)

	# 2. Alter Spielstand ohne netz_start bekommt ihn automatisch beim Migrieren
	var s_alt: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	(s_alt["sites"] as Dictionary).erase("netz_start")
	s_alt["lines"] = []
	s_alt.erase("netz_migriert")
	RegelnHandel.stelle_netzanschluss_sicher(s_alt)
	var alt_migriert: bool = s_alt["sites"].has("netz_start") and (s_alt["lines"] as Array).size() == 1

	# 3. Import teurer als eigener Strom, Export immer deutlich guenstiger als Import (kein Arbitrage)
	var wx_t: Dictionary = {"wind": [], "sun": 0.7, "cold": 1.0}
	for _i: int in range(24):
		(wx_t["wind"] as Array).append(0.45)
	var preise_ok: bool = true
	for h_p: int in [2, 8, 13, 19]:
		var pi_h: float = RegelnNetz._import_preis(s, h_p, 3, wx_t)
		var pe_h: float = RegelnNetz._export_preis(s, h_p, 3, wx_t)
		if pi_h <= 150.0 or pe_h >= pi_h - 10.0 or pe_h > 110.0:
			preise_ok = false

	# 4. Kapazitaets-Ausbau ueber Importvertrag, boerse-Skill und Ausbau netz -> netz_m
	var vt_liste: Array[Dictionary] = Regeln.importvertraege(s)
	var vt_ok: bool = vt_liste.size() >= 3 and Regeln.schliesse_importvertrag(s, "verbund_klein")
	var na1: Dictionary = Regeln.netzanschluss(s)
	s["sk"]["boerse"] = 1
	var na2: Dictionary = Regeln.netzanschluss(s)
	var ausb_ok: bool = bool((na2["ausbau"] as Dictionary)["moeglich"]) and Regeln.baue_aus(s, s["sites"]["netz_start"])
	for _m: int in range(4):
		Regeln.monat_weiter(s)
	var na3: Dictionary = Regeln.netzanschluss(s)
	var kap_steigt: bool = (
		vt_ok
		and float(na1["import_max"]) > float(na0["import_max"]) + 2.5
		and float(na2["import_max"]) > float(na1["import_max"]) + 1.5
		and ausb_ok and String(s["sites"]["netz_start"]["k"]) == "netz_m"
		and float(na3["import_max"]) >= 12.0
	)

	# 5. Steuerbare Abregelung (zuerst vs zuletzt) & Stundenbilanz geht exakt auf
	var s_ab: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_ab["cash"] = 30000.0
	var w_a: Dictionary = RegelnBauen.ort_setzen(s_ab, "wind", -14.0, -8.0)
	var w_b: Dictionary = RegelnBauen.ort_setzen(s_ab, "wind", -4.0, -10.0)
	w_a["q"] = 1.0
	w_b["q"] = 1.0
	for lx: Dictionary in [
		Regeln.baue_leitung(s_ab, "akw", "alt", 0),
		Regeln.baue_leitung(s_ab, String(w_a["id"]), "akw", 0),
		Regeln.baue_leitung(s_ab, String(w_b["id"]), "akw", 0),
	]:
		if not lx.is_empty():
			lx["st"] = "ok"
	s_ab["sites"]["alt"]["on"] = 1
	s_ab["proj"] = []
	var set_zuerst: bool = Regeln.setze_abregelung(s_ab, String(w_a["id"]), "zuerst")
	var set_zuletzt: bool = Regeln.setze_abregelung(s_ab, String(w_b["id"]), "zuletzt")
	var wx_stark: Dictionary = {"wind": [], "sun": 0.9, "cold": 1.0}
	for _h: int in range(24):
		(wx_stark["wind"] as Array).append(0.95)
	var d_ab: Dictionary = RegelnNetz.rechne_tag(s_ab, 4, wx_stark)
	var gen_a: float = float((d_ab["gen"][String(w_a["id"])] as Array)[12])
	var gen_b: float = float((d_ab["gen"][String(w_b["id"])] as Array)[12])
	var abregel_ok: bool = set_zuerst and set_zuletzt and gen_b > gen_a + 0.5 and float((d_ab["lost"] as Array)[12]) > 0.5
	# Bilanz in jeder Stunde exakt: Quellen + Import == Geliefert + Export + Laden
	var bilanz_exakt: bool = true
	for h_b: int in range(24):
		var q_sum: float = 0.0
		for qk: String in RegelnDaten.QUELLEN:
			q_sum += float((d_ab[qk] as Array)[h_b])
		var abn_sum: float = float((d_ab["srv"] as Array)[h_b]) + float((d_ab["exp"] as Array)[h_b]) + float((d_ab["chg"] as Array)[h_b])
		if absf(q_sum - abn_sum) > 0.02:
			bilanz_exakt = false

	_bericht(
		"R5 Import & Abregelung: Start-Netzanschluss, Migration, Vertraege, Ausbau & Abregeln",
		hat_start_netz and alt_migriert and preise_ok and kap_steigt and abregel_ok and bilanz_exakt,
		"imp=%.1f->%.1f->%.1f genA=%.1f genB=%.1f" % [float(na0["import_max"]), float(na1["import_max"]), float(na3["import_max"]), gen_a, gen_b]
	)


func _pruefe_r5_stromdaten_und_ertrag() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 50000.0
	var w1: Dictionary = RegelnBauen.ort_setzen(s, "wind", -14.0, -8.0)
	var b1: Dictionary = RegelnBauen.ort_setzen(s, "bat", -10.0, 4.0)
	for paar: Array in [["akw", "alt", 0], [String(w1["id"]), "akw", 0], [String(b1["id"]), "akw", 0], ["alt", "saege", 0]]:
		s["proj"] = []
		var l_x: Dictionary = Regeln.baue_leitung(s, String(paar[0]), String(paar[1]), int(paar[2]))
		if not l_x.is_empty():
			l_x["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["sites"]["saege"]["on"] = 1
	s["proj"] = []

	# 1. strom_jetzt: exakte Felder & Bilanz-Invariante (Quellen + fehlt == Abnehmer) zu jeder (auch krummen) Stunde
	var sj_ok: bool = true
	for h_probe: float in [0.0, 6.5, 12.25, 19.75, 23.5]:
		var sj: Dictionary = Regeln.strom_jetzt(s, h_probe)
		for pflicht: String in ["quellen", "abnehmer", "import", "export", "laden", "fehlt", "abgeregelt", "preis_import", "preis_export"]:
			if not sj.has(pflicht):
				sj_ok = false
		var sum_q: float = 0.0
		for qe: Dictionary in sj["quellen"]:
			sum_q += float(qe["mw"])
		var sum_a: float = 0.0
		for ae: Dictionary in sj["abnehmer"]:
			var gr: String = String(ae["gruppe"])
			if not (gr in ["staedte", "industrie", "speicher", "export"]):
				sj_ok = false
			sum_a += float(ae["mw"])
		if absf((sum_q + float(sj["fehlt"])) - sum_a) > 0.02:
			sj_ok = false
	_bericht("R5 Anzeige: strom_jetzt Felder & Bilanz-Invariante (Quellen + fehlt == Abnehmer)", sj_ok)

	# 2. typtage (soa..wic) inkl. mit={ort} und mit={bau}
	var tt0: Dictionary = Regeln.typtage(s)
	var tt_ort: Dictionary = Regeln.typtage(s, {"ort": "muehl"})
	var tt_bau: Dictionary = Regeln.typtage(s, {"bau": "gas"})
	var tt_ok: bool = tt0.size() == 6
	for tk: String in ["soa", "sob", "soc", "wia", "wib", "wic"]:
		if not tt0.has(tk):
			tt_ok = false
			continue
		var te: Dictionary = tt0[tk]
		if not (String(te.get("status", "")) in ["genug", "import", "fehlt"]):
			tt_ok = false
		if (te.get("last", []) as Array).size() != 24 or (te.get("fehlt", []) as Array).size() != 24:
			tt_ok = false
	var last_vor_19: float = float((tt0["wia"]["last"] as Array)[19])
	var last_ort_19: float = float((tt_ort["wia"]["last"] as Array)[19])
	var imp_vor_wia: float = float((tt0["wia"]["import"] as Array)[19])
	var imp_bau_wia: float = float((tt_bau["wia"]["import"] as Array)[19])
	_bericht(
		"R5 Anzeige: typtage (6 Tage, mit={ort} und mit={bau})",
		tt_ok and last_ort_19 > last_vor_19 + 0.5 and imp_bau_wia <= imp_vor_wia,
		"wia19=%.1f->%.1f imp=%.1f->%.1f" % [last_vor_19, last_ort_19, imp_vor_wia, imp_bau_wia]
	)

	# 3. reserve: Netzengpass & Speicher-Abendgrenze (was nicht ankommt, zaehlt nicht; bat zaehlt < Nennleistung)
	var s_res: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_res["cash"] = 50000.0
	var lr0: Dictionary = Regeln.baue_leitung(s_res, "akw", "alt", 0)
	lr0["st"] = "ok"
	s_res["sites"]["alt"]["on"] = 1
	s_res["proj"] = []
	var res_basis: Dictionary = Regeln.reserve(s_res)
	var res_bat: Dictionary = Regeln.reserve(s_res, {"bau": "bat"})
	var bat_zuwachs: float = float(res_bat["eigen"]) - float(res_basis["eigen"])
	# 12-MW-Gas hinter EINER 20-kV-Leitung (8 MW): darf nicht die vollen 12 MW durchreichen!
	var g_eng: Dictionary = RegelnBauen.ort_setzen(s_res, "gas", -12.0, -8.0)
	var l_eng: Dictionary = Regeln.baue_leitung(s_res, String(g_eng["id"]), "akw", 0)
	l_eng["st"] = "ok"
	s_res["proj"] = []
	var res_eng: Dictionary = Regeln.reserve(s_res)
	var engpass_wirkt: bool = float(res_eng["eigen"]) <= 8.05 and float(res_eng["eigen"]) > float(res_basis["eigen"]) + 3.0
	var speicher_ehrlich: bool = bat_zuwachs > 1.0 and bat_zuwachs < 4.5
	_bericht(
		"R5 Anzeige: reserve mit Netzengpass & Speicher-Abendgrenze",
		engpass_wirkt and speicher_ehrlich and res_basis.has("verbrauch_max") and res_basis.has("export_max"),
		"basis=%.2f +bat=+%.2f engpass_eigen=%.2f" % [float(res_basis["eigen"]), bat_zuwachs, float(res_eng["eigen"])]
	)

	# 4. anschlussvorschau, aussenhandel & ortsdaten (Kunde + Kraftwerk ohne Einnahmen)
	var av: Dictionary = Regeln.anschlussvorschau(s, "muehl")
	var av_ok: bool = (
		(av.get("reserve", []) as Array).size() == 2
		and float((av["reserve"] as Array)[1]) < float((av["reserve"] as Array)[0])
		and (av.get("import_mwh", []) as Array).size() == 2
		and (av.get("ergebnis", []) as Array).size() == 2
		and av.has("ohne_strom")
		and float(av.get("kosten", 0.0)) > 0.0
	)
	Regeln.monat_weiter(s)
	var ah: Array[Dictionary] = Regeln.aussenhandel(s)
	var ah_ok: bool = not ah.is_empty() and int(ah[0]["jahr"]) == 1 and ah[0].has("import_mwh") and ah[0].has("export_mwh") and ah[0].has("kosten") and ah[0].has("erloes")
	var od_dorf: Dictionary = Regeln.ortsdaten(s, "alt")
	var od_saege: Dictionary = Regeln.ortsdaten(s, "saege")
	var od_kw: Dictionary = Regeln.ortsdaten(s, "akw")
	var od_ok: bool = (
		String(od_dorf.get("groesse_art", "")) == "einwohner" and int(od_dorf.get("groesse", 0)) > 200
		and (od_dorf.get("kurve", []) as Array).size() == 24 and float(od_dorf.get("zahlt", 0.0)) > 0.0
		and String(od_saege.get("groesse_art", "")) == "beschaeftigte"
		and String(od_kw.get("groesse_art", "")) == "beschaeftigte" and float(od_kw.get("hoechst", 0.0)) > 0.0
		and (od_kw.get("kosten_mwh", {}) as Dictionary).has("summe")
		and not od_kw.has("zahlt") and not od_kw.has("einnahmen")
	)
	_bericht(
		"R5 Anzeige: anschlussvorschau, aussenhandel & ortsdaten",
		av_ok and ah_ok and od_ok,
		"res=%.1f->%.1f alt_einw=%d akw_ko=%.0f" % [float((av["reserve"] as Array)[0]), float((av["reserve"] as Array)[1]), int(od_dorf["groesse"]), float((od_kw["kosten_mwh"] as Dictionary)["summe"])]
	)

	# 5. Getrennte Stromnetze einzeln rechnen
	var s_insel: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_insel["cash"] = 80000.0
	s_insel["own"] = RegelnLand.feld_ids()
	var li0: Dictionary = Regeln.baue_leitung(s_insel, "akw", "alt", 0)
	li0["st"] = "ok"
	s_insel["sites"]["alt"]["on"] = 1
	s_insel["proj"] = []
	var insel_g: Dictionary = RegelnBauen.ort_setzen(s_insel, "gas", 48.0, 2.0)
	var insel_k: Dictionary = RegelnBauen.ort_setzen(s_insel, "saege", 54.0, 2.0)
	insel_k["mw"] = 3.0
	insel_k["on"] = 1
	var li1: Dictionary = Regeln.baue_leitung(s_insel, String(insel_g["id"]), String(insel_k["id"]), 0)
	li1["st"] = "ok"
	s_insel["proj"] = []
	var netz_liste: Array[Dictionary] = Regeln.netze(s_insel)
	var res_n0: Dictionary = Regeln.reserve(s_insel, {}, 0)
	var res_n1: Dictionary = Regeln.reserve(s_insel, {}, 1)
	var sj_n0: Dictionary = Regeln.strom_jetzt(s_insel, 12.0, 0)
	var sj_n1: Dictionary = Regeln.strom_jetzt(s_insel, 12.0, 1)
	var insel_ok: bool = (
		netz_liste.size() == 2
		and absf(float(res_n0["eigen"]) - float(res_n1["eigen"])) > 1.0
		and (float(res_n0["import_max"]) > 0.0) != (float(res_n1["import_max"]) > 0.0)
		and not (sj_n0["abnehmer"] as Array).is_empty()
		and not (sj_n1["abnehmer"] as Array).is_empty()
	)
	_bericht("R5 Anzeige: Getrennte Stromnetze einzeln rechnen", insel_ok, "netze=%d eig=(%.1f, %.1f)" % [netz_liste.size(), float(res_n0["eigen"]), float(res_n1["eigen"])])

	# 6. Keine Doppelzaehlung: Kraftwerke haben 0 Einnahmen & Summe(alle Orte) + Firmenkosten == Monatsergebnis
	var s_er: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_er["cash"] = 80000.0
	s_er["own"] = ["alt", "kueste"]
	var er_w: Dictionary = RegelnBauen.ort_setzen(s_er, "wind", -14.0, -8.0)
	var er_g: Dictionary = RegelnBauen.ort_setzen(s_er, "gas", 6.0, -4.0)
	var er_uw: Dictionary = RegelnBauen.ort_setzen(s_er, "uw", -2.0, -2.0)
	for paar: Array in [
		["akw", "alt", 0], ["alt", "saege", 0], ["alt", "muehl", 0],
		[String(er_w["id"]), "akw", 0], [String(er_uw["id"]), "alt", 0], [String(er_g["id"]), String(er_uw["id"]), 1],
	]:
		s_er["proj"] = []
		var l_e: Dictionary = Regeln.baue_leitung(s_er, String(paar[0]), String(paar[1]), int(paar[2]))
		if not l_e.is_empty():
			l_e["st"] = "ok"
	s_er["sites"]["alt"]["on"] = 1
	s_er["sites"]["saege"]["on"] = 1
	s_er["sites"]["muehl"]["on"] = 1
	Regeln.setze_tarif(s_er, "alt", "gruen")
	s_er["proj"] = []
	var d_mix: Dictionary = RegelnFinanzlage.monatsmix(s_er)
	var erg_monat: float = RegelnNetz.ergebnis(s_er, d_mix)
	var sum_orte: float = 0.0
	var kw_keine_einnahmen: bool = true
	for oid: String in s_er["sites"]:
		var o: Dictionary = s_er["sites"][oid]
		var eo: Dictionary = Regeln.ertrag(s_er, o, d_mix)
		sum_orte += float(eo["netto"])
		if String(eo["art"]) == "erzeuger" and (float(eo["einnahmen"]) != 0.0 or float(eo["netto"]) > 0.0):
			kw_keine_einnahmen = false
	var firmen_n: float = Regeln.firmenkosten_netto(s_er, d_mix)
	var diff_erg: float = absf((sum_orte + firmen_n) - erg_monat)
	_bericht(
		"R5 Ertrag: Keine Doppelzaehlung & Summe aller Orte + Firmenkosten == Monatsergebnis",
		kw_keine_einnahmen and diff_erg < 0.25,
		"orte=%.1f firma=%.1f erg=%.1f diff=%.3f" % [sum_orte, firmen_n, erg_monat, diff_erg]
	)

	# 7. Tempo mit 20 Feldern und 50 Orten
	var s_big: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_big["cash"] = 200000.0
	var felder_20: Array = ["alt"]
	for fi: int in range(1, 20):
		felder_20.append("f_%d" % fi)
	s_big["own"] = felder_20
	var hub_id: String = "akw"
	var l_big0: Dictionary = Regeln.baue_leitung(s_big, "akw", "alt", 0)
	l_big0["st"] = "ok"
	s_big["sites"]["alt"]["on"] = 1
	var big_uw: Dictionary = {"id": "uw_hub", "k": "uw", "st": "ok", "x": 0.0, "z": 0.0, "f": "alt"}
	s_big["sites"]["uw_hub"] = big_uw
	(s_big["lines"] as Array).append({"id": 9000, "a": "akw", "b": "uw_hub", "v": 0, "d": 12.0, "st": "ok"})
	var next_lid: int = 9001
	for idx: int in range(44):
		var oid: String = "big_%d" % idx
		var f_name: String = felder_20[idx % 20]
		var gx: float = float((idx % 10) * 6 - 24)
		var gz: float = float((idx / 10) * 6 - 12)
		if idx % 3 == 0:
			var k_g: String = "wind_m" if (idx % 6 == 0) else "gas_m"
			s_big["sites"][oid] = {"id": oid, "k": k_g, "st": "ok", "x": gx, "z": gz, "f": f_name, "mw": float(RegelnDaten.ARTEN[k_g]["mw"]), "q": 0.8, "alter": 0.0, "mod": 0}
			(s_big["lines"] as Array).append({"id": next_lid, "a": oid, "b": "uw_hub", "v": 1, "d": 15.0, "st": "ok"})
		else:
			s_big["sites"][oid] = {"id": oid, "k": "fabrik", "st": "ok", "on": 1, "x": gx, "z": gz, "f": f_name, "mw": 2.5, "m": 0}
			(s_big["lines"] as Array).append({"id": next_lid, "a": oid, "b": "uw_hub", "v": 1, "d": 15.0, "st": "ok"})
		next_lid += 1
	s_big["proj"] = []
	var t0: int = Time.get_ticks_usec()
	var _tt_b: Dictionary = Regeln.typtage(s_big)
	var t_tt_kalt: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var _res_kalt: Dictionary = Regeln.reserve(s_big)
	var _sj_kalt: Dictionary = Regeln.strom_jetzt(s_big, 18.5)
	var t1: int = Time.get_ticks_usec()
	var _tt_b2: Dictionary = Regeln.typtage(s_big)
	var _res_b: Dictionary = Regeln.reserve(s_big)
	var _sj_b: Dictionary = Regeln.strom_jetzt(s_big, 18.5)
	var t_warm: float = float(Time.get_ticks_usec() - t1) / 1000.0
	_bericht(
		"R5 Tempo: 20 Felder & %d Orte (typtage kalt < 400 ms, warm < 5 ms)" % (s_big["sites"] as Dictionary).size(),
		t_tt_kalt < 400.0 and t_warm < 5.0,
		"kalt=%.1f ms warm=%.2f ms" % [t_tt_kalt, t_warm]
	)


func _pruefe_r5_notfall() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Kleine Schwankung (< 0,2 MW) loest KEINEN Notfall aus; echter Mangel (>= 0,2 MW fuer >= 1 h) schon
	var s_kl: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_kl["cash"] = 30000.0
	var lk0: Dictionary = Regeln.baue_leitung(s_kl, "akw", "alt", 0)
	lk0["st"] = "ok"
	s_kl["sites"]["alt"]["on"] = 1
	s_kl["proj"] = []
	# alt = 2 MW < akw 2,7 + netz 4,0 -> kein Notfall
	var nf_kein: Variant = Regeln.notfall_pruefen(s_kl)
	var opt_kein: Dictionary = Regeln.notfall_optionen(s_kl)
	# Jetzt alt auf 8,0 MW im Winter (braucht 10,8 MW, Leitung/Supply reicht nicht -> echter Notfall!)
	s_kl["m"] = 10
	s_kl["sites"]["alt"]["mw"] = 8.0
	var nf1: Variant = Regeln.notfall_pruefen(s_kl)
	var nf1_ok: bool = (
		nf_kein == null and not bool(opt_kein["aktiv"])
		and nf1 is Dictionary
		and float((nf1 as Dictionary)["fehlt_mw"]) >= 0.2
		and int((nf1 as Dictionary)["von"]) >= 0 and int((nf1 as Dictionary)["bis"]) > int((nf1 as Dictionary)["von"])
		and not ((nf1 as Dictionary)["orte"] as Array).is_empty()
		and String((nf1 as Dictionary)["ursache"]) != ""
	)

	# 2. Einmal entscheiden je Notfall: Notstrom teuer, sofort, schuetzt Vertrauen; zweiter Aufruf blockiert
	var opt1: Dictionary = Regeln.notfall_optionen(s_kl)
	var ns1: Dictionary = opt1["notstrom"]
	var kasse_vor: float = float(s_kl["cash"])
	var ans_vor: float = float((s_kl["st"] as Dictionary).get("ansehen", 100.0))
	var ns_ok: bool = bool(ns1["moeglich"]) and float(ns1["kosten"]) >= 65.0 and Regeln.notfall_entscheide(s_kl, "notstrom")
	var doppelt_block: bool = not Regeln.notfall_entscheide(s_kl, "notstrom")
	var kasse_nach: float = float(s_kl["cash"])
	var ans_nach: float = float((s_kl["st"] as Dictionary).get("ansehen", 100.0))
	var kein_neu_selber_monat: Variant = Regeln.notfall_pruefen(s_kl)
	var notstrom_ok: bool = (
		ns_ok and doppelt_block
		and kasse_nach < kasse_vor - 60.0
		and absf(ans_nach - ans_vor) < 0.01
		and kein_neu_selber_monat is Dictionary and bool((kein_neu_selber_monat as Dictionary)["entschieden"])
	)

	# 3. Zu grosser Mangel -> Notstrom nicht moeglich (begrenzte Menge), Abschalten kostet Entschaedigung & Vertrauen
	var s_ab: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_ab["cash"] = 30000.0
	s_ab["m"] = 10
	var la0: Dictionary = Regeln.baue_leitung(s_ab, "akw", "alt", 0)
	la0["st"] = "ok"
	s_ab["proj"] = []
	var la1: Dictionary = Regeln.baue_leitung(s_ab, "alt", "muehl", 0)
	la1["st"] = "ok"
	s_ab["sites"]["alt"]["on"] = 1
	s_ab["sites"]["alt"]["mw"] = 18.0
	s_ab["sites"]["muehl"]["on"] = 1
	s_ab["sites"]["muehl"]["mw"] = 4.0
	s_ab["proj"] = []
	Regeln.notfall_pruefen(s_ab)
	var opt_ab: Dictionary = Regeln.notfall_optionen(s_ab)
	var ns_zu_klein: bool = not bool(opt_ab["notstrom"]["moeglich"]) and String(opt_ab["notstrom"]["grund"]) == "grund.notstrom_zu_klein"
	var zu_wenig_wahl: bool = not Regeln.notfall_entscheide(s_ab, "abschalten", ["muehl"])
	var kasse_ab0: float = float(s_ab["cash"])
	var ans_ab0: float = float(s_ab["st"]["ansehen"])
	var ab_ok: bool = Regeln.notfall_entscheide(s_ab, "abschalten", ["alt"])
	var ab_folgen: bool = float(s_ab["cash"]) < kasse_ab0 - 100.0 and float(s_ab["st"]["ansehen"]) < ans_ab0 - 5.0 and int(s_ab["sites"]["alt"].get("ausfaelle", 0)) == 1

	# 4. Wiederholte Ausfaelle -> Kunde kuendigt (Normal bei 3, Hart bei 2) & Hart: Lizenzwarnung (3) + Lizenzverlust (5)
	var s_h: Dictionary = Regeln.neues_spiel(77, 2, "hart")
	s_h["cash"] = 50000.0
	s_h["m"] = 10
	for paar_h: Array in [["akw", "alt"], ["alt", "muehl"], ["alt", "saege"]]:
		s_h["proj"] = []
		var lh_x: Dictionary = Regeln.baue_leitung(s_h, String(paar_h[0]), String(paar_h[1]), 0)
		if not lh_x.is_empty():
			lh_x["st"] = "ok"
	s_h["sites"]["alt"]["on"] = 1
	s_h["sites"]["alt"]["mw"] = 6.0
	s_h["sites"]["muehl"]["on"] = 1
	s_h["sites"]["muehl"]["mw"] = 4.0
	s_h["sites"]["saege"]["on"] = 1
	s_h["sites"]["saege"]["mw"] = 2.0
	s_h["proj"] = []
	var kuendigung_gesehen: bool = false
	var warnung_gesehen: bool = false
	var verlust_gesehen: bool = false
	for runde: int in range(6):
		s_h["m"] = 10 + runde
		s_h["notfall"] = null
		if runde >= 2:
			s_h["sites"]["muehl"]["on"] = 1
			s_h["sites"]["muehl"].erase("gekuendigt")
			s_h["sites"]["muehl"]["mw"] = 8.0
		Regeln.notfall_pruefen(s_h)
		var ev_n: Array = []
		var wahl_orte: Array = ["alt", "muehl"] if bool(s_h["sites"]["alt"].get("on", 0)) else ["muehl", "saege"]
		RegelnNotfall.entscheide(s_h, "abschalten", wahl_orte, ev_n)
		for e_x: Dictionary in ev_n:
			var et: String = String(e_x.get("t", ""))
			if et == "kunde_kuendigt":
				kuendigung_gesehen = true
			elif et == "lizenz_warnung":
				warnung_gesehen = true
			elif et == "lizenz_verlust":
				verlust_gesehen = true
	var hart_ok: bool = (
		kuendigung_gesehen
		and not bool(s_h["sites"]["alt"].get("on", 0))
		and warnung_gesehen
		and verlust_gesehen
		and bool(s_h.get("over", 0))
		and String(s_h.get("over_grund", "")) == "lizenz_verlust"
	)

	_bericht(
		"R5 Notfall: Ausloeser (>=0,2 MW), Notstrom, Abschalten, Kundenkuendigung & Lizenzverlust auf Hart",
		nf1_ok and notstrom_ok and ns_zu_klein and zu_wenig_wahl and ab_ok and ab_folgen and hart_ok,
		"fehlt=%.1f ns=%.0f kuend=%s warn=%s liz=%s" % [float((nf1 as Dictionary).get("fehlt_mw", 0.0)) if nf1 is Dictionary else 0.0, float(ns1.get("kosten", 0.0)), str(kuendigung_gesehen), str(warnung_gesehen), str(verlust_gesehen)]
	)


func _pruefe_r5_einfuehrung() -> void:
	Regeln.lade_karte("buchtal")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var anfragen_j1: int = 0
	var defekte_j1: int = 0
	var stuerme_j1: int = 0
	var flaute_gesehen: bool = false

	# Schritt 1: Altdorf anschliessen -> altes Kraftwerk reicht, Preis > Kosten, sauberer Betrieb
	var l_alt: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	var ev1: Array = Regeln.monat_weiter(s)
	var tt1: Dictionary = Regeln.typtage(s)
	var od_alt: Dictionary = Regeln.ortsdaten(s, "alt")
	var od_akw: Dictionary = Regeln.ortsdaten(s, "akw")
	var schritt1_ok: bool = (
		not l_alt.is_empty()
		and bool(s["sites"]["alt"].get("on", 0))
		and String(tt1["sob"]["status"]) == "genug"
		and float(od_alt["preis"]) > float((od_akw["kosten_mwh"] as Dictionary)["brennstoff"]) + float((od_akw["kosten_mwh"] as Dictionary)["co2"])
	)

	# Schritt 2: Muehlbach & Saegewerk anschliessen -> Strom reicht nicht mehr, Import springt spuerbar ein
	Regeln.baue_leitung(s, "alt", "muehl", 0)
	for _i: int in range(2):
		ev1.append_array(Regeln.monat_weiter(s))
	Regeln.baue_leitung(s, "alt", "saege", 0)
	ev1.append_array(Regeln.monat_weiter(s))
	var tt2: Dictionary = Regeln.typtage(s)
	var d2: Dictionary = Regeln.heute(s)
	var imp2_tag: float = 0.0
	for v: float in tt2["wib"]["import"]:
		imp2_tag += v
	var erg2: float = RegelnNetz.ergebnis(s, RegelnFinanzlage.erwartet_mix(s))
	var schritt2_ok: bool = bool(s["sites"]["muehl"].get("on", 0)) and bool(s["sites"]["saege"].get("on", 0)) and imp2_tag > 2.0 and float(d2["impc"]) > 0.0

	# Schritt 3: Erster Windpark -> Import sinkt sichtbar, Ergebnis steigt
	var wp: Dictionary = Regeln.baue(s, "wind", -14.0, -8.0)
	var l_wp: Dictionary = Regeln.baue_leitung(s, String(wp["id"]), "akw", 0)
	for _i: int in range(3):
		ev1.append_array(Regeln.monat_weiter(s))
		if bool((s["wx"] as Dictionary).get("calm", 0)):
			flaute_gesehen = true
	var tt3: Dictionary = Regeln.typtage(s)
	var imp3_tag: float = 0.0
	for v: float in tt3["wib"]["import"]:
		imp3_tag += v
	var erg3: float = RegelnNetz.ergebnis(s, RegelnFinanzlage.erwartet_mix(s))
	var schritt3_ok: bool = not wp.is_empty() and not l_wp.is_empty() and imp3_tag < imp2_tag * 0.65 and erg3 > erg2

	# Schritt 4: Geplante Flaute -> Import steigt wieder; Wahl zwischen Speicher (bat) und Gas (gas) sofort offen
	if not flaute_gesehen:
		for _i: int in range(5):
			ev1.append_array(Regeln.monat_weiter(s))
			if bool((s["wx"] as Dictionary).get("calm", 0)):
				flaute_gesehen = true
				break
	var d_flaute: Dictionary = Regeln.heute(s)
	var imp_flaute: float = 0.0
	for v: float in d_flaute["imp"]:
		imp_flaute += v
	var bat_moeglich: bool = Regeln.darf_bauen(s, "bat", -14.0, 12.0).is_empty()
	var gas_moeglich: bool = Regeln.darf_bauen(s, "gas", -4.0, -14.0).is_empty()
	var s_bat_probe: Dictionary = s.duplicate(true)
	s_bat_probe["cash"] = 5000.0
	var bat_gebaut: bool = not Regeln.baue(s_bat_probe, "bat", -14.0, 12.0).is_empty()
	var schritt4_ok: bool = flaute_gesehen and imp_flaute > 2.0 and bat_moeglich and gas_moeglich and bat_gebaut

	# Schritt 5: Leitung voll -> erstes Umspannwerk loest den Engpass (ohne spaete Faehigkeit)
	var s_uw: Dictionary = s.duplicate(true)
	s_uw["cash"] = 20000.0
	s_uw["proj"] = []
	var g_e: Dictionary = RegelnBauen.ort_setzen(s_uw, "gas", -4.0, -14.0)
	var l_g20: Dictionary = Regeln.baue_leitung(s_uw, String(g_e["id"]), "akw", 0)
	l_g20["st"] = "ok"
	s_uw["proj"] = []
	var res_vor_uw: Dictionary = Regeln.reserve(s_uw)
	var uw_e: Dictionary = Regeln.baue(s_uw, "uw", -12.0, 10.0)
	var schritt5_ok: bool = not uw_e.is_empty()
	if schritt5_ok:
		uw_e["st"] = "ok"
		s_uw["proj"] = []
		var k_neu: Dictionary = RegelnBauen.ort_setzen(s_uw, "fabrik", 4.0, 12.0)
		k_neu["mw"] = 7.0
		k_neu["on"] = 1
		var res_eng_20: Dictionary = Regeln.reserve(s_uw)
		for paar_u: Array in [[String(g_e["id"]), String(uw_e["id"]), 1], [String(uw_e["id"]), String(k_neu["id"]), 1], [String(uw_e["id"]), "alt", 0]]:
			s_uw["proj"] = []
			var lu: Dictionary = Regeln.baue_leitung(s_uw, String(paar_u[0]), String(paar_u[1]), int(paar_u[2]))
			if not lu.is_empty():
				lu["st"] = "ok"
		s_uw["proj"] = []
		var res_nach_uw: Dictionary = Regeln.reserve(s_uw)
		schritt5_ok = float(res_nach_uw["eigen"]) > float(res_vor_uw["eigen"]) + 3.0 and float(res_nach_uw["reserve"]) > float(res_eng_20["reserve"])

	# Schritt 6: Rest des ersten Jahres bis Monat 12 durchlaufen -> Winter, genau 1 Anfrage, 0 Defekte, 0 Stuerme
	while int(s["m"]) < 12:
		ev1.append_array(Regeln.monat_weiter(s))
	for e_i: Dictionary in ev1:
		var et: String = String(e_i.get("t", ""))
		if et == "anfrage":
			anfragen_j1 += 1
		elif et == "defekt":
			defekte_j1 += 1
		elif et == "sturm":
			stuerme_j1 += 1
	var schritt6_ok: bool = anfragen_j1 == 1 and defekte_j1 == 0 and stuerme_j1 == 0

	_bericht(
		"R5 Einfuehrung: 6 Schritte (Altdorf -> Import -> Wind -> Flaute/Speicher -> UW -> Winter/1 Anfrage, 0 Defekte)",
		schritt1_ok and schritt2_ok and schritt3_ok and schritt4_ok and schritt5_ok and schritt6_ok,
		"s1=%s s2=%s(imp=%.1f) s3=%s(imp=%.1f) s4=%s(fl=%.1f) s5=%s s6=%s(anf=%d def=%d st=%d)" % [
			str(schritt1_ok), str(schritt2_ok), imp2_tag, str(schritt3_ok), imp3_tag,
			str(schritt4_ok), imp_flaute, str(schritt5_ok), str(schritt6_ok), anfragen_j1, defekte_j1, stuerme_j1,
		]
	)


func _pruefe_r5_weniger_auf_einmal() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Mindestens 12 erfundene Namen je Vorlage & alle 6 neuen Modelle (molkerei, baeckerei, tischlerei, papier, moebel, fahrrad)
	var vorlagen_ok: bool = true
	var modelle_gesehen: Dictionary = {}
	for v: Dictionary in RegelnDaten.ANFRAGEN_VORLAGEN_R2:
		var namen: Array = v.get("n", [])
		if namen.size() < 12 or not v.has("modell"):
			vorlagen_ok = false
		var lokal: Dictionary = {}
		for nm: Variant in namen:
			var nms: String = String(nm)
			if lokal.has(nms):
				vorlagen_ok = false
			lokal[nms] = true
		modelle_gesehen[String(v.get("modell", ""))] = true
	for pflicht_m: String in ["molkerei", "baeckerei", "tischlerei", "papier", "moebel", "fahrrad"]:
		if not modelle_gesehen.has(pflicht_m):
			vorlagen_ok = false

	# 2. Keine "Name 2"-Kopien & modell-Feld wird auf Anfrage und gebauten Ort uebertragen
	var s_n: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_n["cash"] = 80000.0
	s_n["own"] = RegelnLand.feld_ids()
	s_n["st"]["mw"] = 30.0
	var keine_kopie: bool = true
	var modell_uebertragen: bool = false
	for _i: int in range(18):
		s_n["ask"] = []
		var qx: Dictionary = RegelnBauen.anfrage_erzeugen(s_n)
		if qx.is_empty():
			continue
		var qname: String = String(qx["n"])
		if qname.ends_with(" 2") or qname.ends_with(" 3"):
			keine_kopie = false
		if not qx.has("modell"):
			keine_kopie = false
		var gesetzt: Dictionary = Regeln.antworte(s_n, String(qx["id"]), 0)
		if not gesetzt.is_empty() and String(gesetzt.get("modell", "")) == String(qx["modell"]):
			modell_uebertragen = true

	# 3. Anfragen-Takt: max. 1 offene Bauplatz-Anfrage & mindestens 8 Monate Abstand
	var s_t: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_t["cash"] = 80000.0
	for paar_t: Array in [["akw", "alt"], ["alt", "muehl"], ["alt", "saege"]]:
		s_t["proj"] = []
		var l_t: Dictionary = Regeln.baue_leitung(s_t, String(paar_t[0]), String(paar_t[1]), 0)
		if not l_t.is_empty():
			l_t["st"] = "ok"
	s_t["sites"]["alt"]["on"] = 1
	s_t["sites"]["muehl"]["on"] = 1
	s_t["sites"]["saege"]["on"] = 1
	s_t["proj"] = []
	var anf_monate: Array[int] = []
	var max_offene_ask: int = 0
	for _m: int in range(36):
		var ev_t: Array = Regeln.monat_weiter(s_t)
		max_offene_ask = maxi(max_offene_ask, (s_t["ask"] as Array).size())
		for et: Dictionary in ev_t:
			if String(et.get("t", "")) == "anfrage":
				anf_monate.append(int(s_t["m"]))
				# Anfrage ablehnen, damit der naechste Takt messbar ist
				Regeln.lehne_ab(s_t, String(et["id"]))
	var abstand_ok: bool = max_offene_ask <= 1 and anf_monate.size() >= 3
	for i: int in range(1, anf_monate.size()):
		if anf_monate[i] - anf_monate[i - 1] < 8:
			abstand_ok = false

	# 4. Hoechstens 1 Defekt pro Monat (und 0 Defekte bei Sturmschaden)
	var s_d: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_d["cash"] = 150000.0
	s_d["m"] = 24
	for gi: int in range(5):
		var gk: Dictionary = RegelnBauen.ort_setzen(s_d, "gas", -14.0 + float(gi) * 6.0, -10.0)
		gk["alter"] = 120.0
	var max_defekte_monat: int = 0
	for _m: int in range(24):
		var ev_d: Array = Regeln.monat_weiter(s_d)
		var def_m: int = 0
		for ed: Dictionary in ev_d:
			if String(ed.get("t", "")) == "defekt":
				def_m += 1
		max_defekte_monat = maxi(max_defekte_monat, def_m)

	_bericht(
		"R5 Weniger auf einmal: >=12 Namen/Art, modell-Feld, >=8 Mon. Takt, max. 1 Ask & max. 1 Defekt/Monat",
		vorlagen_ok and keine_kopie and modell_uebertragen and abstand_ok and max_defekte_monat <= 1,
		"ask_max=%d monate=%s def_max=%d" % [max_offene_ask, str(anf_monate), max_defekte_monat]
	)


func _pruefe_r5_ereignis_und_p90() -> void:
	Regeln.lade_karte("buchtal")

	# 1. ereignisinfo(s, id) fuer alle 5 Ereignisse (krise, hitze, kaelte, sturm, flaute)
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 60000.0
	var g1: Dictionary = RegelnBauen.ort_setzen(s, "gas", 6.0, -4.0)
	var w1: Dictionary = RegelnBauen.ort_setzen(s, "wind", -14.0, -8.0)
	var uw1: Dictionary = RegelnBauen.ort_setzen(s, "uw", -2.0, -2.0)
	for paar: Array in [
		["akw", "alt", 0], ["alt", "muehl", 0], ["alt", "saege", 0],
		[String(w1["id"]), "akw", 0], [String(uw1["id"]), "alt", 0], [String(g1["id"]), String(uw1["id"]), 1],
	]:
		s["proj"] = []
		var l_x: Dictionary = Regeln.baue_leitung(s, String(paar[0]), String(paar[1]), int(paar[2]))
		if not l_x.is_empty():
			l_x["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["sites"]["muehl"]["on"] = 1
	s["sites"]["saege"]["on"] = 1
	s["proj"] = []

	var alle_ev_ok: bool = true
	var krise_w: float = 0.0
	var flaute_w: float = 0.0
	var sturm_w: float = 0.0
	for eid: String in ["krise", "hitze", "kaelte", "sturm", "flaute"]:
		var info: Dictionary = Regeln.ereignisinfo(s, eid)
		for pflicht: String in ["wirkung_monat", "dauer", "ursachen", "massnahmen"]:
			if not info.has(pflicht):
				alle_ev_ok = false
		if int(info.get("dauer", 0)) < 1 or (info.get("ursachen", []) as Array).is_empty() or (info.get("massnahmen", []) as Array).is_empty():
			alle_ev_ok = false
		if eid == "krise":
			krise_w = float(info["wirkung_monat"])
		elif eid == "flaute":
			flaute_w = float(info["wirkung_monat"])
		elif eid == "sturm":
			sturm_w = float(info["wirkung_monat"])
	_bericht(
		"R5 Ereignisinfo: krise, hitze, kaelte, sturm & flaute spielerbezogen",
		alle_ev_ok and krise_w < -5.0 and flaute_w < -5.0 and sturm_w < -10.0,
		"krise=%.1f flaute=%.1f sturm=%.1f" % [krise_w, flaute_w, sturm_w]
	)

	# 2. P90-Projektkredit (abschaltbar ueber ideen.json -> projektkredit_p90)
	var s_p: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_p["cash"] = 20000.0
	# Wind-Standort mit moderater Guete suchen, bei dem P90 vs P50 den Kreditbetrag klar unterscheidet
	var wx_p: float = 6.0
	var wz_p: float = 12.0
	RegelnIdeen.setze_test_schalter({"projektkredit_p90": true})
	var ang_p90: Dictionary = Regeln.projektangebot(s_p, "wind", wx_p, wz_p)
	RegelnIdeen.setze_test_schalter({"projektkredit_p90": false})
	var ang_p50: Dictionary = Regeln.projektangebot(s_p, "wind", wx_p, wz_p)
	RegelnIdeen.setze_test_schalter({})
	var p90_ok: bool = (
		bool(ang_p90.get("p90_aktiv", false))
		and not bool(ang_p50.get("p90_aktiv", true))
		and float(ang_p90.get("ertrag_schwach", 0.0)) < float(ang_p90.get("ertrag_normal", 0.0))
		and absf(float(ang_p90.get("ertrag", 0.0)) - float(ang_p90.get("ertrag_schwach", 0.0))) < 0.05
		and absf(float(ang_p50.get("ertrag", 0.0)) - float(ang_p50.get("ertrag_normal", 0.0))) < 0.05
		and float(ang_p90.get("betrag", 0.0)) <= float(ang_p50.get("betrag", 0.0))
		and bool(ang_p90.get("moeglich", false))
	)
	_bericht(
		"R5 Idee Projektkredit P90: Betrag nach P90, normal/schwach & abschaltbar",
		p90_ok,
		"p90=%.0f(ertr=%.1f) p50=%.0f(ertr=%.1f)" % [float(ang_p90["betrag"]), float(ang_p90["ertrag_schwach"]), float(ang_p50["betrag"]), float(ang_p90["ertrag_normal"])]
	)


func _pruefe_r5_notfall_feinschliff() -> void:
	Regeln.lade_karte("buchtal")

	# 1. Notfall-Ursache: "flaute" NUR bei echtem Windmangel als Ursache, nie bei voller Leitung oder Sturm
	var s_eng: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_eng["cash"] = 60000.0
	s_eng["m"] = 22
	var g_eng: Dictionary = RegelnBauen.ort_setzen(s_eng, "gas", -12.0, -8.0)
	var l_g: Dictionary = Regeln.baue_leitung(s_eng, String(g_eng["id"]), "akw", 0)
	var l_a: Dictionary = Regeln.baue_leitung(s_eng, "akw", "alt", 0)
	l_g["st"] = "ok"
	l_a["st"] = "ok"
	s_eng["sites"]["alt"]["on"] = 1
	s_eng["sites"]["alt"]["mw"] = 10.5
	s_eng["proj"] = []
	var w_flau: Array[float] = []
	w_flau.resize(24)
	w_flau.fill(0.02)
	s_eng["wx"] = {"wind": w_flau, "sun": 0.5, "cold": 1.0, "calm": 1}
	# Genug Leistung (gas 12 + akw 3 + netz 4 = 19 MW > 10,5 MW), aber 20-kV-Leitung akw->alt fasst nur 8 MW -> engpass!
	var nf_eng: Variant = Regeln.notfall_pruefen(s_eng)
	var u_eng: String = String((nf_eng as Dictionary).get("ursache", "")) if nf_eng is Dictionary else ""

	# Sturm mit gleichzeitig wenig Wind -> sturm (nicht flaute!)
	var s_st_w: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_st_w["m"] = 19
	var l_st: Dictionary = Regeln.baue_leitung(s_st_w, "akw", "alt", 0)
	l_st["st"] = "ok"
	s_st_w["sites"]["alt"]["on"] = 1
	s_st_w["sites"]["alt"]["mw"] = 2.0
	s_st_w["proj"] = []
	s_st_w["wx"] = {"wind": w_flau, "sun": 0.6, "cold": 1.0, "calm": 1, "storm": 16}
	s_st_w["hit"] = {"ids": [int(l_st["id"])], "sofort": [], "h": 16}
	var nf_stw: Variant = Regeln.notfall_pruefen(s_st_w)
	var u_stw: String = String((nf_stw as Dictionary).get("ursache", "")) if nf_stw is Dictionary else ""

	# Echte Flaute: Windparks fehlen als Grund fuer fehlende MW (genug Leitungskapazitaet via UW/110 kV)
	var s_fl: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_fl["cash"] = 60000.0
	s_fl["m"] = 22
	var wp1: Dictionary = RegelnBauen.ort_setzen(s_fl, "wind", -14.0, -8.0)
	var wp2: Dictionary = RegelnBauen.ort_setzen(s_fl, "wind", -10.0, -14.0)
	var uw_fl: Dictionary = RegelnBauen.ort_setzen(s_fl, "uw", -2.0, -2.0)
	var k_fl: Dictionary = RegelnBauen.ort_setzen(s_fl, "fabrik", 4.0, 10.0)
	k_fl["mw"] = 9.5
	k_fl["on"] = 1
	for paar_fl: Array in [
		[String(wp1["id"]), String(uw_fl["id"]), 0],
		[String(wp2["id"]), String(uw_fl["id"]), 0],
		["akw", String(uw_fl["id"]), 0],
		[String(uw_fl["id"]), String(k_fl["id"]), 1],
	]:
		s_fl["proj"] = []
		var lf: Dictionary = Regeln.baue_leitung(s_fl, String(paar_fl[0]), String(paar_fl[1]), int(paar_fl[2]))
		if not lf.is_empty():
			lf["st"] = "ok"
	s_fl["proj"] = []
	s_fl["wx"] = {"wind": w_flau, "sun": 0.4, "cold": 1.1, "calm": 1}
	var nf_fl: Variant = Regeln.notfall_pruefen(s_fl)
	var u_fl: String = String((nf_fl as Dictionary).get("ursache", "")) if nf_fl is Dictionary else ""

	_bericht(
		"R5 Notfall-Ursache: flaute nur bei echtem Windmangel, nicht bei voller Leitung oder Sturm",
		u_eng == "engpass" and u_stw == "sturm" and u_fl == "flaute",
		"engpass=%s sturm=%s flaute=%s" % [u_eng, u_stw, u_fl]
	)

	# 2. Nach Sturm um Mitternacht kein zweiter Notfall ("engpass"), solange dieselbe Leitung repariert wird
	var s_st2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_st2["cash"] = 20000.0
	s_st2["m"] = 19
	var l_einz: Dictionary = Regeln.baue_leitung(s_st2, "akw", "alt", 0)
	l_einz["st"] = "ok"
	s_st2["sites"]["alt"]["on"] = 1
	s_st2["sites"]["alt"]["mw"] = 2.5
	s_st2["proj"] = []
	s_st2["hit"] = {"ids": [int(l_einz["id"])], "sofort": [], "h": 16}
	var nf_st_1: Variant = Regeln.notfall_pruefen(s_st2)
	var st1_ok: bool = nf_st_1 is Dictionary and String((nf_st_1 as Dictionary).get("ursache", "")) == "sturm"
	var entsch_ok: bool = Regeln.notfall_entscheide(s_st2, "notstrom")
	# Mitternacht ohne abgeschlossene Reparatur -> Leitung liegt noch ("aus"), erste Entscheidung gilt weiter!
	Regeln.monat_weiter(s_st2)
	var l_aus_noch: bool = String(l_einz["st"]) == "aus"
	var nf_mitternacht: Variant = s_st2.get("notfall", null)
	var nf_erneut: Variant = Regeln.notfall_pruefen(s_st2)
	var weiter_ok: bool = (
		l_aus_noch
		and nf_mitternacht is Dictionary
		and String((nf_mitternacht as Dictionary).get("ursache", "")) == "sturm"
		and bool((nf_mitternacht as Dictionary).get("entschieden", false))
		and String((nf_mitternacht as Dictionary).get("wahl", "")) == "notstrom"
		and nf_erneut is Dictionary
		and String((nf_erneut as Dictionary).get("ursache", "")) == "sturm"
		and bool((nf_erneut as Dictionary).get("entschieden", false))
	)
	# Jetzt reparieren -> nach Monatswechsel steht die Leitung wieder und der Notfall ist vorbei
	var rep_ok: bool = Regeln.repariere(s_st2, l_einz)
	Regeln.monat_weiter(s_st2)
	var danach_frei: bool = String(l_einz["st"]) == "ok" and s_st2.get("notfall", null) == null
	_bericht(
		"R5 Notfall nach Sturm: Ursache bleibt sturm und erste Entscheidung gilt bis Leitung steht",
		st1_ok and entsch_ok and weiter_ok and rep_ok and danach_frei,
		"u_mitternacht=%s ents=%s danach_ok=%s" % [
			String((nf_mitternacht as Dictionary).get("ursache", "")) if nf_mitternacht is Dictionary else "null",
			str(bool((nf_mitternacht as Dictionary).get("entschieden", false))) if nf_mitternacht is Dictionary else "false",
			str(danach_frei),
		]
	)

	# 3. warn_nah (und warn) kommen in R2 erst ab Jahr 3 (vor geplantem Sturm); netz_start-Radius passt
	var s_w: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_w["cash"] = 30000.0
	var lw1: Dictionary = Regeln.baue_leitung(s_w, "akw", "alt", 0)
	var lw2: Dictionary = Regeln.baue_leitung(s_w, "alt", "muehl", 0)
	lw1["st"] = "ok"
	lw2["st"] = "ok"
	s_w["proj"] = []
	var warn_j1: int = 0
	var warn_nah_j1: int = 0
	var warn_j3: int = 0
	var warn_nah_j3: int = 0
	for _i: int in range(32):
		var ev_w: Array = Regeln.monat_weiter(s_w)
		var m_jetzt: int = int(s_w["m"])
		for ew: Dictionary in ev_w:
			var tw: String = String(ew.get("t", ""))
			if m_jetzt < 24:
				if tw == "warn":
					warn_j1 += 1
				elif tw == "warn_nah":
					warn_nah_j1 += 1
			else:
				if tw == "warn":
					warn_j3 += 1
				elif tw == "warn_nah":
					warn_nah_j3 += 1
	var netz_r_ok: bool = (
		is_equal_approx(float(RegelnDaten.ARTEN["netz"]["r"]), 2.5)
		and is_equal_approx(float(RegelnDaten.ARTEN["netz_m"]["r"]), 3.5)
		and is_equal_approx(float(RegelnDaten.ARTEN["netz_g"]["r"]), 4.6)
		and s_w["sites"].has("netz_start")
		and not RegelnDaten.leitungen_von(s_w, "netz_start").is_empty()
	)
	_bericht(
		"R5 Warnungen & Netzradius: Kein warn/warn_nah in Jahr 1-2, erst vor Sturm ab Jahr 3; netz_start gesetzt",
		warn_j1 == 0 and warn_nah_j1 == 0 and warn_j3 >= 1 and warn_nah_j3 >= 1 and netz_r_ok,
		"j12=(%d,%d) j3=(%d,%d) r=(%.1f,%.1f,%.1f)" % [
			warn_j1, warn_nah_j1, warn_j3, warn_nah_j3,
			float(RegelnDaten.ARTEN["netz"]["r"]),
			float(RegelnDaten.ARTEN["netz_m"]["r"]),
			float(RegelnDaten.ARTEN["netz_g"]["r"]),
		]
	)


func _pruefe_r6_abschnitt1() -> void:
	# 1. buchtal2.json: R=50, Name "Buchtal", skalierte Orte/Fluss/Vorkommen, 5 Wasserstellen im Hochtal
	Regeln.lade_karte("buchtal2")
	var k2: Dictionary = Regeln.karte()
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2["cash"] = 80000.0
	var karte_ok: bool = (
		String(k2.get("id", "")) == "buchtal2"
		and String(k2.get("name", "")) == "Buchtal"
		and is_equal_approx(float(k2.get("R", 0.0)), 50.0)
		and (k2.get("felder", {}) as Dictionary).size() == 5
		and (k2.get("orte", []) as Array).size() == 13
		and s2["sites"].has("netz_start")
		and not RegelnDaten.leitungen_von(s2, "netz_start").is_empty()
	)
	var orte_land_ok: bool = true
	for o_v: Variant in k2.get("orte", []):
		var o: Dictionary = o_v
		var fb: Variant = Regeln.feld_bei(float(o["x"]), float(o["z"]))
		if String(fb) != String(o["f"]):
			orte_land_ok = false
	var v_rev: Dictionary = Regeln.vorkommen(87.5, 9.375)
	var v_berg: Dictionary = Regeln.vorkommen(37.5, 84.375)
	var v_bucht: Dictionary = Regeln.vorkommen(-53.125, -84.375)
	var vork_ok: bool = float(v_rev["braunkohle"]) >= 0.95 and float(v_berg["waerme"]) >= 0.95 and float(v_bucht["oel"]) >= 0.90
	_bericht(
		"R6.1 Karte buchtal2: R=50, Felder/Orte, Netzanschluss & skalierte Vorkommen",
		karte_ok and orte_land_ok and vork_ok,
		"R=%.0f braun=%.2f waerme=%.2f oel=%.2f" % [float(k2.get("R", 0.0)), float(v_rev["braunkohle"]), float(v_berg["waerme"]), float(v_bucht["oel"])]
	)

	# 2. Spannungen in R2: Reichweiten 32 / 100 / 235 km, Kosten & Verluste je km / 1.5625
	var sp2: Array = Regeln.spannungen(s2)
	var sp2_ohne: Array = Regeln.spannungen()
	var sp_ok: bool = (
		is_equal_approx(float(sp2[0]["max"]), 32.0)
		and is_equal_approx(float(sp2[1]["max"]), 100.0)
		and is_equal_approx(float(sp2[2]["max"]), 235.0)
		and is_equal_approx(float(sp2_ohne[0]["max"]), 32.0)
		and is_equal_approx(float(sp2[0]["c"]), 6.0 / 1.5625)
		and is_equal_approx(float(sp2[1]["loss"]), 0.0009 / 1.5625)
	)
	var pl_alt: Dictionary = Regeln.plane_leitung(s2, "akw", "alt", 0)
	var pl_ok: bool = String(pl_alt.get("e", "")) == "" and float(pl_alt.get("d", 0.0)) > 20.5 and float(pl_alt.get("d", 0.0)) <= 32.0
	_bericht(
		"R6.1 Spannungen R2: 32/100/235 km, Kosten & Verluste skaliert",
		sp_ok and pl_ok,
		"max=(%.0f,%.0f,%.0f) akw-alt=%.1f km c=%.0f" % [float(sp2[0]["max"]), float(sp2[1]["max"]), float(sp2[2]["max"]), float(pl_alt.get("d", 0.0)), float(pl_alt.get("c", 0.0))]
	)

	# 3. Wasserstellen & klare Baugruende fuer Wasserkraft
	var ws_gesperrt: Array = Regeln.wasserstellen(s2)
	var g_altdorf: String = Regeln.darf_bauen(s2, "wasser", -6.0, -6.0)
	var g_fluss_alt: String = Regeln.darf_bauen(s2, "wasser", 42.0, -2.0)
	s2["own"].append("berg")
	var ws_frei: Array = Regeln.wasserstellen(s2)
	var groessen_seen: Dictionary = {}
	var ws_geom_ok: bool = ws_frei.size() >= 4 and ws_frei.size() <= 6
	for wi: int in range(ws_frei.size()):
		var w: Dictionary = ws_frei[wi]
		groessen_seen[String(w["groesse"])] = true
		if not bool(w["frei"]) or String(Regeln.feld_bei(float(w["x"]), float(w["z"]))) != "berg" or Regeln.fluss_abstand(float(w["x"]), float(w["z"])) > 2.5:
			ws_geom_ok = false
		for wj: int in range(wi + 1, ws_frei.size()):
			var w2: Dictionary = ws_frei[wj]
			if RegelnLand.hypot(float(w["x"]) - float(w2["x"]), float(w["z"]) - float(w2["z"])) < 14.0:
				ws_geom_ok = false
	var g_berg_neben: String = Regeln.darf_bauen(s2, "wasser", 25.0, 75.0)
	var w_mittel: Dictionary = {}
	for w: Dictionary in ws_frei:
		if String(w["groesse"]) == "wasser_m":
			w_mittel = w
			break
	var gebaut_w: Dictionary = Regeln.baue(s2, "wasser", float(w_mittel["x"]), float(w_mittel["z"])) if not w_mittel.is_empty() else {}
	var ws_nach: Array = Regeln.wasserstellen(s2)
	var mittel_belegt: bool = false
	for w: Dictionary in ws_nach:
		if String(w["id"]) == String(w_mittel.get("id", "")) and not bool(w["frei"]):
			mittel_belegt = true
	var ws_ok: bool = (
		ws_geom_ok
		and groessen_seen.has("wasser") and groessen_seen.has("wasser_m") and groessen_seen.has("wasser_g")
		and g_altdorf == "grund.nur_wasserstelle"
		and g_fluss_alt == "grund.nur_wasserstelle"
		and g_berg_neben == "grund.nur_wasserstelle"
		and not bool(ws_gesperrt[0]["frei"])
		and not gebaut_w.is_empty()
		and String(gebaut_w["k"]) == "wasser_m"
		and mittel_belegt
	)
	_bericht(
		"R6.1 Wasserstellen & Baugründe: 5 Stellen im Hochtal, nur dort baubar, Groesse vom Fluss",
		ws_ok,
		"stellen=%d alt=%s berg=%s gebaut=%s" % [ws_frei.size(), g_altdorf, g_berg_neben, String(gebaut_w.get("k", ""))]
	)

	# 4. Nordland ebenfalls auf R=50 skaliert mit Wasserstellen
	Regeln.lade_karte("nordland")
	var kn: Dictionary = Regeln.karte()
	var sn: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	sn["own"].append("hoch")
	var wsn: Array = Regeln.wasserstellen(sn)
	var nord_ok: bool = is_equal_approx(float(kn.get("R", 0.0)), 50.0) and wsn.size() >= 4 and bool(wsn[0]["frei"])
	_bericht("R6.1 Nordland: R=50 & Wasserstellen im Hochgebirge", nord_ok, "R=%.0f wasserstellen=%d" % [float(kn.get("R", 0.0)), wsn.size()])
	Regeln.lade_karte("buchtal2")


func _pruefe_r6_abschnitt2() -> void:
	Regeln.lade_karte("buchtal2")
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 120000.0
	s["own"] = ["alt", "kueste", "revier", "bucht"]

	# 1. bauarten(s) ersetzt wind/solar/off + _m/_g durch windpark/solarpark/seepark
	var ba: Array[String] = Regeln.bauarten(s)
	var ba_ok: bool = (
		ba.has("windpark") and ba.has("solarpark") and ba.has("seepark") and ba.has("tagebau") and ba.has("wasser")
		and not ba.has("wind") and not ba.has("wind_m") and not ba.has("solar") and not ba.has("off") and not ba.has("wasser_m")
	)

	# 2. parkzellen + Leitung darf ueber Flaeche laufen + Zusammenhangspruefung
	var l_ueber: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	l_ueber["st"] = "ok"
	s["proj"] = []
	var zellen: Array = Regeln.parkzellen(s, "windpark", 6.0, 20.0, 14.0)
	var freie: Array = []
	for z: Dictionary in zellen:
		if bool(z["frei"]):
			freie.append(z)
	# Suche 3 zusammenhaengende freie Zellen + 1 getrennte Zelle
	var z_map: Dictionary = {}
	for z: Dictionary in freie:
		z_map[String(z["id"])] = z
	var gruppe: Array = []
	var erweiterung: Array = []
	var getrennt: String = ""
	for z: Dictionary in freie:
		var cid: String = String(z["id"])
		var qr: Array[int] = RegelnParks._id_zu_qr(cid)
		var nb_frei: Array = []
		for nb: Array in RegelnParks.NACHBARN:
			var nid: String = "%d,%d" % [qr[0] + int(nb[0]), qr[1] + int(nb[1])]
			if z_map.has(nid):
				nb_frei.append(nid)
		if nb_frei.size() >= 3:
			gruppe = [cid, nb_frei[0], nb_frei[1]]
			erweiterung = [nb_frei[2]]
			break
	for z: Dictionary in freie:
		var cid: String = String(z["id"])
		if not gruppe.has(cid) and not erweiterung.has(cid):
			var test_g: Array = gruppe.duplicate()
			test_g.append_array(erweiterung)
			test_g.append(cid)
			if not RegelnParks._ist_zusammenhaengend(test_g):
				getrennt = cid
				break
	var vor_ok: Dictionary = Regeln.park_vorschau(s, "windpark", gruppe)
	var vor_getr: Dictionary = Regeln.park_vorschau(s, "windpark", [gruppe[0], getrennt])
	var vor_felder: bool = (
		vor_ok.has("grund") and vor_ok.has("pacht_monat") and vor_ok.has("hoechst_mw")
		and vor_ok.has("anlagen_max") and vor_ok.has("mwh_jahr") and vor_ok.has("kosten_je_anlage")
	)
	var vor_test_ok: bool = (
		ba_ok and vor_felder and String(vor_ok["grund"]).is_empty()
		and int(vor_ok["anlagen_max"]) == 3 and is_equal_approx(float(vor_ok["hoechst_mw"]), 6.0)
		and String(vor_getr["grund"]) == "grund.flaeche_nicht_zusammenhaengend"
	)
	_bericht(
		"R6.2 Park-Vorschau & Bauarten: Sechsecke, Zusammenhang & Felder exakt",
		vor_test_ok,
		"frei=%d mw=%.1f pacht=%.1f getr=%s" % [freie.size(), float(vor_ok["hoechst_mw"]), float(vor_ok["pacht_monat"]), String(vor_getr["grund"])]
	)

	# 3. Park anlegen, erweitern, Anlagen nach Guete bauen, Strom & Ertrags-Invariante pruefen
	var wp: Dictionary = Regeln.lege_park_an(s, "windpark", gruppe)
	var erw_ok: String = Regeln.erweitere_park(s, String(wp["id"]), erweiterung)
	var erw_getr: String = Regeln.erweitere_park(s, String(wp["id"]), [getrennt])
	var bau_g: String = Regeln.baue_anlagen(s, String(wp["id"]), 2)
	# Best-Guete-Pruefung: die 2 gebauten Zellen muessen die hoechste Guete haben
	var bau_gueten: Array[float] = []
	var frei_gueten: Array[float] = []
	for zc: Dictionary in wp["zellen"]:
		if String(zc["st"]) == "bau":
			bau_gueten.append(float(zc["guete"]))
		elif String(zc["st"]) == "frei":
			frei_gueten.append(float(zc["guete"]))
	var guete_sort_ok: bool = bau_gueten.size() == 2 and frei_gueten.size() == 2 and minf(bau_gueten[0], bau_gueten[1]) >= maxf(frei_gueten[0], frei_gueten[1]) - 1e-6
	# Fertigbauen & ans Netz haengen
	for _m: int in range(2):
		Regeln.monat_weiter(s)
	var l_wp: Dictionary = Regeln.baue_leitung(s, String(wp["id"]), "alt", 0)
	l_wp["st"] = "ok"
	s["proj"] = []
	var d_wp: Dictionary = RegelnFinanzlage.monatsmix(s, Regeln.heute(s))
	var ort_sum: float = 0.0
	for sid: String in s["sites"]:
		ort_sum += float(Regeln.ertrag(s, s["sites"][sid], d_wp)["netto"])
	var firma_n: float = Regeln.firmenkosten_netto(s, d_wp)
	var erg_m: float = Regeln.ergebnis(s, d_wp)
	var diff_inv: float = absf(ort_sum + firma_n - erg_m)
	# Entwicklung wind_m macht neue Anlagen staerker (3,2 MW statt 2,0 MW) & Modernisierung repowert ganzen Park
	s["sk"]["rotor1"] = 1
	s["sk"]["wind_m"] = 1
	var bau_g2: String = Regeln.baue_anlagen(s, String(wp["id"]), 1)
	for _m: int in range(2):
		Regeln.monat_weiter(s)
	var mw_nach_ausbau: float = float(wp["mw"]) # 2*2.0 + 1*3.2 = 7.2 MW
	wp["alter"] = 180.0
	var mod_ok: bool = Regeln.modernisiere(s, wp)
	for _m: int in range(3):
		Regeln.monat_weiter(s)
	var mw_nach_mod: float = float(wp["mw"]) # 3*3.2 = 9.6 MW
	var park_bau_ok: bool = (
		not wp.is_empty() and wp.has("anschluss") and (wp["zellen"] as Array).size() == 4
		and erw_ok.is_empty() and erw_getr == "grund.flaeche_nicht_zusammenhaengend"
		and bau_g.is_empty() and bau_g2.is_empty() and guete_sort_ok
		and diff_inv < 0.01
		and is_equal_approx(mw_nach_ausbau, 7.2)
		and mod_ok and is_equal_approx(mw_nach_mod, 9.6) and float(wp["alter"]) < 5.0
	)
	_bericht(
		"R6.2 Park anlegen, erweitern, ausbauen & als Ganzes modernisieren",
		park_bau_ok,
		"mw=%.1f->%.1f diff=%.3f" % [mw_nach_ausbau, mw_nach_mod, diff_inv]
	)

	# 4. Tagebau als Flaeche graebt Zelle fuer Zelle weiter und hinterlaesst "leer"-Loch; Seepark auf Meer
	s["sk"]["tagebau_sk"] = 1
	s["sk"]["off"] = 1
	var tb_zellen: Array = Regeln.parkzellen(s, "tagebau", 87.5, 9.375, 14.0)
	var tb_ids: Array = []
	var tb_map: Dictionary = {}
	for z: Dictionary in tb_zellen:
		if bool(z["frei"]):
			tb_map[String(z["id"])] = z
	for cid: String in tb_map:
		var qr: Array[int] = RegelnParks._id_zu_qr(cid)
		for nb: Array in RegelnParks.NACHBARN:
			var nid: String = "%d,%d" % [qr[0] + int(nb[0]), qr[1] + int(nb[1])]
			if tb_map.has(nid):
				tb_ids = [cid, nid]
				break
		if not tb_ids.is_empty():
			break
	var tb: Dictionary = Regeln.lege_park_an(s, "tagebau", tb_ids)
	var tb_bau: String = Regeln.baue_anlagen(s, String(tb["id"]), 1)
	for _m: int in range(3):
		Regeln.monat_weiter(s)
	# Vorrat der ersten Zelle fast leeren -> nach 1 Monat wird sie "leer" und Bagger zieht zur 2. Zelle
	for zc: Dictionary in tb["zellen"]:
		if String(zc["st"]) == "ok":
			zc["vorrat"] = 500.0
	var foerd_vor: float = float(Regeln.rohstoffe(s)["braunkohle"]["foerderung"])
	Regeln.monat_weiter(s)
	var hat_leer: bool = RegelnParks.zaehle_zellen(tb, "leer") == 1
	var hat_weiter: bool = RegelnParks.zaehle_zellen(tb, "ok") == 1
	var see_zellen: Array = Regeln.parkzellen(s, "seepark", -43.0, -75.0, 14.0)
	var see_frei: Array = []
	for z: Dictionary in see_zellen:
		if bool(z["frei"]):
			see_frei.append(String(z["id"]))
			break
	var sp_ort: Dictionary = Regeln.lege_park_an(s, "seepark", see_frei) if not see_frei.is_empty() else {}
	var tb_see_ok: bool = not tb.is_empty() and tb_bau.is_empty() and foerd_vor > 0.0 and hat_leer and hat_weiter and not sp_ort.is_empty()
	_bericht(
		"R6.2 Tagebau graebt Zelle fuer Zelle (leer) & Seepark im Meer",
		tb_see_ok,
		"foerd=%.0f leer=%s weiter=%s seepark=%s" % [foerd_vor, str(hat_leer), str(hat_weiter), String(sp_ort.get("id", ""))]
	)


func _pruefe_r6_abschnitt3() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Vorsorge: Erstes Mal Fenster, danach automatisch ohne Fenster, bei ueberschrittener Grenze wieder Fenster (max 1x/Jahr je Ursache)
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 60000.0
	s["m"] = 14
	var l1: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	l1["st"] = "ok"
	s["sites"]["alt"]["on"] = 1
	s["sites"]["alt"]["mw"] = 9.0 # 20-kV-Engpass (8 MW)
	s["proj"] = []
	var nf1: Variant = Regeln.notfall_pruefen(s)
	var erstes_fenster: bool = nf1 is Dictionary and not bool((nf1 as Dictionary).get("entschieden", true))
	Regeln.notfall_entscheide(s, "notstrom")
	# Zweiter Monat, gleiche Ursache, Kosten unter Grenze (200 Tsd. EUR) -> automatisch ohne Fenster!
	s["m"] = 15
	s["notfall"] = null
	Regeln.setze_vorsorge(s, {"notstrom": true, "grenze": 400.0, "reihenfolge": ["alt"]})
	var nf2: Variant = Regeln.notfall_pruefen(s)
	var auto_ok: bool = nf2 is Dictionary and bool((nf2 as Dictionary).get("entschieden", false)) and bool((nf2 as Dictionary).get("automatisch", false)) and String((nf2 as Dictionary).get("wahl", "")) == "notstrom"
	# Dritter Monat, Grenze zu niedrig (10 Tsd. EUR), aber gleiche Ursache erst vor 1 Monat -> kein zweites Fenster im selben Jahr!
	s["m"] = 16
	s["notfall"] = null
	Regeln.setze_vorsorge(s, {"notstrom": true, "grenze": 10.0, "reihenfolge": ["alt"]})
	var nf3: Variant = Regeln.notfall_pruefen(s)
	var jahr_sperre_ok: bool = nf3 is Dictionary and bool((nf3 as Dictionary).get("automatisch", false))
	# Ein Jahr spaeter (Monat 28), Grenze zu niedrig -> Fenster darf wieder erscheinen!
	s["m"] = 28
	s["notfall"] = null
	var nf4: Variant = Regeln.notfall_pruefen(s)
	var nach_jahr_fenster: bool = nf4 is Dictionary and not bool((nf4 as Dictionary).get("entschieden", true))
	_bericht(
		"R6.3 Vorsorge: 1. Fenster, dann automatisch, max 1x/Jahr je Ursache",
		erstes_fenster and auto_ok and jahr_sperre_ok and nach_jahr_fenster,
		"f1=%s auto=%s sperre=%s f_j=%s" % [str(erstes_fenster), str(auto_ok), str(jahr_sperre_ok), str(nach_jahr_fenster)]
	)

	# 2. Abschaltvertrag (abschaltbar): -12% Preis, 0 EUR & 0 Ausfaelle bei Abschaltung, abschaltbar ueber ideen.json
	var s_ab: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_ab["cash"] = 60000.0
	s_ab["own"] = ["alt", "revier"]
	var f_gr: Dictionary = RegelnBauen.ort_setzen(s_ab, "fabrik", -10.0, 12.0, {"mw": 6.0, "on": 1})
	var l_ab: Dictionary = Regeln.baue_leitung(s_ab, "akw", String(f_gr["id"]), 0)
	l_ab["st"] = "ok"
	s_ab["proj"] = []
	var d_vor_ab: Dictionary = RegelnFinanzlage.monatsmix(s_ab, Regeln.heute(s_ab))
	var ein_vor: float = float(Regeln.ertrag(s_ab, f_gr, d_vor_ab)["einnahmen"])
	var ab_an: bool = Regeln.abschaltvertrag(s_ab, String(f_gr["id"]), true)
	var ab_dorf_nein: bool = not Regeln.abschaltvertrag(s_ab, "alt", true)
	var d_nach_ab: Dictionary = RegelnFinanzlage.monatsmix(s_ab, Regeln.heute(s_ab))
	var ein_nach: float = float(Regeln.ertrag(s_ab, f_gr, d_nach_ab)["einnahmen"])
	# Invariante Summe(ertrag) + firmenkosten == ergebnis pruefen
	var sum_o: float = 0.0
	for sid: String in s_ab["sites"]:
		sum_o += float(Regeln.ertrag(s_ab, s_ab["sites"][sid], d_nach_ab)["netto"])
	var diff_ab: float = absf(sum_o + Regeln.firmenkosten_netto(s_ab, d_nach_ab) - Regeln.ergebnis(s_ab, d_nach_ab))
	# Abschaltung ohne Strafe und ohne Ausfallzaehler
	s_ab["m"] = 14
	f_gr["mw"] = 10.0
	Regeln.notfall_pruefen(s_ab)
	var kasse_v: float = float(s_ab["cash"])
	Regeln.notfall_entscheide(s_ab, "abschalten", [String(f_gr["id"])])
	var gratis_ok: bool = is_equal_approx(float(s_ab["cash"]), kasse_v) and int(f_gr.get("ausfaelle", 0)) == 0 and int(f_gr.get("abschalt_jahr", 0)) == 1
	_bericht(
		"R6.3 Abschaltvertrag: -12% Preis, gratis abschaltbar, Ertrags-Invariante exakt",
		ab_an and ab_dorf_nein and ein_nach < ein_vor * 0.90 and diff_ab < 0.01 and gratis_ok,
		"ein=%.1f->%.1f diff=%.3f gratis=%s" % [ein_vor, ein_nach, diff_ab, str(gratis_ok)]
	)

	# 3. Dauerhafter Mangel: rabatt -> keine_anfragen -> warnung -> kuendigung + Regeln.mangel(s) Felder
	var s_m: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_m["cash"] = 60000.0
	s_m["m"] = 12
	s_m["st"]["notfall_fenster_gesehen"] = 1
	Regeln.setze_vorsorge(s_m, {"notstrom": false, "grenze": 0.0, "reihenfolge": []})
	var l_m: Dictionary = Regeln.baue_leitung(s_m, "akw", "alt", 0)
	l_m["st"] = "ok"
	s_m["sites"]["alt"]["on"] = 1
	s_m["sites"]["alt"]["mw"] = 10.0
	s_m["proj"] = []
	var stufen_gesehen: Dictionary = {}
	var warn_ev: bool = false
	var kuend_ev: bool = false
	var anfr_stopp_ok: bool = false
	var mangel_felder_ok: bool = false
	for _i: int in range(9):
		s_m["sites"]["alt"]["ausfaelle"] = 0 # Mangel-Eskalation isoliert testen
		var ev_m: Array = Regeln.monat_weiter(s_m)
		for em: Dictionary in ev_m:
			if String(em.get("t", "")) == "mangel_warnung":
				warn_ev = true
			elif String(em.get("t", "")) == "kunde_kuendigt" and String(em.get("grund", "")) == "mangel":
				kuend_ev = true
		var ml: Array = Regeln.mangel(s_m)
		if not ml.is_empty():
			var m0: Dictionary = ml[0]
			mangel_felder_ok = (
				m0.has("ort") and m0.has("seit") and m0.has("ursache")
				and m0.has("leitung") and m0.has("folge") and m0.has("naechste_folge") and m0.has("in_monaten")
			)
			stufen_gesehen[String(m0["folge"])] = true
		if RegelnNotfall.hat_anfragen_stopp(s_m):
			anfr_stopp_ok = true
		if not bool(s_m["sites"]["alt"].get("on", 0)):
			break
	var mangel_ok: bool = mangel_felder_ok and stufen_gesehen.has("rabatt") and stufen_gesehen.has("keine_anfragen") and warn_ev and kuend_ev and anfr_stopp_ok
	_bericht(
		"R6.3 Dauerhafter Mangel: Rabatt -> keine Anfragen -> Vorwarnung -> Kuendigung",
		mangel_ok,
		"stufen=%s warn=%s kuend=%s" % [str(stufen_gesehen.keys()), str(warn_ev), str(kuend_ev)]
	)

	# 4. Stuerme: erst ab Jahr 3, alle 2-3 Jahre, max 3 Leitungen, alte/ueberlastete staerker gewichtet, max 1 Ereignis/Quartal
	var s_st: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_st["cash"] = 200000.0
	var stuerme_j12: int = 0
	var stuerme_ges: int = 0
	var quartal_doppelt: bool = false
	var ereignis_quartale: Dictionary = {}
	for m_i: int in range(120):
		var wx_i: Dictionary = RegelnAblauf.wetter(s_st, m_i)
		var qid: int = int(m_i / 3)
		var gross: bool = bool(wx_i.get("storm", 0)) or bool(wx_i.get("hitze", 0)) or (bool(wx_i.get("calm", 0)) and m_i >= 12)
		if gross:
			if ereignis_quartale.has(qid):
				quartal_doppelt = true
			ereignis_quartale[qid] = true
		if bool(wx_i.get("storm", 0)):
			stuerme_ges += 1
			if m_i < 24:
				stuerme_j12 += 1
	# Max 3 Leitungen auch bei 35 Leitungen; alte & ueberlastete Leitung hat hoeheres Gewicht
	var s_big: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_big["lines"] = []
	for li: int in range(35):
		s_big["lines"].append({"id": li + 1, "a": "akw", "b": "alt", "v": 0, "d": 20.0, "st": "ok", "n": 0, "alter": 0.0, "ueberlast_monate": 0.0})
	var l_alt_ueber: Dictionary = s_big["lines"][0]
	l_alt_ueber["alter"] = 120.0
	l_alt_ueber["ueberlast_monate"] = 6.0
	var w_alt: float = RegelnR2.sturm_gewicht_leitung(s_big, l_alt_ueber)
	var w_neu: float = RegelnR2.sturm_gewicht_leitung(s_big, s_big["lines"][1])
	var hits_big: Array = Regeln.sturm(s_big, 16.0)
	var sturm_neu_ok: bool = stuerme_j12 == 0 and stuerme_ges >= 2 and stuerme_ges <= 5 and not quartal_doppelt and hits_big.size() <= 3 and w_alt > w_neu * 3.0
	_bericht(
		"R6.3 Stuerme & Quartal: ab Jahr 3, alle 2-3 Jahre, max 3 Treffer, Alter/Ueberlast, max 1/Quartal",
		sturm_neu_ok,
		"j12=%d ges10j=%d hits=%d w=%.1f/%.1f" % [stuerme_j12, stuerme_ges, hits_big.size(), w_alt, w_neu]
	)


func _pruefe_r6_abschnitt4() -> void:
	Regeln.lade_karte("buchtal2")
	var art: Dictionary = Regeln.arten()
	var laufzeiten_ok: bool = (
		int(art["bat"]["leben"]) == 180
		and int(art["psw"]["leben"]) == 180
		and int(art["windpark"]["leben"]) == 240
		and int(art["solarpark"]["leben"]) == 240
		and int(art["seepark"]["leben"]) == 240
		and int(art["gas"]["leben"]) == 300
		and int(art["oel"]["leben"]) == 300
		and int(art["bio"]["leben"]) == 300
		and int(art["kohle"]["leben"]) == 300
		and int(art["braun"]["leben"]) == 300
		and int(art["wasser"]["leben"]) == 360
		and int(art["geo"]["leben"]) == 360
		and int(art["atom"]["leben"]) == 360
		and int(art["alt"]["leben"]) == 72
	)
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 50000.0
	var g_o: Dictionary = RegelnBauen.ort_setzen(s, "gas", -12.0, -14.0)
	# Frisch gebaut: kein Hinweis, kein Ausfallrisiko
	var alt_liste0: Array = Regeln.altern(s)
	var hat_akw0: bool = false
	var hat_gas0: bool = false
	for e: Dictionary in alt_liste0:
		if String(e["id"]) == "akw":
			hat_akw0 = e.has("monate_rest") and e.has("kosten") and e.has("geplant") and int(e["monate_rest"]) == 14
		elif String(e["id"]) == String(g_o["id"]):
			hat_gas0 = true
	# Gas auf 290 Monate altern (noch nicht gewarnt und noch < 300) -> Risiko = 0.0!
	g_o["alter"] = 290.0
	var ris_vor_warn: float = float(Regeln.zustand(s, g_o)["ausfall_risiko"])
	# Nach 1 Monat kommt alter_hinweis (<= 24 Mon. vor Ende), Risiko bleibt 0.0 solange alter < leben
	var ev_hinw: Array = Regeln.monat_weiter(s)
	var hinweis_ev: bool = false
	for e: Dictionary in ev_hinw:
		if String(e.get("t", "")) == "alter_hinweis" and String(e.get("id", "")) == String(g_o["id"]):
			hinweis_ev = true
	var ris_nach_warn_vor_ende: float = float(Regeln.zustand(s, g_o)["ausfall_risiko"])
	g_o["alter"] = 305.0
	var ris_nach_ende: float = float(Regeln.zustand(s, g_o)["ausfall_risiko"])

	# Modernisierung fuer Monat sm + 2 planen -> automatisch gestartet & abgeschlossen
	var ziel_m: int = int(s["m"]) + 2
	var plan_g: String = Regeln.plane_modernisierung(s, String(g_o["id"]), ziel_m)
	var alt_liste1: Array = Regeln.altern(s)
	var geplant_ok: bool = false
	for e: Dictionary in alt_liste1:
		if String(e["id"]) == String(g_o["id"]) and int(e["geplant"]) == ziel_m:
			geplant_ok = true
	var mod_gestartet: bool = false
	for _i: int in range(2):
		for e: Dictionary in Regeln.monat_weiter(s):
			if String(e.get("t", "")) == "mod_gestartet" and String(e.get("id", "")) == String(g_o["id"]):
				mod_gestartet = true
	var im_umbau: bool = String(g_o["st"]) == "umbau"
	for _i: int in range(3):
		Regeln.monat_weiter(s)
	var nach_mod_ok: bool = String(g_o["st"]) == "ok" and float(g_o["alter"]) < 5.0 and not g_o.has("alter_gewarnt")
	_bericht(
		"R6.4 Laufzeiten & Modernisierung: 15/20/25/30 Jahre, 24-Mon.-Warnung, kein Ausfall ohne Warnung & planbar",
		laufzeiten_ok and hat_akw0 and not hat_gas0 and ris_vor_warn == 0.0 and hinweis_ev and ris_nach_warn_vor_ende == 0.0 and ris_nach_ende > 0.0 and plan_g.is_empty() and geplant_ok and mod_gestartet and im_umbau and nach_mod_ok,
		"ris=(%.2f,%.2f,%.2f) hinw=%s plan=%s mod=%s" % [ris_vor_warn, ris_nach_warn_vor_ende, ris_nach_ende, str(hinweis_ev), str(geplant_ok), str(nach_mod_ok)]
	)


func _pruefe_r6_abschnitt5() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Doppel-Stromkreis (sys=2) & Erdkabel (kabel=1)
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 80000.0
	s["sk"]["crew4"] = 1
	var p1: Dictionary = Regeln.plane_leitung(s, "akw", "alt", 0, {"sys": 1})
	var p2: Dictionary = Regeln.plane_leitung(s, "akw", "alt", 0, {"sys": 2})
	var p_kab_lang: Dictionary = Regeln.plane_leitung(s, "akw", "alt", 0, {"kabel": 1})
	var l_sys2: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0, {"sys": 2})
	var sys2_gebaut: bool = not l_sys2.is_empty() and int(l_sys2.get("sys", 1)) == 2 and float(p2["c"]) > float(p1["c"]) * 1.55
	l_sys2["st"] = "ok"
	# Zusaetzliches Gaskraftwerk an akw-Seite (gleiches Feld "alt"), damit ueber l_sys2 > 10 MW fliessen
	var g_feed: Dictionary = RegelnBauen.ort_setzen(s, "gas_m", float(s["sites"]["akw"]["x"]) + 3.0, float(s["sites"]["akw"]["z"]) + 2.0, {"f": "alt"})
	var l_feed: Dictionary = Regeln.baue_leitung(s, String(g_feed["id"]), "akw", 0, {"sys": 2})
	l_feed["st"] = "ok"
	s["proj"] = []
	s["sites"]["alt"]["on"] = 1
	s["sites"]["alt"]["mw"] = 16.0
	var idx_sys2: int = -1
	for li_s: int in range((s["lines"] as Array).size()):
		if int(((s["lines"] as Array)[li_s] as Dictionary)["id"]) == int(l_sys2["id"]):
			idx_sys2 = li_s
			break
	# Sturm trifft sys=2-Leitung -> 1 Stromkreis laeuft weiter (nicht 0 MW!)
	var d_sys2_ok: Dictionary = RegelnNetz.rechne_tag(s, 10, s["wx"], {"hours": [18]})
	var d_sys2_hit: Dictionary = RegelnNetz.rechne_tag(s, 10, s["wx"], {"hours": [18], "out": [int(l_sys2["id"])], "from": 0})
	var fluss_ok: float = absf(float((d_sys2_ok["line"][idx_sys2] as Array)[18])) if idx_sys2 >= 0 else 0.0
	var fluss_hit: float = absf(float((d_sys2_hit["line"][idx_sys2] as Array)[18])) if idx_sys2 >= 0 else 0.0
	var cap_einzel: float = float(RegelnDaten.spannungen_fuer(s)[0]["cap"])
	var sys2_sturm_ok: bool = fluss_ok > cap_einzel * 1.05 and fluss_hit > cap_einzel * 0.85 and fluss_hit <= cap_einzel + 0.05

	# Nachruesten mit zweites_system + Erdkabel-Regeln (nur 20 kV, <= 15 km, sturmsicher)
	var g_nah: Dictionary = RegelnBauen.ort_setzen(s, "gas_m", float(s["sites"]["alt"]["x"]) - 6.0, float(s["sites"]["alt"]["z"]) + 5.0, {"f": "alt"})
	var g_nah_id: String = String(g_nah["id"])
	var kab_110_grund: String = String(Regeln.plane_leitung(s, g_nah_id, String(g_feed["id"]), 1, {"kabel": 1}).get("e", ""))
	var p_kab_nah: Dictionary = Regeln.plane_leitung(s, g_nah_id, "alt", 0, {"kabel": 1})
	var p_frei_nah: Dictionary = Regeln.plane_leitung(s, g_nah_id, "alt", 0, {"sys": 1})
	var l_kab: Dictionary = Regeln.baue_leitung(s, g_nah_id, "alt", 0, {"kabel": 1})
	var kab_ok: bool = (
		not l_kab.is_empty()
		and int(l_kab.get("kabel", 0)) == 1
		and float(p_kab_nah["c"]) > float(p_frei_nah["c"]) * 2.8
		and kab_110_grund == "grund.kabel_nur_20kv"
		and RegelnR2.sturm_gewicht_leitung(s, l_kab) == 0.0
	)
	var l_einf: Dictionary = Regeln.baue_leitung(s, "alt", "muehl", 0, {"sys": 1})
	l_einf["st"] = "ok"
	l_kab["st"] = "ok"
	s["proj"] = []
	var upg_grund: String = Regeln.zweites_system(s, l_einf)
	for _i: int in range(3):
		Regeln.monat_weiter(s)
	var upg_ok: bool = upg_grund.is_empty() and int(l_einf.get("sys", 1)) == 2
	# Ertrags-Invariante mit sys=2 und kabel=1
	var dm5: Dictionary = RegelnFinanzlage.monatsmix(s, Regeln.heute(s))
	var sum_e5: float = 0.0
	for id5: String in s["sites"]:
		sum_e5 += float(Regeln.ertrag(s, s["sites"][id5], dm5)["netto"])
	var diff5: float = absf((sum_e5 + Regeln.firmenkosten_netto(s, dm5)) - RegelnNetz.ergebnis(s, dm5))
	var lang_grund_ok: bool = String(p_kab_lang.get("e", "")).begins_with("grund.kabel_zu_weit")
	_bericht(
		"R6.5 Doppel-Stromkreis & Erdkabel: sys=2 (1 Kreis bei Sturm), zweites_system, Erdkabel (20 kV/<=15km/sturmsicher)",
		sys2_gebaut and sys2_sturm_ok and kab_ok and upg_ok and lang_grund_ok and diff5 < 0.01,
		"fl=%.1f->%.1f kab=%s upg=%s(%s) diff=%.3f" % [fluss_ok, fluss_hit, str(kab_ok), str(upg_ok), upg_grund, diff5]
	)

	# 2. Altdorf-Fall: 3 Fabriken am 20-kV-Ring obwohl 110 kV direkt daneben laeuft -> entlastung() erkennt es!
	var s_alt: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_alt["cash"] = 120000.0
	s_alt["sk"]["crew4"] = 1
	s_alt["sk"]["gas_g"] = 1
	var ax: float = float(s_alt["sites"]["alt"]["x"])
	var az: float = float(s_alt["sites"]["alt"]["z"])
	# Starkes 110-kV-Rueckgrat direkt neben Altdorf (UW + Gaskraftwerk auf 110 kV)
	var uw_o: Dictionary = RegelnBauen.ort_setzen(s_alt, "uw", ax + 5.0, az - 4.0)
	var gas_o: Dictionary = RegelnBauen.ort_setzen(s_alt, "gas_g", ax + 14.0, az - 6.0)
	# 3 Fabriken (20 kV + 110 kV faehig!) direkt im 20-kV-Ring rund um Altdorf
	var f1: Dictionary = RegelnBauen.ort_setzen(s_alt, "fabrik", ax - 4.0, az + 4.0)
	var f2: Dictionary = RegelnBauen.ort_setzen(s_alt, "fabrik", ax + 4.0, az + 5.0)
	var f3: Dictionary = RegelnBauen.ort_setzen(s_alt, "fabrik", ax + 7.0, az + 1.0)
	for fx: Dictionary in [f1, f2, f3]:
		fx["mw"] = 6.5
		fx["on"] = 1
	s_alt["sites"]["alt"]["on"] = 1
	s_alt["sites"]["alt"]["mw"] = 3.0
	var l_ring_liste: Array = [
		Regeln.baue_leitung(s_alt, String(gas_o["id"]), String(uw_o["id"]), 1),
		Regeln.baue_leitung(s_alt, String(uw_o["id"]), "alt", 0),
		Regeln.baue_leitung(s_alt, "alt", String(f1["id"]), 0),
		Regeln.baue_leitung(s_alt, String(f1["id"]), String(f2["id"]), 0),
		Regeln.baue_leitung(s_alt, String(f2["id"]), String(f3["id"]), 0),
		Regeln.baue_leitung(s_alt, String(f3["id"]), "alt", 0),
	]
	for lx: Dictionary in l_ring_liste:
		lx["st"] = "ok"
	s_alt["proj"] = []
	var l_voll: Dictionary = l_ring_liste[1] # 20-kV-Einspeisung UW -> Altdorf in den Ring
	var vorschlaege: Array = Regeln.entlastung(s_alt, l_voll)
	var hat_110_vorschlag: bool = false
	var vorschlaege_struktur_ok: bool = not vorschlaege.is_empty() and vorschlaege.size() <= 3
	for v_e: Dictionary in vorschlaege:
		if not (v_e.has("art") and v_e.has("text") and v_e.has("kosten") and v_e.has("nachher") and v_e.has("a") and v_e.has("b")):
			vorschlaege_struktur_ok = false
		if String(v_e.get("art", "")) == "hochspannung_anbinden" and float(v_e.get("nachher", 1.0)) < 0.85:
			hat_110_vorschlag = true
	_bericht(
		"R6.5 Entlastung (Altdorf-Fall): erkennt 3 Fabriken am 20-kV-Ring neben 110 kV (<=3 Vorschlaege)",
		vorschlaege_struktur_ok and hat_110_vorschlag,
		"anz=%d 110kv=%s arten=%s" % [vorschlaege.size(), str(hat_110_vorschlag), str(vorschlaege.map(func(x: Dictionary) -> String: return String(x.get("art", ""))))]
	)

	# 3. Netzansichten (alle 7) + strom_jetzt.moeglich
	l_voll["alter"] = 120.0
	l_voll["ueberlast_monate"] = 8.0
	var ansichten_ok: bool = true
	var alle_arten: Array[String] = ["auslastung", "winter", "ausfall", "fluss", "bilanz", "risiko", "spannung"]
	for art_n: String in alle_arten:
		var na: Dictionary = Regeln.netzansicht(s_alt, art_n)
		if not (na.has("linien") and na.has("orte") and na.has("felder")):
			ansichten_ok = false
	var na_ausl: Dictionary = Regeln.netzansicht(s_alt, "auslastung")
	var na_ris: Dictionary = Regeln.netzansicht(s_alt, "risiko")
	var na_fl: Dictionary = Regeln.netzansicht(s_alt, "fluss")
	var na_sp: Dictionary = Regeln.netzansicht(s_alt, "spannung")
	var voll_id: int = int(l_voll["id"])
	var g_uw_id: int = int(l_ring_liste[0]["id"])
	var werte_ok: bool = (
		float((na_ausl["linien"] as Dictionary).get(voll_id, 0.0)) > 0.80
		and float((na_ris["linien"] as Dictionary).get(voll_id, 0.0)) > float((na_ris["linien"] as Dictionary).get(g_uw_id, 1.0))
		and absf(float((na_fl["linien"] as Dictionary).get(voll_id, 0.0))) > 0.5
		and float((na_sp["linien"] as Dictionary).get(g_uw_id, 0.0)) > float((na_sp["linien"] as Dictionary).get(voll_id, 1.0))
	)
	var sj5: Dictionary = Regeln.strom_jetzt(s_alt, 18.0)
	var sum_q5: float = 0.0
	for qe: Dictionary in sj5["quellen"]:
		sum_q5 += float(qe["mw"])
	var moeglich_ok: bool = sj5.has("moeglich") and float(sj5["moeglich"]) >= sum_q5 - 0.05 and float(sj5["moeglich"]) > 30.0
	_bericht(
		"R6.5 Netzansichten (7 Modi) & strom_jetzt.moeglich",
		ansichten_ok and werte_ok and moeglich_ok,
		"ausl=%.2f ris=%.2f moeglich=%.1f" % [float((na_ausl["linien"] as Dictionary).get(voll_id, 0.0)), float((na_ris["linien"] as Dictionary).get(voll_id, 0.0)), float(sj5.get("moeglich", 0.0))]
	)

	# 4. Planungsmodus: Vorschau, Start, alte Leitung bleibt bis alles Neue fertig ist, danach automatischer Abriss
	var s_pl: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_pl["cash"] = 60000.0
	var l_alt_pl: Dictionary = Regeln.baue_leitung(s_pl, "akw", "alt", 0)
	l_alt_pl["st"] = "ok"
	s_pl["proj"] = []
	var alt_lid: int = int(l_alt_pl["id"])
	# Freien Bauplatz fuer Gaskraftwerk finden
	var gx: float = float(s_pl["sites"]["akw"]["x"]) + 6.0
	var gz: float = float(s_pl["sites"]["akw"]["z"]) + 4.0
	for dx_i: int in range(-4, 5):
		var tx: float = float(s_pl["sites"]["akw"]["x"]) + float(dx_i) * 3.0
		var tz: float = float(s_pl["sites"]["akw"]["z"]) + 6.0
		if Regeln.darf_bauen(s_pl, "gas", tx, tz).is_empty():
			gx = tx
			gz = tz
			break
	s_pl["plan"] = {
		"bau": [
			{"k": "gas", "x": gx, "z": gz},
			{"a": "akw", "b": "alt", "v": 0, "sys": 2},
		],
		"abriss": [alt_lid],
	}
	var pv: Dictionary = Regeln.plan_vorschau(s_pl)
	var pv_ok: bool = (
		String(pv.get("grund", "x")).is_empty()
		and float(pv.get("kosten", 0.0)) > 0.0
		and int(pv.get("monate", 0)) >= 2
		and (pv.get("reserve", []) as Array).size() == 2
	)
	var ps_grund: String = Regeln.plan_starte(s_pl)
	var waehrend_bau_noch_da: bool = false
	var nach_bau_weg: bool = false
	for _m_i: int in range(8):
		var hat_alt_vor: bool = false
		for l_c: Dictionary in s_pl["lines"]:
			if int(l_c["id"]) == alt_lid and String(l_c["st"]) == "ok":
				hat_alt_vor = true
		if not (s_pl["proj"] as Array).is_empty() and hat_alt_vor:
			waehrend_bau_noch_da = true
		Regeln.monat_weiter(s_pl)
		if (s_pl["proj"] as Array).is_empty():
			var hat_alt_nach: bool = false
			for l_c: Dictionary in s_pl["lines"]:
				if int(l_c["id"]) == alt_lid:
					hat_alt_nach = true
			nach_bau_weg = not hat_alt_nach
			break
	s_pl["plan"] = {"bau": [{"a": "akw", "b": "alt", "v": 0}], "abriss": []}
	Regeln.plan_verwirf(s_pl)
	var verwirf_ok: bool = ((s_pl["plan"] as Dictionary)["bau"] as Array).is_empty()
	_bericht(
		"R6.5 Planungsmodus: Vorschau, schrittweiser Bau, Abriss erst wenn alles Neue laeuft",
		pv_ok and ps_grund.is_empty() and waehrend_bau_noch_da and nach_bau_weg and verwirf_ok,
		"kosten=%.0f mon=%d vor=%s weg=%s" % [float(pv.get("kosten", 0.0)), int(pv.get("monate", 0)), str(waehrend_bau_noch_da), str(nach_bau_weg)]
	)


func _pruefe_r6_abschnitt6() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Oekostrom: Jahresgrenze blockt Ueberbuchung, gruenstrom liefert frei_jahr, Ueberversprechen kostet Vertrauen
	var s_o: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_o["cash"] = 60000.0
	var w_o: Dictionary = RegelnBauen.ort_setzen(s_o, "wind", float(s_o["sites"]["akw"]["x"]) + 6.0, float(s_o["sites"]["akw"]["z"]) - 6.0, {"f": "alt", "q": 0.90})
	var l_o1: Dictionary = Regeln.baue_leitung(s_o, "akw", "alt", 0)
	var l_o2: Dictionary = Regeln.baue_leitung(s_o, "alt", "muehl", 0)
	var l_o3: Dictionary = Regeln.baue_leitung(s_o, String(w_o["id"]), "akw", 0)
	for lo: Dictionary in [l_o1, l_o2, l_o3]:
		lo["st"] = "ok"
	s_o["sites"]["alt"]["on"] = 1
	s_o["sites"]["alt"]["mw"] = 2.0
	s_o["sites"]["muehl"]["on"] = 1
	s_o["sites"]["muehl"]["mw"] = 12.0
	s_o["proj"] = []
	var g_vor: Dictionary = Regeln.gruenstrom(s_o)
	var alt_ok: bool = Regeln.setze_tarif(s_o, "alt", "gruen")
	var muehl_grund: String = Regeln.darf_tarif(s_o, "muehl", "gruen")
	var muehl_block: bool = not Regeln.setze_tarif(s_o, "muehl", "gruen") and muehl_grund == "grund.oekostrom_nicht_genug"
	var g_nach: Dictionary = Regeln.gruenstrom(s_o)
	var frei_gesunken: bool = g_nach.has("frei_jahr") and g_nach.has("frei") and float(g_nach["frei_jahr"]) < float(g_vor["frei_jahr"])
	# Wenn danach der Verbrauch waechst -> Ueberversprechen kostet Vertrauen
	var ansehen_vor: float = float(s_o["st"]["ansehen"])
	s_o["sites"]["alt"]["mw"] = 14.0
	var ev_o: Array = Regeln.monat_weiter(s_o)
	var oeko_ev: bool = false
	for eo: Dictionary in ev_o:
		if String(eo.get("t", "")) == "oekostrom_knapp":
			oeko_ev = true
	var vertrauen_weg: bool = float(s_o["st"]["ansehen"]) <= ansehen_vor - 5.0
	_bericht(
		"R6.6 Oekostrom: Jahresgrenze blockt Ueberbuchung, frei_jahr geliefert, Ueberversprechen kostet Vertrauen",
		alt_ok and muehl_block and frei_gesunken and oeko_ev and vertrauen_weg,
		"frei=%.0f->%.0f ansehen=%.1f->%.1f" % [float(g_vor.get("frei_jahr", 0.0)), float(g_nach.get("frei_jahr", 0.0)), ansehen_vor, float(s_o["st"]["ansehen"])]
	)

	# 2. Entwicklungspunkte: nie mehr als 3 Punkte in beliebigen 6 aufeinanderfolgenden Monaten
	var s_p: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_p["cash"] = 200000.0
	s_p["own"] = ["alt", "revier", "hafen", "berg"]
	s_p["st"]["mw"] = 90.0
	s_p["st"]["anf"] = 8
	s_p["st"]["ruhe"] = 24
	s_p["st"]["gruen"] = 0.75
	s_p["st"]["ausgebaut"] = 1
	s_p["st"]["modernisiert"] = 1
	var pt_je_monat: Array[int] = []
	var ges_pt_vergeben: int = 0
	for _m: int in range(24):
		var ev_p: Array = []
		RegelnAblauf.ziele_pruefen(s_p, ev_p)
		var m_pt: int = 0
		for ep: Dictionary in ev_p:
			if String(ep.get("t", "")) == "ziel":
				m_pt += int(ep.get("pt", 0))
		pt_je_monat.append(m_pt)
		ges_pt_vergeben += m_pt
		s_p["m"] = int(s_p["m"]) + 1
	var max_6m: int = 0
	for i: int in range(pt_je_monat.size()):
		var sum6: int = 0
		for j: int in range(maxi(0, i - 5), i + 1):
			sum6 += pt_je_monat[j]
		max_6m = maxi(max_6m, sum6)
	_bericht(
		"R6.6 Entwicklungspunkte: Gleichmaessig verteilt, max. 3 Punkte je 6 Monate",
		max_6m <= 3 and max_6m >= 2 and ges_pt_vergeben >= 10,
		"max_6m=%d ges_24m=%d" % [max_6m, ges_pt_vergeben]
	)

	# 3. Gewinn bei dauerhaft negativer Reserve: Regelenergie-Umlage frisst Rekordgewinne, Ertrags-Invariante bleibt exakt
	var s_r: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_r["cash"] = 100000.0
	s_r["m"] = 24
	s_r["st"]["notfall_fenster_gesehen"] = 1
	Regeln.setze_vorsorge(s_r, {"notstrom": false, "grenze": 0.0, "reihenfolge": []})
	var uw_r: Dictionary = RegelnBauen.ort_setzen(s_r, "uw", float(s_r["sites"]["alt"]["x"]) + 4.0, float(s_r["sites"]["alt"]["z"]) - 4.0, {"f": "alt"})
	var gas_r: Dictionary = RegelnBauen.ort_setzen(s_r, "gas_m", float(s_r["sites"]["alt"]["x"]) + 10.0, float(s_r["sites"]["alt"]["z"]) - 4.0, {"f": "alt"})
	var k_gr: Dictionary = RegelnBauen.ort_setzen(s_r, "stadt", float(s_r["sites"]["alt"]["x"]) + 4.0, float(s_r["sites"]["alt"]["z"]) + 4.0, {"f": "alt", "mw": 48.0, "on": 1})
	for paar_r: Array in [[String(gas_r["id"]), String(uw_r["id"]), 1], [String(uw_r["id"]), String(k_gr["id"]), 1]]:
		var lr: Dictionary = Regeln.baue_leitung(s_r, String(paar_r[0]), String(paar_r[1]), int(paar_r[2]), {"sys": 2})
		lr["st"] = "ok"
	s_r["proj"] = []
	var pf_ohne_abgabe: float = Regeln.ergebnis(s_r, RegelnFinanzlage.monatsmix(s_r, Regeln.heute(s_r)))
	for _i: int in range(4):
		RegelnR2.aktualisiere_reserve_mangel(s_r)
	var abg: float = RegelnR2.reserve_abgabe(s_r)
	var dm_r: Dictionary = RegelnFinanzlage.monatsmix(s_r, Regeln.heute(s_r))
	var pf_mit_abgabe: float = Regeln.ergebnis(s_r, dm_r)
	var sum_r: float = 0.0
	for sid_r: String in s_r["sites"]:
		sum_r += float(Regeln.ertrag(s_r, s_r["sites"][sid_r], dm_r)["netto"])
	var diff_r: float = absf((sum_r + Regeln.firmenkosten_netto(s_r, dm_r)) - pf_mit_abgabe)
	# Reserve schliessen (inkl. gefuelltem Gasspeicher fuer Wintervorrat) -> Umlage verschwindet wieder
	var gas_r2: Dictionary = RegelnBauen.ort_setzen(s_r, "gas_g", float(s_r["sites"]["alt"]["x"]) + 14.0, float(s_r["sites"]["alt"]["z"]) - 4.0, {"f": "alt"})
	var lg_r2: Dictionary = RegelnBauen.ort_setzen(s_r, "lager_g_g", float(s_r["sites"]["alt"]["x"]) + 14.0, float(s_r["sites"]["alt"]["z"]) - 12.0, {"f": "alt"})
	lg_r2["stand"] = 60000.0
	var lr2: Dictionary = Regeln.baue_leitung(s_r, String(gas_r2["id"]), String(uw_r["id"]), 1, {"sys": 2})
	lr2["st"] = "ok"
	s_r["proj"] = []
	for _i: int in range(3):
		RegelnR2.aktualisiere_reserve_mangel(s_r)
	var abg_nachher: float = RegelnR2.reserve_abgabe(s_r)
	_bericht(
		"R6.6 Reserve-Gewinnbremse: dauerhaftes Defizit senkt Gewinn deutlich, Ertrags-Invariante exakt",
		abg > 300.0 and pf_mit_abgabe < pf_ohne_abgabe - 200.0 and diff_r < 0.01 and abg_nachher == 0.0,
		"abg=%.0f pf=%.0f->%.0f diff=%.3f nachher=%.0f" % [abg, pf_ohne_abgabe, pf_mit_abgabe, diff_r, abg_nachher]
	)

	# 4. Gruppen: setze_gruppen & gruppenbild(s, ids, tag)
	var s_g: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_g["cash"] = 80000.0
	var sol_g: Dictionary = RegelnBauen.ort_setzen(s_g, "solar", float(s_g["sites"]["alt"]["x"]) + 6.0, float(s_g["sites"]["alt"]["z"]) + 4.0, {"f": "alt", "q": 0.90})
	var gas_g2: Dictionary = RegelnBauen.ort_setzen(s_g, "gas", float(s_g["sites"]["alt"]["x"]) - 6.0, float(s_g["sites"]["alt"]["z"]) + 4.0, {"f": "alt"})
	s_g["sites"]["alt"]["mw"] = 4.0
	var gr_res: Array = Regeln.setze_gruppen(s_g, [{"id": "nord", "name": "Nord-Cluster", "orte": ["alt", String(sol_g["id"])]}])
	var gb_wia: Dictionary = Regeln.gruppenbild(s_g, ["alt", String(sol_g["id"])], "wia")
	var gb_soc: Dictionary = Regeln.gruppenbild(s_g, ["alt", String(sol_g["id"])], "soc")
	var gb_mit_gas: Dictionary = Regeln.gruppenbild(s_g, ["alt", String(sol_g["id"]), String(gas_g2["id"])], "wia")
	var fehlt_wia_19: float = float((gb_wia["fehlt"] as Array)[19])
	var fehlt_soc_12: float = float((gb_soc["fehlt"] as Array)[12])
	var fehlt_gas_19: float = float((gb_mit_gas["fehlt"] as Array)[19])
	var grp_ok: bool = (
		gr_res.size() == 1
		and (s_g["gruppen"] as Array).size() == 1
		and (gb_wia["last"] as Array).size() == 24
		and (gb_wia["fehlt"] as Array).size() == 24
		and gb_soc["quellen"].has("solar")
		and fehlt_wia_19 > 2.0
		and fehlt_soc_12 < fehlt_wia_19
		and fehlt_gas_19 < 0.01
	)
	_bericht(
		"R6.6 Gruppen: setze_gruppen & gruppenbild (24h last/quellen/fehlt je Typtag)",
		grp_ok,
		"wia19=%.2f soc12=%.2f mit_gas19=%.2f" % [fehlt_wia_19, fehlt_soc_12, fehlt_gas_19]
	)


func _pruefe_r7_abschnitt1() -> void:
	Regeln.lade_karte("nordland12")
	var k: Dictionary = Regeln.karte()
	var felder: Dictionary = k.get("felder", {})
	var soll_felder: Array[String] = ["alt", "aue", "marsch", "west", "huegel", "hafen", "see", "kohle", "stadt", "becken", "hoch", "bucht"]
	var felder_ok: bool = felder.size() == 12 and int(k.get("R", 0)) == 50
	for fid: String in soll_felder:
		if not felder.has(fid):
			felder_ok = false
	# Zusammenhang aller 12 Gebiete ueber Nachbarschaft pruefen
	var besucht: Dictionary = {"alt": true}
	var stapel: Array[String] = ["alt"]
	while not stapel.is_empty():
		var cur: String = stapel.pop_back()
		for fid: String in felder:
			if besucht.has(fid):
				continue
			if RegelnLand.abstand(felder[cur], felder[fid]) < 95.0:
				besucht[fid] = true
				stapel.append(fid)
	var zusammenhaengend: bool = besucht.size() == 12
	# Alle Orte sitzen in ihrem angegebenen Gebiet & Start ist identisch zu Buchtal
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var orte_ok: bool = s["sites"].has("alt") and s["sites"].has("akw") and s["sites"].has("muehl") and s["sites"].has("saege") and s["sites"].has("netz_start")
	for sid: String in s["sites"]:
		var o: Dictionary = s["sites"][sid]
		if sid == "netz_start":
			continue
		var fb: Variant = RegelnLand.feld_bei(float(o["x"]), float(o["z"]))
		if String(fb) != String(o["f"]):
			orte_ok = false
	# Vorkommen in den geforderten Gebieten pruefen
	var vk_kohle_b: float = float(RegelnLand.vorkommen(168.0, 12.0)["braunkohle"])
	var vk_kohle_s: float = float(RegelnLand.vorkommen(160.0, -18.0)["steinkohle"])
	var vk_marsch_g: float = float(RegelnLand.vorkommen(45.0, -72.0)["gas"])
	var vk_hafen_g: float = float(RegelnLand.vorkommen(-42.0, -68.0)["gas"])
	var vk_bucht_g: float = float(RegelnLand.vorkommen(14.0, -148.0)["gas"])
	var vk_bucht_o: float = float(RegelnLand.vorkommen(-14.0, -152.0)["oel"])
	var vk_hoch_w: float = float(RegelnLand.vorkommen(76.0, 148.0)["waerme"])
	var vork_ok: bool = (
		vk_kohle_b > 0.8 and vk_kohle_s > 0.8
		and vk_marsch_g > 0.7 and vk_hafen_g > 0.7
		and vk_bucht_g > 0.8 and vk_bucht_o > 0.8
		and vk_hoch_w > 0.8
	)
	var ws_n12: Array = Regeln.wasserstellen(s)
	# Nach Jahr 1 (m=12, 3 Orte) stehen mindestens 2 kaufbare Nachbargebiete offen
	s["m"] = 12
	s["cash"] = 50000.0
	s["st"]["orte"] = 3
	var offen_j1: int = 0
	for fid: String in felder:
		if fid != "alt" and Regeln.darf_feld(s, fid).is_empty():
			offen_j1 += 1
	_bericht(
		"R7.1 Karte nordland12: 12 zusammenhaengende Gebiete, 4 Wasserstellen, Vorkommen & >=2 Startwege",
		felder_ok and zusammenhaengend and orte_ok and vork_ok and ws_n12.size() == 4 and offen_j1 >= 2,
		"felder=%d zus=%s orte=%s vork=%s ws=%d offen1=%d" % [felder.size(), str(zusammenhaengend), str(orte_ok), str(vork_ok), ws_n12.size(), offen_j1]
	)


func _pruefe_r7_abschnitt2() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Altdorf ganz ohne Lager: funktioniert problemlos auch in einer Gaskrise
	var s_alt: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_alt["cash"] = 15000.0
	for paar_a: Array in [["akw", "alt"], ["alt", "muehl"], ["alt", "saege"]]:
		s_alt["proj"] = []
		var la: Dictionary = Regeln.baue_leitung(s_alt, String(paar_a[0]), String(paar_a[1]), 0)
		la["st"] = "ok"
	s_alt["sites"]["alt"]["on"] = 1
	s_alt["sites"]["muehl"]["on"] = 1
	s_alt["sites"]["saege"]["on"] = 1
	s_alt["proj"] = []
	var vers_alt: Dictionary = Regeln.versorgung(s_alt, "akw")
	var fak_alt_norm: float = RegelnRohstoffe.kraftwerk_faktor(s_alt, s_alt["sites"]["akw"])
	s_alt["kris"] = 5
	var fak_alt_kris: float = RegelnRohstoffe.kraftwerk_faktor(s_alt, s_alt["sites"]["akw"])
	var res_alt_kris: Dictionary = Regeln.reserve(s_alt)
	_bericht(
		"R7.2 Altdorf ganz ohne Lager: volle Leistung & Reserve auch bei Gaskrise",
		String(vers_alt["roh"]) == "gas" and (vers_alt["lager"] as Array).is_empty() and fak_alt_norm == 1.0 and fak_alt_kris == 1.0 and float(res_alt_kris["eigen"]) >= 2.5,
		"norm=%.2f kris=%.2f eigen=%.2f" % [fak_alt_norm, fak_alt_kris, float(res_alt_kris["eigen"])]
	)

	# 2. Zuordnung, Voreinstellungen, Bauarten (klein ohne Skill, _m/_g mit lager_sk), lager_vorschau & Reichweite
	var s_z: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_z["cash"] = 80000.0
	var ax: float = float(s_z["sites"]["alt"]["x"])
	var az: float = float(s_z["sites"]["alt"]["z"])
	var kl_ok: bool = (
		not RegelnDaten.ARTEN["lager_k"].has("skill")
		and not RegelnDaten.ARTEN["lager_g"].has("skill")
		and not RegelnDaten.ARTEN["lager_o"].has("skill")
		and String(RegelnDaten.ARTEN["lager_g_m"].get("skill", "")) == "lager_sk"
		and String(RegelnDaten.ARTEN["lager_g_g"].get("skill", "")) == "lager_sk"
		and String(RegelnDaten.ARTEN["lager_k_m"].get("skill", "")) == "lager_sk"
		and String(RegelnDaten.ARTEN["lager_o_g"].get("skill", "")) == "lager_sk"
	)
	var g1: Dictionary = RegelnBauen.ort_setzen(s_z, "gas", ax + 10.0, az - 8.0, {"f": "alt"})
	var g2: Dictionary = RegelnBauen.ort_setzen(s_z, "gas", ax + 24.0, az - 8.0, {"f": "alt"})
	var g_fern: Dictionary = RegelnBauen.ort_setzen(s_z, "gas", ax + 90.0, az - 8.0, {"f": "alt"})
	var vorschau_lg: Dictionary = Regeln.lager_vorschau(s_z, "lager_g", ax + 14.0, az - 14.0)
	var lg_g: Dictionary = RegelnBauen.ort_setzen(s_z, "lager_g", ax + 14.0, az - 14.0, {"f": "alt"})
	var lg_liste: Array = Regeln.lager(s_z)
	var felder_lg_ok: bool = lg_liste.size() == 1
	if felder_lg_ok:
		var lg_e: Dictionary = lg_liste[0]
		for pf_k: String in ["id", "name", "roh", "kap", "stand", "anteil", "zugang", "abgang", "reicht_monate", "leer_im", "ziele", "bezug", "fuellen", "reichweite"]:
			if not lg_e.has(pf_k):
				felder_lg_ok = false
	# Reichweite > 60 km wird abgelehnt; gueltige Zuordnung & Kohlelager-Sortenwechsel klappen
	var err_fern: String = Regeln.setze_lager(s_z, String(lg_g["id"]), {"ziele": [String(g_fern["id"])]})
	var err_ok: String = Regeln.setze_lager(s_z, String(lg_g["id"]), {"ziele": [String(g2["id"]), String(g1["id"])], "fuellen": {"ziel": 0.9, "ab": 4, "bis": 10}})
	var lg_k: Dictionary = RegelnBauen.ort_setzen(s_z, "lager_k", ax + 14.0, az + 14.0, {"f": "alt"})
	var err_kohle_w: String = Regeln.setze_lager(s_z, String(lg_k["id"]), {"roh": "braunkohle"})
	var kohle_ok: bool = err_kohle_w.is_empty() and String(lg_k["roh"]) == "braunkohle"
	_bericht(
		"R7.2 Zuordnung & Voreinstellungen: kleine Lager frei, Vorschau, Reichweite & Kohle-Sorte",
		kl_ok and felder_lg_ok and (vorschau_lg["ziele"] as Array).has(String(g1["id"])) and (vorschau_lg["ziele"] as Array).has(String(g2["id"])) and not (vorschau_lg["ziele"] as Array).has(String(g_fern["id"])) and err_fern == "grund.zu_weit_lager" and err_ok.is_empty() and kohle_ok,
		"vorschau=%s spart=%.1f err_fern=%s" % [str(vorschau_lg["ziele"]), float(vorschau_lg["spart_monat"]), err_fern]
	)

	# 3. Vorrang bei Knappheit & Kraftwerk ohne Brennstoff steht still
	var s_p: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_p["cash"] = 80000.0
	s_p["m"] = 10 # Januar -> Winter, ausserhalb Fuellfenster 4..10
	var uw_p: Dictionary = RegelnBauen.ort_setzen(s_p, "uw", ax + 6.0, az, {"f": "alt"})
	var kw_a: Dictionary = RegelnBauen.ort_setzen(s_p, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var kw_b: Dictionary = RegelnBauen.ort_setzen(s_p, "gas", ax + 14.0, az + 6.0, {"f": "alt"})
	var st_p: Dictionary = RegelnBauen.ort_setzen(s_p, "stadt", ax - 10.0, az, {"f": "alt", "mw": 18.0, "on": 1})
	for paar_p: Array in [[String(kw_a["id"]), String(uw_p["id"]), 1], [String(kw_b["id"]), String(uw_p["id"]), 1], [String(uw_p["id"]), String(st_p["id"]), 1]]:
		s_p["proj"] = []
		var lp: Dictionary = Regeln.baue_leitung(s_p, String(paar_p[0]), String(paar_p[1]), int(paar_p[2]))
		lp["st"] = "ok"
	s_p["proj"] = []
	var lg_p: Dictionary = RegelnBauen.ort_setzen(s_p, "lager_g", ax + 22.0, az, {"f": "alt"})
	lg_p["stand"] = 4200.0 # Reicht fuer kw_a (ca. 3888 MWh), NICHT fuer kw_b!
	Regeln.setze_lager(s_p, String(lg_p["id"]), {"ziele": [String(kw_a["id"]), String(kw_b["id"])], "bezug": [], "fuellen": {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.0}})
	var fak_a: float = RegelnRohstoffe.kraftwerk_faktor(s_p, kw_a)
	var fak_b: float = RegelnRohstoffe.kraftwerk_faktor(s_p, kw_b)
	# Jetzt Lager komplett leeren -> beide Kraftwerke ohne Brennstoff -> Leistung 0 & Ereignis
	lg_p["stand"] = 0.0
	var d_leer: Dictionary = Regeln.heute(s_p)
	var gen_a_sum: float = 0.0
	for v_g: float in d_leer["gen"][String(kw_a["id"])]:
		gen_a_sum += v_g
	var ev_leer: Array = Regeln.monat_weiter(s_p)
	var hat_ohne_ev: bool = false
	for ev_i: Dictionary in ev_leer:
		if String(ev_i.get("t", "")) == "kraftwerk_ohne_brennstoff":
			hat_ohne_ev = true
			break
	_bericht(
		"R7.2 Vorrang bei Knappheit & Kraftwerk ohne Brennstoff steht still",
		fak_a >= 0.95 and fak_b < 0.20 and gen_a_sum < 0.01 and hat_ohne_ev,
		"prio=(%.2f,%.2f) leer_gen=%.2f ev=%s" % [fak_a, fak_b, gen_a_sum, str(hat_ohne_ev)]
	)

	# 4. Fuellen im Sommer (ab=4..10) spart gegenueber Winter-Direktkauf & Ertrags-Invariante exakt
	var s_som: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_som["cash"] = 80000.0
	s_som["m"] = 1 # April (Beginn Sommerfuellung, 12 Monate bis Ende Maerz nach dem Winter)
	var p_sommer: float = RegelnRohstoffe.tagespreis(s_som, "gas", 4, false)
	var p_winter: float = RegelnRohstoffe.tagespreis(s_som, "gas", 10, false)
	var uw_s: Dictionary = RegelnBauen.ort_setzen(s_som, "uw", ax + 6.0, az, {"f": "alt"})
	var kw_s1: Dictionary = RegelnBauen.ort_setzen(s_som, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var kw_s2: Dictionary = RegelnBauen.ort_setzen(s_som, "gas", ax + 14.0, az + 6.0, {"f": "alt"})
	var st_s: Dictionary = RegelnBauen.ort_setzen(s_som, "stadt", ax - 10.0, az, {"f": "alt", "mw": 14.0, "on": 1})
	for paar_s: Array in [[String(kw_s1["id"]), String(uw_s["id"]), 1], [String(kw_s2["id"]), String(uw_s["id"]), 1], [String(uw_s["id"]), String(st_s["id"]), 1]]:
		s_som["proj"] = []
		var ls: Dictionary = Regeln.baue_leitung(s_som, String(paar_s[0]), String(paar_s[1]), int(paar_s[2]))
		ls["st"] = "ok"
	s_som["proj"] = []
	var s_ohne_lg: Dictionary = s_som.duplicate(true)
	var lg_s: Dictionary = RegelnBauen.ort_setzen(s_som, "lager_g_m", ax + 22.0, az, {"f": "alt"})
	Regeln.setze_lager(s_som, String(lg_s["id"]), {"ziele": [String(kw_s1["id"]), String(kw_s2["id"])], "fuellen": {"ziel": 0.9, "ab": 4, "bis": 10}})
	# 12 Monate durchspielen (April..Oktober fuellt billig, November..Maerz entnimmt)
	var cash_mit_start: float = float(s_som["cash"])
	var cash_ohne_start: float = float(s_ohne_lg["cash"])
	var stand_ende_sommer: float = 0.0
	for step_s: int in range(12):
		Regeln.monat_weiter(s_som)
		Regeln.monat_weiter(s_ohne_lg)
		if step_s == 6: # Ende Oktober (nach Sommerfuellung)
			stand_ende_sommer = float(lg_s["stand"])
	var rest_wert: float = float(lg_s["stand"]) * RegelnRohstoffe.tagespreis(s_som, "gas", int(s_som["m"]), false) * 0.001
	var gewinn_mit: float = (float(s_som["cash"]) - cash_mit_start) + rest_wert
	var gewinn_ohne: float = float(s_ohne_lg["cash"]) - cash_ohne_start
	# Ertrags-Invariante mit Lager pruefen
	var dm_inv: Dictionary = RegelnFinanzlage.monatsmix(s_som, Regeln.heute(s_som))
	var erg_inv: float = Regeln.ergebnis(s_som, dm_inv)
	var sum_inv: float = 0.0
	for sid_i: String in s_som["sites"]:
		sum_inv += float(Regeln.ertrag(s_som, s_som["sites"][sid_i], dm_inv)["netto"])
	var diff_inv: float = absf((sum_inv + Regeln.firmenkosten_netto(s_som, dm_inv)) - erg_inv)
	# vorrat_verlauf pruefen (12 gewesen, 12 voraus)
	var verlauf_g: Dictionary = Regeln.vorrat_verlauf(s_som, "gas", String(lg_s["id"]))
	var verlauf_ok: bool = (verlauf_g["gewesen"] as Array).size() == 12 and (verlauf_g["voraus"] as Array).size() == 12 and float(verlauf_g["kap"]) == 36000.0
	_bericht(
		"R7.2 Sommerfuellung lohnt sich (2 Gaskraftwerke), vorrat_verlauf & Ertrags-Invariante",
		p_sommer < p_winter * 0.70 and stand_ende_sommer > 15000.0 and gewinn_mit > gewinn_ohne + 50.0 and diff_inv < 0.01 and verlauf_ok,
		"p=%.0f/%.0f stand_okt=%.0f diff_jahr=+%.0f inv=%.3f" % [p_sommer, p_winter, stand_ende_sommer, gewinn_mit - gewinn_ohne, diff_inv]
	)

	# 5. Lieferanten, Liefervertrag, Kohlehafen-Bonus & Lieferausfall
	var s_l: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_l["cash"] = 80000.0
	var lief_g: Array = Regeln.lieferanten(s_l, "gas")
	var lief_k_ohne: Array = Regeln.lieferanten(s_l, "steinkohle")
	var see_ohne_grund: String = ""
	for lk: Dictionary in lief_k_ohne:
		if String(lk["id"]) == "kohle_see":
			see_ohne_grund = String(lk["grund"])
	var kh: Dictionary = RegelnBauen.ort_setzen(s_l, "kohlehafen", ax, az - 20.0, {"f": "alt"})
	var lief_k_mit: Array = Regeln.lieferanten(s_l, "steinkohle")
	var see_mit_grund: String = "x"
	for lk2: Dictionary in lief_k_mit:
		if String(lk2["id"]) == "kohle_see":
			see_mit_grund = String(lk2["grund"])
	var vt_err: String = Regeln.schliesse_liefervertrag(s_l, "gas_ost", "gas", 6000.0)
	var lg_l: Dictionary = RegelnBauen.ort_setzen(s_l, "lager_g", ax + 14.0, az - 14.0, {"f": "alt"})
	Regeln.setze_lager(s_l, String(lg_l["id"]), {"bezug": [{"art": "vertrag", "id": "gas_ost", "anteil": 1.0}], "fuellen": {"ziel": 0.9, "ab": 4, "bis": 10}})
	# Normaler Monat: Vertrag liefert 6000 ins Lager
	Regeln.monat_weiter(s_l)
	var stand_nach_lief: float = float(lg_l["stand"])
	# Lieferausfall bei gas_ost: Zugang faellt auf 0!
	s_l["lieferausfaelle"]["gas_ost"] = {"roh": "gas", "monate": 2}
	var lg_ausf_info: Dictionary = Regeln.lager(s_l)[0]
	var zugang_ausfall: float = float(lg_ausf_info["zugang"])
	var kuend_err: String = Regeln.kuendige_liefervertrag(s_l, "gas_ost")
	_bericht(
		"R7.2 Lieferanten, Vertrag, Kohlehafen-Bonus & Lieferausfall",
		lief_g.size() == 3 and see_ohne_grund == "grund.braucht_kohlehafen" and see_mit_grund.is_empty() and vt_err.is_empty() and stand_nach_lief >= 5999.0 and zugang_ausfall < 0.1 and kuend_err.is_empty() and kh["st"] == "ok",
		"lief=%d stand=%.0f ausf_zug=%.1f" % [lief_g.size(), stand_nach_lief, zugang_ausfall]
	)

	# 6. Reserve mit und ohne Vorrat (Runde 9: leeres Lager nie schlechter als gar keines; Krise getrennt in krisenreserve)
	var s_rv: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_rv["cash"] = 80000.0
	var uw_rv: Dictionary = RegelnBauen.ort_setzen(s_rv, "uw", ax + 6.0, az, {"f": "alt"})
	var kw_r1: Dictionary = RegelnBauen.ort_setzen(s_rv, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var kw_r2: Dictionary = RegelnBauen.ort_setzen(s_rv, "gas", ax + 14.0, az + 6.0, {"f": "alt"})
	var st_rv: Dictionary = RegelnBauen.ort_setzen(s_rv, "stadt", ax - 10.0, az, {"f": "alt", "mw": 18.0, "on": 1})
	for paar_r: Array in [[String(kw_r1["id"]), String(uw_rv["id"]), 1], [String(kw_r2["id"]), String(uw_rv["id"]), 1], [String(uw_rv["id"]), String(st_rv["id"]), 1]]:
		s_rv["proj"] = []
		var lr: Dictionary = Regeln.baue_leitung(s_rv, String(paar_r[0]), String(paar_r[1]), int(paar_r[2]))
		lr["st"] = "ok"
	s_rv["proj"] = []
	var res_ohne_vorrat: Dictionary = Regeln.reserve(s_rv)
	var kr_ohne: Dictionary = Regeln.krisenreserve(s_rv)
	var lg_rv: Dictionary = RegelnBauen.ort_setzen(s_rv, "lager_g", ax + 22.0, az, {"f": "alt"})
	lg_rv["stand"] = 0.0
	var res_leer_vorrat: Dictionary = Regeln.reserve(s_rv)
	var kr_leer: Dictionary = Regeln.krisenreserve(s_rv)
	lg_rv["stand"] = 12000.0
	var res_mit_vorrat: Dictionary = Regeln.reserve(s_rv)
	var kr_mit: Dictionary = Regeln.krisenreserve(s_rv)
	_bericht(
		"R9.5 Reserve mit und ohne Vorrat: leeres Lager nie schlechter, Krise in krisenreserve",
		absf(float(res_ohne_vorrat["eigen"]) - float(res_leer_vorrat["eigen"])) < 0.05
		and float(res_mit_vorrat["eigen"]) >= float(res_leer_vorrat["eigen"]) - 0.05
		and float(res_leer_vorrat["eigen"]) >= 23.5
		and absf(float(kr_ohne["reserve"]) - float(kr_leer["reserve"])) < 0.05
		and float(kr_mit["reserve"]) > float(kr_leer["reserve"]) + 5.0,
		"norm=(%.1f,%.1f,%.1f) krise=(%.1f,%.1f,%.1f)" % [
			float(res_ohne_vorrat["eigen"]), float(res_leer_vorrat["eigen"]), float(res_mit_vorrat["eigen"]),
			float(kr_ohne["reserve"]), float(kr_leer["reserve"]), float(kr_mit["reserve"]),
		]
	)


func _pruefe_r7_abschnitt3() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Windraeder halten mindestens eine volle Zelle Abstand zu Wohnhaeusern (Wohnen)
	var s_w: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	var alt_o: Dictionary = s_w["sites"]["alt"]
	var ax: float = float(alt_o["x"])
	var az: float = float(alt_o["z"])
	var r_alt: float = float(RegelnDaten.ARTEN["alt"]["r"])
	var zellen_w: Array = Regeln.parkzellen(s_w, "windpark", ax, az, 18.0)
	var zu_nah_gesperrt: bool = false
	var kein_verstoss: bool = true
	for zc: Dictionary in zellen_w:
		var dd: float = RegelnLand.hypot(float(zc["x"]) - ax, float(zc["z"]) - az)
		if dd < r_alt + RegelnParks.ZELLE_R * 3.0 - 0.01:
			if bool(zc["frei"]):
				kein_verstoss = false
			if String(zc["grund"]).begins_with("grund.zu_nah_haus"):
				zu_nah_gesperrt = true
	_bericht(
		"R7.3 Windpark-Abstand: mindestens eine Zelle Abstand zu Wohnhaeusern",
		zu_nah_gesperrt and kein_verstoss,
		"gesperrt=%s kein_verstoss=%s" % [str(zu_nah_gesperrt), str(kein_verstoss)]
	)

	# 2. netze() trennt Orte ohne Umspannwerk zwischen 20 kV und 110 kV (wie die Rechnung)
	var s_n: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_n["cash"] = 80000.0
	var kx_n: float = float(s_n["sites"]["akw"]["x"])
	var kz_n: float = float(s_n["sites"]["akw"]["z"])
	var fab_n: Dictionary = RegelnBauen.ort_setzen(s_n, "fabrik", kx_n + 12.0, kz_n + 6.0, {"f": "alt", "mw": 6.0, "on": 1})
	var gas_n: Dictionary = RegelnBauen.ort_setzen(s_n, "gas", kx_n + 24.0, kz_n + 6.0, {"f": "alt"})
	var l20_n: Dictionary = Regeln.baue_leitung(s_n, "akw", String(fab_n["id"]), 0)
	var l110_n: Dictionary = Regeln.baue_leitung(s_n, String(fab_n["id"]), String(gas_n["id"]), 1)
	l20_n["st"] = "ok"
	l110_n["st"] = "ok"
	s_n["proj"] = []
	var netze_ohne_uw: Array = Regeln.netze(s_n)
	# Jetzt ein echtes Umspannwerk zwischen 20 kV und 110 kV setzen -> verschmilzt zu 1 Netz!
	var uw_n: Dictionary = RegelnBauen.ort_setzen(s_n, "uw", kx_n + 10.0, kz_n - 8.0, {"f": "alt"})
	var l_uw20: Dictionary = Regeln.baue_leitung(s_n, "akw", String(uw_n["id"]), 0)
	var l_uw110: Dictionary = Regeln.baue_leitung(s_n, String(uw_n["id"]), String(gas_n["id"]), 1)
	l_uw20["st"] = "ok"
	l_uw110["st"] = "ok"
	s_n["proj"] = []
	var netze_mit_uw: Array = Regeln.netze(s_n)
	_bericht(
		"R7.3 netze() trennt Spannungen ohne Umspannwerk und verbindet sie mit UW",
		netze_ohne_uw.size() == 2 and netze_mit_uw.size() == 1,
		"ohne_uw=%d mit_uw=%d" % [netze_ohne_uw.size(), netze_mit_uw.size()]
	)

	# 3. darf_abschaltvertrag(s, ort_id) & entlastung().leitungen Liste bei mehreren Betrieben
	var s_e: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_e["cash"] = 80000.0
	var fab_kl: Dictionary = RegelnBauen.ort_setzen(s_e, "fabrik", ax + 10.0, az + 6.0, {"f": "alt", "mw": 2.5, "on": 1})
	var fab_gr1: Dictionary = RegelnBauen.ort_setzen(s_e, "fabrik", ax + 16.0, az + 6.0, {"f": "alt", "mw": 5.5, "on": 1})
	var fab_gr2: Dictionary = RegelnBauen.ort_setzen(s_e, "fabrik", ax + 22.0, az + 6.0, {"f": "alt", "mw": 5.5, "on": 1})
	var g_ab_dorf: String = Regeln.darf_abschaltvertrag(s_e, "alt")
	var g_ab_klein: String = Regeln.darf_abschaltvertrag(s_e, String(fab_kl["id"]))
	var g_ab_ok: String = Regeln.darf_abschaltvertrag(s_e, String(fab_gr1["id"]))
	var uw_e: Dictionary = RegelnBauen.ort_setzen(s_e, "uw", ax + 8.0, az - 10.0, {"f": "alt"})
	var gas_e: Dictionary = RegelnBauen.ort_setzen(s_e, "gas_m", ax + 20.0, az - 10.0, {"f": "alt"})
	var lg_e: Dictionary = RegelnBauen.ort_setzen(s_e, "lager_g_m", ax + 26.0, az - 10.0, {"f": "alt"})
	lg_e["stand"] = 25000.0
	var l_voll_e: Dictionary = Regeln.baue_leitung(s_e, String(uw_e["id"]), String(fab_gr1["id"]), 0)
	for paar_e: Array in [
		[String(gas_e["id"]), String(uw_e["id"]), 1],
		[String(fab_gr1["id"]), String(fab_gr2["id"]), 0],
	]:
		s_e["proj"] = []
		var le: Dictionary = Regeln.baue_leitung(s_e, String(paar_e[0]), String(paar_e[1]), int(paar_e[2]))
		le["st"] = "ok"
	l_voll_e["st"] = "ok"
	s_e["proj"] = []
	var vorsch_e: Array = Regeln.entlastung(s_e, l_voll_e)
	var hat_liste: bool = false
	for ve: Dictionary in vorsch_e:
		if String(ve.get("art", "")) == "hochspannung_anbinden":
			var l_arr: Array = ve.get("leitungen", [])
			if l_arr.size() >= 2:
				hat_liste = true
	_bericht(
		"R7.3 darf_abschaltvertrag & entlastung().leitungen bei mehreren Betrieben",
		g_ab_dorf == "grund.nicht_abschaltbar" and g_ab_klein == "grund.zu_klein_abschaltvertrag" and g_ab_ok.is_empty() and hat_liste,
		"dorf=%s klein=%s ok=%s liste=%s" % [g_ab_dorf, g_ab_klein, g_ab_ok, str(hat_liste)]
	)

	# 4. tagebau Radius wie im Modell (6.5) & Ereignis leitung_knapp ab 80 % im Monatsschnitt der Spitzenstunde
	var tb_r_ok: bool = is_equal_approx(float(RegelnDaten.ARTEN["tagebau"]["r"]), 6.5)
	var ev_knapp: Array = Regeln.monat_weiter(s_e)
	var hat_knapp_ev: bool = false
	var knapp_ausl: float = 0.0
	for ek: Dictionary in ev_knapp:
		if String(ek.get("t", "")) == "leitung_knapp" and int(ek.get("id", -1)) == int(l_voll_e["id"]):
			hat_knapp_ev = true
			knapp_ausl = float(ek.get("auslastung", 0.0))
			break
	_bericht(
		"R7.3 tagebau-Radius (6.5) & Ereignis leitung_knapp ab 80 % im Monatsschnitt",
		tb_r_ok and hat_knapp_ev and knapp_ausl >= 0.80,
		"tagebau_r=%.1f leitung_knapp=%s ausl=%.2f" % [float(RegelnDaten.ARTEN["tagebau"]["r"]), str(hat_knapp_ev), knapp_ausl]
	)


func _pruefe_r7_abschnitt4() -> void:
	# 1. MenueUebergabe traegt einfuehrung (An/Aus), Optionen hat begleiter_aktiv
	MenueUebergabe.setze_neues_spiel("nordland12", "Nordwerk", "normal", 2, false)
	var auftr: Dictionary = MenueUebergabe.hole_auftrag(true)
	var ueberg_ok: bool = String(auftr.get("karte", "")) == "nordland12" and auftr.has("einfuehrung") and not bool(auftr["einfuehrung"])
	var opt_std: Dictionary = Optionen.standard()
	var opt_ok: bool = (opt_std["spiel"] as Dictionary).has("begleiter_aktiv") and bool((opt_std["spiel"] as Dictionary)["begleiter_aktiv"])

	# 2. Spielprotokoll: lokal im Spielstaende-Ordner, abschaltbar ueber ideen.json, keine Rechnernamen
	RegelnIdeen.setze_test_schalter({"spielprotokoll": true})
	var test_ordner: String = ProjectSettings.globalize_path("res://.godot/test_protokoll")
	var p_datei: String = RegelnProtokoll.starte_partie("nordland12", "normal", true, Hauptmenue.VERSION, test_ordner)
	RegelnProtokoll.notiere_begleiter("schritt", "altdorf", 0, 14.5)
	RegelnProtokoll.notiere_begleiter("thema", "lager", 6, 8.2)
	RegelnProtokoll.notiere_fehler("test", "Pruefhinweis", 6)
	Regeln.lade_karte("buchtal2")
	var s_pr: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_pr["m"] = 11
	Regeln.monat_weiter(s_pr) # Monat 12 -> schreibt Jahres-Snapshot
	var gespeichert: String = RegelnProtokoll.speichere()
	var p_daten: Dictionary = RegelnProtokoll.daten()
	var text_raw: String = FileAccess.get_file_as_string(gespeichert) if FileAccess.file_exists(gespeichert) else ""
	var prot_ok: bool = (
		not p_datei.is_empty()
		and FileAccess.file_exists(gespeichert)
		and (p_daten["begleiter"] as Array).size() == 2
		and (p_daten["jahre"] as Array).size() == 1
		and (p_daten["fehler"] as Array).size() == 1
		and String(p_daten["version"]) == Hauptmenue.VERSION
		and not text_raw.is_empty()
	)
	# Abschaltbar pruefen
	RegelnIdeen.setze_test_schalter({"spielprotokoll": false})
	var p_aus: String = RegelnProtokoll.starte_partie("buchtal2", "normal", false, Hauptmenue.VERSION, test_ordner)
	var aus_ok: bool = p_aus.is_empty() and not RegelnProtokoll.aktiv()
	RegelnIdeen.setze_test_schalter({})
	RegelnProtokoll.zuruecksetzen_fuer_test()
	if not gespeichert.is_empty() and FileAccess.file_exists(gespeichert):
		DirAccess.remove_absolute(gespeichert)

	_bericht(
		"R7.4 Menue & Spielprotokoll: Einfuehrung-Wahl, Aiden-Option, Version & lokales Protokoll (abschaltbar)",
		ueberg_ok and opt_ok and prot_ok and aus_ok,
		"ueberg=%s opt=%s prot=%s aus=%s ver=%s" % [str(ueberg_ok), str(opt_ok), str(prot_ok), str(aus_ok), Hauptmenue.VERSION]
	)

	# 3. Spielprotokoll wird jeden Monat auf Platte gespeichert (nicht erst am Jahresende)
	RegelnIdeen.setze_test_schalter({"spielprotokoll": true})
	var p_mon_pfad: String = RegelnProtokoll.starte_partie("buchtal2", "normal", true, Hauptmenue.VERSION, test_ordner)
	Regeln.lade_karte("buchtal2")
	var s_mon: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	Regeln.monat_weiter(s_mon) # Monat 1 -> muss sofort gespeichert sein
	var j_m1: JSON = JSON.new()
	var m1_ok: bool = FileAccess.file_exists(p_mon_pfad) and j_m1.parse(FileAccess.get_file_as_string(p_mon_pfad)) == OK and int((j_m1.data as Dictionary).get("monate_gespielt", -1)) == 1
	Regeln.monat_weiter(s_mon) # Monat 2 -> aktualisiert Datei sofort weiter
	var j_m2: JSON = JSON.new()
	var m2_ok: bool = FileAccess.file_exists(p_mon_pfad) and j_m2.parse(FileAccess.get_file_as_string(p_mon_pfad)) == OK and int((j_m2.data as Dictionary).get("monate_gespielt", -1)) == 2
	var s_hat_prot: bool = String(s_mon.get("protokoll", "")) == p_mon_pfad.get_file()
	_bericht(
		"R7.A2 Protokoll speichert jeden Monat sofort auf Platte",
		m1_ok and m2_ok and s_hat_prot,
		"m1=%s m2=%s s_prot=%s" % [str(m1_ok), str(m2_ok), str(s_hat_prot)]
	)

	# 4. Protokoll nach Fortsetzen/Laden: Dateiname im Spielstand, gleiche Datei, Spieldauer zaehlt weiter, Fallback bei fehlender Datei
	RegelnProtokoll.notiere_begleiter("schritt", "altdorf", 2, 5.0)
	var save_ok: bool = Spielstaende.speichere("test_prot_slot", {
		"karte": "buchtal2",
		"firmenname": "Testwerke",
		"regelwerk": 2,
		"schwierigkeit": "normal",
		"s": s_mon,
	}, null, false, test_ordner)
	var geladen: Dictionary = Spielstaende.lade("test_prot_slot", test_ordner)
	var gespeicherter_name: String = String(geladen.get("protokoll", ""))
	var stand_hat_name: bool = save_ok and gespeicherter_name == p_mon_pfad.get_file() and String((geladen.get("s", {}) as Dictionary).get("protokoll", "")) == gespeicherter_name
	# Sitzung beenden und danach auf Platte eine 125.5 s lange Vor-Sitzung simulieren
	RegelnProtokoll.beende_partie()
	RegelnProtokoll.zuruecksetzen_fuer_test()
	var j_edit: JSON = JSON.new()
	if j_edit.parse(FileAccess.get_file_as_string(p_mon_pfad)) == OK and j_edit.data is Dictionary:
		var ed_d: Dictionary = j_edit.data
		ed_d["spieldauer_sek"] = 125.5
		var fe: FileAccess = FileAccess.open(p_mon_pfad, FileAccess.WRITE)
		if fe != null:
			fe.store_string(JSON.stringify(ed_d, "  "))
			fe.close()
	var p_fort: String = RegelnProtokoll.fortsetzen_oder_starte(gespeicherter_name, "buchtal2", "normal", true, Hauptmenue.VERSION, test_ordner)
	Regeln.monat_weiter(s_mon) # Monat 3 in zweiter Sitzung
	var fort_daten: Dictionary = RegelnProtokoll.daten()
	var gleiche_datei: bool = p_fort == p_mon_pfad and int(fort_daten.get("sitzungen", 0)) == 2 and (fort_daten.get("begleiter", []) as Array).size() == 1 and int(fort_daten.get("monate_gespielt", 0)) == 3
	var dauer_weiter: bool = float(fort_daten.get("spieldauer_sek", 0.0)) >= 125.5
	# Fehlt die alte Protokolldatei, wird sauber eine neue angelegt
	RegelnProtokoll.beende_partie()
	if FileAccess.file_exists(p_mon_pfad):
		DirAccess.remove_absolute(p_mon_pfad)
	var p_neu: String = RegelnProtokoll.fortsetzen_oder_starte(gespeicherter_name, "buchtal2", "normal", true, Hauptmenue.VERSION, test_ordner)
	var fallback_ok: bool = not p_neu.is_empty() and FileAccess.file_exists(p_neu) and int(RegelnProtokoll.daten().get("sitzungen", 0)) == 1
	RegelnIdeen.setze_test_schalter({})
	RegelnProtokoll.zuruecksetzen_fuer_test()
	Spielstaende.loesche("test_prot_slot", test_ordner)
	if not p_neu.is_empty() and FileAccess.file_exists(p_neu):
		DirAccess.remove_absolute(p_neu)
	_bericht(
		"R7.A1 Protokoll nach Fortsetzen/Laden: Dateiname im Stand, gleiche Datei, Spieldauer zaehlt weiter, Fallback",
		stand_hat_name and gleiche_datei and dauer_weiter and fallback_ok,
		"name=%s gleich=%s dauer=%.1f fallback=%s" % [str(stand_hat_name), str(gleiche_datei), float(fort_daten.get("spieldauer_sek", 0.0)), str(fallback_ok)]
	)

	# 5. NeuesSpielPanel: Firmenname-Vorschlag wechselt auf Nordland Stromwerke, aber nie nach eigener Eingabe
	var np: NeuesSpielPanel = NeuesSpielPanel.new()
	np._baue_ui()
	var fn_start: String = np._firma_edit.text
	np._waehle_karte("nordland12")
	var fn_nord: String = np._firma_edit.text
	np._waehle_karte("buchtal2")
	var fn_zurueck: String = np._firma_edit.text
	np._firma_edit.text = "Eigene Werke"
	np._bei_firma_geaendert("Eigene Werke")
	np._waehle_karte("nordland12")
	var fn_eigen_nord: String = np._firma_edit.text
	np._waehle_karte("buchtal2")
	var fn_eigen_bucht: String = np._firma_edit.text
	np.free()
	var firma_ok: bool = (
		fn_start == "Buchtaler Stromwerke"
		and fn_nord == "Nordland Stromwerke"
		and fn_zurueck == "Buchtaler Stromwerke"
		and fn_eigen_nord == "Eigene Werke"
		and fn_eigen_bucht == "Eigene Werke"
	)
	_bericht(
		"R7.A3 Neues Spiel: Nordland Stromwerke als Vorschlag, eigene Eingabe bleibt erhalten",
		firma_ok,
		"start=%s nord=%s eigen=%s" % [fn_start, fn_nord, fn_eigen_nord]
	)


func _pruefe_r9_abschnitt4() -> void:
	Regeln.lade_karte("buchtal2")

	# Grundnetz: Altdorf + Kuehlhaus + 12-MW-Gas (mit gefuelltem Lager) ueber 110-kV-UW -> genug Erzeugung
	var s: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s["cash"] = 60000.0
	var ax: float = float(s["sites"]["alt"]["x"])
	var az: float = float(s["sites"]["alt"]["z"])
	var uw: Dictionary = RegelnBauen.ort_setzen(s, "uw", ax + 10.0, az - 4.0, {"f": "alt"})
	var gas1: Dictionary = RegelnBauen.ort_setzen(s, "gas", ax + 18.0, az - 4.0, {"f": "alt"})
	var lg1: Dictionary = RegelnBauen.ort_setzen(s, "lager_g", ax + 24.0, az - 4.0, {"f": "alt"})
	lg1["stand"] = 12000.0
	var kuehl: Dictionary = RegelnBauen.ort_setzen(s, "kuehl", ax + 10.0, az + 10.0, {"f": "alt", "mw": 2.6, "on": 1})
	s["sites"]["alt"]["on"] = 1
	var l_akw: Dictionary = Regeln.baue_leitung(s, "akw", "alt", 0)
	var l_alt_uw: Dictionary = Regeln.baue_leitung(s, "alt", String(uw["id"]), 0)
	var l_gas_uw: Dictionary = Regeln.baue_leitung(s, String(gas1["id"]), String(uw["id"]), 1)
	var l_kuehl: Dictionary = Regeln.baue_leitung(s, String(kuehl["id"]), String(uw["id"]), 0)
	for lx: Dictionary in [l_akw, l_alt_uw, l_gas_uw, l_kuehl]:
		lx["st"] = "ok"
	s["proj"] = []
	var res_heil: Dictionary = Regeln.reserve(s)

	# 1. Genug Erzeugung und ein Kunde abgeschnitten: Reserve & 6 Felder unveraendert, schaden() meldet genau den Kunden
	l_kuehl["st"] = "aus"
	Regeln.repariere(s, l_kuehl)
	var res_ab: Dictionary = Regeln.reserve(s)
	var tt_ab: Dictionary = Regeln.typtage(s)
	var sch_ab: Dictionary = Regeln.schaden(s)
	var sj_ab: Dictionary = Regeln.strom_jetzt(s, 12.0)
	var alle_tt_ok: bool = true
	for tk: String in ["soa", "sob", "soc", "wia", "wib", "wic"]:
		if String(tt_ab[tk]["status"]) == "fehlt":
			alle_tt_ok = false
	var c1_ok: bool = (
		absf(float(res_ab["reserve"]) - float(res_heil["reserve"])) < 0.05
		and alle_tt_ok
		and float(sch_ab["mw"]) > 2.0
		and (sch_ab["orte"] as Array).has(String(kuehl["id"]))
		and float(sch_ab["erzeugung_mw"]) < 0.05
		and (sch_ab["leitungen"] as Array).size() == 1
		and int(((sch_ab["leitungen"] as Array)[0] as Dictionary)["fertig_im"]) == int(s["m"]) + 1
		and float(sj_ab["kommt_nicht_an"]) > 2.0
		and float(sj_ab["fehlt"]) < 0.05
	)
	_bericht(
		"R9.4.1 Schaden: Kunde abgeschnitten -> Reserve & 6 Felder unveraendert, schaden & kommt_nicht_an getrennt",
		c1_ok,
		"res=%.1f->%.1f sch_mw=%.2f erz=%.1f kna=%.2f fehlt=%.2f" % [
			float(res_heil["reserve"]), float(res_ab["reserve"]), float(sch_ab["mw"]),
			float(sch_ab["erzeugung_mw"]), float(sj_ab["kommt_nicht_an"]), float(sj_ab["fehlt"]),
		]
	)

	# 2. Zu wenig Erzeugung bei heilen Leitungen: Reserve < 0, schaden leer
	l_kuehl["st"] = "ok"
	s["proj"] = []
	var stahl: Dictionary = RegelnBauen.ort_setzen(s, "stahl", ax + 12.0, az - 16.0, {"f": "alt", "mw": 25.0, "on": 1})
	var l_st: Dictionary = Regeln.baue_leitung(s, String(stahl["id"]), String(uw["id"]), 1)
	l_st["st"] = "ok"
	s["proj"] = []
	var res_zu_wenig: Dictionary = Regeln.reserve(s)
	var sch_zu_wenig: Dictionary = Regeln.schaden(s)
	var sj_zu_wenig: Dictionary = Regeln.strom_jetzt(s, 19.0)
	var c2_ok: bool = (
		float(res_zu_wenig["reserve"]) < -5.0
		and float(sch_zu_wenig["mw"]) == 0.0
		and (sch_zu_wenig["leitungen"] as Array).is_empty()
		and float(sj_zu_wenig["kommt_nicht_an"]) == 0.0
		and float(sj_zu_wenig["fehlt"]) > 5.0
	)
	_bericht(
		"R9.4.2 Schaden: Zu wenig Erzeugung bei heilen Leitungen -> Reserve negativ, schaden leer",
		c2_ok,
		"res=%.1f sch_mw=%.1f fehlt=%.1f kna=%.1f" % [float(res_zu_wenig["reserve"]), float(sch_zu_wenig["mw"]), float(sj_zu_wenig["fehlt"]), float(sj_zu_wenig["kommt_nicht_an"])]
	)

	# 3. Beides zugleich: zu wenig Erzeugung UND Kunde abgeschnitten -> beide getrennt
	l_kuehl["st"] = "aus"
	var res_beide: Dictionary = Regeln.reserve(s)
	var sch_beide: Dictionary = Regeln.schaden(s)
	var sj_beide: Dictionary = Regeln.strom_jetzt(s, 19.0)
	var c3_ok: bool = (
		absf(float(res_beide["reserve"]) - float(res_zu_wenig["reserve"])) < 0.05
		and float(sch_beide["mw"]) > 1.5
		and float(sj_beide["fehlt"]) > 5.0
		and float(sj_beide["kommt_nicht_an"]) > 1.5
	)
	_bericht(
		"R9.4.3 Schaden: Zu wenig Erzeugung + Kunde abgeschnitten getrennt ausgewiesen",
		c3_ok,
		"res=%.1f sch_mw=%.2f fehlt=%.2f kna=%.2f" % [float(res_beide["reserve"]), float(sch_beide["mw"]), float(sj_beide["fehlt"]), float(sj_beide["kommt_nicht_an"])]
	)

	# 4. Kraftwerk abgeschnitten: erzeugung_mw meldet die fehlende Kraftwerksleistung, Reserve bleibt heil
	l_kuehl["st"] = "ok"
	stahl["mw"] = 8.0 # mit Gas1 (12) + akw (3) + Import (4) = 19 MW >= ~13 MW -> heil genug!
	var res_vor_kw: Dictionary = Regeln.reserve(s)
	l_gas_uw["st"] = "aus"
	var res_nach_kw: Dictionary = Regeln.reserve(s)
	var sch_kw: Dictionary = Regeln.schaden(s)
	var c4_ok: bool = (
		float(res_vor_kw["reserve"]) > 0.0
		and absf(float(res_nach_kw["reserve"]) - float(res_vor_kw["reserve"])) < 0.05
		and float(sch_kw["erzeugung_mw"]) >= 11.5
		and float(sch_kw["mw"]) > 2.0
	)
	_bericht(
		"R9.4.4 Schaden: Kraftwerk abgeschnitten -> erzeugung_mw gemeldet, Reserve heil",
		c4_ok,
		"res=%.1f->%.1f erz=%.1f sch_mw=%.1f" % [float(res_vor_kw["reserve"]), float(res_nach_kw["reserve"]), float(sch_kw["erzeugung_mw"]), float(sch_kw["mw"])]
	)
	l_gas_uw["st"] = "ok"

	# 5. Leitung zu klein (dauerhafter Engpass, keine defekte Leitung): Reserve negativ, schaden leer
	var s_eng: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_eng["cash"] = 60000.0
	var ax5: float = float(s_eng["sites"]["alt"]["x"])
	var az5: float = float(s_eng["sites"]["alt"]["z"])
	var g5: Dictionary = RegelnBauen.ort_setzen(s_eng, "gas", ax5 + 10.0, az5 - 4.0, {"f": "alt"})
	var lg5: Dictionary = RegelnBauen.ort_setzen(s_eng, "lager_g", ax5 + 16.0, az5 - 4.0, {"f": "alt"})
	lg5["stand"] = 12000.0
	var f5: Dictionary = RegelnBauen.ort_setzen(s_eng, "fabrik", ax5 + 10.0, az5 + 10.0, {"f": "alt", "mw": 10.0, "on": 1})
	var l5a: Dictionary = Regeln.baue_leitung(s_eng, String(g5["id"]), String(f5["id"]), 0) # 20 kV = 8 MW < 10 MW!
	l5a["st"] = "ok"
	s_eng["proj"] = []
	var res_5: Dictionary = Regeln.reserve(s_eng)
	var sch_5: Dictionary = Regeln.schaden(s_eng)
	var c5_ok: bool = float(res_5["reserve"]) < -1.0 and float(sch_5["mw"]) == 0.0 and (sch_5["leitungen"] as Array).is_empty()
	_bericht(
		"R9.4.5 Schaden: Dauerhaft zu kleine Leitung zaehlt in Reserve, nicht als Schaden",
		c5_ok,
		"res=%.1f sch_mw=%.1f" % [float(res_5["reserve"]), float(sch_5["mw"])]
	)

	# 6. Doppelleitung (sys=2) mit einem Ausfall: bei kleiner Last 0 MW Schaden, bei >8 MW Last nur fehlender Anteil
	l5a["sys"] = 2
	var res_6_heil: Dictionary = Regeln.reserve(s_eng)
	f5["mw"] = 6.0 # <= 8 MW -> ein Stromkreis reicht!
	l5a["st"] = "aus"
	var sch_6_klein: Dictionary = Regeln.schaden(s_eng)
	f5["mw"] = 10.0 # > 8 MW -> 2 MW fehlen durch ausgefallenen 2. Stromkreis, Reserve heil > 0
	var res_6_aus: Dictionary = Regeln.reserve(s_eng)
	var sch_6_gross: Dictionary = Regeln.schaden(s_eng)
	var c6_ok: bool = (
		float(res_6_heil["reserve"]) > 0.0
		and absf(float(res_6_aus["reserve"]) - float(res_6_heil["reserve"])) < 0.05
		and float(sch_6_klein["mw"]) < 0.05
		and (sch_6_klein["leitungen"] as Array).size() == 1
		and float(sch_6_gross["mw"]) > 1.5
	)
	_bericht(
		"R9.4.6 Schaden: Doppelleitung mit einem Ausfall (kleine vs. grosse Last, Reserve stabil)",
		c6_ok,
		"res=%.1f->%.1f klein=%.2f gross=%.2f" % [float(res_6_heil["reserve"]), float(res_6_aus["reserve"]), float(sch_6_klein["mw"]), float(sch_6_gross["mw"])]
	)

	# 7. Zwei getrennte Netze: Schaden in Netz 1 taucht nicht in Netz 0 auf
	var s_n2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_n2["cash"] = 80000.0
	var ax7: float = float(s_n2["sites"]["alt"]["x"])
	var az7: float = float(s_n2["sites"]["alt"]["z"])
	s_n2["sites"]["alt"]["on"] = 1
	var l_n0: Dictionary = Regeln.baue_leitung(s_n2, "akw", "alt", 0)
	l_n0["st"] = "ok"
	var g_i: Dictionary = RegelnBauen.ort_setzen(s_n2, "gas", ax7 + 20.0, az7 + 20.0, {"f": "alt"})
	var lg_i: Dictionary = RegelnBauen.ort_setzen(s_n2, "lager_g", ax7 + 26.0, az7 + 20.0, {"f": "alt"})
	lg_i["stand"] = 12000.0
	var k_i: Dictionary = RegelnBauen.ort_setzen(s_n2, "kuehl", ax7 + 20.0, az7 + 10.0, {"f": "alt", "mw": 3.0, "on": 1})
	var l_n1: Dictionary = Regeln.baue_leitung(s_n2, String(g_i["id"]), String(k_i["id"]), 0)
	l_n1["st"] = "ok"
	s_n2["proj"] = []
	# Ermittle welches Netz g_i enthaelt (nach MW sortiert -> g_i-Netz ist 0, alt-Netz ist 1)
	var n_liste: Array[Dictionary] = Regeln.netze(s_n2)
	var idx_gi: int = 0 if (n_liste[0]["orte"] as Array).has(String(g_i["id"])) else 1
	var idx_alt: int = 1 - idx_gi
	l_n1["st"] = "aus"
	var sch_n_alt: Dictionary = Regeln.schaden(s_n2, idx_alt)
	var sch_n_gi: Dictionary = Regeln.schaden(s_n2, idx_gi)
	var c7_ok: bool = (
		n_liste.size() == 2
		and float(sch_n_alt["mw"]) == 0.0
		and (sch_n_alt["leitungen"] as Array).is_empty()
		and float(sch_n_gi["mw"]) > 2.0
		and (sch_n_gi["leitungen"] as Array).size() == 1
	)
	_bericht(
		"R9.4.7 Schaden: Zwei getrennte Netze isoliert",
		c7_ok,
		"n_alt=%.1f n_gi=%.1f" % [float(sch_n_alt["mw"]), float(sch_n_gi["mw"])]
	)


func _pruefe_r9_abschnitt5() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Leeres Lager nie schlechter als keines (Reserve, 6 Typtag-Felder, Krisenreserve & Direktaufschlag sichtbar)
	var s1: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s1["cash"] = 80000.0
	s1["m"] = 9 # Dezember (ausserhalb Fuellfenster 4..10)
	var ax: float = float(s1["sites"]["alt"]["x"])
	var az: float = float(s1["sites"]["alt"]["z"])
	var uw1: Dictionary = RegelnBauen.ort_setzen(s1, "uw", ax + 6.0, az, {"f": "alt"})
	var g1a: Dictionary = RegelnBauen.ort_setzen(s1, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var g1b: Dictionary = RegelnBauen.ort_setzen(s1, "gas", ax + 14.0, az + 6.0, {"f": "alt"})
	var st1: Dictionary = RegelnBauen.ort_setzen(s1, "stadt", ax - 10.0, az, {"f": "alt", "mw": 18.0, "on": 1})
	for paar1: Array in [[String(g1a["id"]), String(uw1["id"]), 1], [String(g1b["id"]), String(uw1["id"]), 1], [String(uw1["id"]), String(st1["id"]), 1]]:
		s1["proj"] = []
		var l1: Dictionary = Regeln.baue_leitung(s1, String(paar1[0]), String(paar1[1]), int(paar1[2]))
		l1["st"] = "ok"
	s1["proj"] = []
	var res_ohne: Dictionary = Regeln.reserve(s1)
	var tt_ohne: Dictionary = Regeln.typtage(s1)
	var kr_ohne: Dictionary = Regeln.krisenreserve(s1)
	var lg1: Dictionary = RegelnBauen.ort_setzen(s1, "lager_g_m", ax + 22.0, az, {"f": "alt"})
	lg1["stand"] = 0.0
	var res_leer: Dictionary = Regeln.reserve(s1)
	var tt_leer: Dictionary = Regeln.typtage(s1)
	var kr_leer: Dictionary = Regeln.krisenreserve(s1)
	var lg1_info: Dictionary = Regeln.lager(s1)[0]
	var tt_gleich: bool = true
	for k_t: String in RegelnStromdaten.TYPTAGE_SCHLUESSEL:
		if String(tt_ohne[k_t]["status"]) != String(tt_leer[k_t]["status"]):
			tt_gleich = false
	_bericht(
		"R9.5.1 Leeres Lager nie schlechter als gar kein Lager (Reserve, Typtage, Krise & Aufschlag)",
		absf(float(res_ohne["reserve"]) - float(res_leer["reserve"])) < 0.05
		and tt_gleich
		and absf(float(kr_ohne["reserve"]) - float(kr_leer["reserve"])) < 0.05
		and float(lg1_info["direkt_aufschlag_tsd"]) > 1.0,
		"res=%.1f->%.1f kr=%.1f->%.1f auf=%.1f" % [
			float(res_ohne["reserve"]), float(res_leer["reserve"]),
			float(kr_ohne["reserve"]), float(kr_leer["reserve"]),
			float(lg1_info["direkt_aufschlag_tsd"]),
		]
	)

	# 2. Sommerfuellung erreicht >= 85 % mit kleinem UND grossem Gaskraftwerk sowie bei tagespreis-Anteil < 100 %
	var sommer_ok_klein: bool = false
	var sommer_ok_gross: bool = false
	var ant_klein: float = 0.0
	var ant_gross: float = 0.0
	for fall_idx: int in range(2):
		var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
		s2["cash"] = 200000.0
		s2["m"] = 1 # April (Start Sommerfenster 4..10)
		var uw2: Dictionary = RegelnBauen.ort_setzen(s2, "uw", ax + 6.0, az, {"f": "alt"})
		var kw_art: String = "gas" if fall_idx == 0 else "gas_g"
		var kw2: Dictionary = RegelnBauen.ort_setzen(s2, kw_art, ax + 14.0, az - 6.0, {"f": "alt"})
		var st2: Dictionary = RegelnBauen.ort_setzen(s2, "stadt", ax - 10.0, az, {"f": "alt", "mw": 10.0 if fall_idx == 0 else 28.0, "on": 1})
		var lv_k: int = 1
		for paar2: Array in [[String(kw2["id"]), String(uw2["id"]), lv_k], [String(uw2["id"]), String(st2["id"]), 1]]:
			s2["proj"] = []
			var l2: Dictionary = Regeln.baue_leitung(s2, String(paar2[0]), String(paar2[1]), int(paar2[2]))
			l2["st"] = "ok"
		s2["proj"] = []
		var lg2: Dictionary = RegelnBauen.ort_setzen(s2, "lager_g_m", ax + 22.0, az, {"f": "alt"})
		lg2["stand"] = 0.0
		# Auch mit Anteil 0.5 bei alleinigem Tagespreis darf das Fuellen nicht ausgebremst werden!
		Regeln.setze_lager(s2, String(lg2["id"]), {
			"bezug": [{"art": "tagespreis", "id": "", "anteil": 0.5}],
			"fuellen": {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.25},
		})
		for _ms: int in range(7): # April..Oktober (7 Monate)
			Regeln.monat_weiter(s2)
		var kap2: float = float(RegelnDaten.ARTEN["lager_g_m"]["kap"])
		var f_ant: float = float(lg2["stand"]) / kap2
		if fall_idx == 0:
			ant_klein = f_ant
			sommer_ok_klein = f_ant >= 0.85
		else:
			ant_gross = f_ant
			sommer_ok_gross = f_ant >= 0.85
	_bericht(
		"R9.5.2 Sommerfuellung >= 85 % bei kleinem & grossem Kraftwerk (auch bei Tagespreis-Anteil < 100 %)",
		sommer_ok_klein and sommer_ok_gross,
		"klein=%.1f%% gross=%.1f%%" % [ant_klein * 100.0, ant_gross * 100.0]
	)

	# 3. Notvorrat (Standard 25 %): bleibt im normalen Winter liegen, hilft in Gaskrise, auf 0 stellbar
	var s3: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s3["cash"] = 120000.0
	s3["m"] = 9 # Dezember (Winter, ausserhalb Fuellfenster)
	var uw3: Dictionary = RegelnBauen.ort_setzen(s3, "uw", ax + 6.0, az, {"f": "alt"})
	var kw3: Dictionary = RegelnBauen.ort_setzen(s3, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var st3: Dictionary = RegelnBauen.ort_setzen(s3, "stadt", ax - 10.0, az, {"f": "alt", "mw": 14.0, "on": 1})
	for paar3: Array in [[String(kw3["id"]), String(uw3["id"]), 1], [String(uw3["id"]), String(st3["id"]), 1]]:
		s3["proj"] = []
		var l3: Dictionary = Regeln.baue_leitung(s3, String(paar3[0]), String(paar3[1]), int(paar3[2]))
		l3["st"] = "ok"
	s3["proj"] = []
	var lg3: Dictionary = RegelnBauen.ort_setzen(s3, "lager_g", ax + 22.0, az, {"f": "alt"})
	var kap3: float = float(RegelnDaten.ARTEN["lager_g"]["kap"]) # 16000 -> 25 % = 4000
	lg3["stand"] = kap3 * 0.30 # 4800 MWh (knapp ueber 25 % Notvorrat)
	Regeln.monat_weiter(s3)
	var stand_normal: float = float(lg3["stand"])
	# Weiterer Normalmonat: Notvorrat bleibt exakt bei 25 % (4000) stehen
	Regeln.monat_weiter(s3)
	var stand_normal2: float = float(lg3["stand"])
	# Jetzt Gaskrise: Notvorrat wird freigegeben und sinkt deutlich!
	s3["kris"] = 4
	s3["px"]["gas"] = 180.0
	Regeln.monat_weiter(s3)
	var stand_krise: float = float(lg3["stand"])
	# Gegenprobe mit not = 0.0 im normalen Winter: Lager entleert sich komplett
	s3["kris"] = 0
	s3["m"] = 9
	lg3["stand"] = 2500.0
	Regeln.setze_lager(s3, String(lg3["id"]), {"fuellen": {"ziel": 0.9, "ab": 4, "bis": 10, "not": 0.0}})
	Regeln.monat_weiter(s3)
	var stand_not0: float = float(lg3["stand"])
	_bericht(
		"R9.5.3 Notvorrat (25 %): im Normalwinter geschuetzt, in Gaskrise aktiv, auf 0 stellbar",
		absf(stand_normal - kap3 * 0.25) < 5.0
		and absf(stand_normal2 - kap3 * 0.25) < 5.0
		and stand_krise < kap3 * 0.15
		and stand_not0 < 100.0,
		"norm1=%.0f norm2=%.0f krise=%.0f not0=%.0f" % [stand_normal, stand_normal2, stand_krise, stand_not0]
	)

	# 4. Lager ohne passendes Kraftwerk in Reichweite
	var s4: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s4["cash"] = 80000.0
	var vor_kein: Dictionary = Regeln.lager_vorschau(s4, "lager_o", ax, az) # kein Oelkraftwerk auf Karte
	_bericht(
		"R9.5.4 Lager ohne passendes Kraftwerk in Reichweite",
		(vor_kein["ziele"] as Array).is_empty() and float(vor_kein["reicht_monate"]) == 0.0 and float(vor_kein["spart_jahr"]) == 0.0,
		"ziele=%s reicht=%.1f spart_j=%.1f" % [str(vor_kein["ziele"]), float(vor_kein["reicht_monate"]), float(vor_kein["spart_jahr"])]
	)

	# 5. krisenreserve() trennt Krisenrisiko sauber von der normalen Reserve
	var s5: Dictionary = s1.duplicate(true)
	# s1 hatte 2x gas + lager_g_m (leer)
	var lg5_id: String = String(lg1["id"])
	s5["sites"][lg5_id]["stand"] = 0.0
	var res5_leer: Dictionary = Regeln.reserve(s5)
	var kr5_leer: Dictionary = Regeln.krisenreserve(s5)
	s5["sites"][lg5_id]["stand"] = 24000.0
	var res5_voll: Dictionary = Regeln.reserve(s5)
	var kr5_voll: Dictionary = Regeln.krisenreserve(s5)
	_bericht(
		"R9.5.5 krisenreserve() zeigt Gaskrisen-Luecke ohne Vorrat und volle Deckung mit Vorrat",
		float(res5_leer["reserve"]) > 0.0
		and float(kr5_leer["reserve"]) < float(res5_leer["reserve"]) - 5.0
		and float(kr5_leer["fehlt_mwh"]) > 1000.0
		and float(kr5_leer["lager_reicht_monate"]) == 0.0
		and absf(float(res5_voll["reserve"]) - float(res5_leer["reserve"])) < 0.05
		and float(kr5_voll["fehlt_mwh"]) < 1.0
		and float(kr5_voll["lager_reicht_monate"]) > 2.0
		and absf(float(kr5_voll["reserve"]) - float(res5_voll["reserve"])) < 0.05,
		"norm=%.1f kr_leer=%.1f(fehlt=%.0f) kr_voll=%.1f(mon=%.1f)" % [
			float(res5_leer["reserve"]), float(kr5_leer["reserve"]), float(kr5_leer["fehlt_mwh"]),
			float(kr5_voll["reserve"]), float(kr5_voll["lager_reicht_monate"]),
		]
	)


func _pruefe_r9_abschnitt6() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Reserve mit und ohne Vertrag exakt gleich (auch beim Auslaufen), Krisenreserve steigt mit Vertrag
	var s1: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s1["cash"] = 120000.0
	var ax: float = float(s1["sites"]["alt"]["x"])
	var az: float = float(s1["sites"]["alt"]["z"])
	var uw1: Dictionary = RegelnBauen.ort_setzen(s1, "uw", ax + 6.0, az, {"f": "alt"})
	var g1a: Dictionary = RegelnBauen.ort_setzen(s1, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var g1b: Dictionary = RegelnBauen.ort_setzen(s1, "gas", ax + 14.0, az + 6.0, {"f": "alt"})
	var st1: Dictionary = RegelnBauen.ort_setzen(s1, "stadt", ax - 10.0, az, {"f": "alt", "mw": 18.0, "on": 1})
	for paar1: Array in [[String(g1a["id"]), String(uw1["id"]), 1], [String(g1b["id"]), String(uw1["id"]), 1], [String(uw1["id"]), String(st1["id"]), 1]]:
		s1["proj"] = []
		var l1: Dictionary = Regeln.baue_leitung(s1, String(paar1[0]), String(paar1[1]), int(paar1[2]))
		l1["st"] = "ok"
	s1["proj"] = []
	var res_ohne_vt: Dictionary = Regeln.reserve(s1)
	var kr_ohne_vt: Dictionary = Regeln.krisenreserve(s1)
	var err_vt1: String = Regeln.schliesse_liefervertrag(s1, "gas_nord", "gas", 6000.0, 1, true)
	var res_mit_vt: Dictionary = Regeln.reserve(s1)
	var kr_mit_vt: Dictionary = Regeln.krisenreserve(s1)
	_bericht(
		"R9.6.1 Reserve mit und ohne Vertrag identisch, Krisenreserve steigt deutlich mit Vertrag",
		err_vt1.is_empty()
		and absf(float(res_ohne_vt["reserve"]) - float(res_mit_vt["reserve"])) < 0.05
		and float(kr_mit_vt["reserve"]) > float(kr_ohne_vt["reserve"]) + 5.0
		and float(kr_mit_vt["fehlt_mwh"]) < 1.0,
		"norm=%.1f->%.1f krise=%.1f->%.1f" % [
			float(res_ohne_vt["reserve"]), float(res_mit_vt["reserve"]),
			float(kr_ohne_vt["reserve"]), float(kr_mit_vt["reserve"]),
		]
	)

	# 2 & 3. Laufzeiten (1/3/5 Jahre mit Rabatt), Hinweis 2 Monate vorher (liefervertrag_bald) & Verlaengerung
	var s2: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2["cash"] = 120000.0
	var lief2: Array = Regeln.lieferanten(s2, "gas")
	var lz_ok: bool = false
	for l_e: Dictionary in lief2:
		if String(l_e["id"]) == "gas_nord":
			var lz: Array = l_e["laufzeiten"]
			if lz.size() == 3:
				var p1: float = float(lz[0]["preis"])
				var p3: float = float(lz[1]["preis"])
				var p5: float = float(lz[2]["preis"])
				lz_ok = p3 < p1 and p5 < p3 and int(lz[1]["jahre"]) == 3 and int(lz[2]["jahre"]) == 5
	Regeln.schliesse_liefervertrag(s2, "gas_nord", "gas", 4000.0, 1, true)
	var bald_ev: Dictionary = {}
	var verl_ev: Dictionary = {}
	# Nach 10 Monaten (rest_monate == 2) muss liefervertrag_bald kommen; nach 12 Monaten automatische Verlaengerung!
	for step2: int in range(12):
		if step2 == 9:
			s2["px"]["gas"] = 120.0 # Preis aendert sich vor Hinweis & Verlaengerung
		var ev2: Array = Regeln.monat_weiter(s2)
		for e_v: Dictionary in ev2:
			if String(e_v.get("t", "")) == "liefervertrag_bald":
				bald_ev = e_v
			elif String(e_v.get("t", "")) == "liefervertrag_verlaengert":
				verl_ev = e_v
	var vt_nach_verl: Variant = null
	for l_e2: Dictionary in Regeln.lieferanten(s2, "gas"):
		if String(l_e2["id"]) == "gas_nord":
			vt_nach_verl = l_e2["vertrag"]
	# Jetzt Verlaengerung ausschalten -> laeuft nach weiteren 12 Monaten sauber aus
	var err_set_v: String = Regeln.setze_vertrag(s2, "gas_nord", {"verlaengern": false})
	var ende_ev: bool = false
	for _step3: int in range(12):
		var ev3: Array = Regeln.monat_weiter(s2)
		for e_v3: Dictionary in ev3:
			if String(e_v3.get("t", "")) == "liefervertrag_ende":
				ende_ev = true
	var vt_nach_ende: Variant = null
	for l_e3: Dictionary in Regeln.lieferanten(s2, "gas"):
		if String(l_e3["id"]) == "gas_nord":
			vt_nach_ende = l_e3["vertrag"]
	_bericht(
		"R9.6.2 Laufzeiten 1/3/5J, automatische Verlaengerung zum neuen Preis & Abschalten",
		lz_ok and not verl_ev.is_empty() and vt_nach_verl is Dictionary
		and int((vt_nach_verl as Dictionary)["rest_monate"]) == 12
		and absf(float((vt_nach_verl as Dictionary)["preis"]) - float(verl_ev["preis_neu"])) < 0.1
		and err_set_v.is_empty() and ende_ev and vt_nach_ende == null,
		"lz=%s p_alt=%.1f p_neu=%.1f ende=%s" % [str(lz_ok), float(verl_ev.get("preis_alt", 0.0)), float(verl_ev.get("preis_neu", 0.0)), str(ende_ev)]
	)
	_bericht(
		"R9.6.3 Hinweis liefervertrag_bald genau 2 Monate vor Ablauf",
		not bald_ev.is_empty() and String(bald_ev.get("lieferant", "")) == "gas_nord"
		and float(bald_ev.get("preis_alt", 0.0)) > 0.0 and float(bald_ev.get("preis_neu", 0.0)) > 0.0
		and bool(bald_ev.get("verlaengern", false)) and int(bald_ev.get("ende_monat", 0)) == 12,
		"alt=%.1f neu=%.1f ende_m=%d" % [float(bald_ev.get("preis_alt", 0.0)), float(bald_ev.get("preis_neu", 0.0)), int(bald_ev.get("ende_monat", 0))]
	)

	# 4. Kuendigung kostet 3 Monatsgebuehren
	var s4: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s4["cash"] = 50000.0
	Regeln.schliesse_liefervertrag(s4, "gas_nord", "gas", 10000.0, 3, true)
	var k_kosten: float = Regeln.kuendigungskosten(s4, "gas_nord")
	var cash_vor_k: float = float(s4["cash"])
	var k_err: String = Regeln.kuendige_liefervertrag(s4, "gas_nord")
	var cash_diff_k: float = cash_vor_k - float(s4["cash"])
	_bericht(
		"R9.6.4 Kuendigung eines Liefervertrags kostet 3 Monatsgebuehren",
		k_err.is_empty() and k_kosten > 300.0 and absf(cash_diff_k - k_kosten) < 0.1,
		"kosten=%.1f abgebucht=%.1f" % [k_kosten, cash_diff_k]
	)

	# 5. Vertrag ohne Lager beliefert Kraftwerke direkt, spart Aufschlag & Ertrags-Invariante 0.000
	var s5_ohne: Dictionary = s1.duplicate(true)
	Regeln.kuendige_liefervertrag(s5_ohne, "gas_nord")
	s5_ohne["cash"] = 100000.0
	var s5_mit: Dictionary = s5_ohne.duplicate(true)
	Regeln.schliesse_liefervertrag(s5_mit, "gas_ost", "gas", 6000.0, 3, true)
	var dm_o: Dictionary = RegelnFinanzlage.monatsmix(s5_ohne, Regeln.heute(s5_ohne))
	var dm_m: Dictionary = RegelnFinanzlage.monatsmix(s5_mit, Regeln.heute(s5_mit))
	var sim_o: Dictionary = RegelnRohstoffe.berechne_monat(s5_ohne, dm_o, false)
	var sim_m: Dictionary = RegelnRohstoffe.berechne_monat(s5_mit, dm_m, false)
	var erg_m: float = Regeln.ergebnis(s5_mit, dm_m)
	var sum_e_m: float = 0.0
	for sid_m: String in s5_mit["sites"]:
		sum_e_m += float(Regeln.ertrag(s5_mit, s5_mit["sites"][sid_m], dm_m)["netto"])
	var inv_m: float = absf((sum_e_m + Regeln.firmenkosten_netto(s5_mit, dm_m)) - erg_m)
	var vers_g1a: Dictionary = Regeln.versorgung(s5_mit, String(g1a["id"]))
	_bericht(
		"R9.6.5 Vertrag ohne Lager beliefert direkt, spart Aufschlag & Ertrags-Invariante exakt",
		float(sim_m["netto"]) > float(sim_o["netto"]) + 50.0
		and float((sim_m["gedeckt_aus_vertrag"] as Dictionary).get(String(g1a["id"]), 0.0)) > 100.0
		and float(vers_g1a["gedeckt"]) >= float(vers_g1a["bedarf"]) - 1.0
		and inv_m < 0.01,
		"netto_diff=+%.1f aus_vt=%.0f inv=%.3f" % [
			float(sim_m["netto"]) - float(sim_o["netto"]),
			float((sim_m["gedeckt_aus_vertrag"] as Dictionary).get(String(g1a["id"]), 0.0)),
			inv_m,
		]
	)

	# 6. Zu viel bestellt & menge_rat aus ruhigem Monat der letzten 12
	var s6: Dictionary = s5_ohne.duplicate(true)
	s6["roh_verbrauch_hist"] = {"gas": [14000.0, 12000.0, 9500.0, 7200.0, 6800.0, 6500.0, 7000.0, 8200.0, 10500.0, 13000.0, 15000.0, 14500.0]}
	var vor6: Dictionary = Regeln.vertrag_vorschau(s6, "gas_nord", "gas", 19000.0, 1)
	Regeln.schliesse_liefervertrag(s6, "gas_nord", "gas", 19000.0, 1, true)
	var vt6: Dictionary = {}
	for l_e6: Dictionary in Regeln.lieferanten(s6, "gas"):
		if String(l_e6["id"]) == "gas_nord":
			vt6 = l_e6["vertrag"]
	_bericht(
		"R9.6.6 Zu viel bestellt ausgewiesen & menge_rat aus ruhigem Monat (nicht Spitze)",
		float(vor6["menge_rat"]) >= 6500.0 and float(vor6["menge_rat"]) <= 8500.0
		and float(vt6.get("zu_viel_mwh", 0.0)) > 5000.0
		and float(vt6.get("zu_viel_kosten", 0.0)) > 50.0,
		"rat=%.0f zu_viel=%.0fMWh/%.1fTsd" % [float(vor6["menge_rat"]), float(vt6.get("zu_viel_mwh", 0.0)), float(vt6.get("zu_viel_kosten", 0.0))]
	)

	# 7. vertrag_vorschau gegen wirklich gespielte 12-Monats-Partie (stabiler Marktpreis fuer fairen Vergleich)
	var s7_base: Dictionary = s5_ohne.duplicate(true)
	s7_base["m"] = 1 # April
	s7_base["cash"] = 200000.0
	var vor7: Dictionary = Regeln.vertrag_vorschau(s7_base, "gas_ost", "gas", 6000.0, 1)
	var s7_vt: Dictionary = s7_base.duplicate(true)
	var s7_tp: Dictionary = s7_base.duplicate(true)
	Regeln.schliesse_liefervertrag(s7_vt, "gas_ost", "gas", 6000.0, 1, true)
	var echt_vt_tsd: float = 0.0
	var echt_tp_tsd: float = 0.0
	for _m7: int in range(12):
		# Marktpreis konstant halten (wie Vorschau-Annahme), nur Saisonalitaet & echte Netzauslastung wirken lassen
		s7_vt["px"]["gas"] = 98.0
		s7_tp["px"]["gas"] = 98.0
		s7_vt["kris"] = 0
		s7_tp["kris"] = 0
		s7_vt["lieferausfaelle"] = {}
		var d_v7: Dictionary = RegelnFinanzlage.monatsmix(s7_vt, Regeln.heute(s7_vt))
		var d_t7: Dictionary = RegelnFinanzlage.monatsmix(s7_tp, Regeln.heute(s7_tp))
		var r_v7: Dictionary = RegelnRohstoffe.berechne_monat(s7_vt, d_v7, false)
		var r_t7: Dictionary = RegelnRohstoffe.berechne_monat(s7_tp, d_t7, false)
		# Echte Gas-Ausgaben dieses Monats = d_fuel_gas - ersparnis (bei nur Gas-Kraftwerken exakt)
		echt_vt_tsd += float(d_v7["fuels"]) - float(r_v7["ersparnis"])
		echt_tp_tsd += float(d_t7["fuels"]) - float(r_t7["ersparnis"])
		Regeln.monat_weiter(s7_vt)
		Regeln.monat_weiter(s7_tp)
	var vor_diff: float = float(vor7["tagespreis_jahr"]) - float(vor7["kosten_jahr"])
	var echt_diff: float = echt_tp_tsd - echt_vt_tsd
	var rel_err_vt: float = absf(float(vor7["kosten_jahr"]) - echt_vt_tsd) / maxf(1.0, echt_vt_tsd)
	var rel_err_tp: float = absf(float(vor7["tagespreis_jahr"]) - echt_tp_tsd) / maxf(1.0, echt_tp_tsd)
	_bericht(
		"R9.6.7 vertrag_vorschau stimmt gegen echte 12-Monats-Partie",
		rel_err_vt < 0.25 and rel_err_tp < 0.25
		and vor_diff > 0.0 and echt_diff > 0.0
		and float(vor7["krise_jahr"]) > float(vor7["tagespreis_jahr"]) * 1.15,
		"vor=(%.0f/%.0f/kr%.0f) echt=(%.0f/%.0f) err=(%.0f%%,%.0f%%)" % [
			float(vor7["kosten_jahr"]), float(vor7["tagespreis_jahr"]), float(vor7["krise_jahr"]),
			echt_vt_tsd, echt_tp_tsd, rel_err_vt * 100.0, rel_err_tp * 100.0,
		]
	)


func _pruefe_r9_abschnitt7() -> void:
	Regeln.lade_karte("buchtal2")

	# 1. Quellen-Tooltip-Werte: Wind nachts (mw == moeglich < hoechst, abgeregelt == 0) & Solar nachts (0, 0, hoechst > 0)
	var s1: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s1["cash"] = 120000.0
	s1["m"] = 5 # August
	var w_arr1: Array[float] = []
	for _h1: int in range(24):
		w_arr1.append(0.55)
	s1["wx"] = {"wind": w_arr1, "sun": 0.8, "cold": 1.0}
	var ax: float = float(s1["sites"]["alt"]["x"])
	var az: float = float(s1["sites"]["alt"]["z"])
	var uw1: Dictionary = RegelnBauen.ort_setzen(s1, "uw", ax + 6.0, az, {"f": "alt"})
	var st1: Dictionary = RegelnBauen.ort_setzen(s1, "stadt", ax - 10.0, az, {"f": "alt", "mw": 22.0, "on": 1})
	var wp1: Dictionary = RegelnBauen.ort_setzen(s1, "wind_g", ax + 14.0, az - 8.0, {"f": "alt", "mw": 20.0, "q": 0.90})
	var sp1: Dictionary = RegelnBauen.ort_setzen(s1, "solar_g", ax + 14.0, az + 8.0, {"f": "alt", "mw": 12.0, "q": 0.95})
	for paar1: Array in [[String(wp1["id"]), String(uw1["id"]), 1], [String(sp1["id"]), String(uw1["id"]), 1], [String(uw1["id"]), String(st1["id"]), 1]]:
		s1["proj"] = []
		var l1: Dictionary = Regeln.baue_leitung(s1, String(paar1[0]), String(paar1[1]), int(paar1[2]))
		l1["st"] = "ok"
	s1["proj"] = []
	var sj23: Dictionary = Regeln.strom_jetzt(s1, 23.0)
	var q_wind: Dictionary = {}
	var q_solar: Dictionary = {}
	for q_e: Dictionary in sj23["quellen"]:
		if String(q_e["art"]) == "wind":
			q_wind = q_e
		elif String(q_e["art"]) == "solar":
			q_solar = q_e
	var w_ok: bool = (
		not q_wind.is_empty()
		and float(q_wind["mw"]) > 3.0
		and absf(float(q_wind["mw"]) - float(q_wind["moeglich"])) < 0.1
		and float(q_wind["moeglich"]) < float(q_wind["hoechst"]) - 2.0
		and float(q_wind["abgeregelt"]) < 0.05
	)
	var s_ok: bool = (
		not q_solar.is_empty()
		and float(q_solar["mw"]) < 0.05
		and float(q_solar["moeglich"]) < 0.05
		and float(q_solar["hoechst"]) >= 11.5
		and float(q_solar["abgeregelt"]) < 0.05
	)
	_bericht(
		"R9.7.1 Quellen nachts: Wind (mw==moeglich<hoechst, abg=0) & Solar (0, 0, hoechst>0)",
		w_ok and s_ok,
		"wind=(%.1f/%.1f/%.1f abg=%.1f) solar=(%.1f/%.1f/%.1f)" % [
			float(q_wind.get("mw", 0.0)), float(q_wind.get("moeglich", 0.0)), float(q_wind.get("hoechst", 0.0)), float(q_wind.get("abgeregelt", 0.0)),
			float(q_solar.get("mw", 0.0)), float(q_solar.get("moeglich", 0.0)), float(q_solar.get("hoechst", 0.0)),
		]
	)

	# 2. Echte Abregelung mit Grund: "leitung" (20-kV-Leitung voll) vs. "ueberschuss" (mehr Wind als Last+Export)
	var s2_l: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2_l["cash"] = 120000.0
	var w_stark: Array[float] = []
	for _h2: int in range(24):
		w_stark.append(0.95)
	s2_l["wx"] = {"wind": w_stark, "sun": 0.5, "cold": 1.0}
	var uw2: Dictionary = RegelnBauen.ort_setzen(s2_l, "uw", ax + 4.0, az, {"f": "alt"})
	var st2: Dictionary = RegelnBauen.ort_setzen(s2_l, "stadt", ax - 10.0, az, {"f": "alt", "mw": 25.0, "on": 1})
	var wp2: Dictionary = RegelnBauen.ort_setzen(s2_l, "wind", ax + 12.0, az, {"f": "alt", "mw": 20.0, "q": 1.0})
	# Nur eine 20-kV-Leitung (cap 8 MW) vom 20-MW-Windpark zum UW -> Leitung voll!
	for paar2l: Array in [[String(wp2["id"]), String(uw2["id"]), 0], [String(uw2["id"]), String(st2["id"]), 1]]:
		s2_l["proj"] = []
		var l2_eng: Dictionary = Regeln.baue_leitung(s2_l, String(paar2l[0]), String(paar2l[1]), int(paar2l[2]))
		l2_eng["st"] = "ok"
	s2_l["proj"] = []
	var sj2_l: Dictionary = Regeln.strom_jetzt(s2_l, 12.0)
	var abg_l_mw: float = 0.0
	var abg_l_gr: String = ""
	for q_e2: Dictionary in sj2_l["quellen"]:
		if String(q_e2["art"]) == "wind":
			abg_l_mw = float(q_e2["abgeregelt"])
			abg_l_gr = String(q_e2["abregeln_grund"])

	# Ueberschuss-Fall: riesiger Windpark ueber dicke 110-kV-Leitung an kleines Dorf ohne Netzanschluss
	var s2_u: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s2_u["cash"] = 120000.0
	s2_u["wx"] = {"wind": w_stark, "sun": 0.5, "cold": 1.0}
	s2_u["sites"]["alt"]["on"] = 1
	var uw2u: Dictionary = RegelnBauen.ort_setzen(s2_u, "uw", ax + 6.0, az, {"f": "alt"})
	var wp2u: Dictionary = RegelnBauen.ort_setzen(s2_u, "wind", ax + 14.0, az, {"f": "alt", "mw": 22.0, "q": 1.0})
	# Kein Netzanschluss angeschlossen -> nur alt (~2 MW Last) -> Ueberschuss abgeregelt!
	for paar_u: Array in [[String(wp2u["id"]), String(uw2u["id"]), 1], [String(uw2u["id"]), "alt", 0]]:
		s2_u["proj"] = []
		var lu: Dictionary = Regeln.baue_leitung(s2_u, String(paar_u[0]), String(paar_u[1]), int(paar_u[2]))
		lu["st"] = "ok"
	s2_u["proj"] = []
	var sj2_u: Dictionary = Regeln.strom_jetzt(s2_u, 12.0)
	var abg_u_mw: float = 0.0
	var abg_u_gr: String = ""
	for q_e3: Dictionary in sj2_u["quellen"]:
		if String(q_e3["art"]) == "wind":
			abg_u_mw = float(q_e3["abgeregelt"])
			abg_u_gr = String(q_e3["abregeln_grund"])
	_bericht(
		"R9.7.2 Abregelung mit Grund: Leitung voll ('leitung') vs. Ueberschuss ('ueberschuss')",
		abg_l_mw > 5.0 and abg_l_gr == "leitung" and abg_u_mw > 5.0 and abg_u_gr == "ueberschuss",
		"leitung=%.1f(%s) ueberschuss=%.1f(%s)" % [abg_l_mw, abg_l_gr, abg_u_mw, abg_u_gr]
	)

	# 3. Batterie laedt NIE aus Gas (weder ohne Wind/Sonne noch wenn Gas im Sommer mitlaeuft)
	var s3: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s3["cash"] = 120000.0
	s3["m"] = 5 # August (billiger Sommer-Gaspreis)
	var w_null: Array[float] = []
	for _h3: int in range(24):
		w_null.append(0.0)
	s3["wx"] = {"wind": w_null, "sun": 0.0, "cold": 1.0}
	var uw3: Dictionary = RegelnBauen.ort_setzen(s3, "uw", ax + 6.0, az, {"f": "alt"})
	var g3: Dictionary = RegelnBauen.ort_setzen(s3, "gas", ax + 14.0, az - 6.0, {"f": "alt"})
	var bat3: Dictionary = RegelnBauen.ort_setzen(s3, "bat_m", ax + 14.0, az + 6.0, {"f": "alt"})
	var st3: Dictionary = RegelnBauen.ort_setzen(s3, "stadt", ax - 10.0, az, {"f": "alt", "mw": 8.0, "on": 1})
	for paar3: Array in [[String(g3["id"]), String(uw3["id"]), 1], [String(bat3["id"]), String(uw3["id"]), 1], [String(uw3["id"]), String(st3["id"]), 1]]:
		s3["proj"] = []
		var l3: Dictionary = Regeln.baue_leitung(s3, String(paar3[0]), String(paar3[1]), int(paar3[2]))
		l3["st"] = "ok"
	s3["proj"] = []
	var d3: Dictionary = RegelnNetz.rechne_tag(s3, 5, s3["wx"], {"soc": 0.0})
	var chg_aus_gas: float = 0.0
	for v_c3: float in d3["chg"]:
		chg_aus_gas += v_c3
	_bericht(
		"R9.7.3 Batterie laedt nie aus Gas (auch im Sommer bei niedrigem Gaspreis)",
		chg_aus_gas < 0.001,
		"chg_sum=%.4f" % chg_aus_gas
	)

	# 4. Batterie laedt aus Wind/Sonne-Ueberschuss & verteilt Entladung ueber Abendspitze (17-21h statt 16h-Zacke)
	var s4: Dictionary = s3.duplicate(true)
	var w_nacht: Array[float] = []
	for h4: int in range(24):
		# Nachts & mittags starker Wind, abends (16-22h) wenig Wind -> klassischer August-Abend!
		w_nacht.append(0.95 if (h4 < 15 or h4 >= 22) else 0.10)
	s4["wx"] = {"wind": w_nacht, "sun": 0.85, "cold": 1.0}
	var wp4: Dictionary = RegelnBauen.ort_setzen(s4, "wind", ax + 20.0, az, {"f": "alt", "mw": 18.0, "q": 1.0})
	var l4_w: Dictionary = Regeln.baue_leitung(s4, String(wp4["id"]), String(uw3["id"]), 1)
	l4_w["st"] = "ok"
	s4["proj"] = []
	var d4: Dictionary = RegelnNetz.rechne_tag(s4, 5, s4["wx"], {"soc": 0.0})
	var chg_sum4: float = 0.0
	for v_c4: float in d4["chg"]:
		chg_sum4 += v_c4
	var bat_16: float = float((d4["bat"] as Array)[16])
	var abend_stunden: int = 0
	var abend_sum: float = 0.0
	var abend_max: float = 0.0
	for h_ab: int in range(17, 22):
		var bv: float = float((d4["bat"] as Array)[h_ab])
		if bv > 0.2:
			abend_stunden += 1
		abend_sum += bv
		abend_max = maxf(abend_max, bv)
	# Auch Batterie-"moeglich" in strom_jetzt pruefen (um 15 Uhr voll geladen)
	var sj15: Dictionary = Regeln.strom_jetzt(s4, 15.0)
	var bat_moeg15: float = 0.0
	for q_b: Dictionary in sj15["quellen"]:
		if String(q_b["art"]) == "bat":
			bat_moeg15 = float(q_b["moeglich"])
	_bericht(
		"R9.7.4 Batterie laedt aus Wind/Sonne & verteilt Entladung ueber Abendspitze (17-21h, keine 16h-Zacke)",
		chg_sum4 > 10.0 and bat_16 < 0.05 and abend_stunden >= 4 and abend_sum > 8.0 and abend_max < abend_sum * 0.50 and bat_moeg15 > 4.0,
		"chg=%.1f b16=%.2f abend_h=%d sum=%.1f max=%.1f moeg15=%.1f" % [chg_sum4, bat_16, abend_stunden, abend_sum, abend_max, bat_moeg15]
	)


func _pruefe_r9_abschnitt2() -> void:
	# Kohlehafen-Kuestenregel auf beiden spielbaren Karten (buchtal2 & nordland12):
	# 1. Keine Flussufer-Stellen erlaubt, jeder erlaubte Punkt hat echtes Meer an der Kaikante & trockenes Land dahinter
	for karte_name: String in ["buchtal2", "nordland12"]:
		Regeln.lade_karte(karte_name)
		var s_k: Dictionary = Regeln.neues_spiel(77, 2, "normal")
		s_k["cash"] = 80000.0
		s_k["own"] = RegelnLand.feld_ids()
		s_k["sk"]["hafenhandel"] = 1
		var erlaubt: int = 0
		var fehler_kai: int = 0
		var fehler_land: int = 0
		var fehler_fluss: int = 0
		var snap_ok: bool = false
		var bau_gleich: bool = false
		var felder_k: Dictionary = RegelnLand.karte()["felder"]
		for fid: String in felder_k:
			var fx: float = float(felder_k[fid]["x"])
			var fz: float = float(felder_k[fid]["z"])
			for ox: int in range(-44, 48, 4):
				for oz: int in range(-44, 48, 4):
					var px: float = fx + float(ox)
					var pz: float = fz + float(oz)
					if Regeln.darf_bauen(s_k, "kohlehafen", px, pz).is_empty():
						erlaubt += 1
						var pr: Dictionary = RegelnLand.kuesten_pruefung(px, pz)
						var w: float = float(pr["winkel"])
						var dx: float = sin(w)
						var dz: float = cos(w)
						if RegelnLand._meer_hoehe(px + dx * 4.0, pz + dz * 4.0) >= RegelnLand.MEER_SPIEGEL:
							fehler_kai += 1
						if RegelnLand.hoehe(px - dx * 3.5, pz - dz * 3.5) <= RegelnLand.MEER_SPIEGEL:
							fehler_land += 1
						if RegelnLand.fluss_abstand(px, pz) < 7.0:
							fehler_fluss += 1
						if not bau_gleich:
							var inland_x: float = px - dx * 6.0
							var inland_z: float = pz - dz * 6.0
							var p1: Dictionary = Regeln.kohlehafen_platz(inland_x, inland_z, 16.0)
							if bool(p1["ok"]) and Regeln.darf_bauen(s_k, "kohlehafen", float(p1["x"]), float(p1["z"])).is_empty():
								var p2: Dictionary = Regeln.kohlehafen_platz(float(p1["x"]), float(p1["z"]), 16.0)
								snap_ok = (
									RegelnLand.ist_kueste(float(p1["x"]), float(p1["z"]))
									and absf(float(p1["x"]) - float(p2["x"])) < 0.001
									and absf(float(p1["z"]) - float(p2["z"])) < 0.001
									and absf(float(p1["winkel"]) - float(p2["winkel"])) < 0.001
								)
								var gebaut: Dictionary = Regeln.baue(s_k, "kohlehafen", float(p1["x"]), float(p1["z"]))
								bau_gleich = (
									not gebaut.is_empty()
									and absf(float(gebaut["x"]) - float(p1["x"])) < 0.001
									and absf(float(gebaut["z"]) - float(p1["z"])) < 0.001
									and absf(float(gebaut.get("winkel", -99.0)) - float(p1["winkel"])) < 0.001
								)
		_bericht(
			"R9.2 Kohlehafen (%s): Kaikante im Meer, Land trocken, kein Flussufer, Einrasten == Bauwerk" % karte_name,
			erlaubt >= 8 and fehler_kai == 0 and fehler_land == 0 and fehler_fluss == 0 and snap_ok and bau_gleich,
			"erlaubt=%d kai_f=%d land_f=%d fluss_f=%d snap=%s gleich=%s" % [erlaubt, fehler_kai, fehler_land, fehler_fluss, str(snap_ok), str(bau_gleich)]
		)

	# Buchtal-Flussufer explizit verbieten (Proben entlang des Binnenflusses in alt/berg)
	Regeln.lade_karte("buchtal2")
	var fluss_punkte: Array = RegelnLand.karte().get("fluss", [])
	var fluss_erlaubt: int = 0
	for i_f: int in range(2, fluss_punkte.size()): # ab Punkt 2 im Binnenland (weg von der Muendung)
		var fp: Array = fluss_punkte[i_f]
		for dx_f: float in [-4.0, 0.0, 4.0]:
			if RegelnLand.ist_kueste(float(fp[0]) + dx_f, float(fp[1])):
				fluss_erlaubt += 1
	_bericht(
		"R9.2 Kohlehafen: Buchtal-Flussufer strikt verboten",
		fluss_erlaubt == 0,
		"fluss_erlaubt=%d" % fluss_erlaubt
	)


func _pruefe_r9_abschnitt10() -> void:
	Regeln.lade_karte("buchtal2")
	var test_ordner: String = ProjectSettings.globalize_path("res://.godot/test_protokoll_r9")
	RegelnProtokoll.zuruecksetzen_fuer_test()
	var pfad: String = RegelnProtokoll.starte_partie("nordland12", "normal", true, Hauptmenue.VERSION, test_ordner)
	var s_p: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s_p["m"] = 48
	s_p["cash"] = 5000.0
	RegelnProtokoll.notiere_monat(s_p, [])
	# Nochmal Monat 48 (z. B. nach Laden eines Spielstands bei Monat 47 oder Spielende im selben Jahr) -> kein Duplikat!
	s_p["cash"] = 6200.0
	RegelnProtokoll.notiere_monat(s_p, [])
	var d_p: Dictionary = RegelnProtokoll.daten()
	var jahre_p: Array = d_p.get("jahre", [])
	# Auch bestehende Datei mit doppeltem Jahr 4 beim Fortsetzen sauber bereinigen
	var f_dup: FileAccess = FileAccess.open(pfad, FileAccess.WRITE)
	if f_dup != null:
		var raw_dup: Dictionary = d_p.duplicate(true)
		(raw_dup["jahre"] as Array).append({"jahr": 4, "monat": 48, "kasse": 7777})
		f_dup.store_string(JSON.stringify(raw_dup))
		f_dup.close()
	RegelnProtokoll.zuruecksetzen_fuer_test()
	RegelnProtokoll.fortsetzen_oder_starte(pfad.get_file(), "nordland12", "normal", true, Hauptmenue.VERSION, test_ordner)
	var d_nach: Dictionary = RegelnProtokoll.daten()
	var jahre_nach: Array = d_nach.get("jahre", [])
	RegelnProtokoll.zuruecksetzen_fuer_test()
	if FileAccess.file_exists(pfad):
		DirAccess.remove_absolute(pfad)
	var std_txt: String = FileAccess.get_file_as_string("res://menue/menue_texte_standard.json")
	var std_dict: Dictionary = JSON.parse_string(std_txt) if not std_txt.is_empty() else {}
	_bericht(
		"R9.10 Protokoll: Jedes Jahr nur einmal eingetragen & Version Demo 0.8",
		jahre_p.size() == 1 and int((jahre_p[0] as Dictionary)["kasse"]) == 6200
		and jahre_nach.size() == 1 and int((jahre_nach[0] as Dictionary)["kasse"]) == 7777
		and Hauptmenue.VERSION == "Demo 0.8"
		and String(std_dict.get("menue.version", "")) == "Demo 0.8",
		"jahre=%d/%d ver=%s" % [jahre_p.size(), jahre_nach.size(), Hauptmenue.VERSION]
	)


func _pruefe_r9_abschnitt11_12() -> void:
	Regeln.lade_karte("buchtal2")

	# --- Abschnitt 11: Altes Kraftwerk abreissen & Leitungen behalten ---
	# 1. Neues Spiel (Startzustand): akw haengt zwischen netz_start und alt (2 Leitungen 20 kV)
	var s1: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s1["cash"] = 50000.0
	s1["sites"]["alt"]["on"] = 1
	var l_start: Dictionary = Regeln.baue_leitung(s1, "akw", "alt", 0)
	l_start["st"] = "ok"
	s1["proj"] = []
	var vor_ohne: Dictionary = Regeln.abriss_vorschau(s1, "akw", false)
	var vor_mit: Dictionary = Regeln.abriss_vorschau(s1, "akw", true)
	var c11_1_ok: bool = (
		bool(vor_ohne["kann_behalten"])
		and bool(vor_mit["kann_behalten"])
		and float(vor_ohne["kosten"]) == 0.0
		and float(vor_mit["kosten"]) > 0.0
		and (vor_ohne["ohne_strom"] as Array).has("alt")
		and (vor_mit["ohne_strom"] as Array).is_empty()
		and float(vor_ohne["import_nach"]) < 0.1
		and absf(float(vor_mit["import_nach"]) - float(vor_mit["import_vor"])) < 0.1
	)
	_bericht(
		"R9.11.1 Abriss-Vorschau (neues Spiel): ohne Schaltpunkt faellt alt/Import weg, mit Schaltpunkt bleibt alles",
		c11_1_ok,
		"imp_ohne=%.1f imp_mit=%.1f->%.1f ohne_strom=%s/%s kosten=%.0f" % [
			float(vor_ohne["import_nach"]), float(vor_mit["import_vor"]), float(vor_mit["import_nach"]),
			str(vor_ohne["ohne_strom"]), str(vor_mit["ohne_strom"]), float(vor_mit["kosten"]),
		]
	)

	# 2. Echter Abriss mit Schaltpunkt (behalten=true) & Weiterlaufen ohne akw
	var cash_vor_ab: float = float(s1["cash"])
	Regeln.reisse_ab(s1, s1["sites"]["akw"], true)
	var akw_weg: bool = not (s1["sites"] as Dictionary).has("akw")
	var abzw_da: bool = false
	var abzw_id_1: String = ""
	for sid_a: String in s1["sites"]:
		if String(s1["sites"][sid_a]["k"]) == "abzw":
			abzw_da = true
			abzw_id_1 = sid_a
			break
	var leit_an_abzw: int = RegelnDaten.leitungen_von(s1, abzw_id_1).size() if abzw_da else 0
	var res_nach_ab: Dictionary = Regeln.reserve(s1)
	Regeln.monat_weiter(s1) # Darf ohne akw nirgends abstuerzen!
	_bericht(
		"R9.11.2 Echter Abriss mit Schaltpunkt: abzw gesetzt, Leitungen erhalten, Spiel laeuft ohne akw weiter",
		akw_weg and abzw_da and leit_an_abzw == 2
		and absf((cash_vor_ab - float(s1["cash"])) - float(vor_mit["kosten"])) < 2000.0
		and float(res_nach_ab["import_ankommend"]) > 1.0,
		"abzw=%s leit=%d imp=%.1f" % [abzw_id_1, leit_an_abzw, float(res_nach_ab["import_ankommend"])]
	)

	# 3. Defektes Kraftwerk (mod=2), laufende Modernisierung & Doppelleitung (sys=2) bleiben erhalten
	var s3: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s3["cash"] = 80000.0
	var ax: float = float(s3["sites"]["alt"]["x"])
	var az: float = float(s3["sites"]["alt"]["z"])
	var g3: Dictionary = RegelnBauen.ort_setzen(s3, "gas", ax + 10.0, az - 4.0, {"f": "alt"})
	var uw3: Dictionary = RegelnBauen.ort_setzen(s3, "uw", ax + 18.0, az - 4.0, {"f": "alt"})
	var st3: Dictionary = RegelnBauen.ort_setzen(s3, "stadt", ax + 18.0, az + 8.0, {"f": "alt", "mw": 10.0, "on": 1})
	var l3_dopp: Dictionary = Regeln.baue_leitung(s3, String(g3["id"]), String(uw3["id"]), 1, {"sys": 2})
	l3_dopp["st"] = "ok"
	var l3_st: Dictionary = Regeln.baue_leitung(s3, String(g3["id"]), String(st3["id"]), 1)
	l3_st["st"] = "ok"
	s3["proj"] = []
	# Laufende Modernisierung simulieren + defekt/mod=2
	g3["mod"] = 2
	g3["alter"] = 300.0
	g3["st"] = "umbau"
	(s3["proj"] as Array).append({"t": "mod", "id": String(g3["id"]), "left": 2, "of": 2, "c": 500.0, "m": int(s3["m"])})
	var cash_vor_3: float = float(s3["cash"])
	Regeln.reisse_ab(s3, g3, true)
	var mod_proj_weg: bool = true
	for p3: Dictionary in s3["proj"]:
		if String(p3["t"]) == "mod" and String(p3["id"]) == String(g3["id"]):
			mod_proj_weg = false
	var dopp_noch_2: bool = false
	for lx3: Dictionary in s3["lines"]:
		if int(lx3["id"]) == int(l3_dopp["id"]):
			dopp_noch_2 = int(lx3.get("sys", 1)) == 2
	var erstattung_ok: bool = float(s3["cash"]) > cash_vor_3 # 500 Mod-Erstattung > abzw-Kosten!
	_bericht(
		"R9.11.3 Defektes Kraftwerk / laufende Modernisierung abreissen: Doppelleitung sys=2 & Erstattung erhalten",
		not (s3["sites"] as Dictionary).has(String(g3["id"])) and mod_proj_weg and dopp_noch_2 and erstattung_ok,
		"mod_weg=%s sys2=%s cash_diff=%+.0f" % [str(mod_proj_weg), str(dopp_noch_2), float(s3["cash"]) - cash_vor_3]
	)

	# --- Abschnitt 12: Netzanschluss frei verbinden & Leitungen umhaengen ---
	var s12: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s12["cash"] = 80000.0
	s12["sites"]["alt"]["on"] = 1
	var akw_x: float = float(s12["sites"]["akw"]["x"])
	var akw_z: float = float(s12["sites"]["akw"]["z"])
	# Start-Grenzleitung netz_start <-> akw finden
	var netz_lid: int = -1
	var netz_id_s: String = ""
	for l_s: Dictionary in s12["lines"]:
		var ta: String = String(RegelnDaten.ARTEN[s12["sites"][String(l_s["a"])]["k"]]["t"])
		var tb: String = String(RegelnDaten.ARTEN[s12["sites"][String(l_s["b"])]["k"]]["t"])
		if ta == "n" or tb == "n":
			netz_lid = int(l_s["id"])
			netz_id_s = String(l_s["a"]) if ta == "n" else String(l_s["b"])
			break
	var nx12: float = float(s12["sites"][netz_id_s]["x"]) if not netz_id_s.is_empty() else akw_x
	var nz12: float = float(s12["sites"][netz_id_s]["z"]) if not netz_id_s.is_empty() else akw_z
	var sp12: Dictionary = RegelnBauen.ort_setzen(s12, "sp", (nx12 + akw_x) * 0.5 + 3.0, (nz12 + akw_z) * 0.5 + 3.0, {"f": "alt"})
	var fern12: Dictionary = RegelnBauen.ort_setzen(s12, "sp", nx12 + 46.0, nz12, {"f": "alt"})
	# 1. Zu weit (> 32 km bei 20 kV) wird sauber abgelehnt
	var pl_weit: Dictionary = Regeln.plane_umhaengen(s12, netz_lid, "akw", String(fern12["id"]))
	# 2. Gueltiges Umhaengen von netz_start-Leitung (akw -> sp12): alte Leitung bleibt waehrend Bau, danach weg
	var pl_ok: Dictionary = Regeln.plane_umhaengen(s12, netz_lid, "akw", String(sp12["id"]))
	var err_um: String = Regeln.haenge_um(s12, netz_lid, "akw", String(sp12["id"]))
	var alt_waehrend_bau: bool = false
	var neu_lid: int = -1
	for lx12: Dictionary in s12["lines"]:
		if int(lx12["id"]) == netz_lid and String(lx12["st"]) == "ok":
			alt_waehrend_bau = true
		if String(lx12["st"]) == "bau":
			neu_lid = int(lx12["id"])
	# Abbruch-Test auf Kopie: neue Leitung abbrechen -> alte Leitung bleibt aktiv!
	var s12_abbr: Dictionary = s12.duplicate(true)
	for lx_a: Dictionary in (s12_abbr["lines"] as Array).duplicate():
		if int(lx_a["id"]) == neu_lid:
			Regeln.reisse_ab(s12_abbr, lx_a)
			break
	var alt_nach_abbruch: bool = false
	for lx_a2: Dictionary in s12_abbr["lines"]:
		if int(lx_a2["id"]) == netz_lid and String(lx_a2["st"]) == "ok":
			alt_nach_abbruch = true
	# Original fertigbauen lassen -> neue Leitung aktiv, alte automatisch weg!
	for _step12: int in range(maxi(1, int(pl_ok["monate"])) + 1):
		Regeln.monat_weiter(s12)
	var alt_nach_fertig: bool = false
	var neu_nach_fertig: bool = false
	for lx_f: Dictionary in s12["lines"]:
		if int(lx_f["id"]) == netz_lid:
			alt_nach_fertig = true
		if int(lx_f["id"]) == neu_lid and String(lx_f["st"]) == "ok":
			neu_nach_fertig = true
	_bericht(
		"R9.12.1 Leitung/Netzanschluss umhaengen: Vorschau, alte aktiv im Bau, weg nach Fertigstellung, Abbruch sicher",
		String(pl_weit["e"]).begins_with("grund.zu_weit")
		and String(pl_ok["e"]).is_empty() and float(pl_ok["c"]) > 0.0 and int(pl_ok["monate"]) >= 1
		and err_um.is_empty() and alt_waehrend_bau and alt_nach_abbruch
		and not alt_nach_fertig and neu_nach_fertig,
		"weit=%s ok_e=%s c=%.0f mon=%d abbruch=%s neu_ok=%s alt_weg=%s" % [
			String(pl_weit["e"]), String(pl_ok["e"]), float(pl_ok["c"]), int(pl_ok["monate"]),
			str(alt_nach_abbruch), str(neu_nach_fertig), str(not alt_nach_fertig),
		]
	)

	# 3. Umhaengen mit Doppelleitung (sys=2) & waehrend eines Sturmschadens (st="aus")
	var s12_d: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	s12_d["cash"] = 80000.0
	var g12: Dictionary = RegelnBauen.ort_setzen(s12_d, "gas", ax + 10.0, az - 4.0, {"f": "alt"})
	var u12a: Dictionary = RegelnBauen.ort_setzen(s12_d, "uw", ax + 18.0, az - 4.0, {"f": "alt"})
	var u12b: Dictionary = RegelnBauen.ort_setzen(s12_d, "uw", ax + 18.0, az + 6.0, {"f": "alt"})
	var ld12: Dictionary = Regeln.baue_leitung(s12_d, String(g12["id"]), String(u12a["id"]), 1, {"sys": 2})
	ld12["st"] = "aus" # Sturmschaden auf der alten Doppelleitung!
	s12_d["proj"] = []
	var err_ds: String = Regeln.haenge_um(s12_d, int(ld12["id"]), String(u12a["id"]), String(u12b["id"]))
	var neu_sys2: bool = false
	for lx_d: Dictionary in s12_d["lines"]:
		if int(lx_d["id"]) != int(ld12["id"]) and String(lx_d["st"]) == "bau":
			neu_sys2 = int(lx_d.get("sys", 1)) == 2
	# 4. Netzanschluss ohne jede Verbindung -> import_max == 0, export_max == 0, wege leer
	var s12_n: Dictionary = Regeln.neues_spiel(77, 2, "normal")
	for lx_n: Dictionary in (s12_n["lines"] as Array).duplicate():
		Regeln.reisse_ab(s12_n, lx_n)
	var na_leer: Dictionary = Regeln.netzanschluss(s12_n)
	_bericht(
		"R9.12.2 Umhaengen mit Doppelleitung & Sturmschaden + Netzanschluss ohne Verbindung",
		err_ds.is_empty() and neu_sys2
		and float(na_leer["import_max"]) == 0.0 and float(na_leer["export_max"]) == 0.0
		and (na_leer["wege"] as Array).is_empty(),
		"err=%s sys2=%s na_imp=%.1f" % [err_ds, str(neu_sys2), float(na_leer["import_max"])]
	)
