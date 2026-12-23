class_name Ortskurve
extends BaseButton
## Kleiner Kasten mit Name und Tageskurve eines Orts. Klick fuehrt hin.

const GROSS := Vector2(154, 88)

var _name := ""
var _hell := 0.0


static func neu(name_: String, reihe: Dictionary, tat: Callable) -> Ortskurve:
	var o := Ortskurve.new()
	o._name = name_
	o.custom_minimum_size = GROSS
	o.focus_mode = Control.FOCUS_NONE
	o.mouse_filter = Control.MOUSE_FILTER_PASS
	o.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	o.pressed.connect(tat)
	var k := Tageskurve.neu(GROSS.x - 16.0, 46.0)
	k.klein = true
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.stapel = [reihe]
	k.fertig()
	k.position = Vector2(8, 34)
	k.size = Vector2(GROSS.x - 16.0, 46.0)
	o.add_child(k)
	var w: Array = reihe.werte
	var hoch: float = w.max()
	Tipp.an(o, [[name_, "Fett"], [Texte.t("ort.meiste_last" if reihe.get("verbraucht", false) else "ort.meiste_leistung"), "Reihe", Texte.t("ort.um_uhr", [Texte.mw(hoch), w.find(hoch)]) if hoch > 0.02 else Texte.mw(0.0)]])
	return o


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	if h != _hell:
		_hell = h
		queue_redraw()


func _draw() -> void:
	draw_style_box(Stil.flaeche(Werte.MULDE.lerp(Werte.INNEN, _hell), 8.0), Rect2(Vector2.ZERO, size))
	Stil.schreibe(self, Stil.kuerze(_name, size.x - 18.0, Werte.KLEIN, Werte.FETT), Vector2(9, 21), Werte.KLEIN, Werte.FETT)
