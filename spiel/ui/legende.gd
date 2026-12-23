class_name Legende
extends PanelContainer
## Erklaert Linien und Zeichen im Netzplan.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Thema.karte(Vector2(12, 10), 5))
	var r := Thema.reihe(16)
	add_child(r)
	var a := Thema.stapel(4)
	for i in 3:
		a.add_child(_eintrag(func(c: Control) -> void: c.draw_line(Vector2(0, 9), Vector2(30, 9), Thema.TINTE, Netzplan.DICK[i]), "spannung.%d" % i))
	r.add_child(a)
	var b := Thema.stapel(4)
	for e: Array in [[Netzplan.RUHIG, "plan.frei"], [Netzplan.farbe_last(0.9), "plan.fast"], [Netzplan.farbe_last(1.0), "plan.voll"]]:
		b.add_child(_eintrag(func(c: Control) -> void: c.draw_line(Vector2(0, 9), Vector2(30, 9), e[0], 6.0), e[1]))
	r.add_child(b)
	var d := Thema.stapel(4)
	d.add_child(_eintrag(func(c: Control) -> void: c.draw_circle(Vector2(15, 9), 7.0, Color("#c9683f"), true, -1.0, true), "plan.kunde"))
	d.add_child(_eintrag(func(c: Control) -> void: c.draw_rect(Rect2(8, 2, 14, 14), Thema.QUELLE.gas), "plan.werk"))
	d.add_child(_eintrag(func(c: Control) -> void: c.draw_dashed_line(Vector2(0, 9), Vector2(30, 9), Color("#d93a26"), 5.0, 6.0), "plan.liegt"))
	r.add_child(d)


func _eintrag(mal: Callable, t: String) -> Control:
	var h := Thema.reihe(8)
	var c := Control.new()
	c.custom_minimum_size = Vector2(30, 18)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: mal.call(c))
	h.add_child(c)
	h.add_child(Thema.text(Texte.t(t), 13))
	return h
