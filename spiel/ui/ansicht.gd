class_name Ansicht
extends RefCounted
## Wie man die Welt am liebsten sieht. Gilt fuer alle Spielstaende und bleibt nach dem Beenden.

const DATEI := "user://ansicht.cfg"

static var _werte := ConfigFile.new()
static var _geladen := false


static func hole(name_: String, sonst: Variant) -> Variant:
	if not _geladen:
		_geladen = true
		if Spiel.speichern_an:
			_werte.load(DATEI)
	return _werte.get_value("ansicht", name_, sonst)


static func setze(name_: String, wert: Variant) -> void:
	hole(name_, wert)
	_werte.set_value("ansicht", name_, wert)
	if Spiel.speichern_an:
		_werte.save(DATEI)
