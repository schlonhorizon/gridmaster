class_name Zeigerkarte
extends PanelContainer
## Karte neben einem Gegenstand in der Welt, mit einem Zeiger darauf. Bleibt im Bild und weicht belegten Flaechen aus.

const ABSTAND := 16.0

var inhalt := Stil.stapel(6)
var _seite := 0
var _ziel := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(inhalt)


## Seiten: 0 rechts, 1 links, 2 darueber, 3 darunter
func _platz(s: int, m: Vector2, r: float) -> Rect2:
	var g := size
	match s:
		0:
			return Rect2(m + Vector2(r + ABSTAND, -g.y * 0.5), g)
		1:
			return Rect2(m - Vector2(r + ABSTAND + g.x, g.y * 0.5), g)
		2:
			return Rect2(m - Vector2(g.x * 0.5, r + ABSTAND + g.y), g)
	return Rect2(m + Vector2(-g.x * 0.5, r + ABSTAND), g)


func stelle(m: Vector2, radius: float, belegt: Array[Rect2] = []) -> void:
	var r := maxf(0.0, radius)
	size = get_combined_minimum_size()
	var bild := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(-10.0)
	## Die Leiste oben liegt ueber allem.
	bild = bild.grow_side(SIDE_TOP, -Kopfleiste.HOCH)
	var best := 1e9
	var wahl := _seite
	var wo := Rect2()
	for s in 4:
		var q := _platz(s, m, r)
		var p := q.position
		q.position = q.position.clamp(bild.position, (bild.end - q.size).max(bild.position))
		## Verschieben kostet wenig, Verdecken viel.
		var c := p.distance_to(q.position) + s * 6.0 - (30.0 if s == _seite else 0.0)
		for b in belegt:
			c += q.intersection(b).get_area() * 0.05
		c += q.intersection(Rect2(m - Vector2.ONE * r, Vector2.ONE * r * 2.0)).get_area() * 0.2
		if c < best:
			best = c
			wahl = s
			wo = q
	_seite = wahl
	position = wo.position.round()
	_ziel = m - position
	queue_redraw()


func _draw() -> void:
	## Der Zeiger waechst aus der Kante, die dem Gegenstand am naechsten ist.
	var a := Vector2.ZERO
	var quer := Vector2.UP
	match _seite:
		0:
			a = Vector2(0, clampf(_ziel.y, 30, size.y - 30))
		1:
			a = Vector2(size.x, clampf(_ziel.y, 30, size.y - 30))
		2:
			a = Vector2(clampf(_ziel.x, 30, size.x - 30), size.y)
			quer = Vector2.RIGHT
		_:
			a = Vector2(clampf(_ziel.x, 30, size.x - 30), 0)
			quer = Vector2.RIGHT
	var raus: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP][_seite]
	var p := PackedVector2Array([a + quer * 11.0 - raus, a + raus * 11.0, a - quer * 11.0 - raus])
	draw_colored_polygon(p, Werte.FLAECHE)
	## Der Umriss laeuft um den Zeiger herum, die Kante darunter ist offen.
	var v := raus * Werte.VERSATZ
	draw_polyline(PackedVector2Array([a + quer * 10.5 - v, a + raus * 10.5, a - quer * 10.5 - v]), Werte.KONTUR, Werte.STRICH, true)
