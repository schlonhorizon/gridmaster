# Bauen, Leitungsplanung, Felder, Firma, Kredite, Vertraege und Anfragen.
class_name RegelnBauen
extends RefCounted


static func darf_bauen(_s: Dictionary, _k: String, _x: float, _z: float, _fuer: String = "") -> String:
	return ""


static func baue(_s: Dictionary, _k: String, _x: float, _z: float) -> Dictionary:
	return {}


static func plane_leitung(_s: Dictionary, _a: String, _b: String, _wunsch: int = -1) -> Dictionary:
	return {}


static func baue_leitung(_s: Dictionary, _a: String, _b: String, _wunsch: int = -1) -> Dictionary:
	return {}


static func repariere(_s: Dictionary, _l: Dictionary) -> bool:
	return false


static func nimm_zurueck(_s: Dictionary, _p: Dictionary) -> bool:
	return false


static func reisse_ab(_s: Dictionary, _o: Dictionary) -> void:
	pass


static func darf_feld(_s: Dictionary, _f: String) -> String:
	return ""


static func kaufe_feld(_s: Dictionary, _f: String) -> bool:
	return false


static func antworte(_s: Dictionary, _id: String, _platz: int) -> Dictionary:
	return {}


static func darf_lernen(_s: Dictionary, _k: String) -> String:
	return ""


static func lerne(_s: Dictionary, _k: String) -> bool:
	return false


static func kredit(_s: Dictionary) -> bool:
	return false


static func vertrag(_s: Dictionary, _k: String) -> bool:
	return false
