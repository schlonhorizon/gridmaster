# Verwaltung mehrerer Spielstaende mit Versionierung, Vorschaubild, Autosave und Altstand-Uebernahme.
# Defekte Dateien fuehren niemals zum Absturz.
class_name Spielstaende
extends RefCounted

const VERSION: int = 3
const STANDARD_ORDNER: String = "user://spielstaende"
const ALT_DATEI: String = "user://spielstand.json"
const MAX_AUTOSAVES: int = 3


static func _ordner(basis: String) -> String:
	return STANDARD_ORDNER if basis.is_empty() else basis


static func _stelle_ordner_sicher(ordner: String) -> void:
	if not DirAccess.dir_exists_absolute(ordner):
		DirAccess.make_dir_recursive_absolute(ordner)


static func _spiel_datum_text(m: int) -> String:
	var jahr: int = int(m / 12) + 1
	var mon: String = RegelnDaten.MONATE[m % 12]
	return MenueTexte.t("menue.stand.datum", [jahr, mon])


static func _bereinige_id(id: String) -> String:
	var erg: String = ""
	for i: int in range(id.length()):
		var ch: String = id.substr(i, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			erg += ch
	return erg if not erg.is_empty() else ("stand_%d" % Time.get_unix_time_from_system())


static func uebernehme_altstand(basis: String = "", alt_pfad: String = ALT_DATEI) -> bool:
	if not FileAccess.file_exists(alt_pfad):
		return false
	var ordner: String = _ordner(basis)
	var ziel_id: String = "alt_import"
	if FileAccess.file_exists("%s/%s.json" % [ordner, ziel_id]):
		return false
	var text: String = FileAccess.get_file_as_string(alt_pfad)
	if text.is_empty():
		return false
	var j_alt: JSON = JSON.new()
	if j_alt.parse(text) != OK:
		return false
	var roh: Variant = j_alt.data
	if not (roh is Dictionary):
		return false
	var d: Dictionary = roh
	if not (d.get("s") is Dictionary):
		return false
	var s: Dictionary = d["s"]
	if not s.has("sites") or not s.has("m"):
		return false
	var payload: Dictionary = {
		"karte": String(d.get("karte", "buchtal")),
		"firmenname": MenueTexte.t("menue.firma_standard"),
		"regelwerk": int(s.get("regelwerk", 1)),
		"schwierigkeit": String(s.get("schwierigkeit", "normal")),
		"s": s,
	}
	return speichere(ziel_id, payload, null, false, basis)


static func speichere(slot_id: String, daten: Dictionary, bild: Image = null, ist_auto: bool = false, basis: String = "") -> bool:
	var s_var: Variant = daten.get("s", null)
	if not (s_var is Dictionary):
		return false
	var s: Dictionary = s_var
	var ordner: String = _ordner(basis)
	_stelle_ordner_sicher(ordner)
	var id: String = _bereinige_id(slot_id)
	var bild_datei: String = ""
	if bild != null and not bild.is_empty():
		var klein: Image = bild.duplicate()
		if klein.get_width() > 480:
			var faktor: float = 480.0 / float(klein.get_width())
			klein.resize(480, maxi(1, int(float(klein.get_height()) * faktor)))
		bild_datei = "%s.png" % id
		klein.save_png("%s/%s" % [ordner, bild_datei])

	var m_val: int = int(s.get("m", 0))
	var prot_name: String = RegelnProtokoll.aktueller_dateiname()
	if not prot_name.is_empty():
		RegelnProtokoll.speichere()
	else:
		prot_name = String(daten.get("protokoll", s.get("protokoll", "")))
	if not prot_name.is_empty() and RegelnR2.ist_r2(s):
		s["protokoll"] = prot_name
	var paket: Dictionary = {
		"version": VERSION,
		"id": id,
		"firmenname": String(daten.get("firmenname", MenueTexte.t("menue.firma_standard"))),
		"karte": String(daten.get("karte", "buchtal2")),
		"regelwerk": int(daten.get("regelwerk", s.get("regelwerk", 2))),
		"schwierigkeit": String(daten.get("schwierigkeit", s.get("schwierigkeit", "normal"))),
		"monat": m_val,
		"datum_spiel": _spiel_datum_text(m_val),
		"geld": float(s.get("cash", 0.0)),
		"gespeichert_am": int(Time.get_unix_time_from_system()),
		"autosave": ist_auto,
		"bild": bild_datei,
		"protokoll": prot_name,
		"s": s,
	}

	var pfad: String = "%s/%s.json" % [ordner, id]
	var f: FileAccess = FileAccess.open(pfad, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(paket))
	f.close()
	return true


static func schnellspeichern(daten: Dictionary, bild: Image = null, basis: String = "") -> bool:
	return speichere("schnell", daten, bild, false, basis)


static func autosave(daten: Dictionary, bild: Image = null, basis: String = "") -> String:
	var ordner: String = _ordner(basis)
	var aeltester_idx: int = 1
	var aelteste_zeit: int = 9223372036854775807
	for i: int in range(1, MAX_AUTOSAVES + 1):
		var id: String = "auto_%d" % i
		var pfad: String = "%s/%s.json" % [ordner, id]
		if not FileAccess.file_exists(pfad):
			aeltester_idx = i
			break
		var meta: Dictionary = lade_meta(id, basis)
		var z: int = int(meta.get("gespeichert_am", 0))
		if z < aelteste_zeit:
			aelteste_zeit = z
			aeltester_idx = i
	var ziel_id: String = "auto_%d" % aeltester_idx
	speichere(ziel_id, daten, bild, true, basis)
	return ziel_id


static func _lade_roh(slot_id: String, basis: String = "") -> Dictionary:
	var ordner: String = _ordner(basis)
	var pfad: String = "%s/%s.json" % [ordner, _bereinige_id(slot_id)]
	if not FileAccess.file_exists(pfad):
		return {}
	var text: String = FileAccess.get_file_as_string(pfad)
	if text.is_empty():
		return {}
	var j_lad: JSON = JSON.new()
	if j_lad.parse(text) != OK:
		return {}
	var roh: Variant = j_lad.data
	if not (roh is Dictionary):
		return {}
	var d: Dictionary = roh
	if not (d.get("s") is Dictionary):
		return {}
	var s: Dictionary = d["s"]
	if not s.has("sites") or not s.has("lines") or not s.has("m"):
		return {}
	return d


static func lade(slot_id: String, basis: String = "") -> Dictionary:
	var d: Dictionary = _lade_roh(slot_id, basis)
	if d.is_empty():
		return {}
	if int(d.get("version", 1)) < VERSION:
		return {}
	return d


static func lade_meta(slot_id: String, basis: String = "") -> Dictionary:
	var d: Dictionary = _lade_roh(slot_id, basis)
	if d.is_empty():
		return {}
	var ordner: String = _ordner(basis)
	var bild_pfad: String = ""
	var bild_name: String = String(d.get("bild", ""))
	if not bild_name.is_empty():
		var voll: String = "%s/%s" % [ordner, bild_name]
		if FileAccess.file_exists(voll):
			bild_pfad = voll
	var ver: int = int(d.get("version", 1))
	return {
		"version": ver,
		"veraltet": ver < VERSION,
		"id": String(d.get("id", slot_id)),
		"firmenname": String(d.get("firmenname", "")),
		"karte": String(d.get("karte", "buchtal2")),
		"regelwerk": int(d.get("regelwerk", 1)),
		"schwierigkeit": String(d.get("schwierigkeit", "normal")),
		"monat": int(d.get("monat", 0)),
		"datum_spiel": String(d.get("datum_spiel", "")),
		"geld": float(d.get("geld", 0.0)),
		"gespeichert_am": int(d.get("gespeichert_am", 0)),
		"autosave": bool(d.get("autosave", false)),
		"bild_pfad": bild_pfad,
	}


static func liste(basis: String = "") -> Array[Dictionary]:
	if basis.is_empty():
		uebernehme_altstand()
	var ordner: String = _ordner(basis)
	var erg: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(ordner):
		return erg
	var dir: DirAccess = DirAccess.open(ordner)
	if dir == null:
		return erg
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while not name.is_empty():
		if not dir.current_is_dir() and name.ends_with(".json"):
			var id: String = name.substr(0, name.length() - 5)
			var meta: Dictionary = lade_meta(id, basis)
			if not meta.is_empty():
				erg.append(meta)
		name = dir.get_next()
	dir.list_dir_end()
	erg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["gespeichert_am"]) > int(b["gespeichert_am"]))
	return erg


static func neuester(basis: String = "") -> Dictionary:
	var alle: Array[Dictionary] = liste(basis)
	for m: Dictionary in alle:
		if not bool(m.get("veraltet", false)):
			return m
	return {}


static func loesche(slot_id: String, basis: String = "") -> bool:
	var ordner: String = _ordner(basis)
	var id: String = _bereinige_id(slot_id)
	var pfad: String = "%s/%s.json" % [ordner, id]
	var bild_pfad: String = "%s/%s.png" % [ordner, id]
	var entfernt: bool = false
	if FileAccess.file_exists(pfad):
		entfernt = DirAccess.remove_absolute(pfad) == OK
	if FileAccess.file_exists(bild_pfad):
		DirAccess.remove_absolute(bild_pfad)
	return entfernt
