class_name Hervorhebung
extends Control
## Ring, Kasten, Sechseck oder Weg um das, wovon der Begleiter gerade spricht. Faengt keine Klicks ab.

var formen: Array = []:
	set(v):
		if v.is_empty() != formen.is_empty():
			_auf = 0.0
		formen = v
		queue_redraw()
var _auf := 0.0
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(dt: float) -> void:
	if formen.is_empty():
		return
	_t += dt if Stil.bewegt else 0.0
	_auf = lerpf(_auf, 1.0, Stil.weich(dt, 0.12))
	queue_redraw()


func _draw() -> void:
	var puls := 0.5 + 0.5 * sin(_t * 3.2)
	var ton := Color(Werte.STROM, _auf)
	var weich := Color(Werte.STROM, (0.18 + 0.16 * puls) * _auf)
	for f: Dictionary in formen:
		match str(f.art):
			"kasten":
				var r: Rect2 = (f.r as Rect2).grow(3.0 + (1.0 - _auf) * 14.0)
				draw_style_box(Stil.flaeche(Color.TRANSPARENT, Werte.RUND_INNEN + 4.0, Vector2.ZERO, weich, 8), r.grow(6.0))
				draw_style_box(Stil.flaeche(Color.TRANSPARENT, Werte.RUND_INNEN, Vector2.ZERO, ton, 3), r)
			"sechseck":
				var weit := 9.0 + (1.0 - _auf) * 14.0
				draw_polyline(Form.knopfrand(f.m, weit + 5.0), weich, 8.0, true)
				draw_polyline(Form.knopfrand(f.m, weit), ton, 3.5, true)
			"kreis":
				var r := float(f.r) + (1.0 - _auf) * 40.0
				draw_arc(f.m, r + 5.0 + puls * 3.0, 0.0, TAU, 72, weich, 9.0, true)
				draw_arc(f.m, r, 0.0, TAU, 72, Color(Werte.AUF_FARBE, 0.5 * _auf), 6.0, true)
				draw_arc(f.m, r, 0.0, TAU, 72, ton, 3.5, true)
			"zug":
				var p: PackedVector2Array = f.p
				if p.size() > 1:
					draw_polyline(p, weich, 16.0, true)
					draw_polyline(p, Color(Werte.AUF_FARBE, 0.45 * _auf), 7.0, true)
					draw_polyline(p, ton, 4.0, true)
			"ziehen":
				_ziehen(f)


## Macht vor, von wo nach wo gezogen wird.
func _ziehen(f: Dictionary) -> void:
	var a: Vector2 = f.a
	var b: Vector2 = f.b
	var t := fposmod(_t * 0.6, 1.35) if Stil.bewegt else 1.0
	var m := a.lerp(b, smoothstep(0.0, 1.0, minf(t, 1.0)))
	if f.get("feld", false):
		var r := Rect2(a, Vector2.ZERO).expand(m)
		draw_style_box(Stil.flaeche(Color(Werte.STROM, 0.16 * _auf), 4.0, Vector2.ZERO, Color(Werte.STROM, _auf), 2), r)
	else:
		draw_dashed_line(a, b, Color(Werte.AUF_FARBE, 0.5 * _auf), 8.0, 11.0, true, true)
		draw_dashed_line(a, b, Color(Werte.TEXT, 0.95 * _auf), 4.0, 11.0, true, true)
	draw_circle(m, 13.0, Color(Werte.FLAECHE, _auf), true, -1.0, true)
	draw_circle(m, 9.0, Color(Werte.STROM, _auf), true, -1.0, true)
