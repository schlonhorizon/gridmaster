# Netzflussrechnung, Tagesrechnung, Jahresausblick und Ausfallanalyse.
class_name RegelnNetz
extends RefCounted


static func heute(_s: Dictionary) -> Dictionary:
	return {}


static func ausblick(_s: Dictionary) -> Dictionary:
	return {}


static func kritisch(_s: Dictionary, _nur: Array = []) -> Dictionary:
	return {}


static func ergebnis(s: Dictionary, d: Dictionary) -> float:
	return (
		float(d["rev"]) + float(d["expr"])
		- float(d["fuels"]) - float(d["impc"])
		- float(d["ppa"]) - float(d["comp"])
		- float(d["lossc"]) - RegelnDaten.fixkosten(s)
	)
