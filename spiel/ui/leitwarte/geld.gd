class_name SeiteGeld
extends Seite
## Links, was reinkommt und rausgeht, im selben Massstab. Rechts der Verlauf und die Strompreise.


func baue() -> void:
	var n := Spiel.ergebnis
	kopf(Texte.t("lw.geld"), Texte.t("lw.geld_plus" if n >= 0.0 else "lw.geld_minus", [Texte.geld(absf(n))]), geldton(n))
	var sp := spalten(780.0)
	_bilanz(sp[0])
	block(sp[1], Texte.t("lw.geld_verlauf"))
	verlauf(self, sp[1])
	_preise(sp[1])


# ---------- Rein und raus ----------
func _posten() -> Array:
	var d := Spiel.d
	var p: Dictionary = RegelnR2.monatsverlauf_details(Spiel.s, d, 0.0, 0.0)
	var rein: Array = []
	var gruppen: Dictionary = {}
	for id: String in d.cust:
		var g: String = Spiel.art(Spiel.ort(id)).get("g", "Wohnen")
		gruppen[g] = float(gruppen.get(g, 0.0)) + float(Spiel.ertrag(Spiel.ort(id)).einnahmen)
	for g: String in gruppen:
		rein.append([Texte.t("gruppe." + g), gruppen[g], "kunden"])
	rein.append([Texte.t("brett.export"), float(d.expr), "netz"])
	var raus: Array = []
	for q: String in d.fuel:
		raus.append([Texte.t("lw.brennstoff_von", [Texte.t("quelle." + q)]), float(d.fuel[q]), "werke"])
	raus.append([Texte.t("lw.co2"), float(d.get("co2c", 0.0)), "werke"])
	raus.append([Texte.t("brett.import"), float(d.impc), "strom"])
	raus.append([Texte.t("brett.fremd"), float(d.ppa), "werke"])
	raus.append([Texte.t("brett.verluste"), float(d.lossc), "netz"])
	raus.append([Texte.t("brett.ausfall"), float(d.comp), "netz"])
	var raten := 0.0
	for x: Dictionary in Spiel.s.loans:
		raten += float(RegelnFinanz.monatsrate_details(x).gesamt)
	var werke := 0.0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "g":
			werke += float(Spiel.ertrag(w).get("unterhalt", 0.0))
	raus.append([Texte.t("lw.unterhalt_werke"), werke, "werke"])
	raus.append([Texte.t("brett.verwaltung"), float(p.ausgaben.unterhalt) - raten - werke, ""])
	raus.append([Texte.t("brett.raten"), raten, "finanzen"])
	var aus: Array = []
	for l: Array in [rein, raus]:
		l = l.filter(func(e: Array) -> bool: return e[1] > 0.5)
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		aus.append(l)
	return aus


func _bilanz(v: VBoxContainer) -> void:
	var p := _posten()
	var hoch := 1.0
	for l: Array in p:
		for e: Array in l:
			hoch = maxf(hoch, e[1])
	for i in 2:
		var s := 0.0
		for e: Array in p[i]:
			s += e[1]
		var ton: Color = Werte.GUT if i == 0 else Werte.ROT
		block(v, Texte.t("lw.rein" if i == 0 else "lw.raus")).add_child(Stil.text(Texte.geld_vz(s if i == 0 else -s), "Fett", ton))
		for e: Array in p[i]:
			var b := Balken.new()
			b.name_ = e[0]
			b.text = Texte.geld(e[1])
			b.anteil = float(e[1]) / hoch
			b.ton = ton
			if e[2]:
				b.pressed.connect(func() -> void: lw.gehe(e[2]))
				b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			v.add_child(b)
		v.add_child(Stil.strich())
	var h := Stil.reihe()
	h.add_child(Stil.text(Texte.t("lw.bleibt"), "Zahl"))
	h.add_child(Stil.luft())
	h.add_child(Stil.text(Texte.geld_vz(Spiel.ergebnis), "Zahl", geldton(Spiel.ergebnis)))
	v.add_child(h)


# ---------- Verlauf ----------
## Die letzten 24 Monate. Mit Regelwerk 2 getrennt nach rein und raus. Auch fuer die Uebersicht.
static func verlauf(s: Seite, in_: Control) -> Graph:
	var h: Array = (Spiel.s.hist as Array).slice(-24)
	if h.is_empty():
		s.leer(in_, "lw.noch_nichts")
		return null
	var reihen: Array = []
	if h[-1].has("einnahmen"):
		reihen = [{name = Texte.t("lw.rein"), werte = h.map(func(e: Dictionary) -> float: return _alles(e, "einnahmen")), ton = Werte.GUT, art = "balken"},
			{name = Texte.t("lw.raus"), werte = h.map(func(e: Dictionary) -> float: return -_alles(e, "ausgaben")), ton = Werte.ROT, art = "balken"},
			{name = Texte.t("lw.bleibt"), werte = h.map(func(e: Dictionary) -> float: return e.pf), ton = Werte.TEXT, art = "linie"}]
	else:
		reihen = [{name = Texte.t("lw.gewinn"), werte = h.map(func(e: Dictionary) -> float: return maxf(0.0, e.pf)), ton = Werte.GUT, art = "balken"},
			{name = Texte.t("lw.verlust"), werte = h.map(func(e: Dictionary) -> float: return minf(0.0, e.pf)), ton = Werte.ROT, art = "balken"}]
	var g := s.graph(in_, reihen)
	monate(g, h)
	g.y_text = func(v: float) -> String: return Texte.geld_kurz(v)
	return g


static func _alles(e: Dictionary, was: String) -> float:
	var s := 0.0
	for v: Variant in (e.get(was, {}) as Dictionary).values():
		s += float(v)
	return s


static func monate(g: Graph, h: Array) -> void:
	g.x_text = func(i: int) -> String: return Texte.monat(int(h[i].m)).left(3) if h.size() < 8 or int(h[i].m) % 3 == 0 else ""
	@warning_ignore("integer_division")
	g.x_lang = func(i: int) -> String: return Texte.t("zeit.datum", [Texte.monat(int(h[i].m)), int(h[i].m) / 12 + 1])


# ---------- Preise ----------
func _preise(v: VBoxContainer) -> void:
	var heute: Dictionary = RegelnR2.monatsverlauf_details(Spiel.s, Spiel.d, 0.0, 0.0).preise
	block(v, Texte.t("lw.preise"), Texte.t("lw.preise_text"))
	var arten := [["kunde_avg", "lw.preis_kunde", Werte.GUT], ["verkauf_avg", "lw.preis_verkauf", Werte.QUELLE.wind], ["einkauf_avg", "lw.preis_einkauf", Werte.QUELLE.imp], ["eigen_avg", "lw.preis_eigen", Werte.STROM]]
	var h: Array = (Spiel.s.hist as Array).filter(func(e: Dictionary) -> bool: return e.has("preise")).slice(-24)
	if h.size() >= 2:
		var g := graph(v, arten.map(func(a: Array) -> Dictionary: return {name = Texte.t(a[1]), werte = h.map(func(e: Dictionary) -> float: return NAN if float(e.preise[a[0]]) <= 0.0 else float(e.preise[a[0]])), ton = a[2], art = "linie"}))
		monate(g, h)
		g.y_text = func(x: float) -> String: return Texte.t("ort.euro", [roundi(x)])
		return
	for a: Array in arten:
		var x := float(heute[a[0]])
		zeile(v, a[1], Texte.t("ort.euro", [roundi(x)]) if x > 0.0 else "–")


## Waagerechter Balken mit Namen davor und Betrag dahinter
class Balken:
	extends BaseButton
	var name_ := ""
	var text := ""
	var anteil := 0.0
	var ton := Werte.GUT
	var _hell := 0.0

	func _init() -> void:
		custom_minimum_size.y = 32
		focus_mode = Control.FOCUS_NONE

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() and not pressed.get_connections().is_empty() else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		if _hell > 0.0:
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
		var y := size.y * 0.5
		Stil.schreibe(self, name_, Vector2(10, y + 6.0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
		var b := size.x - 250.0 - 130.0
		draw_style_box(Stil.flaeche(ton, 3.0), Rect2(250, y - 6.0, maxf(3.0, b * anteil), 12))
		Stil.schreibe(self, text, Vector2(size.x - 10.0, y + 6.0), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
