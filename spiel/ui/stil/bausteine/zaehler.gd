class_name Zaehler
extends HBoxContainer
## Eine Anzahl mit Minus und Plus, links das Wort dazu.

signal geaendert(n: int)

var wort := Stil.text("", "Leise")
var mindestens := 0
var hoechstens := 1:
	set(v):
		hoechstens = v
		wert = wert
var wert := 0:
	set(v):
		wert = clampi(v, mindestens, maxi(mindestens, hoechstens))
		_zahl.text = str(text.call(wert)) if text.is_valid() else str(wert)
		_minus.gesperrt = wert <= mindestens
		_plus.gesperrt = wert >= hoechstens
## Schreibt statt der blossen Zahl etwas anderes hin
var text := Callable()
var _zahl := Stil.text("0", "Fett")
var _minus: Symbolknopf
var _plus: Symbolknopf


static func neu(wort_: String, von: int, bis: int, wert_: int, tat: Callable, text_: Callable = Callable(), breit: float = 34.0) -> Zaehler:
	var z := Zaehler.new()
	z.text = text_
	z.wort.text = wort_
	z.wort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z.add_child(z.wort)
	z._minus = Symbolknopf.neu("minus", "", z._schritt.bind(-1), Vector2(38, 34), 18.0)
	z._plus = Symbolknopf.neu("plus", "", z._schritt.bind(1), Vector2(38, 34), 18.0)
	z._zahl.custom_minimum_size.x = breit
	z._zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for c: Control in [z._minus, z._zahl, z._plus]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		z.add_child(c)
	z.mindestens = von
	z.hoechstens = bis
	z.wert = wert_
	z.geaendert.connect(tat)
	return z


## Mit gedrueckter Umschalttaste in Fuenferschritten
func _schritt(n: int) -> void:
	var alt := wert
	wert += n * (5 if Input.is_key_pressed(KEY_SHIFT) else 1)
	if wert != alt:
		geaendert.emit(wert)
