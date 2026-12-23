class_name LeisteBaustellen
extends Control
## Alles, was gerade gebaut wird: Bild im Fortschrittsring, Restzeit, Reihenfolge. Klick fliegt hin.

const ZEILE := 60.0
const HOECHSTENS := 6

var bed: Bedienung
var _roll := ScrollContainer.new()
var _v := Stil.stapel(0)
var _muster := ""
var _leer := Stil.text("", "Leise")


func _ready() -> void:
	_roll.position = Vector2(12, 14)
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_roll)
	_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll.add_child(_v)
	_leer.text = Texte.t("baustellen.nichts")
	_leer.position = Vector2(24, 20)
	add_child(_leer)
	Spiel.stand_neu.connect(func() -> void:
		if visible:
			zeige())


func breit() -> float:
	return 320.0


func hoch() -> float:
	var n := (Spiel.s.proj as Array).size()
	return 60.0 if n == 0 else 26.0 + ZEILE * minf(n, HOECHSTENS + (0.5 if n > HOECHSTENS else 0.0))


func zeige() -> void:
	var p: Array = Spiel.s.proj
	_leer.visible = p.is_empty()
	_roll.size = Vector2(breit() - 24.0, hoch() - 24.0)
	var muster := str(p) + str(Modellbilder.anzahl())
	if muster == _muster:
		return
	_muster = muster
	Stil.leere(_v)
	for i in p.size():
		_v.add_child(Baustellenzeile.fuer(p[i], i, bed))
