class_name Sturmkarte
extends Zeigerkarte
## Was der Herbststurm treffen koennte und was man vorher tun kann.

const ZEILEN := 4
const BREIT := 430.0

var bed: Bedienung
var gefahr: Array = []


func _ready() -> void:
	visible = false
	Spiel.stand_neu.connect(func() -> void:
		if visible:
			_baue())


func schalte() -> void:
	if visible:
		zu()
		return
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, Werte.KURZ)
	bed.waehle("", "")
	_baue()
	_zeige_alle()


## Kamera so weit zurueck, dass die gefaehrdeten Leitungen zu sehen sind.
func _zeige_alle() -> void:
	var r := Rect2()
	for g: Dictionary in gefahr:
		for id: String in [g.a, g.b]:
			var w := Spiel.ort(id)
			var p := Vector2(w.x, w.z)
			r = Rect2(p, Vector2.ZERO) if not r.has_area() and r.position == Vector2.ZERO else r.expand(p)
	if not gefahr.is_empty():
		var weite := clampf(maxf(r.size.x * 1.2, r.size.y * 2.0) + 40.0, 70.0, 210.0)
		bed.kamera.fliege(r.get_center() - Vector2(0, weite * 0.06), weite)


func zu() -> void:
	visible = false
	gefahr = []


func _baue() -> void:
	Stil.leere(inhalt)
	inhalt.custom_minimum_size.x = BREIT
	gefahr = Spiel.R.gefaehrdet(Spiel.s).slice(0, ZEILEN)
	var r2: bool = int(Spiel.s.get("regelwerk", 1)) >= 2
	inhalt.add_child(Stil.text(Texte.t("sturm.titel"), "Titel"))
	var u := Stil.reihe(8)
	var ul := Stil.text(Texte.t("sturm.gefahr"), "Leise")
	ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u.add_child(ul)
	if r2:
		u.add_child(Stil.text(Texte.t("sturm.verstaerken"), "Leise"))
	inhalt.add_child(u)
	for g: Dictionary in gefahr:
		inhalt.add_child(_zeile(g, r2))
	if not r2:
		inhalt.add_child(Stil.text(Texte.t("sturm.zweiter_weg"), "Leise", Color.TRANSPARENT, BREIT))
		return
	inhalt.add_child(Stil.strich())
	var v: Dictionary = Spiel.R.sturm_vorlauf(Spiel.s)
	var n := int(v.bereitschaft)
	var h := Stil.reihe(4)
	var l := Stil.text(Texte.t("sturm.bereitschaft"), "Fett")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var weniger := Symbolknopf.neu("minus", "", func() -> void: Spiel.bereitschaft(n - 1), Vector2(34, 34), 18.0)
	weniger.disabled = n <= 0
	h.add_child(weniger)
	var zahl := Stil.text(str(n), "Zahl")
	zahl.custom_minimum_size.x = 22
	zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zahl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(zahl)
	var mehr := Symbolknopf.neu("plus", "", func() -> void: Spiel.bereitschaft(n + 1), Vector2(34, 34), 18.0)
	mehr.disabled = n >= int(Spiel.R.bautrupps(Spiel.s))
	h.add_child(mehr)
	inhalt.add_child(h)
	inhalt.add_child(Stil.text(Texte.t("sturm.bereitschaft_text", [Texte.geld(v.kosten_je_trupp)]), "Klein", Color.TRANSPARENT, BREIT))


func _zeile(g: Dictionary, r2: bool) -> Control:
	var h := Stil.reihe(10)
	var l := Spiel.leitung(int(g.id))
	var n := Stil.text(Merkzettel.name_linie(l), "")
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	n.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.is_pressed():
			bed.zeige("linie", int(g.id)))
	h.add_child(n)
	var p := Stil.text(Texte.t("brett.prozent", [roundi(float(g.risiko) * 100.0)]), "Fett", Werte.ROT if float(g.risiko) > 0.3 else Werte.WARN)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)
	if not r2:
		return h
	if g.verstaerkt:
		h.add_child(Stil.text(Texte.t("sturm.verstaerkt"), "Klein", Werte.GUT))
	else:
		var grund: String = Spiel.R.darf_verstaerken(Spiel.s, l)
		var b := Stil.knopf(Texte.geld(g.kosten_verstaerken), func() -> void: Spiel.verstaerke(int(g.id)))
		b.disabled = not grund.is_empty()
		Tipp.an(b, Texte.grund(grund) if grund else Texte.t("sturm.verstaerken"))
		h.add_child(b)
	return h
