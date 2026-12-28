class_name LeisteKarten
extends Control
## Kartenansichten: Wind, Sonne und was im Boden liegt. Der linke Fluegel waechst dafuer nach oben.

signal gewaehlt(art: String)

## Name und Symbol
const ARTEN := [["wind", "wind"], ["sonne", "sonne"], ["kohle", "kohle"], ["gas", "flamme"], ["oel", "fass"], ["waerme", "waerme"], ["versorgung", "lore"]]
const BREIT := 212.0

var leiste: Leiste
var art := ""
var _knoepfe: Dictionary = {}
var _skala := Control.new()
var _ansicht: Wahlschiene


func _ready() -> void:
	size = Vector2(BREIT, hoch())
	var liste := arten()
	for i in liste.size():
		var a: String = liste[i][0]
		var z := Eintrag.neu(liste[i][1], Texte.t("karten." + a), waehle.bind(a))
		z.position = Vector2(14, 16 + i * 40)
		z.size = Vector2(BREIT - 28.0, 38)
		add_child(z)
		_knoepfe[a] = z
	_skala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skala.position = Vector2(20, 26 + arten().size() * 40)
	_skala.size = Vector2(BREIT - 40.0, 40)
	_skala.draw.connect(_male_skala)
	add_child(_skala)
	var l := Stil.text(Texte.t("karten.leitungen"), "Klein")
	l.position = Vector2(20, 74 + arten().size() * 40)
	add_child(l)
	_ansicht = Wahlschiene.neu([[Texte.t("karten.genau"), "", true], [Texte.t("karten.einfach"), "", true]], func(i: int) -> void: vereinfache(i == 1), false, 34.0)
	_ansicht.position = Vector2(16, 96 + arten().size() * 40)
	_ansicht.size = Vector2(BREIT - 28.0, 34)
	add_child(_ansicht)


## „Versorgung“ gibt es erst, wenn die Regeln Lager kennen.
static func arten() -> Array:
	return ARTEN if Brennstoff.da() else ARTEN.slice(0, -1)


func hoch() -> float:
	return 146.0 + arten().size() * 40.0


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
	if art == "versorgung":
		_male_legende()
		return
	var n := 40
	var b := _skala.size.x / n
	for i in n:
		_skala.draw_rect(Rect2(i * b, 0, b + 0.5, 10), Color(Bauen.farbe_karte(art, i / float(n - 1)), 1.0))
	Stil.schreibe(_skala, Texte.t("karten.wenig" if art in ["", "wind", "sonne"] else "karten.nichts"), Vector2(0, 28), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
	Stil.schreibe(_skala, Texte.t("karten.viel" if art in ["", "wind", "sonne"] else "karten.reich"), Vector2(_skala.size.x, 28), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)


## Welche Farbe welcher Brennstoff ist
func _male_legende() -> void:
	var x := 0.0
	for r: String in Brennstoff.wichtig().slice(0, 4):
		var p := Vector2((_skala.size.x * 0.5) * (int(x) % 2), 22.0 * int(x / 2.0))
		_skala.draw_circle(p + Vector2(5, 8), 5.0, Brennstoff.farbe(r), true, -1.0, true)
		Stil.schreibe(_skala, Texte.t("rohstoff." + r), p + Vector2(15, 13), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		x += 1.0
	if x == 0.0:
		Stil.schreibe(_skala, Texte.t("vorrat.kein_brennstoff"), Vector2(0, 13), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
