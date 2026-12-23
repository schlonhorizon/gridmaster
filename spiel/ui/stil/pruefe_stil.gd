extends SceneTree
## Prueft, dass Farben, Schriftgroessen und Kaesten nur im Design-System entstehen.
## Aufruf: godot --headless --path spiel -s res://ui/stil/pruefe_stil.gd

const ORDNER := ["res://ui", "res://menue"]
const FREI := "res://ui/stil"
const VERBOTEN := {
	"Farbwert": "Color\\(\\s*[\"0-9]|Color8\\(|Color\\.html|Color\\.(RED|GREEN|BLUE|YELLOW|ORANGE|GRAY|BLACK)\\b",
	"Schriftgroesse": "font_size\"?,\\s*[0-9]|(schreibe|draw_string)\\(.*,\\s*(1[0-9]|2[0-9]|3[0-9])\\s*,\\s*(Werte\\.(MITTEL|FETT|STARK)|[4-7]00)",
	"Kasten": "StyleBoxFlat\\.new\\(",
}


func _init() -> void:
	var funde := 0
	var dateien := 0
	for o: String in ORDNER:
		for d in _sammle(o):
			dateien += 1
			var nr := 0
			for z in FileAccess.get_file_as_string(d).split("\n"):
				nr += 1
				if z.strip_edges().begins_with("#"):
					continue
				for art: String in VERBOTEN:
					if RegEx.create_from_string(VERBOTEN[art]).search(z):
						funde += 1
						print("%s:%d  %s: %s" % [d, nr, art, z.strip_edges()])
	print("%d Dateien geprueft, %d Verstoesse" % [dateien, funde])
	quit(1 if funde else 0)


func _sammle(ordner: String) -> PackedStringArray:
	var l := PackedStringArray()
	if ordner == FREI or not DirAccess.dir_exists_absolute(ordner):
		return l
	for f in DirAccess.get_files_at(ordner):
		if f.ends_with(".gd"):
			l.append(ordner + "/" + f)
	for o in DirAccess.get_directories_at(ordner):
		l.append_array(_sammle(ordner + "/" + o))
	return l
