# Spielstart, Wetter, Sturm und Monatswechsel.
class_name RegelnAblauf
extends RefCounted


static func neues_spiel(_seed: int = 1) -> Dictionary:
	return {}


static func sturm(_s: Dictionary, _h: float) -> Array:
	return []


static func monat_weiter(_s: Dictionary) -> Array:
	return []
