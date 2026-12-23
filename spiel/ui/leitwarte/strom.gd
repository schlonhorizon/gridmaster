class_name SeiteStrom
extends Seite
## Zuerst die Orte: links wo Strom herkommt, rechts wo er hingeht, alles auf einer Skala. Darunter die Aussichten.
## Umgeschaltet das Jahr, der Tag und die Stunde mit allen, die dann laufen.

const FOLGE := ["atom", "geo", "kohle", "braun", "bio", "wasser", "gas", "wind", "solar", "psw", "oel", "bat", "imp"]

var _tage: Dictionary = {}
var _tage_nr := -1


## Erzeugung gestapelt, der Bedarf als Linie darueber
static func tagesreihen(d: Dictionary) -> Array:
	var r: Array = []
	for q: String in FOLGE:
		if d.has(q) and (d[q] as Array).any(func(v: float) -> bool: return v > 0.02):
			r.append({name = Texte.t("quelle." + q), werte = d[q], ton = Werte.QUELLE[q], art = "stapel"})
	var fehlt: Array = []
	for i in 24:
		var f := float(d.load[i]) - float(d.srv[i])
		fehlt.append(f if f > 0.045 else 0.0)
	if fehlt.max() > 0.0:
		r.append({name = Texte.t("lw.fehlt"), werte = fehlt, ton = Werte.ROT, art = "stapel", luecke = true})
	r.append({name = Texte.t("lw.bedarf"), werte = d.load, ton = Werte.TEXT, art = "linie"})
	return r


func baue() -> void:
	if _tage_nr != Spiel.stand_nummer():
		_tage_nr = Spiel.stand_nummer()
		_tage.clear()
	var b := Spiel.schlimmste
	var r := Spiel.reserve()
	var o: HBoxContainer
	if float(b.bedarf) <= 0.0:
		o = kopf(Texte.t("lw.strom"), Texte.t("ecke.kein_kunde"))
	elif r < -0.05:
		o = kopf(Texte.t("lw.strom"), Texte.t("lw.strom_fehlt", [Texte.monat(b.monat), int(b.stunde), Texte.mw(-r)]), Werte.WARN)
	else:
		o = kopf(Texte.t("lw.strom"), Texte.t("lw.strom_reicht", [Texte.monat(b.monat), int(b.stunde), Texte.mw(r)]))
	var verlauf: bool = merk.get("verlauf", false)
	var wahl := Wahlschiene.neu([[Texte.t("lw.strom_orte"), "", true], [Texte.t("lw.strom_verlauf"), "", true]], func(i: int) -> void:
		merk.verlauf = i == 1
		lw.zeige_ruhig(), false)
	wahl.wahl = 1 if verlauf else 0
	wahl._wo = wahl.wahl
	o.add_child(wahl)
	if not verlauf:
		_orte()
		return
	var jetzt := int(Spiel.s.m) % 12
	var m: int = merk.get("monat", jetzt)
	var h: int = merk.get("stunde", int(Spiel.zeit) % 24)
	var sp := spalten()
	if float(b.bedarf) > 0.0:
		_jahr(sp[0], m)
		_tag(sp[0], m, h)
		_stunde(sp[1], m, h)
	else:
		leer(sp[0], "lw.noch_kein_strom")
	_regeln(sp[1])


# ---------- Orte ----------
func _orte() -> void:
	var s := Spiel.spanne
	var ganz := 0.1
	for e: Dictionary in s.orte:
		ganz = maxf(ganz, float(e.hoechst))
	var h := Stil.reihe(48)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(h)
	for art: String in ["erzeugung", "verbrauch"]:
		var v := Stil.stapel(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var w: Dictionary = s[art]
		var tief := float(w.sicher if art == "erzeugung" else w.mindest)
		block(v, Texte.t("ecke." + art), Texte.t("lw.spanne_" + art, [Texte.mw_rund(roundf(tief)), Texte.mw_rund(roundf(w.hoechst))]))
		var liste_: Array = (s.orte as Array).filter(func(e: Dictionary) -> bool: return (e.art == "erzeuger") == (art == "erzeugung") and not Spiel.ort(e.id).is_empty())
		liste_.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.hoechst > b.hoechst)
		if liste_.is_empty():
			leer(v, "lw.keine_werke" if art == "erzeugung" else "ecke.kein_kunde")
			continue
		var r := ScrollContainer.new()
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(r)
		var i := Stil.stapel(0)
		i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(i)
		for e: Dictionary in liste_:
			i.add_child(Ortsbalken.neu(e, ganz, lw.zur_karte.bind("ort", e.id)))
	add_child(Stil.strich())
	_aussichten()


func _aussichten() -> void:
	block(self, Texte.t("lw.aussichten"))
	var h := Stil.reihe(40)
	add_child(h)
	for w: Dictionary in Spiel.wetter:
		var z := Stil.reihe(14)
		z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var schlecht := float(w.fehlt) > 0.0
		z.add_child(Symbolbild.neu({sturm = "sturm", hitze = "sonne", flaute = "wolke"}.get(w.hinweis, "wind" if w.wind == "stark" else "sonne" if w.sonne == "viel" else "wolke"), 34))
		var v := Stil.stapel(0)
		v.add_child(Stil.text(Texte.monat(int(w.m)), "Fett"))
		v.add_child(Stil.text(Ecken.wetterfolge(w), "", Werte.WARN if schlecht else Werte.LEISE))
		z.add_child(v)
		h.add_child(z)
	if Spiel.wetter.is_empty():
		h.add_child(Stil.text(Texte.t("lw.keine_aussichten"), "Leise"))


## Ein Ort mit seinem Schwankungsbereich. Klick zeigt ihn auf der Karte.
class Ortsbalken:
	extends BaseButton
	const NAME := 304.0
	const ZAHL := 116.0
	var _e: Dictionary
	var _ganz := 1.0
	var _hell := 0.0
	var _bild: Texture2D
	var _modell := ""

	static func neu(e: Dictionary, ganz: float, tat: Callable) -> Ortsbalken:
		var o := Ortsbalken.new()
		o._e = e
		o._ganz = ganz
		o._modell = Spiel.art(Spiel.ort(e.id)).get("modell", Spiel.ort(e.id).k)
		o.custom_minimum_size.y = 46
		o.focus_mode = Control.FOCUS_NONE
		o.mouse_filter = Control.MOUSE_FILTER_PASS
		o.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		o.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		o.pressed.connect(tat)
		Tipp.an(o, [[Spiel.ort(e.id).n, "Fett"], [Texte.t("ecke.spanne_da" if e.art == "erzeuger" else "ecke.spanne_weg", [Texte.mw(e.mindest), Texte.mw(e.schnitt), Texte.mw(e.hoechst)]), "Klein"]])
		return o

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		## Die Bilder entstehen erst nach dem Start.
		if _bild == null:
			_bild = Modellbilder.bild(_modell)
			if _bild:
				queue_redraw()
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		if _hell > 0.0:
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, _hell * 0.6)), Rect2(Vector2.ZERO, size))
		var m := size.y * 0.5
		if _bild:
			var g := _bild.get_size()
			var f := minf(56.0 / g.x, 42.0 / g.y)
			draw_texture_rect(_bild, Rect2(Vector2(32, m) - g * f * 0.5, g * f), false)
		Stil.schreibe(self, Stil.kuerze(Spiel.ort(_e.id).get("n", ""), NAME - 76.0, Werte.NORMAL, Werte.FETT), Vector2(68, m + 6.0), Werte.NORMAL, Werte.FETT)
		var t: Dictionary = Spiel.art(Spiel.ort(_e.id))
		var ton: Color = Werte.QUELLE.get(t.get("src", "imp"), Werte.QUELLE.wind) if _e.art == "erzeuger" else Werte.LEISE
		Spannbalken.zeichne(self, Rect2(NAME, m - 7.0, size.x - NAME - ZAHL, 14), _ganz, _e.mindest, _e.hoechst, ton, -1.0, INF, Color(Werte.INNEN, 0.6))
		var tief := Texte.zahl(_e.mindest, 0 if float(_e.mindest) >= 10.0 or float(_e.mindest) <= 0.0 else 1)
		var hoch := Texte.zahl(_e.hoechst, 0 if float(_e.hoechst) >= 10.0 else 1)
		Stil.schreibe(self, Texte.t("einheit.mw", [hoch]) if tief == hoch else Texte.t("lw.von_bis", [tief, hoch]), Vector2(size.x - 10.0, m + 6.0), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)


# ---------- Verlauf ----------
func _jahr(v: VBoxContainer, m: int) -> void:
	block(v, Texte.t("lw.jahr"))
	var mon: Array = Spiel.o.mon
	var b := Spiel.bilanz()
	## Dieselbe Zahl wie oben links: gesichert ist, was auch durchs Netz passt.
	var sicher := Spiel.reserve() + float(Spiel.schlimmste.bedarf)
	var g := graph(v, [
		{name = Texte.t("lw.mit_wetter"), werte = mon.map(func(_x: Dictionary) -> float: return b.mittel), ton = Werte.QUELLE.wind, art = "linie", strich = true},
		{name = Texte.t("lw.gesichert"), werte = mon.map(func(_x: Dictionary) -> float: return sicher), ton = Werte.GUT, art = "flaeche"},
		{name = Texte.t("lw.bedarf_hoechst"), werte = mon.map(func(x: Dictionary) -> float: return x.pk), ton = Werte.TEXT, art = "linie"},
	])
	g.size_flags_stretch_ratio = 0.8
	g.x_text = func(i: int) -> String: return Texte.monat(i).left(3)
	g.x_lang = func(i: int) -> String: return Texte.monat(i)
	g.y_text = func(x: float) -> String: return Texte.mw_rund(x)
	g.gewaehlt = m
	g.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	g.geklickt.connect(func(i: int) -> void:
		merk.monat = i
		lw.zeige_ruhig())


func _tagesbild(m: int) -> Dictionary:
	if m == int(Spiel.s.m) % 12:
		return Spiel.d
	if _tage.has(m):
		return _tage[m]
	_tage[m] = {}
	var nr := _tage_nr
	Spiel.rechne_monat(m, func(d: Dictionary) -> void:
		if nr == _tage_nr:
			_tage[m] = d
			if is_visible_in_tree():
				lw.zeige_ruhig())
	return {}


func _tag(v: VBoxContainer, m: int, h: int) -> void:
	var heute := m == int(Spiel.s.m) % 12
	var b := block(v, Texte.t("lw.heute") if heute else Texte.t("lw.tag_im", [Texte.monat(m)]))
	for e: Array in [["zurueck", -1], ["weiter", 1]]:
		b.add_child(Symbolknopf.neu(e[0], "", func() -> void:
			merk.monat = posmod(m + int(e[1]), 12)
			lw.zeige_ruhig(), Vector2(34, 30), 16.0))
	var d := _tagesbild(m)
	var g := graph(v, tagesreihen(d) if not d.is_empty() else [])
	stunden(g)
	g.gewaehlt = h
	if heute:
		g.marke = clampf(Spiel.zeit - 0.5, 0.0, 23.0)
	g.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	g.geklickt.connect(func(i: int) -> void:
		merk.stunde = i
		lw.zeige_ruhig())


func _stunde(v: VBoxContainer, m: int, h: int) -> void:
	block(v, Texte.t("lw.einsatz", [h])).add_child(Stil.text(Texte.t("lw.je_mwh_kopf"), "Klein"))
	var d := _tagesbild(m)
	var bild := Einsatz.new()
	bild.stunde = h
	bild.d = d
	v.add_child(bild)
	if d.is_empty():
		return
	var last := float(d.load[h])
	var fehlt := last - float(d.srv[h])
	zeile(v, "lw.bedarf", Texte.mw(last))
	if fehlt > 0.045:
		zeile(v, "lw.fehlt", Texte.mw(fehlt), Werte.ROT)
		var frei := 0.0
		for x: Dictionary in d.off[h] if d.off[h] != null else []:
			frei += maxf(0.0, float(x.c) - float(x.g))
		zeile(v, "lw.ursache", Texte.t("lw.ursache_netz" if frei > fehlt else "lw.ursache_werke"))


func _regeln(v: VBoxContainer) -> void:
	v.add_child(Stil.strich())
	for e: Array in [["bat", "brett.speicher", "brett.speicher_abend", "brett.speicher_not"], ["imp", "brett.import_regel", "brett.import_billig", "brett.import_not"]]:
		var h := Stil.reihe(12)
		var t := Stil.text(Texte.t(e[1]), "Fett")
		t.custom_minimum_size.x = 96
		h.add_child(t)
		var w := Wahlschiene.neu([[Texte.t(e[2]), "", true, Texte.t("lw.regel_%s_1" % e[0])], [Texte.t(e[3]), "", true, Texte.t("lw.regel_%s_0" % e[0])]], func(i: int) -> void: Spiel.setze_regel(e[0], 1 - i))
		w.wahl = 1 - int(Spiel.s.rule[e[0]])
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(w)
		v.add_child(h)
	_grenze(v)


## Kauf und Verkauf ueber die Grenze im letzten Monat
func _grenze(v: VBoxContainer) -> void:
	v.add_child(Stil.strich())
	var g: Dictionary = Spiel.stromhandel
	if not g.angeschlossen:
		block(v, Texte.t("lw.grenze"), Texte.t("lw.grenze_ohne"))
		var id := grenzort()
		if id:
			zeile(v, "lw.grenze_braucht", Texte.t("lw.grenze_110"))
			knopf(v, Texte.t("lw.karte"), "", lw.zur_karte.bind("ort", id))
		return
	block(v, Texte.t("lw.grenze"), Texte.t("lw.bis_mw", [Texte.mw_rund(g.grenze_mw)]))
	zeile(v, "lw.kauf", _menge(g.import_mwh, -float(g.kosten)))
	zeile(v, "lw.export", _menge(g.export_mwh, g.erloes))
	var e := float(g.erloes) - float(g.kosten)
	zeile(v, "lw.ertrag", Texte.geld_vz(e), geldton(e))


static func _menge(mwh: float, geld: float) -> String:
	if absf(geld) < 0.5 and mwh < 0.5:
		return "–"
	return Texte.t("lw.menge_geld", [Texte.tausend(mwh), Texte.geld_vz(geld)]) if mwh > 0.5 else Texte.geld_vz(geld)


static func grenzort() -> String:
	for id: String in Spiel.s.sites:
		if Spiel.ort(id).k == "grenz":
			return id
	return ""
