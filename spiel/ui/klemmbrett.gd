class_name Klemmbrett
extends Fenster
## Schlichte Uebersicht: Geld, Kraftwerke, Netz, Kunden, Baustellen.

const REITER := ["geld", "werke", "netz", "kunden", "bau"]
const BREITE := 900.0

var bed: Bedienung
var reiter := "geld"
var _seite: VBoxContainer
var _stunde := -1
var _kritisch: Dictionary = {}
var _kritisch_nr := -1


func _ready() -> void:
	super()
	Spiel.rechnung_neu.connect(func() -> void:
		if visible:
			_baue())


func zeige(r: String = "") -> void:
	if r:
		reiter = r
	_stunde = int(Spiel.zeit) % 24
	oeffne(BREITE, 0.4)
	_baue()


func _baue() -> void:
	Thema.leere(inhalt)
	var h := Thema.reihe(4)
	for r: String in REITER:
		var b := Thema.knopf(Texte.t("brett." + r), func() -> void:
			reiter = r
			_baue())
		if r == reiter:
			for z: String in ["normal", "hover"]:
				b.add_theme_stylebox_override(z, Thema.kasten(Thema.TINTE, 4, Vector2(14, 7)))
			for z: String in ["font_color", "font_hover_color"]:
				b.add_theme_color_override(z, Thema.KARTE)
		h.add_child(b)
	var frei := Control.new()
	frei.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frei.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(frei)
	h.add_child(Thema.knopf(Texte.t("knopf.schliessen"), schliesse))
	inhalt.add_child(h)
	var rolle := ScrollContainer.new()
	rolle.custom_minimum_size = Vector2(BREITE - 46.0, 560)
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(rolle)
	_seite = Thema.stapel(8)
	_seite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rand := MarginContainer.new()
	rand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand.add_theme_constant_override("margin_right", 12)
	rand.add_child(_seite)
	rolle.add_child(rand)
	match reiter:
		"geld":
			_geld()
		"werke":
			_werke()
		"netz":
			_netz()
		"kunden":
			_kunden()
		"bau":
			_bau()


# ---------- Tabelle ----------
## breiten: Anteil je Spalte, 0 = so breit wie noetig
func _tabelle(kopf: Array, breiten: Array) -> Callable:
	var v := Thema.stapel(0)
	_seite.add_child(v)
	var zeile := func(werte: Array, ist_kopf: bool = false, tat: Callable = Callable()) -> void:
		var p := PanelContainer.new()
		var s := Thema.kasten(Color.TRANSPARENT, 0, Vector2(8, 6))
		s.border_color = Thema.LINIE
		s.border_width_bottom = 1
		p.add_theme_stylebox_override("panel", s)
		var r := Thema.reihe(10)
		p.add_child(r)
		for i in werte.size():
			var w: Variant = werte[i]
			var c: Control
			if w is Control:
				c = w
			else:
				var e: Array = w if w is Array else [w, Thema.LEISE if ist_kopf else Thema.TINTE]
				c = Thema.text(str(e[0]), 13 if ist_kopf else 14, 600 if ist_kopf or i == 0 else 500, e[1])
				(c as Label).clip_text = true
				(c as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				if i > 0:
					(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c.size_flags_stretch_ratio = breiten[i]
			c.custom_minimum_size.x = 1
			r.add_child(c)
		if tat.is_valid():
			p.mouse_filter = Control.MOUSE_FILTER_PASS
			p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var hell := s.duplicate() as StyleBoxFlat
			hell.bg_color = Color("#ffeec2")
			p.mouse_entered.connect(func() -> void: p.add_theme_stylebox_override("panel", hell))
			p.mouse_exited.connect(func() -> void: p.add_theme_stylebox_override("panel", s))
			p.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					schliesse()
					tat.call())
		v.add_child(p)
	if not kopf.is_empty():
		zeile.call(kopf, true)
	return zeile


func _titel(t: String) -> void:
	_seite.add_child(Thema.text(t, 16, 700))


func _text(t: String) -> void:
	_seite.add_child(Thema.text(t, 14, 500, Thema.LEISE, true))


func _zum_ort(id: String) -> Callable:
	return func() -> void: bed.zeige("ort", id)


static func _summe(a: Array) -> float:
	var s := 0.0
	for v: float in a:
		s += v
	return s


# ---------- Geld ----------
func _geld() -> void:
	var d := Spiel.d
	var z := _tabelle([], [3.0, 2.0, 1.5])
	var ein: Array = []
	for id: String in d.cust:
		var w := Spiel.ort(id)
		var mwh := _summe(d.cust[id].s) * 30.0
		var preis := float(w.get("pr", Spiel.art(w).pr))
		ein.append([w.n, Texte.t("brett.kunde", [roundi(mwh), int(preis)]), mwh * preis / 1000.0])
	ein.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	if ein.size() > 7:
		var rest := 0.0
		for e: Array in ein.slice(6):
			rest += e[2]
		var n := ein.size() - 6
		ein = ein.slice(0, 6)
		ein.append([Texte.t("brett.weitere", [n]), "", rest])
	if d.expr > 0.5:
		ein.append([Texte.t("brett.export"), Texte.t("brett.mwh", [roundi(_summe(d.exp) * 30.0)]), d.expr])
	for q: String in d.fuel:
		if float(d.fuel[q]) > 0.05:
			ein.append([Texte.t("brett.brennstoff", [Texte.t("quelle." + q)]), Texte.t("brett.mwh", [roundi(_summe(d[q]) * 30.0)]), -float(d.fuel[q])])
	for e: Array in [["impc", "brett.import"], ["ppa", "brett.fremd"], ["lossc", "brett.verluste"], ["comp", "brett.ausfall"]]:
		if float(d[e[0]]) > 0.5:
			ein.append([Texte.t(e[1]), "", -float(d[e[0]])])
	var raten := 0.0
	for l: Dictionary in Spiel.s.loans:
		raten += float(l.c)
	var unterhalt := 0.0
	for id: String in Spiel.s.sites:
		if Spiel.ort(id).st == "ok":
			unterhalt += float(Spiel.art(Spiel.ort(id)).get("up", 0.0))
	ein.append([Texte.t("brett.unterhalt"), "", -unterhalt])
	ein.append([Texte.t("brett.verwaltung"), "", -(RegelnDaten.fixkosten(Spiel.s) - unterhalt - raten)])
	if raten > 0.0:
		ein.append([Texte.t("brett.raten"), Texte.t("zeit.monat_n", [int(Spiel.s.loans[-1].n)]), -raten])
	for e: Array in ein:
		z.call([e[0], [e[1], Thema.LEISE], [Texte.geld_vz(e[2]), Thema.GRUEN if e[2] >= 0.0 else Thema.ROT]])
	var s := Thema.reihe(10)
	var a := Thema.text(Texte.t("brett.ergebnis"), 18, 700)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(a)
	s.add_child(Thema.text(Texte.geld_vz(Spiel.ergebnis), 18, 700, Thema.GRUEN if Spiel.ergebnis >= 0.0 else Thema.ROT))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_child(s)
	_seite.add_child(m)
	var summe: float = RegelnBauen.kreditsumme(Spiel.s)
	var voll: bool = (Spiel.s.loans as Array).size() >= (4 if Spiel.hat("bank") else 2)
	_seite.add_child(Thema.knopf2(Texte.t("brett.kredit"), Texte.t("brett.kredit_text", [Texte.geld(summe), Texte.geld(summe / 20.0)]), func() -> void: Spiel.kredit(), false, voll))


# ---------- Kraftwerke ----------
func _werke() -> void:
	var kopf := Thema.text(Texte.t("brett.merit", [_stunde]), 16, 700)
	_seite.add_child(kopf)
	_text(Texte.t("brett.merit_text"))
	var bild := Meritbild.new()
	bild.stunde = _stunde
	_seite.add_child(bild)
	var reg := HSlider.new()
	reg.max_value = 23
	reg.value = _stunde
	reg.custom_minimum_size.y = 24
	reg.value_changed.connect(func(v: float) -> void:
		_stunde = int(v)
		bild.stunde = _stunde
		bild.queue_redraw()
		kopf.text = Texte.t("brett.merit", [_stunde]))
	_seite.add_child(reg)
	var z := _tabelle([Texte.t("brett.werk"), Texte.t("brett.leistung"), Texte.t("brett.last"), Texte.t("brett.kosten_kopf"), Texte.t("brett.unterhalt_kopf")], [3.0, 1.3, 1.5, 1.3, 1.5])
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var t := Spiel.art(w)
		if t.t != "g" or not Spiel.meins(w):
			continue
		var kann := float(w.get("mw", t.get("mw", 0.0)))
		var last: Array = [Texte.t("brett.ohne"), Thema.ROT]
		if w.st == "bau":
			last = [Texte.t("leitung.bau"), Thema.LEISE]
		elif Spiel.d.gen.has(id):
			var summe := 0.0
			for v: float in Spiel.d.gen[id]:
				summe += maxf(0.0, v)
			last = [Texte.t("brett.prozent", [roundi(summe / 24.0 / maxf(0.01, kann) * 100.0)]), Thema.TINTE]
		var k: float = 0.0 if w.k == "bat" else Spiel.R.kosten_je_mwh(Spiel.s, w)
		z.call([w.n, Texte.mw(kann), last, Texte.t("brett.kosten", [int(k)]), Texte.geld(t.get("up", 0.0))], false, _zum_ort(id))
	_regeln()
	_titel(Texte.t("brett.preise"))
	for q: String in ["gas", "kohle"]:
		var r := Thema.reihe(12)
		var fest: bool = Spiel.s.vt.has(q)
		var preis := int(RegelnDaten.brennstoff_preis(Spiel.s, q))
		var l := Thema.text(Texte.t("brett.preis_fest", [Texte.t("quelle." + q), preis, Texte.monate(int(Spiel.s.vt[q].n))]) if fest else Texte.t("brett.preis", [Texte.t("quelle." + q), preis]), 14, 600)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		if not fest:
			var darf := Spiel.hat("vertrag")
			var b := Thema.knopf(Texte.t("brett.vertrag", [RegelnLand.js_round(float(Spiel.s.px[q]) * 1.06)]) if darf else Texte.t("brett.vertrag_fehlt"), func() -> void: Spiel.vertrag(q))
			b.disabled = not darf
			r.add_child(b)
		_seite.add_child(r)


## Wie Speicher und Import arbeiten.
func _regeln() -> void:
	var r := Thema.reihe(24)
	for e: Array in [["bat", "brett.speicher", "brett.speicher_abend", "brett.speicher_not"], ["imp", "brett.import_regel", "brett.import_billig", "brett.import_not"]]:
		var v := Thema.stapel(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Thema.text(Texte.t(e[1]), 16, 700))
		var h := Thema.reihe(4)
		for w: int in [1, 0]:
			var an: bool = int(Spiel.s.rule[e[0]]) == w
			var b := Thema.knopf(Texte.t(e[2] if w == 1 else e[3]), func() -> void: Spiel.setze_regel(e[0], w), an)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(b)
		v.add_child(h)
		r.add_child(v)
	_seite.add_child(r)


# ---------- Netz ----------
func _netz() -> void:
	var linien: Array = (Spiel.s.lines as Array).duplicate()
	if linien.is_empty():
		_text(Texte.t("brett.keine_leitung"))
		return
	if _kritisch_nr != Spiel.stand_nummer():
		_kritisch_nr = Spiel.stand_nummer()
		_kritisch = {}
		var nr := _kritisch_nr
		Spiel.frage_kritisch([], func(e: Dictionary) -> void:
			if nr == _kritisch_nr:
				_kritisch = {fertig = true}
				for k: Variant in e:
					_kritisch[int(k)] = e[k]
				if visible and reiter == "netz":
					_baue())
	linien.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Spiel.spitze_linie(a) / Spiel.kapazitaet(a) > Spiel.spitze_linie(b) / Spiel.kapazitaet(b))
	var z := _tabelle([Texte.t("brett.leitung"), Texte.t("brett.spannung"), Texte.t("brett.auslastung"), Texte.t("brett.dunkel")], [3.4, 1.0, 1.4, 3.0])
	for l: Dictionary in linien:
		var id := int(l.id)
		var m := Spiel.spitze_linie(l) / Spiel.kapazitaet(l)
		var last: Array = [Texte.t("brett.prozent", [roundi(m * 100.0)]), Thema.ROT if m > 0.97 else Thema.TINTE]
		if Spiel.liegt(l):
			last = [Texte.t("leitung.liegt"), Thema.ROT]
		elif l.st == "bau":
			last = [Texte.t("leitung.bau"), Thema.LEISE]
		var dunkel: Array = [Texte.t("tafel.rechnet"), Thema.LEISE]
		if _kritisch.has("fertig"):
			var wer: Array = _kritisch.get(id, [])
			if wer.is_empty():
				dunkel = [Texte.t("brett.niemand"), Thema.LEISE]
			else:
				var namen: Array = []
				for i: String in wer.slice(0, 3):
					namen.append(Spiel.ort(i).n)
				if wer.size() > 3:
					namen.append(Texte.t("problem.weitere", [wer.size() - 3]))
				dunkel = [", ".join(namen), Thema.ROT]
		z.call([Merkzettel.name_linie(l), Texte.t("spannung.%d" % int(l.v)), last, dunkel], false, func() -> void: bed.zeige("linie", id))


# ---------- Kunden ----------
func _kunden() -> void:
	for g: String in ["Wohnen", "Gewerbe", "Industrie"]:
		var alle: Array = []
		var am_netz := 0
		for id: String in Spiel.s.sites:
			var w := Spiel.ort(id)
			if Spiel.meins(w) and Spiel.art(w).get("g", "") == g:
				alle.append(w)
				am_netz += 1 if w.get("on", 0) else 0
		if alle.is_empty():
			continue
		_titel(Texte.t("brett.am_netz", [Texte.t("gruppe." + g), am_netz, alle.size()]))
		var z := _tabelle([Texte.t("brett.kunde_kopf"), Texte.t("brett.jetzt"), Texte.t("brett.max"), Texte.t("brett.versorgt")], [3.0, 1.3, 1.3, 2.0])
		for w: Dictionary in alle:
			var jetzt := "–"
			var gut: Array = [Texte.t("brett.wartet") if Spiel.wartet(w) else Texte.t("brett.spaeter"), Color("#b36b00") if Spiel.wartet(w) else Thema.LEISE]
			if w.get("on", 0) and Spiel.d.cust.has(w.id):
				var q: Dictionary = Spiel.d.cust[w.id]
				jetzt = Texte.mw(Spiel.zur_zeit(q.l))
				var a := _summe(q.s) / maxf(0.01, _summe(q.l))
				gut = [Texte.t("brett.prozent", [int(a * 100.0 + 0.01)]), Thema.GRUEN if a > 0.999 else Thema.ROT]
			z.call([w.n, jetzt, Texte.mw(Spiel.R.spitze(w)), gut], false, _zum_ort(w.id))


# ---------- Baustellen ----------
func _bau() -> void:
	var liste: Array = Spiel.s.proj
	if liste.is_empty():
		_text(Texte.t("brett.nichts_bau"))
		return
	var trupps: int = Spiel.R.bautrupps(Spiel.s)
	var z := _tabelle([], [3.0, 2.0, 1.2])
	for i in liste.size():
		var p: Dictionary = liste[i]
		var name_ := ""
		if p.t == "site":
			name_ = Spiel.ort(str(p.id)).get("n", "")
		else:
			name_ = Merkzettel.name_linie(Spiel.leitung(int(p.id)))
			if p.t == "fix":
				name_ = Texte.t("brett.reparatur", [name_])
		var vor: Variant = ""
		if i >= trupps:
			vor = Thema.knopf(Texte.t("knopf.vorziehen"), func() -> void: Spiel.zieh_vor(i))
		z.call([name_, Texte.t("brett.laeuft" if i < trupps else "brett.dran", [Texte.monate(int(p.left))]), vor])
