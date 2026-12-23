class_name Entwicklung
extends Control
## Waechst wie die Leitwarte aus der Leiste. Zwei Seiten: der Baum und die Meilensteine.

var leiste: Leiste
var baum := Baum.new()
var ziele := Meilensteine.new()
var _wahl := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Nicht selbst abschneiden: Der Stamm des Baums reicht bis zum Knopf darunter.
	for c: Control in [baum, ziele]:
		c.clip_contents = true
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Spiel.stand_neu.connect(_neu)
	Spiel.spiel_neu.connect(baum.vergiss)


func _neu() -> void:
	if is_visible_in_tree():
		(ziele if _wahl == 1 else baum).frische_auf()


func reiter() -> Array:
	return [["entwicklung", Texte.t("ew.baum")], ["flagge", Texte.t("firma.ziele")]]


func gewaehlt() -> int:
	return _wahl


func waehle(i: int) -> void:
	_wahl = i
	baum.visible = i == 0
	ziele.visible = i == 1
	(ziele if i == 1 else baum).zeige()


func zeige() -> void:
	waehle(_wahl)


func zurueck() -> bool:
	return _wahl == 0 and baum.zurueck()
