class_name Vorsorgeblatt
extends RefCounted
## Was bei Strommangel ohne Rueckfrage passiert: wie viel Notstrom kosten darf und wer danach zuerst vom Netz geht.

## Tsd. € im Monat
const GRENZEN: Array[int] = [0, 50, 100, 150, 200, 300, 500, 750, 1000, 1500, 2000, 3000, 5000, 10000]


static func baue(s: Seite, sp: Array[VBoxContainer]) -> void:
	var v: Dictionary = RegelnNotfall.vorsorge_holen(Spiel.s)
	_reihenfolge(s, sp[0], v)
	_notstrom(s, sp[1], v)
	sp[1].add_child(Stil.strich())
	_vertraege(s, sp[1])


## Die Seite zeigt die Wahl sofort, nicht erst nach der Netzrechnung.
static func _setze(s: Seite, werte: Dictionary) -> void:
	Spiel.setze_vorsorge(werte)
	s.lw.zeige_ruhig()


static func _kunden() -> Array:
	var l: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "c" and w.get("on", 0):
			l.append(w)
	return l


static func _reihenfolge(s: Seite, in_: VBoxContainer, v: Dictionary) -> void:
	var folge: Array = v.get("reihenfolge", [])
	var o := s.block(in_, Texte.t("vorsorge.folge"), Texte.t("vorsorge.folge_text" if not folge.is_empty() else "vorsorge.folge_leer"))
	if not folge.is_empty():
		o.add_child(Stil.knopf(Texte.t("vorsorge.folge_weg"), func() -> void: _setze(s, {reihenfolge = []})))
	var alle := _kunden()
	if alle.is_empty():
		s.leer(in_, "ecke.kein_kunde")
		return
	alle.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rang(a, folge) < _rang(b, folge))
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	in_.add_child(r)
	var z := Ziehliste.bau(alle.map(func(w: Dictionary) -> Dictionary:
		var fest := _zuerst(w)
		return {id = w.id, text = w.n, dazu = Texte.t("vorsorge.zuerst") if fest else "" if Spiel.felder()[w.f].n == w.n else Spiel.felder()[w.f].n, rechts = Texte.mw_rund(Spiel.R.spitze(w)), bild = Modellbilder.bild(Groessen.form(w)), fest = fest}),
		not folge.is_empty(), func(ids: Array) -> void: _setze(s, {reihenfolge = ids}))
	r.add_child(z)
	var rolle := int(s.merk.get("rolle_folge", 0))
	r.get_v_scroll_bar().value_changed.connect(func(x: float) -> void: s.merk.rolle_folge = x)
	(func() -> void:
		if not r.is_inside_tree():
			return
		await r.get_tree().process_frame
		if is_instance_valid(r):
			r.scroll_vertical = rolle).call_deferred()


## Betriebe mit freiem Abschaltvertrag gehen immer vor.
static func _zuerst(w: Dictionary) -> bool:
	return w.get("abschaltbar", 0) and int(w.get("abschalt_jahr", 0)) < RegelnNotfall.ABSCHALT_FREI_JAHR


static func _rang(w: Dictionary, folge: Array) -> float:
	if _zuerst(w):
		return -1e6 - Spiel.R.spitze(w)
	var i := folge.find(w.id)
	return float(i) if i >= 0 else 1e6 - Spiel.R.spitze(w)


static func _notstrom(s: Seite, in_: VBoxContainer, v: Dictionary) -> void:
	s.block(in_, Texte.t("notfall.notstrom"))
	var an: bool = v.get("notstrom", true)
	var w := Wahlschiene.neu([[Texte.t("vorsorge.an"), "", true], [Texte.t("vorsorge.aus"), "", true]], func(i: int) -> void: _setze(s, {notstrom = i == 0}))
	w.wahl = 0 if an else 1
	w._wo = w.wahl
	in_.add_child(w)
	if an:
		var i := 0
		for k in GRENZEN.size():
			if absf(GRENZEN[k] - float(v.grenze)) < absf(GRENZEN[i] - float(v.grenze)):
				i = k
		in_.add_child(Zaehler.neu(Texte.t("vorsorge.grenze"), 0, GRENZEN.size() - 1, i, func(n: int) -> void: _setze(s, {grenze = GRENZEN[n]}), func(n: int) -> String: return Texte.t("ecke.geld_monat", [Texte.geld(GRENZEN[n])]), 170.0))
	in_.add_child(Stil.text(Texte.t("vorsorge.danach" if an else "vorsorge.ohne"), "Leise", Color.TRANSPARENT, Seite.RECHTS))


static func _vertraege(s: Seite, in_: VBoxContainer) -> void:
	s.block(in_, Texte.t("vorsorge.vertraege"), Texte.t("vorsorge.abschalt_text", [roundi(RegelnNotfall.ABSCHALT_RABATT * 100.0)]))
	var l := _kunden().filter(func(w: Dictionary) -> bool: return w.get("abschaltbar", 0) or Spiel.kann_abschaltvertrag(w))
	if l.is_empty():
		s.leer(in_, "vorsorge.keine")
		return
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Spiel.R.spitze(a) > Spiel.R.spitze(b))
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	in_.add_child(r)
	var i := Stil.stapel(4)
	i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(i)
	for w: Dictionary in l:
		var an: bool = w.get("abschaltbar", 0)
		i.add_child(Schaltzeile.neu(w.n, Texte.mw_rund(Spiel.R.spitze(w)), Texte.t("vorsorge.genutzt", [int(w.get("abschalt_jahr", 0)), RegelnNotfall.ABSCHALT_FREI_JAHR]) if an else Spiel.felder()[w.f].n, Werte.LEISE, an, func() -> void:
			Spiel.abschaltvertrag(w.id, not an)
			s.lw.zeige_ruhig()))
