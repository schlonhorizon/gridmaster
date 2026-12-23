class_name Kopf
extends PanelContainer
## Leiste oben: Uhr, Tempo, Bilanz, Geld, Bautrupps und die grossen Fenster.

signal netzplan
signal firma
signal klemmbrett
signal menue

const HOCH := 60.0

var bilanz := Bilanzanzeige.new()
var _datum: Label
var _uhr: Label
var _geld: Label
var _monat: Label
var _trupps: Label
var _trupps_unten: Label
var _firma: Button
var _plan: Button
var _geld_zeig := 0.0


func _ready() -> void:
	var k := Thema.kasten(Thema.KARTE, 0, Vector2(14, 0))
	k.border_color = Color("#22303c33")
	k.border_width_bottom = 1
	add_theme_stylebox_override("panel", k)
	custom_minimum_size.y = HOCH
	var r := Thema.reihe(14)
	add_child(r)

	var zeit := _paar(r, 128)
	_datum = zeit[0]
	_uhr = zeit[1]
	var t := Thema.reihe(2)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 4:
		t.add_child(Tempoknopf.new(i))
	r.add_child(t)
	_trenner(r)
	bilanz.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bilanz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(bilanz)
	_trenner(r)
	var g := _paar(r, 104)
	_geld = g[0]
	_monat = g[1]
	var b := _paar(r, 108)
	_trupps = b[0]
	_trupps_unten = b[1]
	_trenner(r)
	var k2 := Thema.reihe(6)
	k2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plan = Thema.knopf(Texte.t("knopf.netzplan"), func() -> void: netzplan.emit())
	_firma = Thema.knopf(Texte.t("knopf.firma"), func() -> void: firma.emit())
	k2.add_child(_plan)
	k2.add_child(_firma)
	k2.add_child(Thema.knopf(Texte.t("knopf.klemmbrett"), func() -> void: klemmbrett.emit()))
	k2.add_child(Thema.knopf(Texte.t("knopf.menue"), func() -> void: menue.emit()))
	r.add_child(k2)
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	_geld_zeig = Spiel.s.cash
	frische_auf()


func _paar(r: HBoxContainer, breit: float) -> Array[Label]:
	var v := Thema.stapel(-2)
	v.custom_minimum_size.x = breit
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := Thema.text("", 17, 700)
	var b := Thema.text("", 13, 500, Thema.LEISE)
	v.add_child(a)
	v.add_child(b)
	r.add_child(v)
	return [a, b]


func _trenner(r: HBoxContainer) -> void:
	var s := ColorRect.new()
	s.color = Thema.LINIE
	s.custom_minimum_size = Vector2(1, 34)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(s)


func frische_auf() -> void:
	_monat.text = Texte.t("kopf.monat", [Texte.geld_vz(Spiel.ergebnis)])
	_monat.add_theme_color_override("font_color", Thema.GRUEN if Spiel.ergebnis >= 0.0 else Thema.ROT)
	var alle: int = Spiel.R.bautrupps(Spiel.s)
	var auftraege: int = (Spiel.s.proj as Array).size()
	_trupps.text = Texte.t("kopf.von", [maxi(0, alle - auftraege), alle])
	_trupps_unten.text = Texte.t("kopf.warten", [auftraege - alle]) if auftraege > alle else Texte.t("kopf.trupp_1" if alle == 1 else "kopf.trupp_n")
	var p := int(Spiel.s.pt)
	_firma.text = Texte.t("knopf.firma_punkte", [p]) if p > 0 else Texte.t("knopf.firma")
	var f := Color("#ffd98a") if p > 0 else Thema.GRAU
	_firma.add_theme_stylebox_override("normal", Thema.kasten(f, 4, Vector2(12, 7)))


func setze_plan(an: bool) -> void:
	var b := Thema.kasten(Thema.TINTE if an else Thema.GRAU, 4, Vector2(12, 7))
	_plan.add_theme_stylebox_override("normal", b)
	_plan.add_theme_stylebox_override("hover", Thema.kasten(Color("#35485a") if an else Thema.GRAU_AN, 4, Vector2(12, 7)))
	for z: String in ["font_color", "font_hover_color"]:
		_plan.add_theme_color_override(z, Thema.KARTE if an else Thema.TINTE)


func _process(dt: float) -> void:
	var m := int(Spiel.s.m)
	@warning_ignore("integer_division")
	_datum.text = Texte.t("zeit.datum", [Texte.monat(m), m / 12 + 1])
	_uhr.text = "%02d:%02d" % [int(Spiel.zeit) % 24, int(fmod(Spiel.zeit, 1.0) * 6.0) * 10]
	var g: float = Spiel.s.cash
	_geld_zeig = g if absf(g - _geld_zeig) < 1.0 else lerpf(_geld_zeig, g, 1.0 - exp(-dt * 8.0))
	_geld.text = Texte.geld(_geld_zeig)
	_geld.add_theme_color_override("font_color", Thema.ROT if g < 0.0 else Thema.TINTE)
