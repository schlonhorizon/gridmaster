class_name Ortskarte
extends Zeigerkarte
## Kleine Karte direkt neben dem, was angeklickt ist: Leitung, Feld oder ein fremder Ort. Eigene Orte zeigt das Ortsfenster.
## Name und Monatsergebnis, Tageskurve, das Wichtigste in Worten und was man damit tun kann.

const BREIT := 236.0

var bed: Bedienung
var _auf := 0.0
var _alt := false
var _kurve: Graph
var _dunkel: Label
var _kritisch_fuer := -1
var _wer := ""
## Stelle auf dem Boden, an der die Karte eines Gebiets haengt
var _punkt := Vector2.ZERO


func _ready() -> void:
	bed.auswahl_neu.connect(baue)
	Spiel.stand_neu.connect(_veraltet)
	Spiel.rechnung_neu.connect(_veraltet)
	visible = false


func baue() -> void:
	Stil.leere(inhalt)
	_kurve = null
	_dunkel = null
	bed.vorschlaege = []
	var a := bed.auswahl
	if not a.is_empty() and ((a.art == "ort" and Spiel.ort(a.id).is_empty()) or (a.art == "linie" and Spiel.leitung(a.id).is_empty())):
		bed.auswahl = {}
		a = {}
	visible = not a.is_empty() and not Ortsfenster.zustaendig(a)
	if str(a) != _wer:
		_wer = str(a)
		_auf = 0.0
		## Ein Gebiet ist oft groesser als das Bild. Die Karte steht deshalb dort, wo geklickt wurde, nicht in der Mitte.
		if a.get("art", "") == "feld":
			var f: Dictionary = Spiel.felder()[a.id]
			_punkt = bed.boden if Spiel.feld_bei(bed.boden.x, bed.boden.y) == a.id else Vector2(f.x, f.z)
	if not visible:
		return
	inhalt.custom_minimum_size.x = BREIT
	match str(a.art):
		"ort":
			_fremd(Spiel.ort(a.id))
		"linie":
			_linie(Spiel.leitung(a.id))
		"feld":
			_feld(a.id)


## Mitte im Bild und Abstand, den die Karte halten soll.
func _stelle_im_bild() -> Array:
	var a := bed.auswahl
	match str(a.art):
		"ort":
			var w := Spiel.ort(a.id)
			return [bed.ort_im_bild(w) - Vector2(0, 14.0 * (1.0 - bed.kamera.plan)), clampf(float(Spiel.art(w).r) * bed.kamera.massstab() * 0.9, 22.0, 190.0) if bed.kamera.plan < 0.5 else 26.0]
		"linie":
			var v := bed.linie_im_bild(Spiel.leitung(a.id))
			return [size * 0.5, 0.0] if v.is_empty() else [v[v.size() >> 1], 14.0]
	return [bed.im_bild(_punkt.x, _punkt.y), 40.0]


## Nicht zwischen Druecken und Loslassen neu bauen, sonst geht der Klick verloren.
func _veraltet() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and visible and bed.auswahl_da():
		_alt = true
	else:
		baue()


func folge(dt: float, belegt: Array[Rect2]) -> void:
	if _alt and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_alt = false
		baue()
	if not visible or bed.auswahl.is_empty():
		return
	_auf = lerpf(_auf, 1.0, Stil.weich(dt)) if _auf < 0.997 else 1.0
	modulate.a = _auf
	if _kurve:
		_kurve.marke = clampf(Spiel.zeit - 0.5, 0.0, 23.0)
	var p := _stelle_im_bild()
	stelle(p[0], p[1], belegt)
	## Weggeschoben: die Karte wartet, bis der Ort wieder im Bild ist.
	if not Rect2(Vector2.ZERO, get_viewport_rect().size).grow(minf(float(p[1]), 60.0)).has_point(p[0]):
		position = Vector2(-9999, 0)


# ---------- Bausteine ----------
func _kopf(titel: String, rechts: String = "", ton: Color = Werte.TEXT, unter: String = "") -> void:
	var h := Stil.reihe(14)
	var n := Stil.text(titel, "Zahl")
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	if rechts:
		var r := Stil.text(rechts, "Fett", ton)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		Tipp.an(r, Texte.t("ort.im_monat"))
		h.add_child(r)
	inhalt.add_child(h)
	if unter:
		inhalt.add_child(Stil.text(unter, "Klein"))


func _satz(t: String, art: String = "Leise", ton: Color = Color.TRANSPARENT) -> Label:
	var l := Stil.text(t, art, ton, BREIT)
	inhalt.add_child(l)
	return l


func _zeile(k: String, w: Variant, ton: Color = Werte.TEXT, tipp: Variant = "") -> void:
	inhalt.add_child(Zeile.neu(Texte.t(k), w, ton, tipp))


func _kurven(reihen: Array) -> void:
	_kurve = Graph.neu(54)
	_kurve.klein = true
	_kurve.reihen = reihen
	_kurve.x_lang = func(i: int) -> String: return Texte.t("ort.uhr", [i])
	_kurve.y_text = func(v: float) -> String: return Texte.mw(v)
	inhalt.add_child(_kurve)


func _knopf(t: String, grund: String, tat: Callable, haupt: bool = false) -> void:
	var b := Stil.knopf(t, tat, "KnopfHaupt" if haupt else "")
	b.disabled = not grund.is_empty()
	if grund:
		Tipp.an(b, Texte.grund(grund))
	inhalt.add_child(b)


## Erst fragen, dann abreissen.
func _abreissen(was: Dictionary) -> void:
	if Spiel.planung.an and was.has("a"):
		var weg := Spiel.planung.abriss().has(int(was.id))
		_knopf(Texte.t("planen.behalten" if weg else "planen.abriss"), "", func() -> void:
			Spiel.planung.merke_abriss(int(was.id))
			baue())
		return
	var h := Stil.reihe(4)
	h.alignment = BoxContainer.ALIGNMENT_END
	var ja := Stil.knopf(Texte.t("knopf.sicher"), func() -> void:
		bed.waehle("", "")
		Spiel.reisse_ab(was))
	ja.add_theme_color_override("font_color", Werte.ROT)
	ja.add_theme_color_override("font_hover_color", Werte.ROT)
	ja.visible = false
	ja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ja)
	var b := Symbolknopf.neu("abriss", Texte.t("knopf.abreissen"), func() -> void: ja.visible = not ja.visible, Vector2(34, 34), 20.0)
	h.add_child(b)
	## Neben dem letzten Knopf ist Platz, sonst eine eigene Zeile.
	var davor := inhalt.get_child(-1)
	if davor is Button:
		inhalt.remove_child(davor)
		(davor as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(davor)
		h.move_child(davor, 0)
		b.pressed.connect(func() -> void: davor.visible = not ja.visible)
	inhalt.add_child(h)


## Ein Text, der mit der Uhr laeuft.
static func laufend(l: Label, f: Callable) -> void:
	l.text = f.call()
	var u := Timer.new()
	u.wait_time = 0.2
	u.autostart = true
	u.timeout.connect(func() -> void: l.text = f.call())
	l.add_child(u)


## Alles, was man selbst gebaut hat, auch waehrend daran gebaut wird. Nach der Einfuehrung auch das Kraftwerk vom Anfang.
static func abreissbar(w: Dictionary) -> bool:
	var t := Spiel.art(w)
	return Spiel.meins(w) and (t.has("b") or t.t == "g" and not Begleiter.fuehrt()) and not t.get("priv", 0)


## Nach zwei Modernisierungen ist Schluss, dann bleibt nur der Abriss.
static func ausgedient(w: Dictionary) -> bool:
	return Spiel.r2() and Spiel.art(w).t == "g" and abreissbar(w) and int(Spiel.R.zustand(Spiel.s, w).get("mod", 0)) >= 2


## Was an diesem Ort gerade gebaut, modernisiert oder ausgebaut wird, sonst leer
static func auftrag_an(id: String) -> Dictionary:
	for was: String in ["site", "mod", "ausbau", "park_bau"]:
		var p := Spiel.auftrag(was, id)
		if not p.is_empty():
			return p
	return {}


static func bau_satz(p: Dictionary) -> String:
	var trupps: int = Spiel.R.bautrupps(Spiel.s)
	var i := (Spiel.s.proj as Array).find(p)
	return Texte.t("ort.im_bau", [Texte.monate(int(p.left))]) if i < trupps else Texte.t("ort.schlange", [i - trupps + 1])


func _im_bau(p: Dictionary, zurueck: bool) -> void:
	_satz(bau_satz(p))
	if zurueck and int(p.m) == int(Spiel.s.m):
		_knopf(Texte.t("knopf.zurueck"), "", func() -> void:
			bed.waehle("", "")
			Spiel.nimm_zurueck(p))


## Ein Ort in einem Gebiet, das einem noch nicht gehoert
func _fremd(w: Dictionary) -> void:
	_kopf(w.n)
	_satz(Texte.t("ort.fremd", [Spiel.felder()[w.f].n]))
	_knopf(Texte.t("knopf.feld"), "", func() -> void: bed.zeige("feld", w.f))


# ---------- Leitung ----------
func _linie(l: Dictionary) -> void:
	var id := int(l.id)
	_kopf(Merkzettel.name_linie(l), "", Werte.TEXT, Texte.t("leitung.plan2", [Texte.t("spannung.%d" % int(l.v)) + ("" if Leitungsart.von(l) == Leitungsart.EINFACH else ", " + Texte.t("leitungsart.%d" % Leitungsart.von(l))), Texte.km(l.d)]))
	var p := Spiel.auftrag("line", id)
	if Spiel.liegt(l):
		_satz(Texte.t("leitung.halb" if Spiel.halb(l) else "leitung.liegt"), "Fett", Werte.WARN if Spiel.halb(l) else Werte.ROT)
		var r := Spiel.reparatur(l)
		var f := Spiel.auftrag("fix", id)
		if not f.is_empty():
			_im_bau(f, true)
			_abreissen(l)
			return
		if r.grund:
			_satz(Texte.grund(r.grund))
		if not r.laeuft:
			_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.reparieren"), Texte.geld(r.preis)]), r.grund, func() -> void: Spiel.repariere([id]), true)
		_umhaengen(l)
		_abreissen(l)
		return
	if not p.is_empty():
		_im_bau(p, true)
		_abreissen(l)
		return
	var reihe := Spiel.reihe_linie(id).map(func(x: float) -> float: return absf(x))
	if not reihe.is_empty():
		_kurven([{name = "", werte = reihe, ton = Werte.LEISE, art = "flaeche"}])
	var satz := _satz("")
	laufend(satz, func() -> String:
		var x := Spiel.leitung(id)
		return Texte.t("ort.von", [Texte.zahl(absf(Spiel.fluss(x))), Texte.mw_rund(Spiel.kapazitaet(x))]) if not x.is_empty() else "")
	if Spiel.kommt_weg(id):
		_satz(Texte.t("planen.kommt_weg"), "Fett", Werte.WARN)
		_abreissen(l)
		return
	var m := Spiel.spitze_linie(l) / Spiel.kapazitaet(l)
	if m > 0.8:
		_satz(Texte.t("ort.voll" if m > 0.97 else "ort.fast_voll"), "Fett", Werte.ROT if m > 0.97 else Werte.WARN)
	if l.get("verstaerkt", 0):
		_satz(Texte.t("ort.sturmfest"), "Leise")
	_dunkel = _satz("")
	_dunkel.visible = false
	_kritisch_fuer = id
	Spiel.frage_kritisch([id], func(e: Dictionary) -> void:
		if _kritisch_fuer != id or not is_instance_valid(_dunkel):
			return
		var wer: Array = []
		for k: Variant in e:
			if int(k) == id:
				for i: String in e[k]:
					wer.append(Spiel.ort(i).get("n", i))
		if not wer.is_empty():
			_dunkel.visible = true
			_dunkel.text = Texte.t("ort.dunkel", [", ".join(wer.slice(0, 3)) + (" " + Texte.t("problem.weitere", [wer.size() - 3]) if wer.size() > 3 else "")])
			_dunkel.add_theme_color_override("font_color", Werte.WARN))
	var nach := Spiel.auftrag("line_sys2", id)
	if not nach.is_empty():
		_satz(Texte.t("leitung.plan2", [Texte.t("entlastung.zweites_system"), _klein(bau_satz(nach))]))
	## Eine zweite Leitung daneben ist eine eigene, sie entlastet erst, wenn sie steht.
	for x: Dictionary in Spiel.s.lines:
		if x.st == "bau" and int(x.id) != id and x.a in [l.a, l.b] and x.b in [l.a, l.b]:
			_satz(Texte.t("leitung.plan2", [Texte.t("entlastung.parallel_leitung"), _klein(bau_satz(Spiel.auftrag("line", int(x.id))))]))
	var vor := Stil.stapel(6)
	vor.visible = false
	inhalt.add_child(vor)
	if m > 0.8 and Ideen.an("entlastung"):
		Spiel.nebenher(func(k: Dictionary) -> Array:
			for x: Dictionary in k.lines:
				if int(x.id) == id:
					return Spiel.R.entlastung(k, x)
			return [], func(e: Array) -> void:
				if is_instance_valid(vor) and vor.is_inside_tree():
					_vorschlaege(vor, id, e))
	var q := Spiel.plane(l.a, l.b, int(l.v))
	if m <= 0.8 and q.get("v", -1) == int(l.v) and int(q.n) < 2:
		_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.zweite"), Texte.geld(q.c)]), q.e, func() -> void: bed.verbinde(l.a, l.b, int(l.v)))
	if m <= 0.8 and Spiel.r2() and not l.get("verstaerkt", 0) and int(Spiel.s.m) >= 5:
		_knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.sturmfest"), Texte.geld(Spiel.R.verstaerken_kosten(Spiel.s, l))]), Spiel.R.darf_verstaerken(Spiel.s, l), func() -> void: Spiel.verstaerke(id))
	_umhaengen(l)
	_abreissen(l)


## Ein Ende an einen anderen Ort haengen: Ende waehlen, dann auf der Karte das neue Ziel anklicken
func _umhaengen(l: Dictionary) -> void:
	if not Spiel.r2() or Spiel.planung.an or Begleiter.fuehrt():
		return
	var id := int(l.id)
	var neu := Spiel.ersatz_fuer(id)
	if not neu.is_empty():
		_satz(Texte.t("umhaengen.laeuft", [_klein(bau_satz(neu))]), "Fett", Werte.GUT)
		return
	_satz(Texte.t("umhaengen.ende"))
	var h := Stil.stapel(6)
	for ort: String in [l.a, l.b]:
		var b := Stil.knopf(Spiel.ort(ort).get("n", ort), func() -> void:
			bed.waehle("", "")
			bed.bauen.fass_ende(id, ort))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		Tipp.an(b, Spiel.ort(ort).get("n", ort))
		h.add_child(b)
	inhalt.add_child(h)


## Im Satz nach einem Komma geht es klein weiter.
static func _klein(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


static func _bestellt(a: String, b: String, v: int) -> bool:
	return (Spiel.s.lines as Array).any(func(x: Dictionary) -> bool: return x.st == "bau" and int(x.v) == v and x.a in [a, b] and x.b in [a, b])


## Bis zu drei Wege, die Leitung zu entlasten. Dieselbe Nummer steht auf der Karte.
func _vorschlaege(hin: Control, id: int, liste: Array) -> void:
	var l := Spiel.leitung(id)
	## Nachruesten und Verstaerken gehen nur sofort, nicht als Teil eines Plans.
	liste = liste.filter(func(e: Dictionary) -> bool: return not Spiel.planung.an or not e.art in ["zweites_system", "verstaerken"])
	## Was schon bestellt ist, wird nicht noch einmal vorgeschlagen.
	if not Spiel.auftrag("line_sys2", id).is_empty():
		liste = liste.filter(func(e: Dictionary) -> bool: return e.art != "zweites_system")
	liste = liste.filter(func(e: Dictionary) -> bool: return not (e.get("leitungen", []) as Array).any(func(x: Dictionary) -> bool: return _bestellt(x.a, x.b, int(x.v))))
	if l.is_empty() or liste.is_empty():
		return
	hin.visible = true
	hin.add_child(Stil.text(Texte.t("entlastung.titel"), "Klein"))
	var stellen: Array = []
	for e: Dictionary in liste:
		var preis := float(e.kosten)
		var grund := ""
		var tat: Callable
		var alle: Array = [{a = e.a, b = e.b}]
		var danach := Texte.t("entlastung.danach", [roundi(float(e.nachher) * 100.0)])
		match str(e.art):
			"zweites_system":
				grund = Spiel.zahlbar(preis)
				tat = func() -> void: Spiel.ruste_nach(l)
			"verstaerken":
				grund = Spiel.R.darf_verstaerken(Spiel.s, l)
				tat = func() -> void: Spiel.verstaerke(id)
			_:
				var v := 1 if e.art == "hochspannung_anbinden" else int(l.v) + (1 if e.art == "spannung_hoch" else 0)
				var q := Spiel.plane(e.a, e.b, v)
				grund = Spiel.planung.ohne_geld(str(q.get("e", "")))
				## Manchmal braucht es mehrere Leitungen, dann kommen alle zusammen.
				alle = e.get("leitungen", alle)
				if alle.size() > 1:
					if not grund:
						grund = Spiel.planung.ohne_geld(Spiel.zahlbar(preis))
				else:
					preis = float(q.get("c", preis))
				tat = func() -> void:
					for x: Dictionary in alle:
						if not bed.verbinde(x.a, x.b, v):
							return
		## Was die Leitung selbst betrifft, ist schon gewaehlt und braucht keinen eigenen Strich.
		var striche: Array = []
		for x: Dictionary in alle:
			if not x.a in [l.a, l.b] or not x.b in [l.a, l.b]:
				striche.append([x.a, x.b])
		stellen.append(striche)
		var name_ := Texte.t("entlastung." + str(e.art), [", ".join(alle.map(func(x: Dictionary) -> String: return Spiel.ort(x.b).get("n", ""))), Texte.t("spannung.%d" % mini(2, int(l.v) + 1))])
		var b := Stil.knopf(Texte.t("entlastung.knopf", [stellen.size(), name_, Texte.geld(preis), danach]), tat)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = BREIT
		b.disabled = not grund.is_empty()
		if grund:
			Tipp.an(b, Texte.grund(grund))
		hin.add_child(b)
	bed.vorschlaege = stellen


# ---------- Feld ----------
func _feld(id: String) -> void:
	var f: Dictionary = Spiel.felder()[id]
	_kopf(f.n)
	if Texte.gibt_es("feld." + id):
		_satz(Texte.t("feld." + id))
	for i: String in Spiel.s.sites:
		var w := Spiel.ort(i)
		if w.f == id and Spiel.art(w).t != "n":
			inhalt.add_child(Zeile.neu(w.n, Texte.mw_rund(Spiel.R.spitze(w)) if Spiel.art(w).t == "c" else ""))
	_zeile("tafel.wind", Texte.guete(Spiel.R.wind(f.x, f.z)))
	var roh := Merkzettel.vorkommen_in(id)
	for r: String in roh:
		inhalt.add_child(Zeile.neu(Texte.t("feld.vorkommen") if r == roh[0] else "", Texte.t("rohstoff." + r)))
	if Merkzettel.hat_grenze(id):
		_zeile("feld.grenze", Texte.t("ort.grenze"))
		_zeile("lw.grenze_braucht", Texte.t("feld.grenze_110"))
	if Spiel.gehoert(id):
		return
	var c: Dictionary = f.cond
	var wert: float = RegelnBauen.bedingung_wert(Spiel.s, c)
	if wert < float(c.v):
		inhalt.add_child(Zeile.neu(Texte.t("bedingung." + c.k, [int(c.v)]), Texte.t("ecke.von", [Texte.zahl(wert, 1 if c.k == "mw" else 0), int(c.v)]), Werte.WARN))
	var g: String = Spiel.R.darf_feld(Spiel.s, id)
	_knopf(Texte.t("feld.kaufen", [Texte.geld(f.preis)]), g, func() -> void:
		if Spiel.kaufe_feld(id):
			bed.waehle("", "")
			bed.meldung.emit(Texte.t("meldung.feld", [f.n]), Werte.GUT), true)
