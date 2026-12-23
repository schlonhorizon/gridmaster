class_name Bilanzanzeige
extends Control
## Habe ich, brauche ich: ein Balken mit Marke, dazu die Vorschau auf danach.

const DAUER := 9.0

var _jetzt: Dictionary = {}
var _danach: Dictionary = {}
var _zeig := {sicher = 0.0, mittel = 0.0, bedarf_max = 0.0, skala = 5.0}


func _ready() -> void:
	custom_minimum_size = Vector2(500, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setze(jetzt: Dictionary, danach: Dictionary) -> void:
	_jetzt = jetzt
	_danach = danach


func _process(dt: float) -> void:
	if _jetzt.is_empty():
		return
	var k := 1.0 - exp(-dt * DAUER)
	var gross := 1.0
	for b: Dictionary in [_jetzt, _danach]:
		if not b.is_empty():
			gross = maxf(gross, maxf(b.sicher, maxf(b.mittel, b.bedarf_max)))
	for z: String in ["sicher", "mittel", "bedarf_max"]:
		_zeig[z] = lerpf(_zeig[z], _jetzt[z], k)
	_zeig.skala = lerpf(_zeig.skala, gross * 1.08, k)
	queue_redraw()


func _werte(a: String) -> String:
	var v: float = _jetzt[a]
	if _danach.is_empty() or absf(float(_danach[a]) - v) < 0.05:
		return Texte.mw(v)
	return "%s → %s" % [Texte.zahl(v, 0 if v >= 100.0 else 1), Texte.mw(_danach[a])]


func _draw() -> void:
	if _jetzt.is_empty():
		return
	var ziel := _jetzt if _danach.is_empty() else _danach
	var b := size.x
	if not _danach.is_empty():
		draw_style_box(Thema.kasten(Color("#ffeec2"), 4), Rect2(-8, -3, b + 16, size.y + 6))
	var leise := Thema.schrift(500)
	var fett := Thema.schrift(700)
	var reicht: bool = ziel.sicher >= ziel.bedarf_max - 0.05
	var knapp: bool = ziel.mittel >= ziel.bedarf_max - 0.05
	var ton := Thema.GRUEN if reicht else Color("#b36b00") if knapp else Thema.ROT

	var x := 0.0
	x = _wort(leise, Texte.t("kopf.habe"), x, 13, Thema.LEISE) + 7.0
	x = _wort(fett, _werte("sicher"), x, 16, Thema.TINTE) + 5.0
	x = _wort(leise, Texte.t("kopf.sicher"), x, 13, Thema.LEISE) + 12.0
	x = _wort(fett, _werte("mittel"), x, 14, Thema.LEISE) + 5.0
	_wort(leise, Texte.t("kopf.meist"), x, 13, Thema.LEISE)

	if float(ziel.bedarf_max) <= 0.0:
		var t := Texte.t("kopf.kein_kunde")
		_wort(leise, t, b - leise.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, 13, Thema.LEISE)
	else:
		var teile: Array = [[leise, Texte.t("kopf.brauche"), 13, Thema.LEISE, 7.0], [fett, _werte("bedarf_max"), 16, ton, 0.0]]
		var breit := 0.0
		for e: Array in teile:
			breit += (e[0] as Font).get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, e[2]).x + e[4]
		var y := b - breit
		for e: Array in teile:
			y = _wort(e[0], e[1], y, e[2], e[3]) + e[4]

	var r := Rect2(0, 24, b, 12)
	var s: float = b / _zeig.skala
	draw_rect(r, Color("#22303c14"))
	draw_rect(Rect2(0, 24, _zeig.mittel * s, 12), Color("#8fcfc6"))
	draw_rect(Rect2(0, 24, _zeig.sicher * s, 12), Thema.GRUEN)
	if not _danach.is_empty():
		var mehr_m: float = float(_danach.mittel) * s
		var mehr_s: float = float(_danach.sicher) * s
		draw_rect(Rect2(_zeig.mittel * s, 24, maxf(0.0, mehr_m - _zeig.mittel * s), 12), Color("#8fcfc6", 0.55))
		draw_rect(Rect2(_zeig.sicher * s, 24, maxf(0.0, mehr_s - _zeig.sicher * s), 12), Color("#1d7f5f", 0.6))
	## Was selbst mit Wind und Sonne fehlt, ist rot. Was nur ohne sie fehlt, schraffiert.
	var brauche: float = float(ziel.bedarf_max) if not _danach.is_empty() else float(_zeig.bedarf_max)
	if brauche > 0.0:
		var ab: float = minf(maxf(ziel.sicher, ziel.mittel), brauche)
		draw_rect(Rect2(ab * s, 24, (brauche - ab) * s, 12), Color("#e2452f", 0.75))
		if not _danach.is_empty() and absf(brauche - float(_jetzt.bedarf_max)) > 0.05:
			draw_rect(Rect2(_zeig.bedarf_max * s - 1.0, 21, 2, 18), Color("#22303c66"))
		var m := brauche * s
		draw_rect(Rect2(m - 1.5, 20, 3, 20), Thema.TINTE)
		var wann := Texte.t("kopf.spitze", [Texte.monat(ziel.monat), int(ziel.stunde)])
		if _danach.is_empty() and Spiel.netz_bilanz.get("netz_bremst", false):
			wann = Texte.t("kopf.netz_bremst", [Texte.mw(Spiel.netz_bilanz.kommt_an)])
			ton = Thema.ROT
		else:
			ton = Thema.LEISE
		var w := leise.get_string_size(wann, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(leise, Vector2(clampf(m - w * 0.5, 0, b - w), 48), wann, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ton)


func _wort(f: Font, t: String, x: float, gross: int, farbe: Color) -> float:
	draw_string(f, Vector2(x, 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, farbe)
	return x + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x
