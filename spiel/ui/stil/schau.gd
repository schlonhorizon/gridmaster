extends Control
## Zeigt alle Bausteine in allen Zustaenden. Starten: godot --path spiel res://ui/stil/schau.tscn
## Mit "-- --bild=datei.png" macht sie ein Bild und beendet sich. Die Texte hier sind Beispiele, kein Spieltext.

var _spalten: Array[VBoxContainer] = []


func _ready() -> void:
	theme = Stil.thema()
	var grund := ColorRect.new()
	grund.color = Werte.PLAN_FREMD.darkened(0.45)
	grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(grund)
	var h := Stil.reihe(28)
	h.position = Vector2(28, 24)
	add_child(h)
	for i in 4:
		var v := Stil.stapel(14)
		v.custom_minimum_size.x = 560
		h.add_child(v)
		_spalten.append(v)
	add_child(Tipp.new())
	_texte()
	_knoepfe()
	_leiste()
	_zeilen()
	_graphen()
	_welt()
	var p := Probe.parameter()
	get_window().size_changed.connect(func() -> void: Stil.passe_an(get_window()))
	Stil.passe_an(get_window())
	if p.has("bild"):
		get_window().mode = Window.MODE_WINDOWED
		get_window().borderless = true
		get_window().size = Vector2i(2560, 1440)
		await get_tree().create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(p.bild)
		get_tree().quit()


func _kasten(spalte: int, titel: String, art: String = "") -> VBoxContainer:
	var p := Stil.panel(art)
	var v := Stil.stapel(10)
	p.add_child(v)
	if titel:
		v.add_child(Stil.text(titel, "KleinFett", Werte.LEISE))
	_spalten[spalte].add_child(p)
	return v


func _texte() -> void:
	var v := _kasten(0, "Schrift")
	for a: String in ["Titel", "Zahl", "Fett", "", "Leise", "Klein", "KleinFett"]:
		v.add_child(Stil.text("%s  1.234,5 MW" % (a if a else "Text"), a))
	var h := Stil.reihe(16)
	for f: Array in [["gut", Werte.GUT], ["Achtung", Werte.WARN], ["Problem", Werte.ROT], ["Strom", Werte.STROM]]:
		h.add_child(Stil.text(f[0], "Fett", f[1]))
	v.add_child(h)


func _knoepfe() -> void:
	var v := _kasten(0, "Knöpfe")
	for a: String in ["", "KnopfHaupt", "KnopfFlach"]:
		var h := Stil.reihe(8)
		h.add_child(Stil.knopf("Reparieren", Callable(), a))
		var ueber := Stil.knopf("Darüber", Callable(), a)
		ueber.add_theme_stylebox_override("normal", Stil.thema().get_stylebox("hover", a if a else "Button"))
		h.add_child(ueber)
		var aus := Stil.knopf("Aus", Callable(), a)
		aus.disabled = true
		h.add_child(aus)
		v.add_child(h)
	v.add_child(Wahlschiene.neu([["Klein", "2 MW", true], ["Mittel", "8 MW", true], ["Groß", "gesperrt", false]], Callable()))
	v.add_child(Wahlschiene.neu([["Jahr", "", true], ["Tag", "", true]], Callable(), false, 32))
	var s := HSlider.new()
	s.value = 40
	v.add_child(s)
	var an := CheckButton.new()
	an.text = "Schalter"
	an.button_pressed = true
	v.add_child(an)
	var e := LineEdit.new()
	e.text = "Buchtal Strom"
	v.add_child(e)
	var o := OptionButton.new()
	for t: String in ["Normal", "Hart"]:
		o.add_item(t)
	v.add_child(o)


func _leiste() -> void:
	var v := _kasten(0, "Leiste")
	var h := Stil.reihe(6)
	var k := Hauptknopf.new()
	k.schrift = "Bauen"
	h.add_child(k)
	for i in 3:
		var s := Symbolknopf.neu(["netzplan", "karten", "entwicklung"][i], "Name", Callable())
		s.gewaehlt = i == 1
		s.marke = ["", "", "3"][i]
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
	for i in 2:
		var b := Baukachel.new()
		b.strich = [3.0, 9.0][i]
		b.gewaehlt = i == 0
		b.gesperrt = i == 1
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	v.add_child(h)
	v.add_child(Eintrag.neu("bautrupp", "Umspannwerk Mitte", Callable(), "2 Monate"))
	var an := Eintrag.neu("karten", "Wind", Callable())
	an.an = true
	v.add_child(an)


func _zeilen() -> void:
	var v := _kasten(1, "Fenster", "Fenster")
	v.add_child(Stil.text("Die Molkerei will ans Netz", "Titel"))
	v.add_child(Zeile.neu("Braucht", "3,2 MW"))
	v.add_child(Zeile.neu("Im Monat", "etwa 96 Tsd. €", Werte.GUT))
	v.add_child(Zeile.neu("Bekommt", "1,1 MW", Werte.ROT))
	var h := Stil.reihe(8)
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(Stil.knopf("Absagen"))
	h.add_child(Stil.knopf("Zusagen", Callable(), "KnopfHaupt"))
	v.add_child(h)
	v = _kasten(1, "Kennzahlen")
	h = Stil.reihe(4)
	for e: Array in [["geld", "Im Monat", 312.0, "%d Tsd. €", Werte.GUT], ["strom", "Reserve", -1.3, "%.1f MW", Werte.ROT], ["kunden", "am Netz", 24.0, "%d", Werte.TEXT]]:
		var k := Kennzahl.neu(e[0], e[1], func(x: float) -> String: return e[3] % x, func() -> void: pass)
		k.setze(e[2], e[4])
		h.add_child(k)
	v.add_child(h)
	v = _kasten(1, "Tabelle")
	var t := Tabelle.neu([["Kraftwerk", 3.0], ["Auslastung", 2.0], ["Ertrag", 1.4, true]], [
		{zellen = [{symbol = "strom", text = "Altes Gaskraftwerk"}, {balken = 0.82, text = "82 %"}, ["+41 Tsd. €", Werte.GUT]], sortier = [null, 82, 41], tat = func() -> void: pass},
		{zellen = [{symbol = "wind", text = "Windpark am sehr langen Hügelkamm"}, {balken = 0.31, text = "31 %"}, ["+9 Tsd. €", Werte.GUT]], sortier = [null, 31, 9], tat = func() -> void: pass, hell = true},
		{zellen = [{symbol = "umgestuerzt", text = "Kohle Nord", ton = Werte.ROT}, {balken = 0.98, text = "98 %", ton = Werte.ROT}, ["−12 Tsd. €", Werte.ROT]], sortier = [null, 98, -12], tat = func() -> void: pass}], 2)
	t.custom_minimum_size.y = 154
	v.add_child(t)


func _graphen() -> void:
	var stunden := func(i: int) -> String: return "%d Uhr" % i if i % 6 == 0 else ""
	var a: Array = []
	var b: Array = []
	var c: Array = []
	var bedarf: Array = []
	for i in 24:
		a.append(3.0 + sin(i * 0.4))
		b.append(maxf(0.0, 5.0 * sin((i - 6) / 12.0 * PI)))
		c.append(2.0)
		bedarf.append(7.0 + 2.5 * sin((i - 9) * 0.5))
	var v := _kasten(2, "Graph, gestapelt mit Linie")
	var g := Graph.neu(230)
	g.reihen = [{name = "Wasser", werte = c, ton = Werte.QUELLE.wasser, art = "stapel"}, {name = "Wind", werte = a, ton = Werte.QUELLE.wind, art = "stapel"}, {name = "Sonne", werte = b, ton = Werte.QUELLE.solar, art = "stapel"}, {name = "Bedarf", werte = bedarf, ton = Werte.TEXT, art = "linie"}]
	g.x_text = stunden
	g.x_lang = func(i: int) -> String: return "%d Uhr" % i
	g.y_text = func(x: float) -> String: return "%.0f MW" % x
	g.marke = 9.5
	g._ueber = 13
	v.add_child(g)
	v = _kasten(2, "Graph, Balken")
	g = Graph.neu(200)
	g.reihen = [{name = "Einnahmen", werte = [210, 260, 240, 300, 280, 330, 310, 350, 300, 280, 260, 240], ton = Werte.GUT, art = "balken"}, {name = "Ausgaben", werte = [-120, -130, -180, -140, -140, -150, -150, -160, -170, -230, -180, -160], ton = Werte.ROT, art = "balken"}]
	g.x_text = func(i: int) -> String: return ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"][i]
	v.add_child(g)
	v = _kasten(2, "Quellen")
	var h := Stil.reihe(6)
	for q: String in Werte.QUELLE:
		var f := ColorRect.new()
		f.color = Werte.QUELLE[q]
		f.custom_minimum_size = Vector2(52, 24)
		h.add_child(f)
	v.add_child(h)


func _welt() -> void:
	var h := Stil.reihe(20)
	for i in 4:
		var f := Fristsymbol.neu("Tipp", Callable())
		f.symbol = ["brief", "haus", "sturm", "kunden"][i]
		f.rest = ["4 Monate", "2 Monate", "1 Monat", ""][i]
		f.anteil = [0.8, 0.4, 0.2, 0.0][i]
		f.dringend = i == 2
		f.zahl = ["", "", "", "7"][i]
		h.add_child(f)
	_spalten[3].add_child(h)
	for i in 3:
		var l := Lasche.new()
		l.auf = i == 0
		l.setze([{symbol = "umgestuerzt", ton = Werte.ROT, kopf = "Leitung umgestürzt", text = "2 Orte ohne Strom", loesung = ["Reparieren, 40 Tsd. €", func() -> void: pass, true]},
			{symbol = "achtung", ton = Werte.WARN, kopf = "Fast voll"}, {symbol = "haken", ton = Werte.GUT, kopf = "Fertig"}][i])
		l.lauf(1.0)
		var halt := Control.new()
		halt.custom_minimum_size = l.size
		halt.add_child(l)
		_spalten[3].add_child(halt)
	var k := Zeigerkarte.new()
	k.inhalt.custom_minimum_size.x = 230
	k.inhalt.add_child(Stil.text("Mühlbach", "Titel"))
	var g := Graph.neu(46)
	g.klein = true
	g.reihen = [{werte = [2, 2, 3, 5, 6, 5, 4, 4, 6, 7, 5, 3], ton = Werte.STROM, art = "flaeche"}]
	k.inhalt.add_child(g)
	k.inhalt.add_child(Zeile.neu("Braucht", "1,8 MW"))
	add_child(k)
	k.stelle.call_deferred(Vector2(1850, 620), 30.0)
	var tipp := Stil.panel("Tipp")
	tipp.add_child(Stil.text("Netzplan", "Fett"))
	tipp.position = Vector2(2160, 600)
	add_child(tipp)
