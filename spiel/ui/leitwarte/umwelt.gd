class_name SeiteUmwelt
extends Seite
## Der Oekostrom-Topf mit allen Orten und ihrem Tarif, dazu Strommix, CO2 und der Grenzwert.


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
	if Spiel.r2():
		_topf(sp[0])
		sp[0].add_child(Stil.strich())
	_verlauf(sp[0], grenze)
	_mix(sp[1])
	sp[1].add_child(Stil.strich())
	_kraftwerke(sp[1])


# ---------- Oekostrom ----------
func _topf(v: VBoxContainer) -> void:
	var o: Dictionary = Spiel.oeko
	block(v, Texte.t("oeko.titel"), Texte.t("oeko.im_monat", [Texte.tausend(o.erzeugt)]))
	if (o.orte as Dictionary).is_empty():
		leer(v, "ecke.kein_kunde")
		return
	var normal := 0.0
	for id: String in o.orte:
		if o.orte[id].tarif != "gruen":
			normal += float(o.orte[id].bekommt)
	var t := Topf.new()
	t.teile = [[Texte.t("oeko.fuer_gruen"), float(o.vergeben), Werte.GUT], [Texte.t("oeko.fuer_normal"), normal, Werte.QUELLE.wind], [Texte.t("oeko.uebrig"), maxf(0.0, float(o.uebrig) - normal), Werte.KONTUR]]
	v.add_child(t)
	var e := Stil.reihe(12)
	einteilung(e, Gruppen.ARTEN)
	e.add_child(Stil.luft())
	var frei := Stil.text(frei_text(), "Fett", Werte.WARN if float(o.get("ueberbucht_jahr", 0.0)) > 0.5 else Werte.GUT)
	frei.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e.add_child(frei)
	v.add_child(e)
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.size_flags_stretch_ratio = 1.5
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(r)
	var i := Stil.stapel(0)
	i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(i)
	var orte: Array = (o.orte as Dictionary).keys().map(func(id: String) -> Dictionary: return Spiel.ort(id)).filter(func(w: Dictionary) -> bool: return not w.is_empty())
	orte.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (0 if o.orte[a.id].tarif == "gruen" else 1) * 1e9 - float(o.orte[a.id].braucht) < (0 if o.orte[b.id].tarif == "gruen" else 1) * 1e9 - float(o.orte[b.id].braucht))
	var zu: Dictionary = merk.get_or_add("zu", {})
	for g: Dictionary in Gruppen.teile(orte, merk.get("gruppe", "feld")):
		var k: String = g.k
		var ist_zu: bool = zu.get(k, orte.size() > VIELE)
		var braucht := 0.0
		var bekommt := 0.0
		var gruen := 0
		for w: Dictionary in g.orte:
			braucht += float(o.orte[w.id].braucht)
			bekommt += float(o.orte[w.id].bekommt)
			gruen += 1 if o.orte[w.id].tarif == "gruen" else 0
		i.add_child(Klappkopf.neu(g.name, Texte.t("lw.n_kunde_1" if g.orte.size() == 1 else "lw.n_kunde_n", [g.orte.size()]) + (", " + Texte.t("oeko.n_gruen", [gruen]) if gruen else ""), not ist_zu, func() -> void:
			zu[k] = not ist_zu
			lw.zeige_ruhig(), "%s, %s" % [Texte.t("oeko.von", [Texte.punkte(bekommt), Texte.tausend(braucht)]), Texte.t("brett.prozent", [roundi(100.0 * bekommt / maxf(braucht, 0.01))])]))
		if not ist_zu:
			for w: Dictionary in g.orte:
				i.add_child(_tarifzeile(w.id, o.orte[w.id]))


func _tarifzeile(id: String, x: Dictionary) -> Control:
	var h := Stil.reihe(20)
	h.custom_minimum_size.y = 42
	h.add_child(Oekozeile.neu(id, x))
	var w := tarifwahl(id, x.tarif == "gruen", false)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(w)
	h.add_child(Control.new())
	return h


## Normal oder Oekotarif. Reicht der freie Oekostrom nicht, ist der Oekotarif gesperrt.
static func tarifwahl(id: String, gruen: bool, gleich: bool) -> Wahlschiene:
	var g: String = "" if gruen else Spiel.R.darf_tarif(Spiel.s, id, "gruen")
	var w := Wahlschiene.neu([[Texte.t("oeko.normal"), "", true], [Texte.t("oeko.gruen"), "", g.is_empty(), Texte.grund(g) if g else Texte.t("oeko.gruen_tipp")]], func(n: int) -> void: Spiel.setze_tarif(id, "gruen" if n == 1 else "normal"), gleich, 32.0)
	w.wahl = 1 if gruen else 0
	w._wo = w.wahl
	return w


## Was im Jahr noch zu vergeben ist, oder um wie viel zu viel vergeben wurde
static func frei_text() -> String:
	var o: Dictionary = Spiel.oeko
	var zu_viel := float(o.get("ueberbucht_jahr", 0.0))
	return Texte.t("oeko.zu_viel", [Texte.tausend(zu_viel)]) if zu_viel > 0.5 else Texte.t("oeko.frei", [Texte.tausend(float(o.get("frei_jahr", 0.0)))])


## Ein Balken fuer den ganzen Oekostrom, darunter wer ihn bekommt
class Topf:
	extends Control
	var teile: Array = []

	func _init() -> void:
		custom_minimum_size.y = 54
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ganz := 0.0
		for t: Array in teile:
			ganz += float(t[1])
		draw_style_box(Stil.flaeche(Werte.INNEN, 3.0), Rect2(0, 2, size.x, 18))
		var x := 0.0
		var tx := 0.0
		for t: Array in teile:
			var b := size.x * float(t[1]) / maxf(ganz, 0.01)
			if b > 1.0:
				draw_style_box(Stil.flaeche(t[2], 3.0), Rect2(x, 2, maxf(2.0, b - 2.0), 18))
			x += b
			draw_style_box(Stil.flaeche(t[2], 2.0), Rect2(tx, 34, 10, 10))
			tx += 17.0 + Stil.schreibe(self, t[0], Vector2(tx + 17.0, 44), Werte.KLEIN, Werte.MITTEL, Werte.LEISE) + 7.0
			tx += Stil.schreibe(self, Texte.tausend(t[1]), Vector2(tx, 44), Werte.KLEIN, Werte.FETT) + 28.0


## Bild, Name und wie viel vom Bedarf mit Oekostrom gedeckt ist
class Oekozeile:
	extends Control
	var _id := ""
	var _o: Dictionary

	static func neu(id: String, o: Dictionary) -> Oekozeile:
		var z := Oekozeile.new()
		z._id = id
		z._o = o
		z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		z.mouse_filter = Control.MOUSE_FILTER_IGNORE
		z.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		return z

	func _draw() -> void:
		var m := size.y * 0.5
		var w := Spiel.ort(_id)
		var bild := Modellbilder.bild(Groessen.form(w))
		if bild:
			var g := bild.get_size()
			var f := minf(50.0 / g.x, 38.0 / g.y)
			draw_texture_rect(bild, Rect2(Vector2(26, m) - g * f * 0.5, g * f), false)
		Stil.schreibe(self, Stil.kuerze(w.get("n", ""), 200.0, Werte.NORMAL, Werte.FETT), Vector2(60, m + 6.0), Werte.NORMAL, Werte.FETT)
		var gruen: bool = _o.tarif == "gruen"
		var knapp := gruen and float(_o.anteil) < 0.95
		var r := Rect2(270, m - 7.0, maxf(20.0, size.x - 270.0 - 250.0), 14)
		draw_style_box(Stil.flaeche(Color(Werte.INNEN, 0.7), 3.0), r)
		draw_style_box(Stil.flaeche(Werte.GUT if gruen else Werte.QUELLE.wind, 3.0), Rect2(r.position, Vector2(r.size.x * float(_o.anteil), 14)))
		Stil.schreibe(self, Texte.t("brett.prozent", [roundi(float(_o.anteil) * 100.0)]), Vector2(size.x - 186.0, m + 6.0), Werte.NORMAL, Werte.FETT, Werte.WARN if knapp else Werte.TEXT, 1.0)
		Stil.schreibe(self, Texte.t("oeko.von", [Texte.punkte(_o.bekommt), Texte.tausend(_o.braucht)]), Vector2(size.x, m + 6.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)


# ---------- CO2 ----------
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
	if Spiel.r2():
		return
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
