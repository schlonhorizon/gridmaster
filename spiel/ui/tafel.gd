class_name Tafel
extends PanelContainer
## Zeigt, was gerade ausgewaehlt ist: Ort, Leitung oder Feld, und was man damit tun kann.

signal bauen_gewuenscht(art: String)

const BREITE := 292.0

var bed: Bedienung
var _v := Thema.stapel(7)
var _lebend: Array = []
var _takt := 0.0
var _dunkel: Label
var _kritisch_fuer := -1


func _ready() -> void:
	custom_minimum_size.x = BREITE
	add_child(_v)
	bed.auswahl_neu.connect(baue)
	Spiel.stand_neu.connect(baue)
	Spiel.rechnung_neu.connect(baue)
	visible = false


func _process(dt: float) -> void:
	_takt -= dt
	if visible and _takt <= 0.0:
		_takt = 0.2
		for e: Array in _lebend:
			(e[0] as Label).text = (e[1] as Callable).call()


func baue() -> void:
	Thema.leere(_v)
	_lebend.clear()
	_takt = 0.0
	var a := bed.auswahl
	if not a.is_empty() and ((a.art == "ort" and Spiel.ort(a.id).is_empty()) or (a.art == "linie" and Spiel.leitung(a.id).is_empty())):
		bed.auswahl = {}
		a = {}
	visible = not a.is_empty()
	if a.is_empty():
		return
	match a.art:
		"ort":
			_ort(Spiel.ort(a.id))
		"linie":
			_linie(Spiel.leitung(a.id))
		"feld":
			_feld(a.id)
	reset_size()


# ---------- Bausteine ----------
func _kopf(titel: String, unter: String = "") -> void:
	var h := Thema.reihe(8)
	var v := Thema.stapel(-1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Thema.text(titel, 18, 700, Thema.TINTE, true))
	if unter:
		v.add_child(Thema.text(unter, 13, 500, Thema.LEISE))
	h.add_child(v)
	var x := Thema.knopf("×", func() -> void: bed.waehle("", ""))
	x.custom_minimum_size = Vector2(30, 30)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.add_theme_stylebox_override("normal", Thema.kasten(Color.TRANSPARENT, 4, Vector2(4, 2)))
	x.add_theme_font_size_override("font_size", 20)
	h.add_child(x)
	_v.add_child(h)


func _zeile(k: String, w: String, farbe: Color = Thema.TINTE) -> void:
	_v.add_child(Thema.zeile(Texte.t(k), w, farbe))


func _live(k: String, f: Callable) -> void:
	var z := Thema.zeile(Texte.t(k), f.call())
	_lebend.append([z.get_node("Wert"), f])
	_v.add_child(z)


func _satz(t: String, farbe: Color = Thema.LEISE) -> Label:
	var l := Thema.text(t, 14, 500, farbe, true)
	l.custom_minimum_size.x = BREITE - 30.0
	_v.add_child(l)
	return l


## Erst fragen, dann abreissen.
func _abreissen(was: Dictionary) -> void:
	var b := Thema.knopf(Texte.t("knopf.abreissen"), Callable())
	b.pressed.connect(func() -> void:
		if b.has_meta("sicher"):
			bed.waehle("", "")
			Spiel.reisse_ab(was)
		else:
			b.set_meta("sicher", true)
			b.text = Texte.t("knopf.sicher")
			b.add_theme_color_override("font_color", Thema.ROT)
			b.add_theme_color_override("font_hover_color", Thema.ROT))
	_v.add_child(b)


func _im_bau(p: Dictionary, zurueck: bool) -> void:
	var trupps: int = Spiel.R.bautrupps(Spiel.s)
	var i := (Spiel.s.proj as Array).find(p)
	_satz(Texte.t("tafel.im_bau", [Texte.monate(int(p.left))]) if i < trupps else Texte.t("tafel.schlange", [i - trupps + 1]))
	if zurueck and int(p.m) == int(Spiel.s.m):
		_v.add_child(Thema.knopf(Texte.t("knopf.zurueck"), func() -> void:
			bed.waehle("", "")
			Spiel.nimm_zurueck(p)))


# ---------- Ort ----------
func _ort(w: Dictionary) -> void:
	var t := Spiel.art(w)
	var id: String = w.id
	_kopf(w.n, Texte.t("art." + w.k))
	match str(t.t):
		"c":
			if w.get("on", 0):
				_live("tafel.bedarf_jetzt", func() -> String: return Texte.mw(Spiel.zur_zeit(Spiel.d.cust[id].l)) if Spiel.d.cust.has(id) else "–")
				_live("tafel.bekommt", func() -> String: return Texte.mw(Spiel.zur_zeit(Spiel.d.cust[id].s)) if Spiel.d.cust.has(id) else "–")
			_zeile("tafel.bedarf_max", Texte.mw(Spiel.R.spitze(w)))
			_zeile("tafel.zahlt", Texte.t("tafel.euro", [int(w.get("pr", t.pr))]))
			if not w.get("on", 0) and float(w.get("b", 0.0)) > 0.0:
				_zeile("tafel.praemie", Texte.geld(Spiel.praemie(w)), Thema.GRUEN)
		"g":
			_zeile("tafel.leistung", Texte.mw(w.get("mw", t.get("mw", 0.0))))
			_live("tafel.liefert", func() -> String: return Texte.mw(Spiel.leistung(id)) if Spiel.d.gen.has(id) else Texte.t("tafel.nichts"))
			if w.get("q", 0.0):
				_zeile("tafel.wind" if t.src == "wind" else "tafel.sonne", Thema.guete(w.q))
			if w.k == "bat":
				_live("tafel.geladen", func() -> String: return _ladung(id))
			else:
				var k: float = Spiel.R.kosten_je_mwh(Spiel.s, w)
				_zeile("tafel.kosten", Texte.t("tafel.euro", [int(k)]) if k > 0.0 else Texte.t("tafel.keine_kosten"))
			if t.has("up"):
				_zeile("tafel.unterhalt", Texte.geld(t.up))
		"k":
			if t.has("tr"):
				_live("tafel.durch", func() -> String: return Texte.t("leitung.last", [Texte.mw(Spiel.zur_zeit(Spiel.d.tr[id]) if Spiel.d.tr.has(id) else 0.0), Texte.mw(Spiel.trafo_kapazitaet(w))]))
				if Spiel.d.tr.has(id):
					var m := 0.0
					for x: float in Spiel.d.tr[id]:
						m = maxf(m, x)
					_zeile("tafel.heute_max", Texte.mw(m), Thema.ROT if m > Spiel.trafo_kapazitaet(w) * 0.98 else Thema.TINTE)
		"n":
			_live("tafel.durch", func() -> String: return Merkzettel.zeile_ort(w)[0])
	var stufen: Array = []
	for v: Variant in t.lv:
		stufen.append(Texte.t("spannung.%d" % int(v)))
	_zeile("tafel.anschluss", Texte.t("tafel.und").join(stufen))
	if int(w.get("due", 0)) > 0:
		_zeile("tafel.frist", Texte.monate(maxi(0, int(w.due) - int(Spiel.s.m))), Thema.ROT if int(w.due) - int(Spiel.s.m) < 4 else Thema.TINTE)
	var p := Spiel.auftrag("site", id)
	if not p.is_empty():
		_im_bau(p, Spiel.leitungen_von(id).is_empty())
	if not Spiel.meins(w):
		_satz(Texte.t("tafel.fremd", [Spiel.felder()[w.f].n]))
		_v.add_child(Thema.knopf(Texte.t("knopf.feld"), func() -> void: bed.zeige("feld", w.f)))
		return
	_verbinden(w)
	if t.has("b") and w.st == "ok":
		_abreissen(w)


## Alle Speicher laden und entladen im Gleichschritt, darum gilt der gemeinsame Stand.
func _ladung(id: String) -> String:
	var mwh: float = Spiel.art(Spiel.ort(id)).get("mwh", 0.0)
	return Texte.t("leitung.last", [Texte.zahl(Spiel.zur_zeit(Spiel.d.soc) * mwh), Texte.t("brett.mwh", [int(mwh)])])


func _verbinden(w: Dictionary) -> void:
	var nah: Array = []
	for id: String in Spiel.s.sites:
		if id == w.id or not Spiel.meins(Spiel.ort(id)):
			continue
		var p := Spiel.plane(w.id, id)
		if p.has("d") and int(p.n) == 0:
			nah.append([float(p.d) - (6.0 if Spiel.art(Spiel.ort(id)).t == "k" else 0.0), id, p])
	nah.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if not Spiel.leitungen_von(w.id).is_empty() and Spiel.art(w).t != "k":
		nah = nah.slice(0, 2)
	if nah.is_empty() and not Spiel.leitungen_von(w.id).is_empty():
		return
	_v.add_child(Thema.strich())
	_v.add_child(Thema.text(Texte.t("tafel.verbinden"), 14, 700))
	if nah.is_empty():
		_satz(Texte.t("tafel.kein_partner"))
		_v.add_child(Thema.knopf(Texte.t("knopf.umspannwerk"), func() -> void: bauen_gewuenscht.emit("uw")))
		return
	for e: Array in nah.slice(0, 3):
		var p: Dictionary = e[2]
		var ziel: String = e[1]
		var u := "%s, %s, %s" % [Texte.t("spannung.%d" % p.v), Texte.km(p.d), Texte.geld(p.c)]
		var g: String = p.e
		var b := Thema.knopf2(Spiel.ort(ziel).n, Texte.grund(g) if g else u, func() -> void: bed.verbinde(w.id, ziel, p.v), false, not g.is_empty())
		_v.add_child(b)


# ---------- Leitung ----------
func _linie(l: Dictionary) -> void:
	var sp: Dictionary = Spiel.spannungen[int(l.v)]
	var id := int(l.id)
	_kopf(Merkzettel.name_linie(l), "%s, %s" % [Texte.t("spannung.%d" % int(l.v)), Texte.km(l.d)])
	var p := Spiel.auftrag("line", id)
	if Spiel.liegt(l):
		var f := Spiel.auftrag("fix", id)
		if not f.is_empty():
			_im_bau(f, false)
		elif l.st == "aus":
			var g: String = RegelnBauen.darf_reparieren(Spiel.s, l)
			_v.add_child(Thema.knopf2(Texte.t("knopf.reparieren"), Texte.grund(g) if g else "%s, %s" % [Texte.geld(RegelnBauen.reparaturkosten(l)), Texte.monate(1)], func() -> void: Spiel.repariere([id]), true, not g.is_empty()))
		else:
			_satz(Texte.t("leitung.liegt"), Thema.ROT)
		return
	if not p.is_empty():
		_im_bau(p, true)
		return
	_live("tafel.durch", func() -> String:
		var x := Spiel.leitung(id)
		return Texte.t("leitung.last", [Texte.mw(absf(Spiel.fluss(x))), Texte.mw(sp.cap)]) if not x.is_empty() else "")
	var m := Spiel.spitze_linie(l) / float(sp.cap)
	_zeile("tafel.heute_max", Texte.t("brett.prozent", [roundi(m * 100.0)]), Thema.ROT if m > 0.97 else Thema.TINTE)
	_zeile("tafel.verlust", Texte.t("brett.prozent", [Texte.zahl(float(l.d) * float(sp.loss) * 100.0)]))
	_dunkel = _satz(Texte.t("tafel.rechnet"))
	_kritisch_fuer = id
	Spiel.frage_kritisch([id], func(e: Dictionary) -> void:
		if _kritisch_fuer != id or not is_instance_valid(_dunkel):
			return
		var wer: Array = []
		for k: Variant in e:
			if int(k) == id:
				for i: String in e[k]:
					wer.append(Spiel.ort(i).get("n", i))
		_dunkel.text = Texte.t("tafel.hell") if wer.is_empty() else Texte.t("tafel.dunkel", [", ".join(wer)])
		_dunkel.add_theme_color_override("font_color", Thema.LEISE if wer.is_empty() else Thema.ROT))
	var q := Spiel.plane(l.a, l.b, int(l.v))
	if q.get("v", -1) == int(l.v) and int(q.n) < 2:
		var g: String = q.e
		_v.add_child(Thema.knopf2(Texte.t("tafel.zweite"), Texte.grund(g) if g else "%s, %s" % [Texte.geld(q.c), Texte.monate(int(q.mon))], func() -> void: bed.verbinde(l.a, l.b, int(l.v)), false, not g.is_empty()))
	_abreissen(l)


# ---------- Feld ----------
func _feld(id: String) -> void:
	var f: Dictionary = Spiel.felder()[id]
	_kopf(f.n)
	_satz(Texte.t("feld." + id) if Texte.gibt_es("feld." + id) else str(f.get("d", "")))
	for i: String in Spiel.s.sites:
		var w := Spiel.ort(i)
		if w.f == id:
			_v.add_child(Thema.zeile(w.n, Texte.mw(Spiel.R.spitze(w)) if Spiel.art(w).t == "c" else Texte.t("art." + w.k)))
	_zeile("tafel.wind", Thema.guete(Spiel.R.wind(f.x, f.z)))
	if Spiel.gehoert(id):
		return
	_v.add_child(Thema.strich())
	var c: Dictionary = f.cond
	var wert: float = RegelnBauen.bedingung_wert(Spiel.s, c)
	_zeile("tafel.bedingung", Texte.t("bedingung." + c.k, [int(c.v)]))
	_zeile("tafel.stand", Texte.t("kopf.von", [Texte.zahl(wert, 1 if c.k == "mw" else 0), int(c.v)]), Thema.GRUEN if wert >= float(c.v) else Thema.ROT)
	var g: String = Spiel.R.darf_feld(Spiel.s, id)
	_v.add_child(Thema.knopf2(Texte.t("knopf.freischalten"), Texte.grund(g) if g else Texte.geld(f.preis), func() -> void:
		if Spiel.kaufe_feld(id):
			bed.waehle("", "")
			bed.meldung.emit(Texte.t("meldung.feld", [f.n]), Thema.GRUEN), true, not g.is_empty()))
