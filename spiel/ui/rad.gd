class_name Rad
extends Control
## Auswahlrad um die Maus: was hier moeglich ist. Beim Leitungsziehen wird das Neue gleich verbunden.

signal ueber(aktion: Dictionary)

const KACHEL := Vector2(78, 74)

var bed: Bedienung
var _wahl: Array = []
var _mitte := Vector2.ZERO
var _name: Label
var _unten: Label
var _tafel: PanelContainer
var _t := 0.0
var _knoepfe: Array[Button] = []
var _halb := 110.0
var _von := ""
var _ziel := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_tafel = PanelContainer.new()
	_tafel.add_theme_stylebox_override("panel", Thema.karte(Vector2(12, 7), 5))
	_tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := Thema.stapel(0)
	_name = Thema.text("", 15, 700)
	_unten = Thema.text("", 13, 500, Thema.LEISE)
	for l: Label in [_name, _unten]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_tafel.add_child(v)
	add_child(_tafel)


func auf(maus: Vector2, boden: Vector2, von: String, nach: String = "") -> void:
	zu()
	_wahl = _sammle(boden, von, nach)
	_von = von
	_ziel = boden
	if _wahl.is_empty():
		bed.bauen.lass_leitung()
		bed.meldung.emit(Texte.t("rad.leer"), Thema.LEISE)
		return
	visible = true
	bed.rad_offen = true
	_t = 0.0
	_halb = maxf(100.0, _wahl.size() * 14.5)
	var rand := Vector2(_halb + KACHEL.x * 0.5 + 8.0, _halb + KACHEL.y * 0.5 + 8.0)
	_mitte = maus.clamp(rand + Vector2(0, Kopf.HOCH), size - rand - Vector2(0, 132))
	for i in _wahl.size():
		var b := _kachel(_wahl[i])
		_knoepfe.append(b)
		add_child(b)
	_zeig({})
	_stelle()


func zu() -> void:
	for b in _knoepfe:
		b.queue_free()
	_knoepfe.clear()
	if not visible:
		return
	visible = false
	bed.rad_offen = false
	bed.bauen.probe("", Vector2.ZERO)
	bed.bauen.lass_leitung()
	ueber.emit({})


# ---------- Was geht hier? ----------
func _sammle(boden: Vector2, von: String, nach: String) -> Array:
	var aus: Array = []
	var gruppen := ["Netz", "Erneuerbar", "Brennstoff"]
	for g: String in gruppen:
		for k: String in Spiel.arten:
			var t: Dictionary = Spiel.arten[k]
			if t.get("b", "") != g or (t.has("skill") and not Spiel.hat(t.skill)):
				continue
			if von and g != "Netz" and nach:
				continue
			var e := _nah(k, boden, von, nach)
			if e.is_empty() and von and g == "Netz":
				e = _zwischen(k, boden, von, nach)
			if not e.is_empty():
				aus.append(e)
	return aus


## Genau hier oder am naechsten freien Rasterpunkt ein kleines Stueck daneben.
func _nah(k: String, p: Vector2, von: String, nach: String) -> Dictionary:
	var e := _versuch(k, p, von, nach)
	var r := RegelnLand.CP
	while e.is_empty() and r < 9.0:
		for i in 6:
			e = _versuch(k, p + Vector2.from_angle(PI / 3.0 * i) * r, von, nach)
			if not e.is_empty():
				break
		r += RegelnLand.CP
	return e


## Bauwerk genau hier, mit Leitung vom Anfang (und zum Ziel, wenn es eins gibt).
func _versuch(k: String, p: Vector2, von: String, nach: String) -> Dictionary:
	var r: Array = Spiel.R.einrasten(p.x, p.y)
	var x: float = r[0]
	var z: float = r[1]
	if not Spiel.R.darf_bauen(Spiel.s, k, x, z).is_empty():
		return {}
	var e := {k = k, x = x, z = z, von = von, nach = nach, zwischen = false, kosten = float(Spiel.arten[k].c), rest = 0.0, d = 0.0}
	if von:
		var stand := Spiel.mit_gedacht(k, x, z)
		for id: String in [von, nach]:
			if id.is_empty():
				continue
			var plan: Dictionary = Spiel.R.plane_leitung(stand, id, "?")
			if not plan.has("d"):
				return {}
			e.kosten += float(plan.c)
			e.d = maxf(e.d, float(plan.d))
	e.sperre = Spiel.zahlbar(e.kosten)
	return e


## Zu weit weg: eine Station auf dem Weg, so nah am Ziel wie moeglich.
func _zwischen(k: String, ziel: Vector2, von: String, nach: String) -> Dictionary:
	var a := Vector2(Spiel.ort(von).x, Spiel.ort(von).z)
	var u := (ziel - a).normalized()
	var weit := a.distance_to(ziel)
	var quer := Vector2(-u.y, u.x)
	var d := weit
	while d > 6.0:
		for q: float in [0.0, 4.5, -4.5]:
			var e := _versuch(k, a + u * d + quer * q, von, nach)
			if not e.is_empty():
				e.zwischen = true
				e.rest = 0.0 if nach else Vector2(e.x, e.z).distance_to(ziel)
				return e
		d -= 2.2
	return {}


# ---------- Darstellung ----------
func _kachel(e: Dictionary) -> Button:
	var geht: bool = (e.sperre as String).is_empty()
	var b := Thema.knopf("", func() -> void: _nimm(e))
	b.size = KACHEL
	b.pivot_offset = KACHEL * 0.5
	var rand := Thema.GELB if e.zwischen else Color("#22303c2e")
	b.add_theme_stylebox_override("normal", Thema.kasten(Thema.KARTE, 5, Vector2(2, 2), rand, 2 if e.zwischen else 1))
	b.add_theme_stylebox_override("hover", Thema.kasten(Color("#ffeec2"), 5, Vector2(2, 2), Thema.GELB, 2))
	var t := TextureRect.new()
	t.texture = Modellbilder.bild(e.k)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.offset_bottom = -20
	t.offset_top = 3
	t.modulate.a = 1.0 if geht else 0.45
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	var l := Thema.text(Texte.geld(e.kosten), 11, 600, Thema.TINTE if geht else Thema.ROT)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -20
	l.offset_bottom = -4
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: _zeig(e))
	b.mouse_exited.connect(func() -> void: _zeig({}))
	return b


func _zeig(e: Dictionary) -> void:
	_tafel.visible = not e.is_empty()
	if e.is_empty():
		bed.bauen.probe("", Vector2.ZERO)
		ueber.emit({})
		if _von:
			bed.bauen.zeige_weg([Vector2(Spiel.ort(_von).x, Spiel.ort(_von).z), _ziel], Color(1, 0.98, 0.92, 0.9))
		return
	_name.text = Texte.t("art." + e.k)
	var u := Texte.t("bau." + e.k)
	if e.sperre:
		u = Texte.grund(e.sperre)
	elif e.zwischen or e.nach:
		u = Texte.t("rad.zwischen") if e.rest < 1.0 else Texte.t("rad.rest", [Texte.km(e.rest)])
	elif e.von:
		u = Texte.t("rad.mit_leitung", [Texte.km(e.d)])
	_unten.text = u
	_unten.add_theme_color_override("font_color", Thema.ROT if e.sperre else Thema.LEISE)
	_tafel.reset_size()
	bed.bauen.probe(e.k, Vector2(e.x, e.z))
	if _von:
		var weg: Array = [Vector2(Spiel.ort(_von).x, Spiel.ort(_von).z), Vector2(e.x, e.z)]
		if e.nach:
			weg.append(_ziel)
		bed.bauen.zeige_weg(weg, Bauen.FARBE_JA if e.sperre.is_empty() else Bauen.FARBE_NEIN)
	ueber.emit({art = "bauen", k = e.k, x = e.x, z = e.z})


func _process(dt: float) -> void:
	if visible:
		_t = minf(1.0, _t + dt / 0.2)
		_stelle()
		queue_redraw()


func _stelle() -> void:
	var w := 1.0 - pow(1.0 - _t, 3.0)
	var n := _knoepfe.size()
	for i in n:
		var a := -PI * 0.5 + TAU * i / n - (1.0 - w) * 0.7
		_knoepfe[i].position = (_mitte + Vector2.from_angle(a) * _halb * w - KACHEL * 0.5).round()
		_knoepfe[i].scale = Vector2.ONE * lerpf(0.4, 1.0, w)
		_knoepfe[i].modulate.a = w
	_tafel.size = _tafel.get_combined_minimum_size()
	var p := _mitte - _tafel.size * 0.5
	## Passt der Text nicht in die Mitte, steht er unter dem Rad.
	if _tafel.size.x > (_halb - KACHEL.x * 0.5) * 2.0:
		p.y = _mitte.y + _halb + KACHEL.y * 0.5 + 8.0
		if p.y + _tafel.size.y > size.y:
			p.y = _mitte.y - _halb - KACHEL.y * 0.5 - 8.0 - _tafel.size.y
	_tafel.position = p.round()


func _draw() -> void:
	draw_arc(_mitte, 7.0, 0, TAU, 24, Color(1, 0.98, 0.94, 0.95), 3.0, true)


func _nimm(e: Dictionary) -> void:
	if e.sperre:
		bed.meldung.emit(Texte.grund(e.sperre), Thema.ROT)
		return
	zu()
	var id := Spiel.baue(e.k, e.x, e.z)
	if id.is_empty():
		return
	if e.von:
		bed.verbinde(e.von, id)
	if e.nach:
		bed.verbinde(id, e.nach)
	bed.waehle("ort", id)
