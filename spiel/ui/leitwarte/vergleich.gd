class_name Vergleichsblatt
extends RefCounted
## Gewaehlte Kraftwerke gegen gewaehlte Orte: reicht das, an welchem Tag nicht, und zu welcher Stunde?

var _tage: Dictionary = {}
var _fuer: Array = []


func baue(s: Seite, sp: Array[VBoxContainer]) -> void:
	var orte := _orte()
	if not s.merk.has("vergleich"):
		s.merk.vergleich = _anfang(orte)
	var wahl: Array = s.merk.vergleich
	for i in range(wahl.size() - 1, -1, -1):
		if Spiel.ort(wahl[i]).is_empty():
			wahl.remove_at(i)
	_links(s, sp[0], wahl)
	_rechts(s, sp[1], wahl, orte)


static func _orte() -> Array:
	var l: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var t: String = Spiel.art(w).t
		if t == "c" and w.get("on", 0) or t in ["g", "n"] and Spiel.meins(w) and w.st == "ok":
			l.append(w)
	## Erst was liefert, dann was verbraucht, jeweils das Groesste zuerst
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (0.0 if Spiel.art(a).t != "c" else 1e6) - _mw(a) < (0.0 if Spiel.art(b).t != "c" else 1e6) - _mw(b))
	return l


static func _mw(w: Dictionary) -> float:
	match str(Spiel.art(w).t):
		"c":
			return Spiel.R.spitze(w)
		"n":
			return float(Spiel.strom.netz.import_max)
	return Spiel.hoechstleistung(w)


## Beim ersten Mal steht das groesste Kraftwerk gegen die drei groessten Orte.
static func _anfang(orte: Array) -> Array:
	var ids := func(l: Array) -> Array: return l.map(func(w: Dictionary) -> String: return w.id)
	return ids.call(orte.filter(func(w: Dictionary) -> bool: return Spiel.art(w).t == "g").slice(0, 1)) + ids.call(orte.filter(func(w: Dictionary) -> bool: return Spiel.art(w).t == "c").slice(0, 3))


## Ein Tag in der Form, die die Tageskurve kennt
static func _form(b: Dictionary) -> Dictionary:
	var nichts: Array = []
	nichts.resize(24)
	nichts.fill(0.0)
	var q: Dictionary = b.quellen
	var fehlt := (b.fehlt as Array).any(func(x: float) -> bool: return x > 0.045)
	return {last = b.last, quellen = q, fehlt = b.fehlt, import = q.get("import", nichts), export = nichts, laden = nichts, abgeregelt = nichts, status = "fehlt" if fehlt else "import" if q.has("import") else "genug"}


func _links(s: Seite, v: VBoxContainer, wahl: Array) -> void:
	var braucht := wahl.filter(func(id: String) -> bool: return Spiel.art(Spiel.ort(id)).t == "c")
	if braucht.is_empty() or braucht.size() == wahl.size():
		s.leer(v, "vergleich.leer")
		return
	var fuer := [Spiel.stand_nummer(), wahl.duplicate()]
	if fuer != _fuer:
		_fuer = fuer
		_tage.clear()
		for t: String in Strombild.TAGE:
			_tage[t] = _form(Spiel.R.gruppenbild(Spiel.s, wahl, t))
	var tag: String = s.merk.get("vergleich_tag", "")
	if tag.is_empty():
		tag = Sechstage.schlimmster(_tage)
	var b: Dictionary = _tage[tag]
	var hoch: float = (b.fehlt as Array).max()
	var h := Stil.reihe(12)
	h.add_child(Symbolbild.neu(Sechstage.ZEICHEN[b.status], 26, Sechstage.ton(b.status)))
	h.add_child(Stil.text(Texte.t("vergleich.fehlt", [Texte.mw(hoch), (b.fehlt as Array).find(hoch)]) if b.status == "fehlt" else Texte.t("vergleich." + str(b.status)), "Zahl", Sechstage.ton(b.status)))
	var wann := Stil.text("%s, %s" % [Texte.t("tage." + tag.left(2)), Texte.t("tage.wetter_" + tag[2])], "Leise")
	wann.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(wann)
	v.add_child(h)
	var t := Sechstage.neu(SeiteUebersicht.BREIT, _tage, tag)
	t.gewaehlt.connect(func(x: String) -> void:
		s.merk.vergleich_tag = x
		s.lw.zeige_ruhig())
	v.add_child(t)
	var k := Tageskurve.neu(SeiteUebersicht.BREIT, 420.0)
	k.mit_jetzt = false
	k.zeige_tag(b)
	v.add_child(k)


func _rechts(s: Seite, v: VBoxContainer, wahl: Array, orte: Array) -> void:
	var h := Stil.reihe(12)
	s.einteilung(h, Gruppen.ARTEN)
	h.add_child(Stil.luft())
	var weg := Stil.knopf(Texte.t("vergleich.leeren"), func() -> void:
		wahl.clear()
		s.lw.zeige_ruhig())
	weg.disabled = wahl.is_empty()
	h.add_child(weg)
	v.add_child(h)
	var z: Array = []
	for g: Dictionary in Gruppen.teile(orte, s.merk.get("gruppe", "feld")):
		var summe := [0.0, 0.0]
		var zeilen: Array = []
		for w: Dictionary in g.orte:
			var c: bool = Spiel.art(w).t == "c"
			var mw := _mw(w)
			summe[0 if c else 1] += mw
			zeilen.append({ort = w.id, zellen = [{bild = Modellbilder.bild(Groessen.form(w)), text = w.n}, Texte.mw_rund(mw) if c else "", "" if c else Texte.mw_rund(mw)], sortier = [null, mw if c else 0.0, 0.0 if c else mw]})
		z.append(s.gruppenkopf(g, "", [null, Texte.mw_rund(summe[0]) if summe[0] > 0.0 else null, Texte.mw_rund(summe[1]) if summe[1] > 0.0 else null], orte.size() > Seite.VIELE and not g.orte.any(func(w: Dictionary) -> bool: return w.id in wahl)))
		z.append_array(zeilen)
	var eins := func(id: String) -> void:
		if id in wahl:
			wahl.erase(id)
		else:
			wahl.append(id)
		s.lw.zeige_ruhig()
	var alle := func(ids: Array) -> void:
		var raus := ids.all(func(x: String) -> bool: return x in wahl)
		for x: String in ids:
			wahl.erase(x)
			if not raus:
				wahl.append(x)
		s.lw.zeige_ruhig()
	v.add_child(Tabelle.neu([[Texte.t("vergleich.wer"), 2.6], [Texte.t("vergleich.braucht"), 1.0, true], [Texte.t("vergleich.schafft"), 1.0, true]], Seite.ankreuzbar(z, wahl, eins, alle), -1, s.merk))
