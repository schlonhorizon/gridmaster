class_name LeisteForm
extends Control
## Zeichnet Flaeche und Innenlinie der Leiste und schneidet alles darin an der Kontur ab.

var leiste: Leiste
var gross := 0.0:
	set(v):
		if v != gross:
			gross = v
			queue_redraw()
var _aussen := PackedVector2Array()
var _innen := PackedVector2Array()
var _m: Dictionary = {}
var _t := 0.0


func _init() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	mouse_filter = Control.MOUSE_FILTER_STOP


func setze(m: Dictionary, t: float) -> void:
	_m = m
	_t = t
	_aussen = _dreh(Form.leiste(m, 0.0))
	_innen = _dreh(Form.leiste(m, Werte.VERSATZ))
	queue_redraw()


static func _dreh(p: PackedVector2Array) -> PackedVector2Array:
	for i in p.size():
		p[i].y = -p[i].y
	return p


func _has_point(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, _aussen)


func _draw() -> void:
	if _aussen.is_empty():
		return
	draw_colored_polygon(_aussen, Werte.FLAECHE)
	draw_polyline(_aussen, Werte.FLAECHE, 1.0, true)
	draw_polyline(_innen, Werte.KONTUR, Werte.STRICH, true)
	if _t > 0.01:
		var f := Color(Werte.KONTUR, _t)
		draw_line(Vector2(-_m.links + 20.0, -64), Vector2(-98, -64), f, Werte.STRICH, true)
		draw_line(Vector2(98, -64), Vector2(_m.rechts - 20.0, -64), f, Werte.STRICH, true)
	if gross > 0.01:
		var f := Color(Werte.KONTUR, gross)
		draw_line(Vector2(-_m.links + 20.0, -Leiste.REITER_HOCH), Vector2(_m.rechts - 20.0, -Leiste.REITER_HOCH), f, Werte.STRICH, true)
