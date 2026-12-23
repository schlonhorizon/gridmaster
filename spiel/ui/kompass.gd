class_name Kompass
extends BaseButton
## Nur da, wenn die Karte gedreht ist. Klick stellt sie wieder nach Norden.

const GROSS := 52.0

var kamera: Spielkamera
var _da := 0.0


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size = Vector2.ONE * GROSS
	visible = false
	Tipp.an(self, Texte.t("kompass"))
	pressed.connect(func() -> void: kamera.norde())


func _process(dt: float) -> void:
	var soll := 1.0 if absf(wrapf(kamera.dreh, -PI, PI)) > 0.03 and not kamera.plan_an else 0.0
	_da = move_toward(_da, soll, dt / Werte.LANG)
	visible = _da > 0.0
	modulate.a = _da
	mouse_filter = Control.MOUSE_FILTER_STOP if soll > 0.0 else Control.MOUSE_FILTER_IGNORE
	if visible:
		position = Vector2(get_parent_area_size().x - GROSS - 12.0, Kopfleiste.HOCH + 12.0)
		queue_redraw()


func _draw() -> void:
	var m := Vector2.ONE * GROSS * 0.5
	var r := GROSS * 0.5 - 2.0
	for i in 4:
		draw_circle(m + Vector2(0, 2), r + 6.0 - i * 2.0, Color(Werte.SCHATTEN, 0.05), true, -1.0, true)
	draw_circle(m, r, Werte.INNEN if is_hovered() else Werte.FLAECHE, true, -1.0, true)
	draw_arc(m, r, 0, TAU, 48, Werte.KONTUR, Werte.STRICH, true)
	var hin := Vector2.UP.rotated(kamera.dreh)
	var quer := hin.orthogonal() * 5.5
	draw_colored_polygon(PackedVector2Array([m + hin * 17.0, m + quer, m - quer]), Werte.STROM)
	draw_colored_polygon(PackedVector2Array([m - hin * 17.0, m - quer, m + quer]), Werte.KONTUR)
