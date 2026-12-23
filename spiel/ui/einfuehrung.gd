class_name Einfuehrung
extends PanelContainer
## Die ersten Schritte, einer nach dem anderen. Verschwindet, sobald alles einmal getan ist.

const PLAN_GESEHEN := 1

var _v := Thema.stapel(3)
var _schritt := "?"
var _takt := 0.0
## Von wo nach wo die Hilfslinie zeigt: [ort, ort] oder leer
var zeig: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := Thema.karte(Vector2(14, 11), 5)
	k.border_color = Thema.GELB
	k.border_width_left = 4
	add_theme_stylebox_override("panel", k)
	custom_minimum_size.x = Tafel.BREITE
	add_child(_v)


## [Schluessel, erledigt, schon an der Reihe]
func _schritte() -> Array:
	var s := Spiel.s
	var werke := 0
	var uw := 0
	for id: String in s.sites:
		var t := Spiel.art(Spiel.ort(id))
		if t.has("b") and t.t == "g":
			werke += 1
		if Spiel.ort(id).k == "uw":
			uw += 1
	var m := int(s.m)
	var felder: int = (s.own as Array).size()
	var hoch := (s.lines as Array).any(func(l: Dictionary) -> bool: return int(l.v) >= 1)
	return [
		["leitung", not (s.lines as Array).is_empty(), true],
		["zeit", m > 0 or Spiel.tempo > 0, true],
		["punkt", not (s.sk as Dictionary).is_empty(), int(s.pt) > 0],
		["muehl", not Spiel.leitungen_von("muehl").is_empty(), m >= 1 and s.sites.has("muehl")],
		["strom", werke > 0, m >= 1],
		["feld", felder > 1, m >= 2],
		["uw", uw > 1 or hoch, felder > 1],
		["hoch", hoch, felder > 1 and uw > 1],
		["plan", int(s.get("tut", 0)) & PLAN_GESEHEN != 0, felder > 1],
	]


func merke_plan() -> void:
	if int(Spiel.s.get("tut", 0)) & PLAN_GESEHEN == 0:
		Spiel.s.tut = int(Spiel.s.get("tut", 0)) | PLAN_GESEHEN


func _process(dt: float) -> void:
	_takt -= dt
	if _takt > 0.0:
		return
	_takt = 0.25
	var jetzt := ""
	for e: Array in _schritte():
		if not e[1] and e[2]:
			jetzt = e[0]
			break
	visible = not jetzt.is_empty()
	if jetzt == _schritt:
		return
	_schritt = jetzt
	Thema.leere(_v)
	zeig = {leitung = ["akw", "alt"], muehl = ["alt", "muehl"]}.get(jetzt, [])
	if jetzt.is_empty():
		return
	_v.add_child(Thema.text(Texte.t("lehre." + jetzt), 16, 700))
	var t := Thema.text(Texte.t("lehre." + jetzt + "_text"), 14, 500, Thema.LEISE, true)
	t.custom_minimum_size.x = Tafel.BREITE - 32.0
	_v.add_child(t)
	modulate = Color(1, 1, 1, 0)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
