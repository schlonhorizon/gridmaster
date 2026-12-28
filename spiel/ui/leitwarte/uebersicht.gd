class_name SeiteUebersicht
extends Seite
## Reicht der Strom, heute und an sechs typischen Tagen? Daneben jeder Ort als kleine Kurve, darunter, was ansteht.

const BREIT := 900.0

var _bilder: Dictionary = {}
var _nr := -1


func baue() -> void:
	var liste := _naechstes()
	var schlimm := liste.any(func(e: Dictionary) -> bool: return e.ton == Werte.ROT)
	var o := kopf(Texte.t("lw.uebersicht"), Texte.t("lw.lage_schlecht" if schlimm else "lw.lage_gut" if liste.is_empty() else "lw.lage_mittel"), Werte.ROT if schlimm else Werte.LEISE)
	var netz := netzwahl(o)
	var b := _bild(merk.get("tag", ""), netz)
	var h := Stil.reihe(40)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.size_flags_stretch_ratio = 2.2
	add_child(h)
	_verlauf(h, b, netz)
	_orte(h, b)
	add_child(Stil.strich())
	block(self, Texte.t("lw.naechstes"))
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(r)
	if liste.is_empty():
		r.add_child(Stil.text(Texte.t("lw.nichts"), "Leise"))
		return
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 40)
	r.add_child(g)
	for e: Dictionary in liste:
		var z := Hinweis.neu(e)
		z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(z)


## Der gewaehlte Tag. Solange er gerechnet wird, bleibt das letzte Bild stehen.
func _bild(tag: String, netz: int) -> Dictionary:
	if _nr != Spiel.stand_nummer():
		_nr = Spiel.stand_nummer()
		_bilder.clear()
	if tag.is_empty() and netz < 0:
		merk.bild = {d = Spiel.d, tag = Strombild.form_heute(Spiel.d, Spiel.strom.nicht_an), tage = Spiel.strom.tage, reserve = Spiel.strom.reserve}
		return merk.bild
	var k := "%s|%d" % [tag, netz]
	if not _bilder.has(k):
		_bilder[k] = {}
		var nr := _nr
		Spiel.rechne_tagesbild(tag, netz, func(b: Dictionary) -> void:
			if nr == _nr:
				_bilder[k] = b
				if is_visible_in_tree():
					lw.zeige_ruhig())
	if not (_bilder[k] as Dictionary).is_empty():
		merk.bild = _bilder[k]
	return merk.get("bild", {d = Spiel.d, tag = Strombild.form_heute(Spiel.d, Spiel.strom.nicht_an), tage = Spiel.strom.tage, reserve = Spiel.strom.reserve})


func _verlauf(in_: Control, b: Dictionary, netz: int) -> void:
	var tag: String = merk.get("tag", "")
	var v := Stil.stapel(10)
	v.custom_minimum_size.x = BREIT
	in_.add_child(v)
	var o := block(v, Texte.t("lw.heute") if tag.is_empty() else "%s: %s" % [Texte.t("tage." + tag.left(2)), Texte.t("tage.wetter_" + tag[2])])
	if tag:
		o.add_child(Stil.knopf(Texte.t("lw.heute_zeigen"), func() -> void:
			merk.tag = ""
			lw.zeige_ruhig()))
	var s := Sechstage.neu(BREIT, b.tage, tag)
	if Brennstoff.gaswerke() and netz < 0:
		s.krise = Spiel.strom.krise
	s.gewaehlt.connect(func(t: String) -> void:
		merk.tag = "" if t == tag else t
		lw.zeige_ruhig())
	v.add_child(s)
	if summe(b.tag.last) <= 0.0:
		leer(v, "lw.noch_kein_strom")
		return
	var k := Tageskurve.neu(BREIT, 390.0)
	k.mit_jetzt = tag.is_empty()
	k.zeige_tag(b.tag, b.reserve)
	v.add_child(k)


## [{ort, reihe}], das Groesste zuerst
static func _reihen(d: Dictionary) -> Array:
	var l: Array = []
	for id: String in d.cust:
		var w := Spiel.ort(id)
		if not w.is_empty():
			l.append({ort = w, reihe = {art = "", werte = d.cust[id].s, farbe = Werte.STAEDTE if Spiel.art(w).g == "Wohnen" else Werte.INDUSTRIE, verbraucht = true}})
	for id: String in d.gen:
		var w := Spiel.ort(id)
		if not w.is_empty():
			var src := str(Spiel.art(w).get("src", "imp"))
			l.append({ort = w, reihe = {art = src, werte = (d.gen[id] as Array).map(func(x: float) -> float: return maxf(0.0, x)), farbe = Werte.QUELLE.get(src, Werte.LEISE)}})
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.reihe.werte as Array).max() > (b.reihe.werte as Array).max())
	return l


func _orte(in_: Control, b: Dictionary) -> void:
	var links := Stil.stapel(10)
	links.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	in_.add_child(links)
	var o := Stil.reihe(12)
	einteilung(o, Gruppen.ARTEN)
	links.add_child(o)
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	links.add_child(r)
	var v := Stil.stapel(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	var reihen := {}
	var orte: Array = []
	for e: Dictionary in _reihen(b.d):
		reihen[e.ort.id] = e.reihe
		orte.append(e.ort)
	var zu: Dictionary = merk.get_or_add("zu", {})
	for g: Dictionary in Gruppen.teile(orte, merk.get("gruppe", "feld")):
		var braucht := _leer()
		var liefert := _leer()
		for w: Dictionary in g.orte:
			var e: Dictionary = reihen[w.id]
			var ziel := braucht if e.has("verbraucht") else liefert
			for h in 24:
				ziel[h] += float(e.werte[h])
		var k: String = g.k
		var ist_zu: bool = zu.get(k, orte.size() > VIELE)
		var rechts: Array = []
		if braucht.max() > 0.02:
			rechts.append(Texte.t("lw.braucht_mw", [Texte.mw_rund(braucht.max())]))
		if liefert.max() > 0.02:
			rechts.append(Texte.t("lw.liefert_mw", [Texte.mw_rund(liefert.max())]))
		v.add_child(Klappkopf.neu(g.name, str(g.orte.size()), not ist_zu, func() -> void:
			zu[k] = not ist_zu
			lw.zeige_ruhig(), ", ".join(rechts)))
		if ist_zu:
			continue
		var f := HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 10)
		f.add_theme_constant_override("v_separation", 10)
		v.add_child(f)
		for w: Dictionary in g.orte:
			f.add_child(Ortskurve.neu(w.n, reihen[w.id], lw.zur_karte.bind("ort", w.id)))


static func _leer() -> Array[float]:
	var a: Array[float] = []
	a.resize(24)
	a.fill(0.0)
	return a


## Probleme von jetzt, dann was absehbar ist.
func _naechstes() -> Array:
	var l: Array = []
	for p: Dictionary in lw.probleme.liste:
		var e := p.duplicate()
		var hin: Callable = p.get("hin", Callable())
		e.hin = func() -> void:
			lw.leiste.oeffne("")
			if hin.is_valid():
				hin.call()
		l.append(e)
	var r := Spiel.reserve()
	var b := Spiel.schlimmste
	if r < -0.05 and float(b.bedarf) > 0.0 and not lw.probleme.liste.any(func(p: Dictionary) -> bool: return p.schluessel == "erzeugung"):
		l.append({symbol = "strom", ton = Werte.WARN, kopf = Texte.t("lw.fehlt_im", [Texte.mw(-r)]), text = Texte.t("lw.fehlt_im_abend" if Spiel.strom.tage.wib.status == "fehlt" else "lw.fehlt_im_text"), hin = func() -> void: lw.gehe("strom")})
	var krise := float(Spiel.strom.krise.reserve)
	if Brennstoff.gaswerke() and krise < -0.05 and krise < r - 0.05 and float(b.bedarf) > 0.0:
		l.append({symbol = "flamme", ton = Werte.WARN, kopf = Texte.t("lw.krise_fehlt", [Texte.mw(-krise)]), text = Texte.t("lw.krise_text"), hin = func() -> void: lw.gehe("rohstoffe", "gas")})
	for v: Dictionary in Spiel.s.get("liefervertraege", []):
		if int(v.rest_monate) <= 2 and not v.get("verlaengern", true):
			l.append({symbol = "brief", ton = Werte.WARN, kopf = Texte.t("meldung.liefervertrag_endet", [Texte.monat(posmod(int(v.get("ende_monat", 0)), 12))]), text = "%s, %s" % [v.get("name", ""), Texte.t("rohstoff." + str(v.roh))], hin = func() -> void: lw.gehe("rohstoffe", str(v.roh))})
	var warten: Array = []
	var genannt := 0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.wartet(w):
			warten.append(w)
			var rest := int(w.get("due", 0)) - int(Spiel.s.m)
			if int(w.get("due", 0)) > 0 and rest <= 6:
				genannt += 1
				l.append({symbol = "uhr", ton = Werte.ROT if rest < 3 else Werte.WARN, kopf = Texte.t("lw.frist", [w.n]), text = Texte.t("lw.frist_text", [Texte.monate(rest)]) if rest > 0 else Texte.t("lw.frist_jetzt"), hin = lw.zur_karte.bind("ort", id)})
	if warten.size() > genannt:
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
