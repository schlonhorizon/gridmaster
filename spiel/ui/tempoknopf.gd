class_name Tempoknopf
extends Button
## Pause oder ein bis drei Pfeile.

var stufe := 0


func _init(n: int) -> void:
	stufe = n
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(38, 34)
	tooltip_text = Texte.t("knopf.pause") if n == 0 else Texte.t("knopf.tempo", [n])
	pressed.connect(func() -> void: Spiel.tempo = stufe)
	Spiel.tempo_neu.connect(_an)
	_an()


func _an() -> void:
	var an := Spiel.tempo == stufe
	add_theme_stylebox_override("normal", Thema.kasten(Thema.TINTE if an else Color.TRANSPARENT, 4))
	add_theme_stylebox_override("hover", Thema.kasten(Thema.TINTE if an else Thema.GRAU_AN, 4))
	queue_redraw()


func _draw() -> void:
	var f := Thema.KARTE if Spiel.tempo == stufe else Thema.TINTE
	var m := size * 0.5
	if stufe == 0:
		draw_rect(Rect2(m.x - 6, m.y - 6, 4, 12), f)
		draw_rect(Rect2(m.x + 2, m.y - 6, 4, 12), f)
		return
	var x := m.x - stufe * 3.5 - 1.0
	for i in stufe:
		draw_colored_polygon(PackedVector2Array([Vector2(x, m.y - 6), Vector2(x + 8, m.y), Vector2(x, m.y + 6)]), f)
		x += 7.0
