class_name Symbolbild
extends Control
## Ein Linien-Symbol in einer Reihe.

var name_ := "":
	set(v):
		name_ = v
		queue_redraw()
var farbe := Werte.TEXT:
	set(v):
		farbe = v
		queue_redraw()
var gross := 24.0


static func neu(symbol: String, gross_: float = 24.0, farbe_: Color = Werte.TEXT) -> Symbolbild:
	var s := Symbolbild.new()
	s.name_ = symbol
	s.gross = gross_
	s.farbe = farbe_
	s.custom_minimum_size = Vector2.ONE * gross_
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return s


func _draw() -> void:
	Symbole.zeichne(self, name_, size * 0.5, gross, farbe)
