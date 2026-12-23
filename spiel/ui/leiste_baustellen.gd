class_name LeisteBaustellen
extends Control
## Alles, was gerade gebaut wird: Bild im Fortschrittsring, Restzeit, Reihenfolge. Klick fliegt hin.

const ZEILE := 60.0
const HOECHSTENS := 6
const KOPF := 48.0

var bed: Bedienung
var _roll := ScrollContainer.new()
var _v := Stil.stapel(0)
var _muster := ""
var _leer := Stil.text("", "Leise")
var _trupps := Trupps.new()


func _ready() -> void:
	add_child(_trupps)
	_trupps.position = Vector2(24, 12)
	_roll.position = Vector2(12, 14 + KOPF)
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_roll)
	_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll.add_child(_v)
	_leer.text = Texte.t("baustellen.nichts")
	_leer.position = Vector2(24, 14 + KOPF)
	add_child(_leer)
	Spiel.stand_neu.connect(func() -> void:
		if visible:
			zeige())


func breit() -> float:
	return 320.0


func hoch() -> float:
	var n := (Spiel.s.proj as Array).size()
	return 54.0 + KOPF if n == 0 else 26.0 + KOPF + ZEILE * minf(n, HOECHSTENS + (0.5 if n > HOECHSTENS else 0.0))


func zeige() -> void:
	var p: Array = Spiel.s.proj
	_leer.visible = p.is_empty()
	_trupps.size = Vector2(breit() - 48.0, 40)
	_trupps.queue_redraw()
	_roll.size = Vector2(breit() - 24.0, hoch() - 24.0 - KOPF)
	var muster := str(p) + str(Modellbilder.anzahl())
	if muster == _muster:
		return
	_muster = muster
	Stil.leere(_v)
	for i in p.size():
		_v.add_child(Baustellenzeile.fuer(p[i], i, bed))


## Wie viele Bautrupps frei sind. Unter Vertrag baut die Firma, ohne Vertrag die eigenen Trupps.
class Trupps:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var alle: int = Spiel.R.bautrupps(Spiel.s)
		var frei := maxi(0, alle - (Spiel.s.proj as Array).filter(func(p: Dictionary) -> bool: return not int(p.get("truppfrei", 0))).size())
		var f := Spiel.baufirma()
		var name_ := Texte.t("ecke.trupps_kopf")
		var x := 0.0
		if not f.is_empty():
			name_ = f.firma
			Wappen.zeichne(self, Rect2(0, 0, 33, 38), f.get("wappen", ""))
			x = 46.0
			if f.id == "firma_1":
				alle += 1
				frei += 0 if RegelnBaufirmen._aktive_baustellen_firma(Spiel.s, "firma_1") > 0 else 1
		Stil.schreibe(self, name_, Vector2(x, 25), Werte.NORMAL, Werte.FETT)
		Stil.schreibe(self, Texte.t("ecke.plaetze_frei_viele") if f.get("id", "") == "rundum" else Texte.t("ecke.plaetze_frei", [frei, alle]), Vector2(size.x, 25), Werte.NORMAL, Werte.MITTEL, Werte.LEISE, 1.0)
		draw_rect(Rect2(0, 44, size.x, 1), Color(Werte.KONTUR, 0.4))
