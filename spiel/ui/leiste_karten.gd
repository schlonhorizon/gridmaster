class_name LeisteKarten
extends Control
## Kartenansichten: Wind, Sonne und was im Boden liegt. Der linke Fluegel waechst dafuer nach oben.

signal gewaehlt(art: String)

## Name und Symbol
const ARTEN := [["wind", "wind"], ["sonne", "sonne"], ["kohle", "kohle"], ["gas", "flamme"], ["oel", "fass"], ["waerme", "waerme"]]
const BREIT := 212.0

var leiste: Leiste
var art := ""
var _knoepfe: Dictionary = {}
var _skala := Control.new()
var _ansicht: Wahlschiene


func _ready() -> void:
	size = Vector2(BREIT, hoch())
	for i in ARTEN.size():
		var a: String = ARTEN[i][0]
		var z := Eintrag.neu(ARTEN[i][1], Texte.t("karten." + a), waehle.bind(a))
		z.position = Vector2(14, 16 + i * 40)
		z.size = Vector2(BREIT - 28.0, 38)
		add_child(z)
		_knoepfe[a] = z
	_skala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skala.position = Vector2(20, 266)
	_skala.size = Vector2(BREIT - 40.0, 40)
	_skala.draw.connect(_male_skala)
	add_child(_skala)
	var l := Stil.text(Texte.t("karten.leitungen"), "Klein")
	l.position = Vector2(20, 314)
	add_child(l)
	_ansicht = Wahlschiene.neu([[Texte.t("karten.genau"), "", true], [Texte.t("karten.einfach"), "", true]], func(i: int) -> void: vereinfache(i == 1), false, 34.0)
	_ansicht.position = Vector2(16, 336)
	_ansicht.size = Vector2(BREIT - 28.0, 34)
	add_child(_ansicht)


func hoch() -> float:
	return 386.0


## Leitungen genau oder als einfache Linien, auch mit der Taste L
func vereinfache(ja: bool) -> void:
	Ansicht.setze("leitungen_einfach", ja)
	leiste.bed.leitungen.einfach = ja
	_ansicht.wahl = 1 if ja else 0


func zeige() -> void:
	_ansicht.wahl = 1 if leiste.bed.leitungen.einfach else 0
	if art.is_empty():
		waehle(ARTEN[0][0])


func schliesse() -> void:
	if art:
		waehle(art)


func waehle(a: String) -> void:
	art = "" if a == art else a
	for n: String in _knoepfe:
		_knoepfe[n].an = n == art
	_skala.modulate.a = 1.0 if art else 0.4
	_skala.queue_redraw()
	gewaehlt.emit(art)


func _male_skala() -> void:
	var n := 40
	var b := _skala.size.x / n
	for i in n:
		_skala.draw_rect(Rect2(i * b, 0, b + 0.5, 10), Color(Bauen.farbe_karte(art, i / float(n - 1)), 1.0))
	Stil.schreibe(_skala, Texte.t("karten.wenig" if art in ["", "wind", "sonne"] else "karten.nichts"), Vector2(0, 28), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
	Stil.schreibe(_skala, Texte.t("karten.viel" if art in ["", "wind", "sonne"] else "karten.reich"), Vector2(_skala.size.x, 28), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
