class_name Hauptknopf
extends BaseButton
## Das gelbe Sechseck in der Mitte der Leiste. Laesst sich eindruecken.

const GROSS := Vector2(132, 116)

var symbol := "schaufel"
var schrift := "":
	set(v):
		if v != schrift:
			schrift = v
			queue_redraw()
## Noch nicht dran: grau, ohne Wirkung
var gesperrt := false:
	set(v):
		if v != gesperrt:
			gesperrt = v
			disabled = v
			mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_POINTING_HAND
			queue_redraw()
var _hell := 0.0
var _tief := 0.0
var _oben := Form.sechseck(106.0)
var _kante := Form.sechseck(112.0)


func _init() -> void:
	size = GROSS
	custom_minimum_size = GROSS
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _has_point(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, _kante)


func _process(dt: float) -> void:
	var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
	var t := move_toward(_tief, 1.0 if is_pressed() else 0.0, dt / 0.06)
	if h != _hell or t != _tief:
		_hell = h
		_tief = t
		queue_redraw()


func _draw() -> void:
	var kante := Werte.FLAECHE if gesperrt else Werte.STROM_KANTE
	draw_colored_polygon(_kante, kante)
	_rand(_kante, kante)
	var y := Vector2(0, 4.0 * _tief)
	var ton := Werte.KONTUR if gesperrt else Werte.AUF_STROM
	draw_set_transform(y)
	var f := Werte.INNEN if gesperrt else Werte.STROM.lerp(Color.WHITE, 0.22 * _hell)
	draw_colored_polygon(_oben, f)
	_rand(_oben, f)
	draw_set_transform(Vector2.ZERO)
	## Feld 28, im Entwurf 1,36-fach ab 47/21, Strich 2,6
	Symbole.zeichne(self, symbol, Vector2(66.0, 40.5) + y, 28.0 * 1.36, ton, 2.6)
	Stil.schreibe(self, schrift, Vector2(66.0, 92.5) + y, Werte.KNOPF, Werte.STARK, ton, 0.5)


## Glatte Kante ringsum
func _rand(p: PackedVector2Array, f: Color) -> void:
	var z := p.duplicate()
	z.append(p[0])
	draw_polyline(z, f, 0.5, true)
