class_name Gruppentafel
extends PanelContainer
## Neben der Karte, waehrend man Orte fuer eine Gruppe anklickt. Um jeden gewaehlten Ort liegt ein Ring.

const BREIT := 340.0
const ZEILEN := 8

var bed: Bedienung
var ringe := Ringe.new()
signal zur_liste
var _v := Stil.stapel(8)
var _liste := Stil.stapel(0)
var _rolle := ScrollContainer.new()
var _name := LineEdit.new()
var _fertig: Button
var _weg: Button
var _titel := Stil.text("", "Name")


func _ready() -> void:
	theme_type_variation = "Ortsfenster"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = BREIT
	visible = false
	add_child(_v)
	_v.add_child(_titel)
	_name.placeholder_text = Texte.t("gruppen.name")
	_name.max_length = 24
	_name.text_changed.connect(func(t: String) -> void: bed.sammelt.name = t)
	_name.text_submitted.connect(func(_t: String) -> void: bed.sammelt.fertig())
	_v.add_child(_name)
	_v.add_child(Stil.text(Texte.t("gruppen.karte_text"), "Leise"))
	_rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolle.add_child(_liste)
	_v.add_child(_rolle)
	var h := Stil.reihe(8)
	h.add_child(Stil.knopf(Texte.t("gruppen.liste"), func() -> void: zur_liste.emit()))
	_weg = Stil.knopf(Texte.t("gruppen.loeschen"), func() -> void: bed.sammelt.loesche())
	h.add_child(_weg)
	h.add_child(Stil.knopf(Texte.t("gruppen.abbrechen"), func() -> void: bed.sammelt.brich_ab()))
	_v.add_child(h)
	_fertig = Stil.knopf(Texte.t("gruppen.speichern"), func() -> void: bed.sammelt.fertig(), "KnopfHaupt")
	_v.add_child(_fertig)
	ringe.bed = bed
	bed.sammelt.neu.connect(_baue)
	Spiel.spiel_neu.connect(func() -> void: bed.sammelt.brich_ab())


func _baue() -> void:
	var g := bed.sammelt
	if not g.an:
		return
	_titel.text = Texte.t("gruppen.neu" if g.id.is_empty() else "gruppen.aendern")
	if _name.text != g.name:
		_name.text = g.name
	_weg.visible = not g.id.is_empty()
	_fertig.disabled = g.orte.is_empty()
	Stil.leere(_liste)
	for id in g.orte:
		_liste.add_child(Klickzeile.neu(Spiel.ort(id).get("n", id), "", g.schalte.bind(id), Werte.TEXT, "kreuz", Werte.LEISE))
	_rolle.visible = not g.orte.is_empty()
	_rolle.custom_minimum_size.y = mini(ZEILEN, g.orte.size()) * _hoch()


func _hoch() -> float:
	return (_liste.get_child(0) as Control).get_combined_minimum_size().y if _liste.get_child_count() > 0 else 0.0


func stelle(rechts: float) -> void:
	size = Vector2(BREIT, get_combined_minimum_size().y)
	position = Vector2(get_viewport_rect().size.x - rechts - BREIT - Ortsfenster.RAND, Kopfleiste.HOCH + 14.0).round()


class Ringe:
	extends Control
	var bed: Bedienung

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(_dt: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var plan := bed.kamera.plan
		for id in bed.sammelt.orte:
			var w := Spiel.ort(id)
			if w.is_empty():
				continue
			var m := bed.ort_im_bild(w)
			var r := lerpf(maxf(22.0, float(Spiel.art(w).r) * bed.kamera.massstab() * 0.95), 18.0, plan)
			draw_arc(m, r, 0.0, TAU, 64, Color(Werte.AUF_FARBE, 0.45), 7.0, true)
			draw_arc(m, r, 0.0, TAU, 64, Werte.STROM, 4.0, true)
			var h := m + Vector2(r, -r) * 0.72
			draw_circle(h, 11.0, Werte.STROM, true, -1.0, true)
			Symbole.zeichne(self, "haken", h, 14, Werte.AUF_STROM, 4.0)
