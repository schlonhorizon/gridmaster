class_name SeiteStrom
extends Seite
## Aussenhandel ueber alle Jahre, Netzanschluss mit Vertraegen und wer bei zu viel Strom zuerst heruntergefahren wird.
## Umgeschaltet das Jahr, der Tag und die Stunde mit allen, die dann laufen.

const FOLGE := Werte.FOLGE
const ANSICHTEN: Array[String] = ["handel", "verlauf", "vorsorge", "vergleich"]

var _tage: Dictionary = {}
var _tage_nr := -1
var _vergleich := Vergleichsblatt.new()


## Erzeugung gestapelt, der Bedarf als Linie darueber
static func tagesreihen(d: Dictionary, nicht_an: Array = []) -> Array:
	var r: Array = []
	for q: String in FOLGE:
		if d.has(q) and (d[q] as Array).any(func(v: float) -> bool: return v > 0.02):
			r.append({name = Texte.t("quelle." + q), werte = d[q], ton = Werte.QUELLE[q], art = "stapel"})
	var fehlt: Array = []
	for i in 24:
		var f := float(d.load[i]) - float(d.srv[i]) - (float(nicht_an[i]) if nicht_an else 0.0)
		fehlt.append(f if f > 0.045 else 0.0)
	if nicht_an and nicht_an.max() > 0.045:
		r.append({name = Texte.t("begriff.nicht_an"), werte = nicht_an, ton = Werte.WARN, art = "stapel", luecke = true})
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
	var o := kopf(Texte.t("lw.strom"), Texte.t("ecke.kein_kunde") if float(b.bedarf) <= 0.0 else Texte.t("lw.strom_fehlt" if r < -0.05 else "lw.strom_reicht", [Texte.mw(absf(r))]), Werte.WARN if r < -0.05 else Color.TRANSPARENT)
	var ansicht: String = merk.get("ansicht", ANSICHTEN[0])
	if ansicht == "handel":
		netzwahl(o)
	var wahl := Wahlschiene.neu(ANSICHTEN.map(func(a: String) -> Array: return [Texte.t("lw.strom_" + a), "", true]), func(i: int) -> void:
		merk.ansicht = ANSICHTEN[i]
		lw.zeige_ruhig(), false)
	wahl.wahl = ANSICHTEN.find(ansicht)
	wahl._wo = wahl.wahl
	o.add_child(wahl)
	var sp := spalten()
	if ansicht == "vorsorge":
		sp[0].get_parent().add_to_group("vorsorge")
		Vorsorgeblatt.baue(self, sp)
		return
	if ansicht == "vergleich":
		_vergleich.baue(self, sp)
		return
	if ansicht == "handel":
		_handel(sp[0])
		_abregeln(sp[0])
		_anschluss(sp[1])
		_vertraege(sp[1])
		_regeln(sp[1])
		return
	if float(b.bedarf) > 0.0:
		var m: int = merk.get("monat", int(Spiel.s.m) % 12)
		var h: int = merk.get("stunde", int(Spiel.zeit) % 24)
		_jahr(sp[0], m)
		_tag(sp[0], m, h)
		_stunde(sp[1], m, h)
	else:
		leer(sp[0], "lw.noch_kein_strom")


# ---------- Aussenhandel ----------
func _handel(v: VBoxContainer) -> void:
	var jahre: Array = Spiel.R.aussenhandel(Spiel.s, lw.netz)
	block(v, Texte.t("lw.aussenhandel"))
	if not jahre.any(func(j: Dictionary) -> bool: return absf(float(j.kosten)) + absf(float(j.erloes)) + float(j.import_mwh) + float(j.export_mwh) > 0.5):
		v.add_child(Stil.text(Texte.t("lw.handel_nichts"), "Leise"))
		return
	var g := graph(v, [
		{name = Texte.t("lw.erloes_export"), werte = jahre.map(func(j: Dictionary) -> float: return j.erloes), ton = Werte.EXPORT, art = "balken"},
		{name = Texte.t("lw.kosten_import"), werte = jahre.map(func(j: Dictionary) -> float: return -float(j.kosten)), ton = Werte.QUELLE.imp, art = "balken"},
	], 230.0)
	g.x_text = func(i: int) -> String: return Texte.t("lw.jahr_n", [int(jahre[i].jahr)])
	g.x_lang = g.x_text
	g.y_text = func(x: float) -> String: return Texte.geld_kurz(x)
	var z: Array = []
	for j: Dictionary in jahre:
		var e := float(j.erloes) - float(j.kosten)
		z.append({zellen = [Texte.t("lw.jahr_n", [int(j.jahr)]), _mwh(j.import_mwh), _geld(j.kosten), _mwh(j.export_mwh), _geld(j.erloes), [Texte.geld_vz(e), geldton(e)]],
			sortier = [j.jahr, j.import_mwh, j.kosten, j.export_mwh, j.erloes, e]})
	var t := Tabelle.neu([[Texte.t("lw.ein_jahr"), 1.0], [Texte.t("quelle.imp"), 1.2, true], [Texte.t("lw.kosten"), 1.2, true], [Texte.t("abnehmer.export"), 1.2, true], [Texte.t("lw.erloes"), 1.2, true], [Texte.t("lw.ergebnis"), 1.2, true]], z, 0, merk.get_or_add("handel", {}))
	t.size_flags_stretch_ratio = 1.0
	v.add_child(t)


## Alte Spielstaende kennen nur das Geld, nicht die Mengen.
static func _mwh(x: float) -> String:
	return Texte.tausend(x) if x > 0.5 else "–"


static func _geld(x: float) -> String:
	return Texte.geld(x) if x > 0.5 else "–"


# ---------- Netzanschluss ----------
func _anschluss(v: VBoxContainer) -> void:
	var n: Dictionary = Spiel.strom.netz
	block(v, Texte.t("begriff.netzanschluss"))
	if (n.wege as Array).is_empty():
		v.add_child(Erklaertext.neu(Texte.t("begriff.netzanschluss.ohne"), RECHTS, Werte.NORMAL))
	else:
		zeile(v, "ort.z_import_max", Texte.mw_rund(n.import_max))
		zeile(v, "ort.z_export_max", Texte.mw_rund(n.export_max))
		if (n.wege as Array).size() > 1:
			for w: Dictionary in n.wege:
				var id: String = w.id
				var ort_: bool = not Spiel.ort(id).is_empty()
				v.add_child(Klickzeile.neu(w.name if ort_ else _vertragsname(w), Texte.mw_rund(w.import), lw.zur_karte.bind("ort", id) if ort_ else Callable(), Werte.TEXT, "import", Werte.IMPORT))
	var a: Dictionary = n.ausbau
	if str(a.grund).get_slice("|", 0) != "grund.kein_ausbau":
		var h := Stil.reihe(12)
		var t := Stil.text(Texte.t("lw.netz_ausbau", [Texte.mw_rund(a.import), Texte.mw_rund(a.export)]), "Leise")
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
		knopf(h, Texte.t("lw.ausbauen_fuer", [Texte.geld(a.kosten)]), a.grund, func() -> void: Spiel.baue_aus(Spiel.ort(a.ort_id)))
		v.add_child(h)


static func _vertragsname(w: Dictionary) -> String:
	return Texte.t("importvertrag." + str(w.id)) if Texte.gibt_es("importvertrag." + str(w.id)) else str(w.name)


func _vertraege(v: VBoxContainer) -> void:
	if not Spiel.r2():
		return
	v.add_child(Stil.strich())
	block(v, Texte.t("lw.importvertraege"))
	for e: Dictionary in Spiel.R.importvertraege(Spiel.s):
		var id: String = e.id
		var h := Stil.reihe(12)
		var s := Stil.stapel(0)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.add_child(Stil.text(_vertragsname(e), "Fett"))
		s.add_child(Stil.text(Texte.t("lw.vertrag_satz", [Texte.mw_rund(e.mw), roundi(e.preis), Texte.geld(e.grundgebuehr)]), "Klein"))
		h.add_child(s)
		if e.aktiv:
			var r := Stil.text(Texte.t("lw.noch", [Texte.monate(e.rest_monate)]), "Fett", Werte.GUT)
			r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(r)
		else:
			knopf(h, Texte.t("lw.abschliessen", [Texte.monate(e.laufzeit)]), RegelnHandel.darf_importvertrag(Spiel.s, id), func() -> void: Spiel.importvertrag(id)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(h)


# ---------- Abregeln ----------
func _abregeln(v: VBoxContainer) -> void:
	var folge: Array = Spiel.strom.abregeln
	if folge.size() < 2:
		return
	v.add_child(Stil.strich())
	block(v, Texte.t("lw.abregeln"), Texte.t("lw.abregeln_satz"))
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(r)
	var l := Stil.stapel(4)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var stufen := ["zuerst", "normal", "zuletzt"]
	for i in folge.size():
		var id: String = folge[i]
		var h := Stil.reihe(12)
		h.custom_minimum_size.y = 38
		var z := Klickzeile.neu("%d.  %s" % [i + 1, Spiel.ort(id).n], Texte.mw_rund(Spiel.hoechstleistung(Spiel.ort(id))), lw.zur_karte.bind("ort", id))
		z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		z.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(z)
		var w := Wahlschiene.neu(stufen.map(func(k: String) -> Array: return [Texte.t("abregeln." + k), "", true]), func(n: int) -> void: Spiel.setze_abregelung(id, stufen[n]), true, 32.0)
		w.custom_minimum_size.x = 380
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w.wahl = maxi(0, stufen.find(Spiel.ort(id).get("abregeln", "normal")))
		w._wo = w.wahl
		h.add_child(w)
		l.add_child(h)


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
	var g := graph(v, tagesreihen(d, Spiel.strom.nicht_an if m == int(Spiel.s.m) % 12 else []) if not d.is_empty() else [])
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
	var nicht_an := float(Spiel.strom.nicht_an[h]) if m == int(Spiel.s.m) % 12 else 0.0
	var fehlt := last - float(d.srv[h]) - nicht_an
	zeile(v, "lw.bedarf", Texte.mw(last))
	if nicht_an > 0.045:
		zeile(v, "begriff.nicht_an", Texte.mw(nicht_an), Werte.WARN)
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


static func grenzort() -> String:
	for id: String in Spiel.s.sites:
		if Spiel.ort(id).k == "grenz":
			return id
	return ""
