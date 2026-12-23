# Prueflauf fuer die Spielregeln.
# Aufruf: godot --headless --path spiel -s res://tests/pruefe.gd
extends SceneTree

var _fehler: int = 0
var _ok: int = 0


func _initialize() -> void:
	Regeln.lade_karte("buchtal")
	_pruefe_geruest()
	print("Ergebnis: %d OK, %d Fehler" % [_ok, _fehler])
	quit(1 if _fehler > 0 else 0)


func _bericht(name: String, erfolg: bool, detail: String = "") -> void:
	if erfolg:
		_ok += 1
		print("OK      %s%s" % [name, (" (" + detail + ")") if not detail.is_empty() else ""])
	else:
		_fehler += 1
		print("FEHLER  %s%s" % [name, (": " + detail) if not detail.is_empty() else ""])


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
