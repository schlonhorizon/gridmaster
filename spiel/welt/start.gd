extends Node3D
## Platzhalter, bis der Bereich Welt die echte Szene baut. Prueft nur, dass Karte und Spielstand lesbar sind.


func _ready() -> void:
	var karte: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://daten/karten/buchtal.json"))
	var stand: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/pruefdaten/stand_77_m30.json"))
	print("Gridmaster startet: Karte %s mit %d Feldern, Pruefstand mit %d Orten" % [karte.name, karte.felder.size(), stand.sites.size()])
