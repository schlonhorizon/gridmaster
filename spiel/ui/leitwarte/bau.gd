class_name SeiteBau
extends Seite
## Oben alle Auftraege auf einer Zeitachse: was laeuft, was wartet, wann es fertig ist. Darunter die Bauvertraege.

const NAME := 380.0
const HOCH := 60.0


func baue() -> void:
	var p: Array = Spiel.s.proj
	var n: int = Spiel.R.bautrupps(Spiel.s)
	var frei := maxi(0, n - p.size())
	kopf(Texte.t("lw.bau"), Texte.t("lw.trupps_frei_1" if frei == 1 else "lw.trupps_frei_n", [frei, n]) if frei > 0 else Texte.t("lw.trupps_voll", [n]))
	if p.is_empty():
		add_child(Stil.text(Texte.t("baustellen.nichts") + ".", "Leise"))
		add_child(Stil.knopf(Texte.t("lw.etwas_bauen"), func() -> void: lw.leiste.oeffne("bauen")))
		get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_firmen()
		add_child(Stil.luft())
		return
	var plan := _plan(p, n)
	var laenge := 6
	for e: Array in plan:
		laenge = maxi(laenge, int(e[1]) + 1)
	var achse := Achse.new()
	achse.laenge = laenge
	add_child(achse)
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(r)
	var v := Stil.stapel(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	for i in p.size():
		var h := Stil.reihe(0)
		var z := Baustellenzeile.fuer(p[i], i, bed)
		z.custom_minimum_size.x = NAME
		z.pressed.connect(func() -> void: lw.leiste.oeffne(""))
		h.add_child(z)
		var b := Dauer.new()
		b.von = plan[i][0]
		b.bis = plan[i][1]
		b.laenge = laenge
		b.i = i
		b.laeuft = i < n
		b.fertig = Texte.monat(int(Spiel.s.m) + int(plan[i][1]))
		h.add_child(b)
		v.add_child(h)
	_firmen()


## Die Baufirmen nebeneinander, wie Visitenkarten: Wappen, Gebiet, Ruf, Staerken und Schwaechen
func _firmen() -> void:
	if not Spiel.r2():
		return
	add_child(Stil.strich())
	block(self, Texte.t("lw.baufirmen"))
	var h := Stil.reihe(24)
	add_child(h)
	var alle: Array = Spiel.R.baufirmen(Spiel.s)
	for i in alle.size():
		if i > 0:
			var l := VSeparator.new()
			l.add_theme_stylebox_override("separator", Stil.senkrecht())
			l.add_theme_constant_override("separation", 1)
			h.add_child(l)
		var v := Stil.stapel(5)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = 0.8 if alle[i].id == "eigen" else 1.0
		v.custom_minimum_size.x = 210
		h.add_child(v)
		_firma(v, alle[i])


func _firma(v: VBoxContainer, a: Dictionary) -> void:
	var eigen: bool = a.id == "eigen"
	var h := Stil.reihe(12)
	h.custom_minimum_size.y = 56
	h.add_child(Symbolbild.neu("bautrupp", 38) if eigen else Wappen.neu(a.wappen, 50))
	var n := Stil.stapel(0)
	n.alignment = BoxContainer.ALIGNMENT_CENTER
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	## Zweizeilig, damit lange Namen nicht abgeschnitten werden.
	n.add_child(Stil.text(a.firma, "Fett", Color.TRANSPARENT, 150))
	h.add_child(n)
	v.add_child(h)
	if not eigen:
		zeile(v, "lw.firma_gebiet", str(a.spezialgebiet))
		zeile(v, "lw.firma_ruf", Texte.t("lw.von_100", [roundi(float(a.ruf))]), Werte.GUT if float(a.ruf) >= 75.0 else Werte.WARN if float(a.ruf) < 60.0 else Werte.TEXT)
	var p := roundi((float(a.preisfaktor) - 1.0) * 100.0)
	zeile(v, "lw.bau_preis", Texte.t("lw.bau_normal") if p == 0 else ("+" if p > 0 else "−") + Texte.t("brett.prozent", [absi(p)]), Werte.WARN if p > 0 else Werte.GUT if p < 0 else Werte.TEXT)
	if not eigen:
		zeile(v, "lw.bau_dauer", Texte.t("lw.bau_ein") if a.id == "projekt" else Texte.monate(int(a.laufzeit)))
		if int(a.auftraege) > 0:
			zeile(v, "lw.firma_auftraege", str(int(a.auftraege)) if float(a.rabatt) <= 0.0 else Texte.t("lw.firma_rabatt", [int(a.auftraege), roundi(float(a.rabatt) * 100.0)]), Werte.GUT if float(a.rabatt) > 0.0 else Werte.TEXT)
	for x: String in a.staerken:
		v.add_child(_merkmal(x, true))
	for x: String in a.schwaechen:
		v.add_child(_merkmal(x, false))
	v.add_child(Stil.luft())
	if a.aktiv:
		var t := Stil.text(Texte.t("lw.bau_naechstes") if a.id == "projekt" else Texte.t("lw.bau_noch", [Texte.monate(int(a.rest_monate))]) if int(a.rest_monate) > 0 else Texte.t("lw.bau_laeuft"), "Fett", Werte.GUT)
		t.custom_minimum_size.y = 40
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(t)
	else:
		knopf(v, Texte.t("lw.bau_eigen_waehlen" if eigen else "lw.bau_waehlen"), "" if a.freigeschaltet else "grund.braucht_faehigkeit|baufirmen_sk", func() -> void: Spiel.bauvertrag(a.id))
	if not a.freigeschaltet:
		v.add_child(Stil.text(Texte.t("lw.erst_lernen", [Texte.koennen("baufirmen_sk")]), "Klein", Werte.WARN))


static func _merkmal(t: String, gut: bool) -> HBoxContainer:
	var h := Stil.reihe(8)
	var s := Symbolbild.neu("haken" if gut else "kreuz", 14, Werte.GUT if gut else Werte.WARN)
	s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(s)
	var l := Stil.text(t, "Klein", Color.TRANSPARENT, 180)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


## Wann jeder Auftrag anfaengt und aufhoert, in Monaten ab jetzt. Die ersten n kommen je Monat voran.
static func _plan(p: Array, n: int) -> Array:
	var rest: Array = p.map(func(x: Dictionary) -> int: return maxi(1, int(x.left)))
	var aus: Array = p.map(func(_x: Dictionary) -> Array: return [-1, 0])
	for m in 200:
		var dran := 0
		for i in rest.size():
			if rest[i] > 0 and dran < n:
				dran += 1
				if aus[i][0] < 0:
					aus[i][0] = m
				rest[i] -= 1
				aus[i][1] = m + 1
		if dran == 0:
			break
	return aus


class Achse:
	extends Control
	var laenge := 6

	func _init() -> void:
		custom_minimum_size.y = 26

	func _draw() -> void:
		var b := (size.x - NAME - 20.0) / laenge
		var jedes := maxi(1, ceili(70.0 / b))
		for i in range(0, laenge, jedes):
			Stil.schreibe(self, Texte.monat(int(Spiel.s.m) + i), Vector2(NAME + b * i + 6.0, 18), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		draw_line(Vector2(0, 25.5), Vector2(size.x, 25.5), Color(Werte.KONTUR, 0.6), 1.0)


class Dauer:
	extends Control
	var von := 0
	var bis := 1
	var laenge := 6
	var i := 0
	var laeuft := false
	var fertig := ""

	func _init() -> void:
		custom_minimum_size.y = HOCH
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_dt: float) -> void:
		if laeuft and is_visible_in_tree() and Spiel.tempo > 0:
			queue_redraw()

	func _draw() -> void:
		var b := (size.x - 20.0) / laenge
		for k in laenge + 1:
			draw_line(Vector2(b * k, 0), Vector2(b * k, size.y), Color(Werte.KONTUR, 0.22), 1.0)
		var r := Rect2(b * von + 2.0, size.y * 0.5 - 13.0, b * (bis - von) - 4.0, 26)
		draw_style_box(Stil.flaeche(Werte.KONTUR if laeuft else Werte.INNEN, Werte.RUND_KNOPF), r)
		var t := (Spiel.zeit - 7.0) / 24.0
		if laeuft and t > 0.02:
			draw_style_box(Stil.flaeche(Werte.STROM, Werte.RUND_KNOPF), Rect2(r.position, Vector2(clampf(b * t, 14.0, r.size.x), 26)))
		var tb := Stil.schrift(Werte.FETT).get_string_size(Texte.t("lw.fertig_im", [fertig]), HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x
		var x := r.end.x + 10.0
		if x + tb > size.x:
			x = r.position.x - tb - 10.0
		Stil.schreibe(self, Texte.t("lw.fertig_im", [fertig]), Vector2(x, size.y * 0.5 + 5.0), Werte.KLEIN, Werte.FETT)
