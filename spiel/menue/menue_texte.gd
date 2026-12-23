# Laedt sichtbare Menue-Texte aus spiel/daten/texte.json mit Rueckfall auf menue_texte_standard.json.
# Keine sichtbaren Texte im Code.
class_name MenueTexte
extends RefCounted

static var _cache: Dictionary = {}


static func _lade() -> void:
	if not _cache.is_empty():
		return
	var standard_txt: String = FileAccess.get_file_as_string("res://menue/menue_texte_standard.json")
	if not standard_txt.is_empty():
		var d_std: Variant = JSON.parse_string(standard_txt)
		if d_std is Dictionary:
			for k: String in d_std:
				_cache[k] = String(d_std[k])
	var spiel_txt: String = FileAccess.get_file_as_string("res://daten/texte.json")
	if not spiel_txt.is_empty():
		var d_sp: Variant = JSON.parse_string(spiel_txt)
		if d_sp is Dictionary:
			for k: String in d_sp:
				_cache[k] = String(d_sp[k])


static func t(schluessel: String, werte: Array = []) -> String:
	_lade()
	var roh: String = String(_cache.get(schluessel, schluessel))
	for i: int in range(werte.size()):
		roh = roh.replace("{%d}" % i, str(werte[i]))
	return roh


static func wende_stil_an(knoten: Control) -> void:
	# Bindet das zentrale Theme aus spiel/ui/stil/stil.gd ein, sobald vorhanden.
	if ResourceLoader.exists("res://ui/stil/stil.gd"):
		var stil_skript: Script = load("res://ui/stil/stil.gd")
		if stil_skript != null:
			for m: Dictionary in stil_skript.get_script_method_list():
				var mname: String = String(m["name"])
				if mname == "thema" or mname == "baue" or mname == "theme":
					var th: Variant = stil_skript.call(mname)
					if th is Theme:
						knoten.theme = th
						return
