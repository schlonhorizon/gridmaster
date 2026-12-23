class_name Einsatz
extends Control
## Einsatzreihenfolge einer Stunde: je Quelle eine Zeile, guenstig zuerst. Voller Balken heisst: laeuft ganz.

const HOCH := 32.0
const NAME := 118.0
const PREIS := 62.0
const MW := 132.0

var d: Dictionary = {}:
	set(v):
		d = v
		_messe()
var stunde := 12:
	set(v):
		stunde = v
		_messe()
var _zeilen: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Alle Werke einer Quelle zusammen: kann, laeuft, Kosten im Mittel
func _messe() -> void:
	_zeilen = []
	if not d.is_empty() and d.off[stunde] != null:
		var q := {}
		for x: Dictionary in d.off[stunde]:
			if float(x.c) <= 0.05:
				continue
			var e: Dictionary = q.get_or_add(x.src, {src = x.src, kann = 0.0, laeuft = 0.0, wert = 0.0})
			e.kann += float(x.c)
			e.laeuft += float(x.g)
			e.wert += float(x.w) * float(x.c)
		_zeilen = q.values()
		_zeilen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.wert / a.kann < b.wert / b.kann)
	custom_minimum_size.y = HOCH * _zeilen.size() + 4.0
	queue_redraw()


func _draw() -> void:
	var hoch := 0.0
	for z: Dictionary in _zeilen:
		hoch = maxf(hoch, z.kann)
	var y := 0.0
	for z: Dictionary in _zeilen:
		var an := float(z.laeuft) > 0.05
		var ton: Color = Werte.QUELLE.get(z.src, Werte.LEISE)
		var text := Werte.TEXT if an else Color(Werte.LEISE, 0.6)
		var m := y + HOCH * 0.5
		Stil.schreibe(self, Texte.t("quelle." + z.src), Vector2(0, m + 5.0), Werte.NORMAL, Werte.FETT, text)
		var b := size.x - NAME - PREIS - MW
		var ganz := maxf(6.0, b * float(z.kann) / hoch)
		draw_style_box(Stil.flaeche(Color(ton, 0.26), 3.0), Rect2(NAME, m - 7.0, ganz, 14))
		if an:
			draw_style_box(Stil.flaeche(ton, 3.0), Rect2(NAME, m - 7.0, maxf(4.0, ganz * minf(1.0, z.laeuft / z.kann)), 14))
		Stil.schreibe(self, Texte.t("ort.von", [Texte.zahl(z.laeuft, 0 if z.kann >= 100.0 else 1), Texte.mw_rund(z.kann)]), Vector2(size.x - PREIS, m + 5.0), Werte.KLEIN, Werte.MITTEL, text, 1.0)
		var w := float(z.wert) / float(z.kann)
		Stil.schreibe(self, Texte.t("ort.euro", [roundi(w)]) if w < 500.0 else "–", Vector2(size.x, m + 5.0), Werte.KLEIN, Werte.FETT, text, 1.0)
		y += HOCH
