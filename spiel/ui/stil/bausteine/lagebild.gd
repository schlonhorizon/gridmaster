class_name Lagebild
extends Control
## Zwei Balken: was da ist, nach Quellen gefaerbt, und was gebraucht wird. Darunter die Quellen mit Namen.

const BREIT := 330.0
const LINKS := 92.0
const BALKEN := 14.0
const ZEILE := 22.0

var _hat := 0.0
var _braucht := 0.0
var _quellen: Array = []


## quellen: {wind = MW, ...}
static func neu(hat: float, braucht: float, quellen: Dictionary) -> Lagebild:
	var l := Lagebild.new()
	l._hat = hat
	l._braucht = braucht
	for k: String in Werte.QUELLE:
		if float(quellen.get(k, 0.0)) > 0.04:
			l._quellen.append([k, float(quellen[k])])
	l._quellen.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(BREIT, 62.0 + ceilf(l._quellen.size() / 2.0) * ZEILE + (4.0 if l._quellen.size() > 0 else 0.0))
	return l


func _draw() -> void:
	var ganz := maxf(maxf(_hat, _braucht), 0.01)
	var platz := BREIT - LINKS - 76.0
	for i in 2:
		var y := 20.0 + i * 27.0
		var wert := _hat if i == 0 else _braucht
		Stil.schreibe(self, Texte.t("lage.hat" if i == 0 else "lage.braucht"), Vector2(0, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
		Stil.schreibe(self, Texte.mw(wert), Vector2(BREIT, y), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
		var x := LINKS
		var oben := y - BALKEN + 2.0
		if i == 1:
			draw_rect(Rect2(x, oben, platz * wert / ganz, BALKEN), Werte.LEISE)
			continue
		draw_rect(Rect2(x, oben, platz, BALKEN), Color(Werte.INNEN, 0.7))
		for q: Array in _quellen:
			var b: float = platz * q[1] / ganz
			draw_rect(Rect2(x, oben, maxf(1.0, b - 1.5), BALKEN), Werte.QUELLE[q[0]])
			x += b
	for i in _quellen.size():
		var q: Array = _quellen[i]
		var p := Vector2((i % 2) * (BREIT * 0.5 + 8.0), 66.0 + (i >> 1) * ZEILE)
		draw_rect(Rect2(p + Vector2(0, 3), Vector2(10, 10)), Werte.QUELLE[q[0]])
		var t := Texte.zahl(q[1])
		var b := Stil.schrift(Werte.FETT).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
		Stil.schreibe(self, Stil.kuerze(Texte.t("quelle." + q[0]), BREIT * 0.5 - 30.0 - b, Werte.KLEIN), p + Vector2(16, 13), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		Stil.schreibe(self, t, p + Vector2(BREIT * 0.5 - 8.0, 13), Werte.KLEIN, Werte.FETT, Werte.TEXT, 1.0)
