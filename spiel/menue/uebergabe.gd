# Uebergabe zwischen Hauptmenue, Pausemenue und Spielwelt.
# Funktioniert statisch ohne Autoload-Zwang in project.godot.
class_name MenueUebergabe
extends RefCounted

static var _auftrag: Dictionary = {}
static var _aktueller_stand_cb: Callable = Callable()
static var _aktueller_bild_cb: Callable = Callable()
static var _fortsetzen_cb: Callable = Callable()


static func setze_neues_spiel(karte: String, firmenname: String, schwierigkeit: String, regelwerk: int = 2, einfuehrung: bool = true) -> void:
	_auftrag = {
		"art": "neu",
		"karte": karte,
		"firmenname": firmenname,
		"schwierigkeit": schwierigkeit,
		"regelwerk": regelwerk,
		"einfuehrung": einfuehrung,
	}


static func setze_spielstand(slot_id: String, daten: Dictionary) -> void:
	_auftrag = {
		"art": "laden",
		"slot_id": slot_id,
		"karte": String(daten.get("karte", "buchtal2")),
		"firmenname": String(daten.get("firmenname", "")),
		"schwierigkeit": String(daten.get("schwierigkeit", "normal")),
		"regelwerk": int(daten.get("regelwerk", 1)),
		"s": daten.get("s", {}),
	}


static func hat_auftrag() -> bool:
	return not _auftrag.is_empty()


static func hole_auftrag(leeren: bool = false) -> Dictionary:
	var kopie: Dictionary = _auftrag.duplicate(true)
	if leeren:
		_auftrag.clear()
	return kopie


static func registriere_spiel(stand_cb: Callable, bild_cb: Callable = Callable(), fortsetzen_cb: Callable = Callable()) -> void:
	_aktueller_stand_cb = stand_cb
	_aktueller_bild_cb = bild_cb
	_fortsetzen_cb = fortsetzen_cb


static func loese_spiel_ab() -> void:
	_aktueller_stand_cb = Callable()
	_aktueller_bild_cb = Callable()
	_fortsetzen_cb = Callable()


static func hole_laufenden_stand() -> Dictionary:
	if _aktueller_stand_cb.is_valid():
		var erg: Variant = _aktueller_stand_cb.call()
		if erg is Dictionary:
			return erg
	return {}


static func hole_vorschaubild() -> Image:
	if _aktueller_bild_cb.is_valid():
		var erg: Variant = _aktueller_bild_cb.call()
		if erg is Image:
			return erg
	return null


static func rufe_fortsetzen() -> void:
	if _fortsetzen_cb.is_valid():
		_fortsetzen_cb.call()
