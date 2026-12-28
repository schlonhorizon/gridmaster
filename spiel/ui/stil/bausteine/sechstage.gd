class_name Sechstage
extends Control
## Sommer und Winter bei drei Wetterlagen: reicht der Strom, mit Import, oder nicht? Klick waehlt den Tag.

signal gewaehlt(tag: String)

const LINKS := 74.0
const KOPF := 22.0
const FELD := 34.0
const LUFT := 5.0
const ZEICHEN := {"genug": "haken", "import": "import", "fehlt": "zuwenig", "vorrat": "flamme"}

var tage: Dictionary = {}:
	set(v):
		tage = v
		queue_redraw()
## Reserve in MW. Ist sie nur wegen unsicheren Brennstoffs negativ, waere „Genug“ am Winterabend ohne Wind falsch.
var reserve := 0.0:
	set(v):
		reserve = v
		queue_redraw()
var wahl := "":
	set(v):
		wahl = v
		queue_redraw()
var _ueber := ""


static func neu(breit: float, tage_: Dictionary, wahl_: String) -> Sechstage:
	var s := Sechstage.new()
	s.custom_minimum_size = Vector2(breit, KOPF + 2.0 * FELD + LUFT)
	s.tage = tage_
	s.wahl = wahl_
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.mouse_exited.connect(func() -> void: s._setze_ueber(""))
	return s


## Der Tag, an dem am meisten fehlt. Fehlt nirgends etwas, der Winter ohne Wind und Sonne.
static func schlimmster(t: Dictionary) -> String:
	var best := "wia"
	var hoch := 0.0
	for k: String in ["wia", "wib", "wic", "soa", "sob", "soc"]:
		if t.has(k):
			var x := Strombild.summe(t[k].fehlt)
			if x > hoch + 0.01:
				hoch = x
				best = k
	return best


static func ton(status: String) -> Color:
	return {"genug": Werte.GUT, "import": Werte.IMPORT, "vorrat": Werte.WARN}.get(status, Werte.ROT)


func _rect(tag: String) -> Rect2:
	var b := (size.x - LINKS - 2.0 * LUFT) / 3.0
	return Rect2(LINKS + "abc".find(tag[2]) * (b + LUFT), KOPF + (0.0 if tag.begins_with("so") else FELD + LUFT), b, FELD)


func _setze_ueber(t: String) -> void:
	if t != _ueber:
		_ueber = t
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if t else Control.CURSOR_ARROW
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var t := ""
	for k: String in Strombild.TAGE:
		if _rect(k).has_point((e as InputEventMouse).position):
			t = k
	_setze_ueber(t)
	if t and e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		wahl = t
		gewaehlt.emit(t)


func _draw() -> void:
	for i in 3:
		var r := _rect("so" + "abc"[i])
		Stil.schreibe(self, Stil.kuerze(Texte.t("tage.wetter_" + "abc"[i]), r.size.x + 4.0, Werte.KLEIN), Vector2(r.get_center().x, 14), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 0.5)
	for z: String in ["so", "wi"]:
		Stil.schreibe(self, Texte.t("tage." + z), Vector2(0, _rect(z + "a").get_center().y + 5.0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
	for k: String in Strombild.TAGE:
		var r := _rect(k)
		var status: String = tage.get(k, {}).get("status", "")
		var an := k == wahl
		draw_style_box(Stil.flaeche(Werte.INNEN.lightened(0.08) if k == _ueber or an else Werte.INNEN, 8.0, Vector2.ZERO, Werte.TEXT, 2 if an else 0), r)
		if status.is_empty():
			continue
		if k == "wia" and status != "fehlt" and reserve < -0.05 and Brennstoff.ungesichert() > 0.5:
			status = "vorrat"
		var t := Texte.t("tage." + status)
		var b := Stil.schrift(Werte.FETT).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
		var x := r.get_center().x - (b + 24.0) * 0.5
		Symbole.zeichne(self, ZEICHEN[status], Vector2(x + 8.0, r.get_center().y), 18, ton(status), 2.8)
		Stil.schreibe(self, t, Vector2(x + 24.0, r.get_center().y + 6.0), Werte.NORMAL, Werte.FETT, ton(status))
