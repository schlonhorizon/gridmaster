class_name Plantafel
extends PanelContainer
## Neben der Karte im Planungsmodus: was geplant ist, was es kostet, wie lange es dauert und was es bringt.

const BREIT := 380.0
const INNEN := 336.0
## So viele Zeilen passen, danach wird geschoben.
const ZEILEN := 7

var bed: Bedienung
var _v := Stil.stapel(6)


func _ready() -> void:
	theme_type_variation = "Ortsfenster"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = BREIT
	add_child(_v)
	visible = false
	Spiel.planung.neu.connect(_baue)


func _baue() -> void:
	var p := Spiel.planung
	visible = p.an
	Stil.leere(_v)
	if not visible:
		return
	var h := Stil.reihe(12)
	var t := Stil.text(Texte.t("planen.titel"), "Name")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(Symbolknopf.neu("kreuz", Texte.t("planen.aus"), func() -> void: p.an = false, Vector2(36, 32), 20.0))
	_v.add_child(h)
	if p.leer():
		_v.add_child(Stil.text(Texte.t("planen.leer"), "Leise", Color.TRANSPARENT, INNEN))
		return
	var liste := Stil.stapel(0)
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e: Dictionary in p.plan().bau:
		if e.has("k"):
			liste.add_child(_zeile("ausbau", Texte.t("art." + e.k), p.streiche.bind(e), func() -> void: bed.kamera.fliege(Vector2(e.x, e.z))))
		else:
			var wie := Leitungsart.von(e)
			var name_ := Merkzettel.name_linie(e)
			liste.add_child(_zeile("mast", name_, p.streiche.bind(e), func() -> void: _hin(e), "" if wie == Leitungsart.EINFACH else Texte.t("leitungsart.%d_kurz" % wie)))
	for i: Variant in p.plan().abriss:
		var l := Spiel.leitung(int(i))
		if not l.is_empty():
			liste.add_child(_zeile("abriss", Merkzettel.name_linie(l), p.merke_abriss.bind(int(i)), func() -> void: _hin(l)))
	if liste.get_child_count() > ZEILEN:
		var r := ScrollContainer.new()
		r.custom_minimum_size = Vector2(INNEN, ZEILEN * 34.0)
		r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		r.add_child(liste)
		_v.add_child(r)
	else:
		_v.add_child(liste)
	_v.add_child(Stil.strich())
	var x := p.vorschau
	var grund := ""
	if x.is_empty():
		_v.add_child(Stil.text(Texte.t("planen.rechnet"), "Leise"))
	else:
		_v.add_child(Zeile.neu(Texte.t("planen.kosten"), Texte.geld(x.kosten)))
		if int(x.monate) > 0:
			_v.add_child(Zeile.neu(Texte.t("planen.dauer"), Texte.monate(int(x.monate))))
		var vor := float(x.reserve[0])
		var nach := float(x.reserve[1])
		_v.add_child(Zeile.wechsel(Texte.t("planen.reserve"), "" if absf(nach - vor) < 0.05 else Texte.mw(vor), Texte.mw(nach), Werte.ROT if nach < -0.05 else Werte.GUT if nach > vor + 0.05 else Werte.TEXT))
		grund = str(x.grund)
	var b := Stil.knopf(Texte.t("planen.bauen", [Texte.geld(x.kosten)]) if not x.is_empty() and float(x.kosten) > 0.0 else Texte.t("leiste.bauen" if not (p.plan().bau as Array).is_empty() else "knopf.abreissen"), _los, "KnopfHaupt")
	b.disabled = x.is_empty() or not grund.is_empty()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var unten := Stil.reihe(8)
	unten.add_child(b)
	unten.add_child(Stil.knopf(Texte.t("planen.verwerfen"), p.verwirf))
	_v.add_child(unten)
	if grund:
		_v.add_child(Stil.text(Texte.grund(grund), "Klein", Werte.ROT, INNEN))


func _zeile(symbol: String, name_: String, weg: Callable, hin: Callable, dazu: String = "") -> Control:
	var h := Stil.reihe(4)
	var k := Klickzeile.neu(name_, dazu, hin, Werte.TEXT, symbol)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(k)
	h.add_child(Symbolknopf.neu("kreuz", Texte.t("planen.streichen"), weg, Vector2(30, 32), 14.0))
	return h


func _hin(l: Dictionary) -> void:
	var a := Spiel.ort(l.a)
	var b := Spiel.ort(l.b)
	bed.kamera.fliege(Vector2(float(a.x) + float(b.x), float(a.z) + float(b.z)) * 0.5)


func _los() -> void:
	bed.brich_ab()
	var g := Spiel.planung.starte()
	bed.meldung.emit(Texte.grund(g) if g else Texte.t("planen.gestartet"), Werte.ROT if g else Werte.GUT)


## rechts: was dort schon belegt ist, zum Beispiel die Leiste des Netzplans
func stelle(rechts: float) -> void:
	size = Vector2(BREIT, get_combined_minimum_size().y)
	position = Vector2(get_viewport_rect().size.x - rechts - BREIT - Ortsfenster.RAND, Kopfleiste.HOCH + 14.0).round()
