class_name Netzleiste
extends PanelContainer
## Rechts im Netzplan: was die Farben zeigen und was zu sehen ist.
## Ein Klick blendet etwas aus, ein Doppelklick zeigt nur dieses, noch ein Doppelklick wieder alles.

const BREIT := 384.0
const INNEN := 352.0
const ARTEN := ["auslastung", "winter", "ausfall", "fluss", "bilanz", "risiko", "spannung"]

var netzplan: Netzplan
var zu := false
var _v := Stil.stapel(6)
var _knoepfe: Dictionary = {}
var _satz: Label
var _skala := Control.new()
var _posten: Array = []
var _alle: Button
var _wer := ""
## Was vor dem ersten Klick eines Doppelklicks ausgeblendet war
var _vorher: Dictionary = {}


func _ready() -> void:
	theme_type_variation = "Ortsfenster"
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_v)
	_skala.custom_minimum_size = Vector2(INNEN, 36)
	_skala.draw.connect(_male_skala)
	Spiel.stand_neu.connect(func() -> void:
		if str(_zaehle()) != _wer:
			_baue())
	netzplan.ansicht_neu.connect(_frische_auf)
	_baue()


## Name -> Anzahl, nur was es im eigenen Netz gibt
func _zaehle() -> Dictionary:
	var n := {}
	for l: Dictionary in Spiel.s.lines:
		var k := Netzplan.sorte_linie(l)
		n[k] = int(n.get(k, 0)) + 1
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.meins(w):
			var k := Netzplan.sorte(w)
			n[k] = int(n.get(k, 0)) + 1
	return n


func _baue() -> void:
	var n := _zaehle()
	_wer = str(n)
	if _skala.get_parent():
		_skala.get_parent().remove_child(_skala)
	Stil.leere(_v)
	_knoepfe.clear()
	_posten.clear()
	var h := Stil.reihe(8)
	var t := Stil.text(Texte.t("netz.ansicht") if not zu else Texte.t("netz." + netzplan.ansicht), "Klein" if not zu else "Fett")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	h.add_child(Symbolknopf.neu("zurueck" if zu else "vor", Texte.t("liste.ausklappen" if zu else "liste.einklappen"), func() -> void:
		zu = not zu
		_baue(), Vector2(34, 28), 18.0))
	_v.add_child(h)
	if zu:
		_v.add_child(_skala)
		_frische_auf()
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for a: String in ARTEN:
		var b := Stil.knopf(Texte.t("netz." + a), netzplan.zeige.bind(a))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2((INNEN - 6.0) * 0.5, 36)
		g.add_child(b)
		_knoepfe[a] = b
	_v.add_child(g)
	var k := Stil.reihe(0)
	for e: Array in LeisteKarten.ARTEN.slice(0, -1):
		var b := Symbolknopf.neu(e[1], Texte.t("karten." + e[0]), netzplan.zeige.bind(e[0]), Vector2(INNEN / LeisteKarten.ARTEN.slice(0, -1).size(), 40), 24.0)
		k.add_child(b)
		_knoepfe[e[0]] = b
	_v.add_child(k)
	_satz = Stil.text("", "", Color.TRANSPARENT, INNEN)
	_satz.custom_minimum_size.y = 44
	_v.add_child(_satz)
	_v.add_child(_skala)
	_gruppe("netz.leitungen", ["v0", "v1", "v2", "kabel"], n)
	_gruppe("netz.orte", ["stadt", "industrie", "uw", "netz", "roh"], n)
	_gruppe("netz.kraftwerke", Werte.QUELLE.keys(), n)
	_alle = Stil.knopf(Texte.t("netz.alles"), func() -> void: _setze({}))
	_v.add_child(_alle)
	_frische_auf()


func _gruppe(titel: String, liste: Array, n: Dictionary) -> void:
	liste = liste.filter(func(k: String) -> bool: return n.has(k))
	if liste.is_empty():
		return
	var t := Stil.text(Texte.t(titel), "Klein")
	t.custom_minimum_size.y = 30
	t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_v.add_child(t)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 0)
	for k: String in liste:
		var p := Posten.new()
		p.sorte = k
		p.zahl = n[k]
		p.leiste = self
		p.custom_minimum_size = Vector2((INNEN - 8.0) * 0.5, 30)
		g.add_child(p)
		_posten.append(p)
	_v.add_child(g)


func _druecke(k: String, doppelt: bool) -> void:
	var aus := netzplan.aus.duplicate()
	if not doppelt:
		_vorher = aus.duplicate()
		if aus.has(k):
			aus.erase(k)
		else:
			aus[k] = true
		_setze(aus)
		return
	var nur := {}
	for p: Posten in _posten:
		if p.sorte != k:
			nur[p.sorte] = true
	var schon := not _vorher.has(k) and _posten.all(func(p: Posten) -> bool: return p.sorte == k or _vorher.has(p.sorte))
	_setze({} if schon else nur)


func _setze(aus: Dictionary) -> void:
	netzplan.aus = aus
	netzplan.bed.plan_aus = aus
	_frische_auf()


func _frische_auf() -> void:
	for a: String in _knoepfe:
		if _knoepfe[a] is Symbolknopf:
			(_knoepfe[a] as Symbolknopf).gewaehlt = a == netzplan.ansicht
		else:
			(_knoepfe[a] as Button).theme_type_variation = "KnopfHaupt" if a == netzplan.ansicht else ""
	if not zu:
		_satz.text = Texte.t("netz.%s_satz" % netzplan.ansicht)
		_alle.disabled = netzplan.aus.is_empty()
	for p: Posten in _posten:
		p.queue_redraw()
	_skala.queue_redraw()


func _male_skala() -> void:
	var a := netzplan.ansicht
	var karte := Netzplan.ist_karte(a)
	var teile := 3 if a == "spannung" else 88
	var b := _skala.size.x / teile
	for i in teile:
		var ton := Netzplan.skala(a, (i + 0.5) / teile)
		_skala.draw_rect(Rect2(i * b, 0, b + (0.5 if teile > 3 else -3.0), 12), Color(ton, 1.0))
	var links := Texte.t("netz.%s_ab" % a) if not karte else Texte.t("karten.wenig" if a in ["wind", "sonne"] else "karten.nichts")
	var rechts := Texte.t("netz.%s_bis" % a) if not karte else Texte.t("karten.viel" if a in ["wind", "sonne"] else "karten.reich")
	Stil.schreibe(_skala, links, Vector2(0, 30), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
	Stil.schreibe(_skala, rechts, Vector2(_skala.size.x, 30), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
	if a == "spannung":
		Stil.schreibe(_skala, Texte.t("spannung.1"), Vector2(_skala.size.x * 0.5, 30), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 0.5)


## Die Knoepfe zum Umschalten
func ansichten() -> Rect2:
	var r := Rect2()
	for a: String in ARTEN:
		if _knoepfe.has(a):
			var k := (_knoepfe[a] as Control).get_global_rect()
			r = k if not r.has_area() else r.merge(k)
	return r if r.has_area() else get_global_rect()


func stelle() -> void:
	size = Vector2(BREIT, 0.0)
	size = Vector2(BREIT, get_combined_minimum_size().y)
	position = Vector2(get_viewport_rect().size.x - BREIT - Ortsfenster.RAND, Kopfleiste.HOCH + 14.0).round()


## Eine Sorte Leitung oder Ort mit Muster, Name und Anzahl
class Posten:
	extends Control
	var sorte := ""
	var zahl := 0
	var leiste: Netzleiste
	var _hell := 0.0

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(self, func() -> Variant: return Texte.t("netz.tipp"))

	func _gui_input(e: InputEvent) -> void:
		var m := e as InputEventMouseButton
		if m and m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			Ton.spiele("umschalten")
			leiste._druecke(sorte, m.double_click)

	func _process(dt: float) -> void:
		var z := 1.0 if get_global_rect().has_point(get_global_mouse_position()) and is_visible_in_tree() else 0.0
		if not is_equal_approx(_hell, z):
			_hell = move_toward(_hell, z, dt / Werte.KURZ)
			queue_redraw()

	func _draw() -> void:
		var weg := leiste.netzplan.aus.has(sorte)
		if _hell > 0.0:
			draw_style_box(Stil.flaeche(Color(Werte.KONTUR, 0.35 * _hell), 6.0), Rect2(Vector2.ZERO, size))
		var deckt := 0.35 if weg else 1.0
		var feld := Rect2(2, 5, 30, 20)
		draw_style_box(Stil.flaeche(Color(Werte.PLAN_FELD, deckt), 5.0, Vector2.ZERO), feld)
		if not weg:
			Netzplan.muster(self, sorte, feld.get_center())
		var x := 39.0
		var n := Texte.t("quelle." + sorte) if Werte.QUELLE.has(sorte) else Texte.t("netz.sorte_" + sorte)
		n = Stil.kuerze(n, size.x - x - 24.0, Werte.NORMAL)
		var lang := Stil.schreibe(self, n, Vector2(x, 20), Werte.NORMAL, Werte.MITTEL, Color(Werte.TEXT, deckt))
		if weg:
			draw_line(Vector2(x, 15), Vector2(x + lang, 15), Color(Werte.TEXT, 0.5), 1.5)
		Stil.schreibe(self, str(zahl), Vector2(size.x - 4.0, 20), Werte.NORMAL, Werte.MITTEL, Color(Werte.LEISE, deckt), 1.0)
