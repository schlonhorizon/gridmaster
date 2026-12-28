# Lokales Spielprotokoll fuer Testfassungen (Runde 7, abschaltbar ueber ideen.json -> spielprotokoll).
# Schreibt ausschliesslich lokal in den Ordner der Spielstaende (user://spielstaende/).
# Verschickt nichts und speichert keinerlei Benutzer- oder Rechnernamen.
class_name RegelnProtokoll
extends RefCounted

const ORDNER: String = "user://spielstaende"

static var _aktiv: bool = false
static var _start_ms: int = 0
static var _datei: String = ""
static var _daten: Dictionary = {}


static func aktiv() -> bool:
	return RegelnIdeen.aktiv("spielprotokoll")


static func _dauer_sek() -> float:
	if _start_ms <= 0:
		return 0.0
	return RegelnLand.runde_stellen(float(Time.get_ticks_msec() - _start_ms) / 1000.0, 1)


static func starte_partie(karte: String, schwierigkeit: String, einfuehrung: bool, version: String = "0.7", ordner: String = ORDNER) -> String:
	if not aktiv():
		_aktiv = false
		_datei = ""
		_daten = {}
		return ""
	var zeit_utc: String = Time.get_datetime_string_from_system(true)
	var stempel: String = zeit_utc.replace(":", "-").replace("T", "_")
	_start_ms = Time.get_ticks_msec()
	_aktiv = true
	_datei = "%s/protokoll_%s.json" % [ordner, stempel]
	_daten = {
		"format": 1,
		"version": version,
		"start_utc": zeit_utc,
		"karte": karte,
		"schwierigkeit": schwierigkeit,
		"einfuehrung": einfuehrung,
		"spieldauer_sek": 0.0,
		"monate_gespielt": 0,
		"begleiter": [],
		"jahre": [],
		"ereignisse": [],
		"fehler": [],
	}
	speichere(_datei)
	return _datei


static func beende_partie() -> void:
	if _aktiv and not _datei.is_empty():
		speichere(_datei)
	_aktiv = false


static func notiere_begleiter(art: String, id: String, monat: int, dauer_offen_sek: float = 0.0) -> void:
	if not aktiv() or not _aktiv:
		return
	var eintrag: Dictionary = {
		"art": art,
		"id": id,
		"monat": monat,
		"spieldauer_sek": _dauer_sek(),
		"dauer_offen_sek": RegelnLand.runde_stellen(maxf(0.0, dauer_offen_sek), 1),
	}
	(_daten["begleiter"] as Array).append(eintrag)
	_daten["spieldauer_sek"] = _dauer_sek()


static func notiere_fehler(bereich: String, meldung: String, monat: int = -1) -> void:
	if not aktiv() or not _aktiv:
		return
	(_daten["fehler"] as Array).append({
		"bereich": bereich,
		"meldung": meldung.left(240),
		"monat": monat,
		"spieldauer_sek": _dauer_sek(),
	})
	_daten["spieldauer_sek"] = _dauer_sek()
	speichere(_datei)


static func notiere_monat(s: Dictionary, ev: Array) -> void:
	if not aktiv() or not _aktiv:
		return
	var sm: int = int(s.get("m", 0))
	_daten["monate_gespielt"] = sm
	_daten["spieldauer_sek"] = _dauer_sek()

	# Wichtige Ereignisse mitschreiben (ohne persoenliche Daten)
	for e_v: Variant in ev:
		if not (e_v is Dictionary):
			continue
		var ed: Dictionary = e_v
		var et: String = String(ed.get("t", ""))
		if et in [
			"over", "krise", "krisend", "sturm", "hitze", "lieferausfall",
			"vorrat_knapp", "kraftwerk_ohne_brennstoff", "leitung_knapp",
			"kunde_kuendigt", "lizenz_verlust", "umwelt_strafe", "mangel_warnung",
		]:
			(_daten["ereignisse"] as Array).append({
				"monat": sm,
				"t": et,
				"spieldauer_sek": _dauer_sek(),
			})

	# Jedes volle Jahr (und bei Spielende) einen Jahres-Ueberblick sichern
	if sm > 0 and (sm % 12 == 0 or bool(s.get("over", 0))):
		var gebaut: Dictionary = {}
		var kunden_anz: int = 0
		var erzeuger_anz: int = 0
		var sites: Dictionary = s.get("sites", {})
		for sid: String in sites:
			var o: Dictionary = sites[sid]
			var k: String = String(o.get("k", ""))
			if not RegelnDaten.ARTEN.has(k):
				continue
			var t: Dictionary = RegelnDaten.ARTEN[k]
			var tt: String = String(t["t"])
			if tt == "c":
				if bool(o.get("on", 0)):
					kunden_anz += 1
			elif String(o.get("st", "")) == "ok":
				if tt == "g":
					erzeuger_anz += 1
				if tt == "g" or tt == "k" or tt == "r":
					gebaut[k] = int(gebaut.get(k, 0)) + 1
		var st: Dictionary = s.get("st", {})
		(_daten["jahre"] as Array).append({
			"jahr": int(ceil(float(sm) / 12.0)),
			"monat": sm,
			"kasse": RegelnLand.js_round(float(s.get("cash", 0.0))),
			"gebiete": (s.get("own", []) as Array).size(),
			"kunden": kunden_anz,
			"erzeuger": erzeuger_anz,
			"leitungen": (s.get("lines", []) as Array).size(),
			"ausfaelle": int(st.get("ausfaelle", 0)) + int(st.get("notfaelle_ausfall", 0)),
			"spitze_mw": RegelnLand.runde_stellen(float(st.get("mw", 0.0)), 1),
			"gebaut": gebaut,
			"spieldauer_sek": _dauer_sek(),
		})
		speichere(_datei)


static func speichere(pfad_vorgabe: String = "") -> String:
	if not aktiv() or _daten.is_empty():
		return ""
	var ziel: String = pfad_vorgabe if not pfad_vorgabe.is_empty() else _datei
	if ziel.is_empty():
		return ""
	_daten["spieldauer_sek"] = _dauer_sek()
	var ordner_pfad: String = ziel.get_base_dir()
	if not DirAccess.dir_exists_absolute(ordner_pfad):
		DirAccess.make_dir_recursive_absolute(ordner_pfad)
	var f: FileAccess = FileAccess.open(ziel, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(_daten, "  "))
	f.close()
	return ziel


static func neuestes_protokoll(ordner: String = ORDNER) -> String:
	if not DirAccess.dir_exists_absolute(ordner):
		return ""
	var dir: DirAccess = DirAccess.open(ordner)
	if dir == null:
		return ""
	var best: String = ""
	var best_zeit: int = -1
	dir.list_dir_begin()
	var name_f: String = dir.get_next()
	while not name_f.is_empty():
		if not dir.current_is_dir() and name_f.begins_with("protokoll_") and name_f.ends_with(".json"):
			var voll: String = "%s/%s" % [ordner, name_f]
			var zeit: int = FileAccess.get_modified_time(voll)
			if zeit >= best_zeit:
				best_zeit = zeit
				best = voll
		name_f = dir.get_next()
	dir.list_dir_end()
	return best


static func oeffne_protokoll(ordner: String = ORDNER) -> bool:
	if not aktiv():
		return false
	if _aktiv and not _datei.is_empty():
		speichere(_datei)
	if not DirAccess.dir_exists_absolute(ordner):
		DirAccess.make_dir_recursive_absolute(ordner)
	var ziel: String = _datei if (not _datei.is_empty() and FileAccess.file_exists(_datei)) else neuestes_protokoll(ordner)
	var oeffne_pfad: String = ziel.get_base_dir() if not ziel.is_empty() else ordner
	if DisplayServer.get_name() == "headless":
		return DirAccess.dir_exists_absolute(oeffne_pfad)
	return OS.shell_open(ProjectSettings.globalize_path(oeffne_pfad)) == OK


static func daten() -> Dictionary:
	return _daten.duplicate(true)


static func zuruecksetzen_fuer_test() -> void:
	_aktiv = false
	_start_ms = 0
	_datei = ""
	_daten = {}
