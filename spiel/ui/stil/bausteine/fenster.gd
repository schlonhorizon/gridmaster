class_name Fenster
extends Control
## Fenster in der Bildmitte fuer Entscheidungen. Solange eins offen ist, steht die Zeit.

signal zu_gemacht

var kasten := Stil.panel("Fenster")
var inhalt := Stil.stapel(12)
## Klick daneben schliesst
var weg_klickbar := true
## So viel bleibt unten frei, etwa fuer die Leiste
var frei_unten := 8.0
var _grund := ColorRect.new()
var _anker := 0.5
var _auf := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grund)
	add_child(kasten)
	kasten.add_child(inhalt)
	visible = false


## anker: 0 oben, 1 unten. dunkel: ob die Welt dahinter zuruecktritt.
func oeffne(breite: float, dunkel: bool = true, anker: float = 0.5) -> void:
	Stil.leere(inhalt)
	kasten.custom_minimum_size.x = breite
	kasten.size = Vector2.ZERO
	_grund.color = Werte.SCHLEIER
	_grund.visible = dunkel
	_anker = anker
	weg_klickbar = true
	if not visible:
		visible = true
		_auf = 0.0
		Spiel.halt += 1


func schliesse() -> void:
	if visible:
		visible = false
		Spiel.halt = maxi(0, Spiel.halt - 1)
		zu_gemacht.emit()


func _process(dt: float) -> void:
	if not visible:
		return
	_auf = lerpf(_auf, 1.0, Stil.weich(dt)) if _auf < 0.997 else 1.0
	kasten.size = kasten.get_combined_minimum_size()
	var frei := size - kasten.size
	kasten.position = Vector2(frei.x * 0.5, clampf(frei.y * _anker, 8.0, maxf(8.0, frei.y - frei_unten)) + (1.0 - _auf) * 14.0).round()
	kasten.modulate.a = _auf
	_grund.modulate.a = _auf


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		if weg_klickbar:
			schliesse()


func titel(t: String, unter: String = "", kreuz: bool = true) -> void:
	var h := Stil.reihe(12)
	var v := Stil.stapel(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Stil.text(t, "Titel"))
	if unter:
		v.add_child(Stil.text(unter, "Leise"))
	h.add_child(v)
	if kreuz:
		var x := Symbolknopf.neu("kreuz", "", schliesse, Vector2(36, 32), 20.0)
		x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(x)
	inhalt.add_child(h)


func satz(t: String, art: String = "") -> Label:
	var l := Stil.text(t, art, Color.TRANSPARENT, kasten.custom_minimum_size.x - 60.0)
	inhalt.add_child(l)
	return l


## Knoepfe nebeneinander, rechts der wichtigste. [[Text, Tat, haupt]]
func knoepfe(liste: Array) -> void:
	var h := Stil.reihe(8)
	h.alignment = BoxContainer.ALIGNMENT_END
	for e: Array in liste:
		var b := Stil.knopf(e[0], e[1], "KnopfHaupt" if e.size() > 2 and e[2] else "")
		b.custom_minimum_size = Vector2(112, 38)
		h.add_child(b)
	inhalt.add_child(h)
