class_name Lasche
extends Control
## Meldung als schmale Lasche am rechten Rand. Eingeklappt nur ein Symbol, ausgeklappt mit Text und Loesung.

signal geklickt

const ZU := 54.0
const HOCH := 56.0

var symbol := "info"
var ton := Werte.GUT
var kopf := ""
var text := ""
## [Beschriftung, Tat, geht]
var loesung: Array = []
## Klick auf den Text zeigt die Stelle.
var hin: Callable
var auf := false
var breit := ZU
var hoch := HOCH
var _knopf: Button
var _kasten := Doppelkasten.neu(Vector4(Werte.RUND_AUSSEN, 0, 0, Werte.RUND_AUSSEN), [true, true, false, true])


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false


func setze(e: Dictionary) -> void:
	symbol = e.symbol
	ton = e.ton
	kopf = e.kopf
	text = e.get("text", "")
	hin = e.get("hin", Callable())
	loesung = e.get("loesung", [])
	if _knopf:
		_knopf.queue_free()
		_knopf = null
	if not loesung.is_empty():
		_knopf = Stil.knopf(loesung[0], loesung[1], "KnopfHaupt")
		_knopf.disabled = not loesung[2]
		add_child(_knopf)
	queue_redraw()


func ziel_breit() -> float:
	if not auf:
		return ZU
	var b := maxf(Stil.schrift(Werte.FETT).get_string_size(kopf, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x, Stil.schrift().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x)
	if _knopf:
		b = maxf(b, _knopf.get_combined_minimum_size().x)
	return minf(420.0, ZU + b + 26.0)


func ziel_hoch() -> float:
	return HOCH + (44.0 if auf and _knopf else 0.0)


func lauf(k: float) -> void:
	var zb := ziel_breit()
	var zh := ziel_hoch()
	breit = zb if absf(zb - breit) < 0.4 else lerpf(breit, zb, k)
	hoch = zh if absf(zh - hoch) < 0.4 else lerpf(hoch, zh, k)
	size = Vector2(breit, hoch)
	if _knopf:
		_knopf.position = Vector2(ZU - 2.0, 52)
		_knopf.modulate.a = clampf((hoch - HOCH) / 44.0 * 1.6 - 0.6, 0.0, 1.0)
		_knopf.visible = hoch > HOCH + 16.0
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		geklickt.emit()


func _draw() -> void:
	draw_style_box(_kasten, Rect2(Vector2.ZERO, size))
	Symbole.zeichne(self, symbol, Vector2(29, 28), 26, ton)
	var a := clampf((breit - ZU) / maxf(1.0, ziel_breit() - ZU if auf else 200.0) * 1.6 - 0.6, 0.0, 1.0)
	if a <= 0.0:
		return
	var b := breit - ZU - 10.0
	if text:
		draw_string(Stil.schrift(Werte.FETT), Vector2(ZU, 26), kopf, HORIZONTAL_ALIGNMENT_LEFT, b, Werte.NORMAL, Color(ton, a))
		draw_string(Stil.schrift(), Vector2(ZU, 44), text, HORIZONTAL_ALIGNMENT_LEFT, b, Werte.KLEIN, Color(Werte.LEISE, a))
	else:
		draw_string(Stil.schrift(Werte.FETT), Vector2(ZU, 34), kopf, HORIZONTAL_ALIGNMENT_LEFT, b, Werte.NORMAL, Color(ton, a))
