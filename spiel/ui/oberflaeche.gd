class_name Oberflaeche
extends CanvasLayer
## Alle Leisten und Fenster ueber der Welt.

var bed: Bedienung
var flaeche := Control.new()
var schilder := Schilder.new()
var baumenue := Baumenue.new()
var tafel := Tafel.new()
var merkzettel := Merkzettel.new()
var bilder := Modellbilder.new()
var _links := Thema.stapel(8)


func _ready() -> void:
	flaeche.theme = Thema.thema()
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flaeche)
	schilder.bed = bed
	flaeche.add_child(schilder)

	_links.position = Vector2(12, 68)
	flaeche.add_child(_links)
	## Umbrechende Texte melden ihre Hoehe erst spaeter, die Spalte schrumpft dann nach.
	_links.minimum_size_changed.connect(func() -> void: _links.reset_size.call_deferred())
	tafel.bed = bed
	_links.add_child(tafel)
	tafel.bauen_gewuenscht.connect(nimm)

	flaeche.add_child(baumenue)
	baumenue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 10)
	baumenue.grow_horizontal = Control.GROW_DIRECTION_BOTH
	baumenue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	baumenue.gewaehlt.connect(nimm)

	merkzettel.bed = bed
	flaeche.add_child(merkzettel)

	add_child(bilder)
	bilder.fertig.connect(baumenue.setze_bild)
	var alle: Array[String] = []
	for k: String in Spiel.arten:
		if Spiel.arten[k].has("b"):
			alle.append(k)
	bilder.male(alle)

	Spiel.stand_neu.connect(frische_auf)
	bed.auswahl_neu.connect(frische_auf)
	frische_auf()


func frische_auf() -> void:
	baumenue.frische_auf(bed.bauen.werkzeug)


## Bauwerk in die Hand nehmen, "" legt es weg.
func nimm(k: String) -> void:
	if k.is_empty():
		bed.brich_ab()
	else:
		var warum := Baumenue.sperre(k)
		if warum:
			bed.meldung.emit(warum, Thema.ROT)
			return
		bed.waehle("", "")
		bed.bauen.nimm(k)
	frische_auf()


var _werkzeug := ""


func _process(_dt: float) -> void:
	if _werkzeug != bed.bauen.werkzeug:
		_werkzeug = bed.bauen.werkzeug
		frische_auf()
