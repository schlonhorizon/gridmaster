class_name Baumenue
extends PanelContainer
## Leiste unten: alle Bauwerke mit Bild und Preis.

## Maus liegt auf einem Bauwerk, "" wenn nicht mehr.
signal ueber(art: String)
signal gewaehlt(art: String)

const GRUPPEN := ["Netz", "Erneuerbar", "Brennstoff"]

var _kacheln: Dictionary = {}
var _gewaehlt := ""


func _ready() -> void:
	add_theme_stylebox_override("panel", Thema.karte(Vector2(8, 6), 6))
	var r := Thema.reihe(14)
	add_child(r)
	for g: String in GRUPPEN:
		if r.get_child_count() > 0:
			var s := ColorRect.new()
			s.color = Thema.LINIE
			s.custom_minimum_size = Vector2(1, 0)
			r.add_child(s)
		var v := Thema.stapel(2)
		v.add_child(Thema.text(Texte.t("gruppe." + g), 12, 700, Thema.LEISE))
		var h := Thema.reihe(4)
		v.add_child(h)
		r.add_child(v)
		for k: String in Spiel.arten:
			if Spiel.arten[k].get("b", "") == g:
				h.add_child(_kachel(k))


func _kachel(k: String) -> Button:
	var b := Thema.knopf("", func() -> void: gewaehlt.emit("" if _gewaehlt == k else k))
	b.custom_minimum_size = Vector2(98, 92)
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", Thema.kasten(Color("#f3eee3"), 4))
	b.add_theme_stylebox_override("hover", Thema.kasten(Thema.GRAU_AN, 4))
	b.mouse_entered.connect(func() -> void: ueber.emit(k))
	b.mouse_exited.connect(func() -> void: ueber.emit(""))
	var bild := TextureRect.new()
	bild.texture = Modellbilder.bild(k)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bild.offset_bottom = -36
	bild.offset_top = 3
	b.add_child(bild)
	var name_ := Thema.text(Texte.t("kurz." + k), 12, 600)
	name_.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_.offset_top = -37
	name_.offset_bottom = -20
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(name_)
	var preis := Thema.text("", 12, 500, Thema.LEISE)
	preis.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	preis.offset_top = -21
	preis.offset_bottom = -4
	preis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(preis)
	_kacheln[k] = {b = b, bild = bild, name = name_, preis = preis}
	return b


func setze_bild(k: String) -> void:
	if _kacheln.has(k):
		_kacheln[k].bild.texture = Modellbilder.bild(k)


## Warum das Bauwerk gerade nicht geht, leer wenn es geht.
static func sperre(k: String) -> String:
	var t: Dictionary = Spiel.arten[k]
	if t.has("skill") and not Spiel.hat(t.skill):
		return Texte.t("bauen.lernen", [Texte.t("koennen." + t.skill)])
	return Texte.grund(Spiel.zahlbar(t.c))


func frische_auf(werkzeug: String) -> void:
	_gewaehlt = werkzeug
	for k: String in _kacheln:
		var e: Dictionary = _kacheln[k]
		var t: Dictionary = Spiel.arten[k]
		var lernen: bool = t.has("skill") and not Spiel.hat(t.skill)
		var arm: bool = not lernen and not Spiel.zahlbar(t.c).is_empty()
		(e.bild as TextureRect).modulate = Color(1, 1, 1, 0.38 if lernen else 0.6 if arm else 1.0)
		(e.name as Label).modulate.a = 0.55 if lernen else 1.0
		(e.preis as Label).text = Texte.t("knopf.firma") if lernen else Texte.geld(t.c)
		(e.preis as Label).add_theme_color_override("font_color", Thema.ROT if arm else Thema.LEISE)
		var an := k == werkzeug
		(e.b as Button).add_theme_stylebox_override("normal", Thema.kasten(Color("#ffe3a3") if an else Color("#f3eee3"), 4, Vector2(4, 4), Thema.GELB, 2 if an else 0))


func mitte_von(k: String) -> float:
	var b: Button = _kacheln[k].b
	return b.global_position.x + b.size.x * 0.5
