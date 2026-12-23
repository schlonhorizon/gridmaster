class_name Fenster
extends Control
## Fenster in der Bildmitte. Solange es offen ist, steht die Zeit.

signal zu_gemacht

var kasten := PanelContainer.new()
var inhalt := Thema.stapel(10)
var _grund := ColorRect.new()
var _anker := 0.5
## Klick daneben schliesst
var weg_klickbar := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grund)
	add_child(kasten)
	kasten.add_theme_stylebox_override("panel", Thema.karte(Vector2(22, 18), 6))
	kasten.add_child(inhalt)
	visible = false


## anker: 0 oben, 1 unten. dunkel: wie stark die Welt dahinter zuruecktritt.
func oeffne(breite: float, dunkel: float = 0.35, anker: float = 0.5) -> void:
	Thema.leere(inhalt)
	kasten.custom_minimum_size.x = breite
	_grund.color = Color(0.08, 0.12, 0.16, dunkel)
	_anker = anker
	weg_klickbar = true
	if not visible:
		visible = true
		Spiel.halt += 1
		kasten.modulate.a = 0.0
		create_tween().tween_property(kasten, "modulate:a", 1.0, 0.14)


func schliesse() -> void:
	if visible:
		visible = false
		Spiel.halt = maxi(0, Spiel.halt - 1)
		zu_gemacht.emit()


func _process(_dt: float) -> void:
	if not visible:
		return
	kasten.size = kasten.get_combined_minimum_size()
	var frei := size - kasten.size
	kasten.position = Vector2(frei.x * 0.5, clampf(frei.y * _anker, 8.0, maxf(8.0, frei.y - 8.0))).round()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		if weg_klickbar:
			schliesse()


func titel(t: String, unter: String = "", kreuz: bool = true) -> void:
	var h := Thema.reihe(10)
	var v := Thema.stapel(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Thema.text(t, 24, 700))
	if unter:
		v.add_child(Thema.text(unter, 15, 500, Thema.LEISE))
	h.add_child(v)
	if kreuz:
		var x := Thema.knopf("×", schliesse)
		x.custom_minimum_size = Vector2(36, 36)
		x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		x.add_theme_font_size_override("font_size", 22)
		h.add_child(x)
	inhalt.add_child(h)


func satz(t: String, groesse: int = 16) -> Label:
	var l := Thema.text(t, groesse, 500, Thema.TINTE, true)
	l.custom_minimum_size.x = kasten.custom_minimum_size.x - 46.0
	inhalt.add_child(l)
	return l


## Knoepfe nebeneinander, rechts der wichtigste. [[Text, Tat, haupt]]
func knoepfe(liste: Array) -> void:
	var h := Thema.reihe(8)
	h.alignment = BoxContainer.ALIGNMENT_END
	for e: Array in liste:
		var b := Thema.knopf(e[0], e[1], e.size() > 2 and e[2])
		b.custom_minimum_size = Vector2(120, 40)
		h.add_child(b)
	inhalt.add_child(h)
