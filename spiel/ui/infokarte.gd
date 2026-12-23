class_name Infokarte
extends PanelContainer
## Werte eines Bauwerks ueber dem Baumenue.

var _v := Thema.stapel(4)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = 262
	add_child(_v)
	visible = false


func zeige(k: String) -> void:
	visible = not k.is_empty()
	if k.is_empty():
		return
	Thema.leere(_v)
	var t: Dictionary = Spiel.arten[k]
	_v.add_child(Thema.text(Texte.t("art." + k), 16, 700))
	_v.add_child(Thema.text(Texte.t("bau." + k), 14, 500, Thema.LEISE))
	_v.add_child(Thema.zeile(Texte.t("info.kosten"), Texte.geld(t.c)))
	_v.add_child(Thema.zeile(Texte.t("info.bauzeit"), Texte.monate(RegelnBauen.bauzeit(Spiel.s, int(t.mon)))))
	if t.has("mw"):
		_v.add_child(Thema.zeile(Texte.t("info.leistung"), Texte.mw(t.mw)))
	elif t.has("tr"):
		_v.add_child(Thema.zeile(Texte.t("tafel.durch"), Texte.mw(Spiel.trafo_kapazitaet({k = k}))))
	if t.has("mw") and k != "bat":
		var c: float = Spiel.R.kosten_je_mwh(Spiel.s, {k = k})
		_v.add_child(Thema.zeile(Texte.t("info.strom"), Texte.t("tafel.euro", [int(c)]) if c > 0.0 else Texte.t("info.frei")))
	_v.add_child(Thema.zeile(Texte.t("info.unterhalt"), Texte.geld(t.up)))
	var stufen: Array = []
	for v: Variant in t.lv:
		stufen.append(Texte.t("spannung.%d" % int(v)))
	_v.add_child(Thema.zeile(Texte.t("tafel.anschluss"), Texte.t("tafel.und").join(stufen)))
	var s := Baumenue.sperre(k)
	if s:
		_v.add_child(Thema.text(s, 14, 600, Thema.ROT))
	reset_size()


func stelle(x: float, unten: float) -> void:
	size = get_combined_minimum_size()
	position = Vector2(clampf(x - size.x * 0.5, 8.0, get_viewport_rect().size.x - size.x - 8.0), unten - size.y - 8.0).round()
