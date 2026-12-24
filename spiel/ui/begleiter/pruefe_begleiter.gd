extends SceneTree
## Geht alle Eintraege in begleiter.json durch: doppelte id, unbekannte Bedingungen, Ziele und Platzhalter,
## und ob die Datei im Spiel dasselbe sagt wie docs/texte/begleiter.json.
## Aufruf: godot --headless --path spiel -s res://ui/begleiter/pruefe_begleiter.gd


func _init() -> void:
	_pruefe.call_deferred()


func _pruefe() -> void:
	var datei := load("res://ui/begleiter/begleiterdatei.gd") as Script
	var d: Dictionary = datei.call("hole")
	var regeln := load("res://regeln/regeln.gd") as Script
	regeln.call("lade_karte", "buchtal2")
	var stand: Dictionary = regeln.call("neues_spiel", 7, 2)
	var fehler: PackedStringArray = datei.call("pruefe", d, (stand.sites as Dictionary).keys())
	var pfad := ProjectSettings.globalize_path("res://").path_join("../docs/texte/begleiter.json")
	if FileAccess.file_exists(pfad):
		if JSON.parse_string(FileAccess.get_file_as_string(pfad)) != d:
			fehler.append("Die Datei im Spiel weicht von docs/texte/begleiter.json ab")
	for f in fehler:
		print(f)
	print("%d Schritte und %d Hinweise geprueft, %d Fehler" % [(d.einfuehrung as Array).size(), (d.erstmals as Array).size(), fehler.size()])
	quit(1 if fehler else 0)
