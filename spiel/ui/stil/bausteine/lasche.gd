class_name Lasche
extends Control
## Meldung am rechten Rand: Symbol, Titel, eine Zeile, immer gleich gross. Klick klappt mehr und die Loesung auf.

signal geklickt

const ZU := 56.0
const HOCH := 56.0
const BREIT := 340.0

var symbol := "info"
var ton := Werte.GUT
var kopf := ""
var text := ""
var auf := false
## Neben einem grossen Bereich bleibt nur das Symbol.
var schmal := false
var breit := BREIT
var hoch := HOCH
var _schnitt := Control.new()
var _innen := Stil.stapel(3)
var _kasten := Doppelkasten.neu(Vector4(Werte.RUND_AUSSEN, 0, 0, Werte.RUND_AUSSEN), [true, true, false, true])


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_schnitt.clip_contents = true
	_schnitt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_schnitt)
	_schnitt.add_child(_innen)


## e: symbol, ton, kopf, text, mehr = [[links, rechts, Farbe]], loesung = [Text, Tat, geht], hin = Tat
func setze(e: Dictionary) -> void:
	symbol = e.symbol
	ton = e.ton
	kopf = e.kopf
	text = e.get("text", "")
	Stil.leere(_innen)
	var b := BREIT - ZU - 18.0
	_innen.custom_minimum_size.x = b
	if Stil.schrift().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x > b:
		_innen.add_child(Stil.text(text, "Klein", Color.TRANSPARENT, b))
	for z: Array in e.get("mehr", []):
		var q := Zeile.neu(z[0], z[1], z[2] if z.size() > 2 else Werte.TEXT)
		q.custom_minimum_size.x = 0.0
		_innen.add_child(q)
	var r := Stil.reihe(8)
	var loesung: Array = e.get("loesung", [])
	if not loesung.is_empty():
		var k := Stil.knopf(loesung[0], loesung[1], "KnopfHaupt")
		k.disabled = not loesung[2]
		r.add_child(k)
	if (e.get("hin", Callable()) as Callable).is_valid():
		if loesung.is_empty():
			r.add_child(Stil.knopf(e.get("hin_text", Texte.t("knopf.zeigen")), e.hin))
		else:
			## Neben der Loesung reicht das Auge.
			r.add_child(Symbolknopf.neu("auge", Texte.t("knopf.zeigen"), e.hin, Vector2(38, 34), 20.0))
	if r.get_child_count() > 0:
		var rand := MarginContainer.new()
		rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rand.add_theme_constant_override("margin_top", 5)
		rand.add_child(r)
		_innen.add_child(rand)
	queue_redraw()


func ziel_hoch() -> float:
	return HOCH + (_innen.get_combined_minimum_size().y + 13.0 if auf and _innen.get_child_count() > 0 else 0.0)


func lauf(k: float) -> void:
	var zb := ZU if schmal else BREIT
	var zh := ziel_hoch()
	breit = zb if absf(zb - breit) < 0.4 else lerpf(breit, zb, k)
	hoch = zh if absf(zh - hoch) < 0.4 else lerpf(hoch, zh, k)
	size = Vector2(breit, hoch)
	_schnitt.visible = hoch > HOCH + 2.0
	_schnitt.position = Vector2(ZU, HOCH - 5.0)
	_schnitt.size = Vector2(maxf(0.0, breit - ZU), maxf(0.0, hoch - HOCH + 2.0))
	_innen.size = _innen.get_combined_minimum_size()
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		geklickt.emit()


func _draw() -> void:
	draw_style_box(_kasten, Rect2(Vector2.ZERO, size))
	Symbole.zeichne(self, symbol, Vector2(30, HOCH * 0.5), 26, ton)
	var a := clampf((breit - ZU) / (BREIT - ZU) * 1.6 - 0.6, 0.0, 1.0)
	if a <= 0.0:
		return
	var b := breit - ZU - 14.0
	draw_string(Stil.schrift(Werte.FETT), Vector2(ZU, 25 if text else 34), Stil.kuerze(kopf, b, Werte.NORMAL, Werte.FETT), HORIZONTAL_ALIGNMENT_LEFT, b, Werte.NORMAL, Color(ton, a))
	if text:
		draw_string(Stil.schrift(), Vector2(ZU, 43), Stil.kuerze(text, b, Werte.KLEIN), HORIZONTAL_ALIGNMENT_LEFT, b, Werte.KLEIN, Color(Werte.LEISE, a))
