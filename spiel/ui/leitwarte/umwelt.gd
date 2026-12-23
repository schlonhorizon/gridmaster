class_name SeiteUmwelt
extends Seite
## Strommix und CO2, dazu der Grenzwert und wie weit man davon weg ist.


func baue() -> void:
	var u: Dictionary = Spiel.umwelt
	var grenze := float(u.get("grenzwert", 0.0))
	var ist := float(u.co2_je_mwh)
	var ueber := grenze > 0.0 and ist > grenze + 0.0005
	if grenze <= 0.0:
		kopf(Texte.t("lw.umwelt"), Texte.t("lw.kein_grenzwert"))
	elif ueber:
		kopf(Texte.t("lw.umwelt"), Texte.t("lw.grenze_ueber", [Texte.zahl(grenze, 2), Texte.zahl(ist - grenze, 2), Texte.geld(u.strafe)]), Werte.ROT)
	else:
		kopf(Texte.t("lw.umwelt"), Texte.t("lw.grenze_unter", [Texte.zahl(grenze, 2), Texte.zahl(grenze - ist, 2)]))
	var h := Stil.reihe(8)
	add_child(h)
	for e: Array in [["blatt", "lw.erneuerbar", func(v: float) -> String: return Texte.t("brett.prozent", [roundi(v)]), float(u.anteil_erneuerbar) * 100.0, Werte.TEXT],
		["wolke", "lw.co2_je_mwh", func(v: float) -> String: return Texte.t("lw.tonnen", [Texte.zahl(v, 2)]), ist, Werte.ROT if ueber else Werte.TEXT],
		["werk", "lw.co2_monat", func(v: float) -> String: return Texte.t("lw.tonnen", [Texte.punkte(v)]), float(u.co2_monat), Werte.TEXT],
		["wind", "lw.luft", func(v: float) -> String: return Texte.t("lw.von_100", [roundi(v)]), float(u.luft), Werte.WARN if float(u.luft) < 60.0 else Werte.TEXT],
		["stern", "lw.ansehen", func(v: float) -> String: return Texte.t("lw.von_100", [roundi(v)]), float(u.ansehen), Werte.WARN if float(u.ansehen) < 60.0 else Werte.TEXT]]:
		var k := Kennzahl.neu(e[0], Texte.t(e[1]), e[2])
		k.setze(e[3], e[4])
		h.add_child(k)
	var sp := spalten()
	_verlauf(sp[0], grenze)
	_mix(sp[1])
	sp[1].add_child(Stil.strich())
	_kraftwerke(sp[1])


func _verlauf(v: VBoxContainer, grenze: float) -> void:
	var h: Array = (Spiel.s.hist as Array).filter(func(e: Dictionary) -> bool: return e.has("umwelt")).slice(-36)
	block(v, Texte.t("lw.co2_verlauf"))
	if h.size() < 2:
		leer(v, "lw.noch_nichts")
		return
	var reihen: Array = [{name = Texte.t("lw.co2_je_mwh"), werte = h.map(func(e: Dictionary) -> float: return float(e.umwelt.co2_je_mwh)), ton = Werte.TEXT, art = "flaeche"}]
	if grenze > 0.0:
		reihen.append({name = Texte.t("lw.grenzwert"), werte = h.map(func(e: Dictionary) -> float: return float(e.umwelt.grenzwert) if float(e.umwelt.grenzwert) > 0.0 else NAN), ton = Werte.WARN, art = "linie", strich = true})
	var g := graph(v, reihen)
	SeiteGeld.monate(g, h)
	g.y_text = func(x: float) -> String: return Texte.t("lw.tonnen", [Texte.zahl(x, 2)])
	block(v, Texte.t("lw.gruen_verlauf"))
	var q := graph(v, [{name = Texte.t("lw.erneuerbar"), werte = h.map(func(e: Dictionary) -> float: return float(e.umwelt.anteil_erneuerbar) * 100.0), ton = Werte.GUT, art = "flaeche"}])
	SeiteGeld.monate(q, h)
	q.legende = false
	q.mindestens = 100.0
	q.y_text = func(x: float) -> String: return Texte.t("brett.prozent", [roundi(x)])


## Was diesen Monat erzeugt und gekauft wird, nach Quellen
func _mix(v: VBoxContainer) -> void:
	block(v, Texte.t("lw.strommix"))
	var l: Array = []
	var ganz := 0.0
	for q: String in SeiteStrom.FOLGE:
		## Speicher geben nur weiter, was schon gezaehlt ist.
		if q in ["bat", "psw"] or not Spiel.d.has(q):
			continue
		var mwh := summe(Spiel.d[q]) * 30.0
		if mwh > 0.5:
			l.append([Texte.t("quelle." + q), mwh, Werte.QUELLE[q]])
			ganz += mwh
	_balken(v, l, ganz, func(x: float) -> String: return Texte.tausend(x))
	if l.is_empty():
		leer(v, "lw.noch_kein_strom")


func _kraftwerke(v: VBoxContainer) -> void:
	block(v, Texte.t("lw.co2_quellen"))
	var l: Array = []
	var ganz := 0.0
	for id: String in Spiel.d.gen:
		var w := Spiel.ort(id)
		if w.is_empty() or Spiel.art(w).t != "g":
			continue
		var t := float(Spiel.ertrag(w).get("mwh_monat", 0.0)) * float(Spiel.art(w).get("co2", 0.0))
		if t > 0.5:
			l.append([w.n, t, Werte.QUELLE.get(Spiel.art(w).src, Werte.LEISE)])
			ganz += t
	var rest := float(Spiel.umwelt.co2_monat) - ganz
	if rest > 1.0:
		l.append([Texte.t("lw.co2_rest"), rest, Werte.QUELLE.imp])
		ganz += rest
	if l.is_empty():
		leer(v, "lw.co2_keins")
		return
	_balken(v, l, ganz, func(x: float) -> String: return Texte.t("lw.tonnen", [Texte.punkte(x)]))


func _balken(v: VBoxContainer, l: Array, ganz: float, text: Callable) -> void:
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var hoechst := float(l[0][1]) if not l.is_empty() else 1.0
	for e: Array in l.slice(0, 9):
		var a := Anteil.new()
		a.name_ = e[0]
		a.wert = text.call(e[1])
		a.prozent = Texte.t("brett.prozent", [roundi(100.0 * float(e[1]) / ganz)])
		a.teil = float(e[1]) / hoechst
		a.ton = e[2]
		v.add_child(a)


## Name, Balken, Menge und Anteil in einer Zeile
class Anteil:
	extends Control
	var name_ := ""
	var wert := ""
	var prozent := ""
	var teil := 0.0
	var ton := Werte.LEISE

	func _init() -> void:
		custom_minimum_size.y = 30
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5 + 5.0
		Stil.schreibe(self, Stil.kuerze(name_, 170.0, Werte.NORMAL), Vector2(0, y), Werte.NORMAL, Werte.MITTEL)
		var platz := size.x - 180.0 - 170.0
		draw_style_box(Stil.flaeche(ton, 3.0), Rect2(180, y - 12.0, maxf(3.0, platz * teil), 14))
		Stil.schreibe(self, wert, Vector2(size.x - 54.0, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE, 1.0)
		Stil.schreibe(self, prozent, Vector2(size.x, y), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
