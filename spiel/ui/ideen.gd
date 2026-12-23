class_name Ideen
extends RefCounted
## Schalter fuer eigene Ideen, siehe daten/ideen.json. Fehlt einer, ist die Idee aus.

static var _an: Dictionary = {}


static func an(name_: String) -> bool:
	if _an.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://daten/ideen.json"))
		_an = d if d is Dictionary else {leer = false}
	return bool(_an.get(name_, false))
