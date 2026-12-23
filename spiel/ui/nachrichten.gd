class_name Nachrichten
extends Control
## Drei Arten: Probleme rechts bis sie geloest sind, Meldungen unten rechts fuer ein paar Sekunden,
## offene Anfragen und wartende Kunden als Bilder unter der Kopfleiste.

signal anfrage_auf(id: String)
signal ueber(aktion: Dictionary)

const BREITE := 288.0
const DAUER := 6.0

var bed: Bedienung
var _probleme := Thema.stapel(6)
var _meldungen := Thema.stapel(6)
var _symbole := Thema.reihe(6)
var _muster := ""
var _muster_s := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_probleme)
	add_child(_meldungen)
	add_child(_symbole)
	_probleme.custom_minimum_size.x = BREITE
	_meldungen.custom_minimum_size.x = BREITE
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	Spiel.spiel_neu.connect(func() -> void: Thema.leere(_meldungen))
	frische_auf()


func _process(_dt: float) -> void:
	_probleme.size = _probleme.get_combined_minimum_size()
	_probleme.position = Vector2(size.x - BREITE - 12.0, Kopf.HOCH + 10.0)
	_meldungen.size = _meldungen.get_combined_minimum_size()
	_meldungen.position = Vector2(size.x - BREITE - 12.0, size.y - 144.0 - _meldungen.size.y)
	_symbole.size = _symbole.get_combined_minimum_size()
	_symbole.position = Vector2(roundf((size.x - _symbole.size.x) * 0.5), Kopf.HOCH + 10.0)


## Flaeche der Symbolreihe, damit Schilder ihr ausweichen.
func symbolflaeche() -> Rect2:
	return _symbole.get_global_rect()


# ---------- Karten ----------
func _karte(farbe: Color, tat: Callable) -> Array:
	var p := PanelContainer.new()
	var k := Thema.karte(Vector2(12, 9), 5)
	k.border_color = farbe
	k.border_width_left = 4
	k.content_margin_left = 14
	p.add_theme_stylebox_override("panel", k)
	p.custom_minimum_size.x = BREITE
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	if tat.is_valid():
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				tat.call())
	var v := Thema.stapel(3)
	p.add_child(v)
	return [p, v]


func _satz(v: Control, t: String, gross: int, gewicht: int, farbe: Color) -> void:
	var l := Thema.text(t, gross, gewicht, farbe, true)
	l.custom_minimum_size.x = BREITE - 28.0
	v.add_child(l)


# ---------- Probleme ----------
func frische_auf() -> void:
	_zeige_symbole()
	var liste: Array = []
	var liegen: Array = []
	var offen: Array = []
	for l: Dictionary in Spiel.s.lines:
		if Spiel.liegt(l):
			liegen.append(l)
			if l.st == "aus" and Spiel.auftrag("fix", l.id).is_empty():
				offen.append(int(l.id))
	if not liegen.is_empty():
		liste.append({art = "liegt", ids = liegen.map(func(l: Dictionary) -> int: return int(l.id)), offen = offen})
	var genannt := {}
	for p: Dictionary in Spiel.probleme:
		liste.append({art = "fehlt", p = p})
		if p.has("leitung"):
			genannt[int(p.leitung)] = true
	for l: Dictionary in Spiel.s.lines:
		if l.st == "ok" and not Spiel.liegt(l) and not genannt.has(int(l.id)) and Spiel.spitze_linie(l) > Spiel.kapazitaet(l) * 0.985:
			liste.append({art = "voll", id = int(l.id)})
	var muster := str(liste) + str(int(Spiel.s.cash) if not offen.is_empty() else 0)
	if muster == _muster:
		return
	_muster = muster
	Thema.leere(_probleme)
	for i in mini(5, liste.size()):
		_probleme.add_child(_problem(liste[i]))
	if liste.size() > 5:
		var k := _karte(Thema.LEISE, Callable())
		_satz(k[1], Texte.t("problem.weitere", [liste.size() - 5]), 14, 500, Thema.LEISE)
		_probleme.add_child(k[0])


func _problem(e: Dictionary) -> Control:
	match e.art:
		"liegt":
			var ids: Array = e.ids
			var k := _karte(Thema.ROT, func() -> void: bed.zeige("linie", ids[0]))
			var t := Texte.t("problem.liegen", [ids.size()]) if ids.size() > 1 else Texte.t("problem.liegt", [Merkzettel.name_linie(Spiel.leitung(ids[0]))])
			_satz(k[1], t, 15, 700, Thema.TINTE)
			var offen: Array = e.offen
			if not offen.is_empty():
				var summe := 0.0
				for i: int in offen:
					summe += RegelnBauen.reparaturkosten(Spiel.leitung(i))
				var g := Spiel.zahlbar(summe)
				var b := Thema.knopf("%s, %s" % [Texte.t("knopf.alle_reparieren" if offen.size() > 1 else "knopf.reparieren"), Texte.geld(summe)] if g.is_empty() else Texte.grund(g), func() -> void: Spiel.repariere(offen), true)
				b.disabled = not g.is_empty()
				(k[1] as Control).add_child(b)
			elif Spiel.s.get("hit") == null:
				_satz(k[1], Texte.t("tafel.reparatur"), 14, 500, Thema.LEISE)
			return k[0]
		"voll":
			var id: int = e.id
			var k := _karte(Thema.GELB, func() -> void: bed.zeige("linie", id))
			_satz(k[1], Texte.t("problem.voll", [Merkzettel.name_linie(Spiel.leitung(id))]), 14, 600, Thema.TINTE)
			return k[0]
	var p: Dictionary = e.p
	var hin := func() -> void:
		if p.has("leitung"):
			bed.zeige("linie", int(p.leitung))
		else:
			bed.zeige("ort", p.get("trafo", p.ort))
	var k := _karte(Thema.ROT, hin)
	_satz(k[1], Texte.t("problem.fehlt", [Spiel.ort(p.ort).n, Texte.mw(p.fehlt)]), 15, 700, Thema.TINTE)
	var warum := ""
	match str(p.grund):
		"leitung_voll", "umgestuerzt":
			warum = Texte.t("problem." + p.grund, [Merkzettel.name_linie(Spiel.leitung(int(p.leitung)))])
		"trafo_voll":
			warum = Texte.t("problem.trafo_voll", [Spiel.ort(p.trafo).n])
		_:
			warum = Texte.t("problem.erzeugung")
	_satz(k[1], "%s. %s" % [_gross(Texte.t("problem.ab", [int(p.ab)])), warum], 14, 500, Thema.LEISE)
	return k[0]


static func _gross(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# ---------- Meldungen ----------
func melde(t: String, farbe: Color = Thema.GRUEN, hin: Callable = Callable()) -> void:
	for c in _meldungen.get_children():
		if c.get_meta("text", "") == t:
			c.queue_free()
	var k := _karte(farbe, hin)
	var p: PanelContainer = k[0]
	p.set_meta("text", t)
	_satz(k[1], t, 14, 600, Thema.TINTE)
	_meldungen.add_child(p)
	while _meldungen.get_child_count() > 5:
		var alt := _meldungen.get_child(0)
		_meldungen.remove_child(alt)
		alt.queue_free()
	p.modulate.a = 0.0
	var w := p.create_tween()
	w.tween_property(p, "modulate:a", 1.0, 0.15)
	w.tween_interval(DAUER)
	w.tween_property(p, "modulate:a", 0.0, 0.5)
	w.tween_callback(p.queue_free)


# ---------- Anfragen und Wartende ----------
func _zeige_symbole() -> void:
	var liste: Array = []
	for q: Dictionary in Spiel.s.ask:
		liste.append({art = "anfrage", id = q.id, k = q.k, n = q.n, rest = int(q.until) - int(Spiel.s.m)})
	var warten: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if not Spiel.wartet(w):
			continue
		if Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "bau"):
			continue
		warten.append({art = "ort", id = id, k = w.k, n = w.n, rest = int(w.due) - int(Spiel.s.m) if w.get("due", 0) else 99})
	warten.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rest < b.rest)
	liste.append_array(warten.slice(0, 8))
	var muster := str(liste) + str(Modellbilder.anzahl())
	if muster == _muster_s:
		return
	_muster_s = muster
	Thema.leere(_symbole)
	ueber.emit({})
	for e: Dictionary in liste:
		_symbole.add_child(_symbol(e))


func _symbol(e: Dictionary) -> Control:
	var frage: bool = e.art == "anfrage"
	var b := Thema.knopf("", func() -> void:
		if frage:
			anfrage_auf.emit(e.id)
		else:
			bed.zeige("ort", e.id))
	b.custom_minimum_size = Vector2(62, 58)
	var eilig: bool = e.rest <= (1 if frage else 3)
	var rand := Thema.GELB if frage else Color("#22303c33")
	if eilig:
		rand = Thema.ROT
	for z: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, Thema.kasten((Color("#ffeec2") if frage else Thema.KARTE) if z == "normal" else Color.WHITE, 5, Vector2(2, 2), rand, 2 if frage or eilig else 1))
	var t := TextureRect.new()
	t.texture = Modellbilder.bild(e.k)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.offset_bottom = -17
	t.offset_top = 3
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	var l := Thema.text(Texte.monate(e.rest) if e.rest < 99 else Texte.t("plan.wartet"), 11, 600, Thema.ROT if eilig else Thema.LEISE)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -18
	l.offset_bottom = -3
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.tooltip_text = Texte.t("meldung.fragt", [e.n])
	b.mouse_entered.connect(func() -> void: ueber.emit({art = "ort", id = e.id} if not frage else {art = "anfrage", id = e.id, platz = 0}))
	b.mouse_exited.connect(func() -> void: ueber.emit({}))
	return b
