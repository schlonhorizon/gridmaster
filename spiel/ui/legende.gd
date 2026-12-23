class_name Legende
extends PanelContainer
## Erklaert Linien und Zeichen im Netzplan. Die Muster liegen auf hellem Grund wie im Plan selbst.

const MUSTER := Vector2(44, 24)

var _quellen := ""
var _spalten := Stil.reihe(26)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = "Fenster"
	add_child(_spalten)
	Spiel.stand_neu.connect(_baue)
	_baue()


## Nur die Quellen, die es im eigenen Netz gibt.
func _baue() -> void:
	var da: Array = []
	var grenze := false
	var roh := false
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var t := Spiel.art(w)
		if Spiel.meins(w) and t.t == "g" and not da.has(t.src):
			da.append(t.src)
		roh = roh or t.t == "r" and Spiel.meins(w)
		grenze = grenze or t.t == "n" and Spiel.meins(w)
	da = Werte.QUELLE.keys().filter(func(q: String) -> bool: return da.has(q))
	if str([da, grenze, roh]) == _quellen:
		return
	_quellen = str([da, grenze, roh])
	Stil.leere(_spalten)
	var a := Stil.stapel(4)
	for i in 3:
		a.add_child(_zeile(func(c: Control) -> void: _strich(c, Werte.PLAN_LINIE, Netzplan.DICK[i]), Texte.t("spannung.%d" % i)))
	_spalten.add_child(a)
	var b := Stil.stapel(4)
	b.add_child(_zeile(func(c: Control) -> void: _strich(c, Werte.PLAN_KNAPP, 6.0), Texte.t("plan.fast")))
	b.add_child(_zeile(func(c: Control) -> void: _strich(c, Werte.PLAN_VOLL, 6.0), Texte.t("plan.voll")))
	b.add_child(_zeile(func(c: Control) -> void:
		for i in 5:
			c.draw_circle(Vector2(6 + i * 8, 12), 2.4, Werte.PLAN_VOLL, true, -1.0, true), Texte.t("plan.liegt")))
	_spalten.add_child(b)
	var o := Stil.stapel(4)
	o.add_child(_ort({k = "dorf", on = 1}, "", 7.0, Texte.t("plan.kunde")))
	o.add_child(_ort({k = "dorf"}, "will", 7.0, Texte.t("plan.wartet")))
	o.add_child(_ort({k = "uw"}, "", 8.0, Texte.t("plan.netz")))
	if grenze:
		o.add_child(_ort({k = "grenz"}, "", 10.0, Texte.t("plan.grenze")))
	if roh:
		o.add_child(_ort({k = "bergwerk"}, "", 9.0, Texte.t("leiste.rohstoffe")))
	_spalten.add_child(o)
	var spalte: VBoxContainer = null
	for i in da.size():
		if i % 4 == 0:
			spalte = Stil.stapel(4)
			_spalten.add_child(spalte)
		var q: String = da[i]
		var k := ""
		for j: String in Spiel.arten:
			if k.is_empty() and str(Spiel.arten[j].get("src", "")) == q:
				k = j
		spalte.add_child(_ort({k = k}, "", 9.0, Texte.t("quelle." + q)))
	size = Vector2.ZERO


static func _strich(c: Control, ton: Color, dick: float) -> void:
	c.draw_line(Vector2(5, 12), Vector2(39, 12), ton, dick, true)


func _ort(w: Dictionary, z: String, r: float, t: String) -> Control:
	return _zeile(func(c: Control) -> void: Netzplan.zeichen(c, MUSTER * 0.5, r, w, z, 1.0), t)


func _zeile(mal: Callable, t: String) -> Control:
	var h := Stil.reihe(9)
	var c := Control.new()
	c.custom_minimum_size = MUSTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_style_box(Stil.flaeche(Werte.PLAN_FELD, 5.0, Vector2.ZERO), Rect2(Vector2.ZERO, MUSTER))
		mal.call(c))
	h.add_child(c)
	var l := Stil.text(t, "Klein")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return h
