class_name LeisteKarten
extends Control
## Kartenansichten: Wind und Sonne ueber dem Land. Der linke Fluegel waechst dafuer nach oben.

signal gewaehlt(art: String)

const ARTEN := ["wind", "sonne"]
const BREIT := 212.0

var leiste: Leiste
var art := ""
var _knoepfe: Dictionary = {}
var _skala := Control.new()


func _ready() -> void:
	size = Vector2(BREIT, hoch())
	for i in ARTEN.size():
		var a: String = ARTEN[i]
		var z := Eintrag.neu(a, Texte.t("karten." + a), waehle.bind(a))
		z.position = Vector2(14, 16 + i * 40)
		z.size = Vector2(BREIT - 28.0, 38)
		add_child(z)
		_knoepfe[a] = z
	_skala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skala.position = Vector2(20, 106)
	_skala.size = Vector2(BREIT - 40.0, 40)
	_skala.draw.connect(_male_skala)
	add_child(_skala)


func hoch() -> float:
	return 150.0


func zeige() -> void:
	if art.is_empty():
		waehle(ARTEN[0])


func schliesse() -> void:
	if art:
		waehle(art)


func waehle(a: String) -> void:
	art = "" if a == art else a
	for n: String in _knoepfe:
		_knoepfe[n].an = n == art
	_skala.modulate.a = 1.0 if art else 0.4
	gewaehlt.emit(art)


func _male_skala() -> void:
	var n := 40
	var b := _skala.size.x / n
	for i in n:
		_skala.draw_rect(Rect2(i * b, 0, b + 0.5, 10), Color(Bauen.farbe_guete(lerpf(0.72, 1.4, i / float(n - 1))), 1.0))
	Stil.schreibe(_skala, Texte.t("karten.wenig"), Vector2(0, 28), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
	Stil.schreibe(_skala, Texte.t("karten.viel"), Vector2(_skala.size.x, 28), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
