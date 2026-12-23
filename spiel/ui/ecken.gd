class_name Ecken
extends Control
## Oben links Geld, Stromreserve und freie Bautrupps, oben rechts Datum, Uhr, Wetter und Tempo.
## Nur Symbol und Zahl, Erklaerung beim Ueberfahren.

signal geld_auf
signal strom_auf
signal bau_auf

const HOCH := 52.0

var _links := Stil.panel("EckeLinks")
var _rechts := Stil.panel("EckeRechts")
var _geld: Eckwert
var _strom: Eckwert
var _trupps: Eckwert
var _datum := Stil.text("", "Zahl")
var _uhr := Stil.text("", "Leise")
var _wetter: Eckwert
var _tempo: Array[Tempotaste] = []
var _geld_zeig := 0.0
var _strom_zeig := 0.0
var _takt := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_links)
	add_child(_rechts)
	var l := Stil.reihe(38)
	_links.add_child(l)
	_geld = Eckwert.neu("geld", _tipp_geld, func() -> void: geld_auf.emit())
	_strom = Eckwert.neu("strom", _tipp_strom, func() -> void: strom_auf.emit())
	_trupps = Eckwert.neu("bautrupp", _tipp_trupps, func() -> void: bau_auf.emit())
	for w: Eckwert in [_geld, _strom, _trupps]:
		l.add_child(w)
	var r := Stil.reihe(20)
	_rechts.add_child(r)
	_wetter = Eckwert.neu("sonne", _tipp_wetter, Callable())
	_uhr.custom_minimum_size.x = 42
	for c: Control in [_datum, _uhr]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(c)
	r.add_child(_wetter)
	var t := Stil.reihe(0)
	for i in 4:
		var k := Tempotaste.neu(i)
		_tempo.append(k)
		t.add_child(k)
	r.add_child(t)
	_geld_zeig = Spiel.s.cash
	_strom_zeig = Spiel.reserve()
	Spiel.stand_neu.connect(func() -> void: _takt = 0.0)
	Spiel.rechnung_neu.connect(func() -> void: _takt = 0.0)


func flaechen() -> Array[Rect2]:
	return [_links.get_global_rect(), _rechts.get_global_rect()]


## Mitte der Pausetaste, fuer die Einfuehrung.
func tempo_stelle() -> Rect2:
	return _tempo[1].get_global_rect()


func _process(dt: float) -> void:
	var m := int(Spiel.s.m)
	@warning_ignore("integer_division")
	_datum.text = Texte.t("zeit.datum", [Texte.monat(m), m / 12 + 1])
	_uhr.text = "%02d:%02d" % [int(Spiel.zeit) % 24, int(fmod(Spiel.zeit, 1.0) * 6.0) * 10]
	_geld_zeig = _hin(_geld_zeig, Spiel.s.cash, dt, 1.0)
	_geld.setze(Texte.geld(_geld_zeig), Werte.ROT if float(Spiel.s.cash) < 0.0 else Werte.TEXT, Texte.geld_vz(Spiel.ergebnis).trim_suffix(" €"), Werte.GUT if Spiel.ergebnis >= 0.0 else Werte.ROT)
	_takt -= dt
	if _takt <= 0.0:
		_takt = 0.5
		_wetter.symbol = _wettersymbol()
		var alle: int = Spiel.R.bautrupps(Spiel.s)
		var frei := maxi(0, alle - (Spiel.s.proj as Array).size())
		_trupps.setze(Texte.t("ecke.von", [frei, alle]))
	var r := Spiel.reserve()
	_strom_zeig = _hin(_strom_zeig, r, dt, 0.02)
	_strom.setze(Texte.mw_vz(_strom_zeig), Werte.ROT if r < -0.05 else Werte.TEXT)
	_links.size = Vector2(_links.get_combined_minimum_size().x, HOCH)
	_rechts.size = Vector2(_rechts.get_combined_minimum_size().x, HOCH)
	_links.position = Vector2.ZERO
	_rechts.position = Vector2(size.x - _rechts.size.x, 0)


static func _hin(a: float, b: float, dt: float, nah: float) -> float:
	return b if absf(a - b) < nah else lerpf(a, b, Stil.weich(dt, 0.14))


func _wettersymbol() -> String:
	var wx: Dictionary = Spiel.s.wx
	if Spiel.s.get("hit") != null:
		return "sturm"
	if Spiel.jahreszeit() == 3 and float(wx.get("cold", 1.0)) > 1.08:
		return "schnee"
	if Spiel.wind_jetzt() > 0.72:
		return "wind"
	return "sonne" if float(wx.sun) > 0.62 else "wolke"


# ---------- Erklaerung ----------
func _tipp_geld() -> Variant:
	return [[Texte.t("ecke.geld"), "Fett"], [Texte.t("ecke.geld_monat", [Texte.geld_vz(Spiel.ergebnis)]), "Klein"]]


func _tipp_strom() -> Variant:
	var b := Spiel.bilanz()
	if float(b.bedarf_max) <= 0.0:
		return [[Texte.t("ecke.reserve"), "Fett"], [Texte.t("ecke.kein_kunde"), "Klein"]]
	var z: Array = [[Texte.t("ecke.reserve"), "Fett"],
		[Texte.t("ecke.wann", [Texte.monat(b.monat), int(b.stunde)]), "Klein"],
		[Texte.t("ecke.gesichert", [Texte.mw(b.sicher)]), "Klein"],
		[Texte.t("ecke.gebraucht", [Texte.mw(b.bedarf_max)]), "Klein"]]
	if Spiel.netz_bilanz.get("netz_bremst", false):
		z.append([Texte.t("ecke.netz_bremst", [Texte.mw(Spiel.netz_bilanz.kommt_an)]), "Klein", Werte.WARN])
	return z


func _tipp_trupps() -> Variant:
	var z: Array = [[Texte.t("ecke.trupps"), "Fett"]]
	var mehr: int = (Spiel.s.proj as Array).size() - Spiel.R.bautrupps(Spiel.s)
	if mehr > 0:
		z.append([Texte.t("ecke.warten", [mehr]), "Klein"])
	return z


func _tipp_wetter() -> Variant:
	var z: Array = [[Texte.jahreszeit(int(Spiel.s.m)), "Fett"], [Texte.t("ecke.wind", [roundi(Spiel.wind_jetzt() * 100.0)]), "Klein"]]
	z.append([Texte.t("ecke.sonne", [roundi(float(Spiel.s.wx.sun) * 100.0)]), "Klein"])
	return z


## Symbol, grosse Zahl und daneben eine kleine.
class Eckwert:
	extends BaseButton
	var symbol := "":
		set(v):
			if v != symbol:
				symbol = v
				queue_redraw()
	var _t := ""
	var _ton := Werte.TEXT
	var _dazu := ""
	var _dazu_ton := Werte.TEXT

	static func neu(symbol_: String, tipp: Callable, tat: Callable) -> Eckwert:
		var e := Eckwert.new()
		e.symbol = symbol_
		e.focus_mode = Control.FOCUS_NONE
		e.custom_minimum_size = Vector2(24, 46)
		e.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if tat.is_valid():
			e.pressed.connect(tat)
			e.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Tipp.an(e, tipp)
		return e

	func setze(t: String, ton: Color = Werte.TEXT, dazu: String = "", dazu_ton: Color = Werte.TEXT) -> void:
		if t == _t and ton == _ton and dazu == _dazu and dazu_ton == _dazu_ton:
			return
		_t = t
		_ton = ton
		_dazu = dazu
		_dazu_ton = dazu_ton
		var f := Stil.schrift(Werte.FETT)
		var b := 33.0 + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.GROSS).x
		if dazu:
			b += 9.0 + f.get_string_size(dazu, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
		custom_minimum_size.x = ceilf(b)
		queue_redraw()

	func _draw() -> void:
		Symbole.zeichne(self, symbol, Vector2(12, 23), 24, Werte.TEXT)
		if _t:
			var x := 33.0 + Stil.schreibe(self, _t, Vector2(33, 29), Werte.GROSS, Werte.FETT, _ton)
			if _dazu:
				Stil.schreibe(self, _dazu, Vector2(x + 9.0, 29), Werte.NORMAL, Werte.FETT, _dazu_ton)


class Tempotaste:
	extends BaseButton
	var _i := 0
	var _hell := 0.0
	var _an := false

	static func neu(i: int) -> Tempotaste:
		var t := Tempotaste.new()
		t._i = i
		t.custom_minimum_size = Vector2(40, 34)
		t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		t.focus_mode = Control.FOCUS_NONE
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t.pressed.connect(func() -> void: Spiel.tempo = i)
		Tipp.an(t, [[Texte.t("ecke.tempo_%d" % i), "Fett"], [Texte.t("ecke.leertaste") if i == 0 else Texte.t("ecke.taste", [i]), "Klein"]])
		return t

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		var an := Spiel.tempo == _i
		if h != _hell or an != _an:
			_hell = h
			_an = an
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(0, 6, 40, 34)
		if _an or _hell > 0.0:
			draw_style_box(Stil.flaeche(Werte.STROM if _an else Color(Werte.INNEN, _hell)), r)
		var f := Stil.faktor(self)
		draw_texture_rect(Symbole.tempo(_i, roundi(18.0 * f)), Rect2(r.get_center() - Vector2(9, 6.5), Vector2(18, 13)), false, Werte.AUF_STROM if _an else Werte.TEXT)
