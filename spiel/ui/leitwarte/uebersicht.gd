class_name SeiteUebersicht
extends Seite
## Wie geht es mir, was ist als Naechstes dran?


func baue() -> void:
	var liste := _naechstes()
	var schlimm := liste.any(func(e: Dictionary) -> bool: return e.ton == Werte.ROT)
	kopf(Texte.t("lw.uebersicht"), Texte.t("lw.lage_schlecht" if schlimm else "lw.lage_gut" if liste.is_empty() else "lw.lage_mittel"), Werte.ROT if schlimm else Werte.LEISE)
	_zahlen()
	## Links die Region von oben, rechts, was zu tun ist und der Strom von heute.
	var h := Stil.reihe(32)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(h)
	var karte := Regionsbild.neu(bed)
	karte.geklickt.connect(lw.zur_karte)
	h.add_child(karte)
	var b := Stil.stapel(6)
	b.custom_minimum_size.x = RECHTS
	h.add_child(b)
	block(b, Texte.t("lw.naechstes"))
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.size_flags_stretch_ratio = 1.7
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	b.add_child(r)
	var v := Stil.stapel(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	if liste.is_empty():
		v.add_child(Stil.text(Texte.t("lw.nichts"), "Leise"))
	for e: Dictionary in liste:
		v.add_child(Hinweis.neu(e))
	b.add_child(Stil.strich())
	block(b, Texte.t("lw.strom_heute"))
	if summe(Spiel.d.load) > 0.0:
		var g := graph(b, SeiteStrom.tagesreihen(Spiel.d))
		stunden(g)
		g.marke = clampf(Spiel.zeit - 0.5, 0.0, 23.0)
		g.geklickt.connect(func(_i: int) -> void: lw.gehe("strom"))
		g.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		leer(b, "lw.noch_kein_strom")


func _zahlen() -> void:
	var h := Stil.reihe(8)
	add_child(h)
	var last := summe(Spiel.d.load)
	var da := summe(Spiel.d.srv) / last if last > 0.0 else 1.0
	var kunden := 0
	var dran := 0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "c" and Spiel.meins(w) and (w.get("on", 0) or Spiel.wartet(w)):
			kunden += 1
			dran += 1 if w.get("on", 0) else 0
	var r := Spiel.reserve()
	var erg := float(Spiel.geld.get("erwartet", Spiel.ergebnis))
	for e: Array in [
		["geld", "kasse", func(v: float) -> String: return Texte.geld(v), float(Spiel.s.cash), Werte.ROT if float(Spiel.s.cash) < 0.0 else Werte.TEXT, "geld"],
		["kurve", "ergebnis", func(v: float) -> String: return Texte.geld_vz(v), erg, geldton(erg), "geld"],
		["strom", "reserve", func(v: float) -> String: return Texte.mw_vz(v), r, Werte.ROT if r < -0.05 else Werte.TEXT, "strom"],
		["stecker", "versorgt", func(v: float) -> String: return Texte.t("brett.prozent", [Texte.zahl(floorf(v * 10.0) / 10.0, 0 if v >= 99.95 else 1)]), da * 100.0, Werte.TEXT if da > 0.9995 else Werte.ROT, "netz"],
		["haus", "am_netz", func(v: float) -> String: return Texte.t("ecke.von", [roundi(v), kunden]), float(dran), Werte.TEXT if dran == kunden else Werte.WARN, "kunden"],
		["wind", "gruen", func(v: float) -> String: return Texte.t("brett.prozent", [roundi(v)]), float(Spiel.umwelt.anteil_erneuerbar) * 100.0 if Spiel.umwelt.has("anteil_erneuerbar") else _gruen(), Werte.TEXT, "umwelt"],
	]:
		var k := Kennzahl.neu(e[0], Texte.t("lw.zahl_" + e[1]), e[2], func() -> void: lw.gehe(e[5]))
		k.setze(e[3], e[4])
		h.add_child(k)


static func _gruen() -> float:
	var alle := 0.0
	for q: String in SeiteStrom.FOLGE:
		if not q in ["bat", "psw", "imp"] and Spiel.d.has(q):
			alle += summe(Spiel.d[q])
	return float(Spiel.d.green) / alle * 100.0 if alle > 0.0 else 0.0


## Probleme von jetzt, dann was absehbar ist.
func _naechstes() -> Array:
	var l: Array = []
	for p: Dictionary in lw.probleme.liste:
		var e := p.duplicate()
		var hin: Callable = p.hin
		e.hin = func() -> void:
			lw.leiste.oeffne("")
			hin.call()
		l.append(e)
	var r := Spiel.reserve()
	var b := Spiel.schlimmste
	if r < -0.05 and float(b.bedarf) > 0.0:
		l.append({symbol = "strom", ton = Werte.WARN, kopf = Texte.t("lw.fehlt_im", [Texte.monat(b.monat), Texte.mw(-r)]), text = Texte.t("lw.fehlt_im_text", [int(b.stunde)]), hin = func() -> void: lw.gehe("strom")})
	var warten: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.wartet(w):
			warten.append(w)
			var rest := int(w.get("due", 0)) - int(Spiel.s.m)
			if int(w.get("due", 0)) > 0 and rest <= 6:
				l.append({symbol = "uhr", ton = Werte.ROT if rest < 3 else Werte.WARN, kopf = Texte.t("lw.frist", [w.n]), text = Texte.t("lw.frist_text", [Texte.monate(maxi(0, rest))]), hin = lw.zur_karte.bind("ort", id)})
	if Spiel.r2():
		var alt: Array = []
		for id: String in Spiel.s.sites:
			var w := Spiel.ort(id)
			if Spiel.art(w).t == "g" and Spiel.meins(w) and w.st == "ok" and str(Spiel.ertrag(w).get("empfehlung", "ok")) != "ok":
				alt.append(w)
		if alt.size() > 2:
			l.append({symbol = "werkzeug", ton = Werte.WARN, kopf = Texte.t("lw.alte", [alt.size()]), text = _namen(alt), hin = func() -> void:
				lw.gehe("werke", alt[0].id)})
		else:
			for w: Dictionary in alt:
				var id: String = w.id
				var e: String = Spiel.ertrag(w).empfehlung
				l.append({symbol = "werkzeug", ton = Werte.WARN, kopf = Texte.t("lw.alt", [w.n]), text = Texte.t("lw.alt_" + e), hin = func() -> void: lw.gehe("werke", id)})
	if not warten.is_empty():
		l.append({symbol = "stecker", ton = Werte.LEISE, kopf = Texte.t("lw.warten_1" if warten.size() == 1 else "lw.warten_n", [warten.size()]), text = _namen(warten), hin = func() -> void: lw.gehe("kunden")})
	return l


static func _namen(orte: Array) -> String:
	return ", ".join(orte.slice(0, 3).map(func(w: Dictionary) -> String: return w.n)) + (" " + Texte.t("problem.weitere", [orte.size() - 3]) if orte.size() > 3 else "")


## Eine Zeile: Symbol, was los ist, darunter was daraus folgt, rechts die Loesung.
class Hinweis:
	extends BaseButton
	var _e: Dictionary
	var _hell := 0.0
	var _knopf: Button

	static func neu(e: Dictionary) -> Hinweis:
		var h := Hinweis.new()
		h._e = e
		h.custom_minimum_size.y = 56
		h.focus_mode = Control.FOCUS_NONE
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		h.pressed.connect(func() -> void: (e.hin as Callable).call())
		if e.has("loesung"):
			var b := Stil.knopf(e.loesung[0], e.loesung[1], "KnopfHaupt" if e.loesung[2] else "")
			b.disabled = not e.loesung[2]
			h.add_child(b)
			b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
			b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			b.offset_right = -10.0
			h._knopf = b
		return h

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		if _hell > 0.0:
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell), Werte.RUND_KNOPF), Rect2(Vector2.ZERO, size))
		var m := size.y * 0.5
		var platz := (_knopf.position.x if _knopf else size.x - 34.0) - 60.0
		Symbole.zeichne(self, _e.symbol, Vector2(24, m), 24, _e.ton)
		var dazu: String = _e.get("text", "")
		Stil.schreibe(self, Stil.kuerze(_e.kopf, platz, Werte.NORMAL, Werte.FETT), Vector2(50, m - 4.0 if dazu else m + 6.0), Werte.NORMAL, Werte.FETT)
		Stil.schreibe(self, Stil.kuerze(dazu, platz, Werte.KLEIN), Vector2(50, m + 16.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		if _knopf == null:
			Symbole.zeichne(self, "weiter", Vector2(size.x - 18.0, m), 14, Color(Werte.LEISE, 0.5 + 0.5 * _hell), 3.0)
