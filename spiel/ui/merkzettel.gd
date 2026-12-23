class_name Merkzettel
extends PanelContainer
## Kleiner Zettel neben der Maus: Name, Werte, Kosten oder der Grund, warum es nicht geht.

var bed: Bedienung
var _v := Thema.stapel(1)
var _alt: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Thema.karte(Vector2(10, 7), 4))
	add_child(_v)
	visible = false


func _process(_dt: float) -> void:
	var z := _inhalt()
	if z != _alt:
		_alt = z
		Thema.leere(_v)
		for i in z.size():
			_v.add_child(Thema.text(z[i][0], 14 if i == 0 else 13, 600 if i == 0 else 500, z[i][1]))
		reset_size()
	visible = not z.is_empty()
	if visible:
		var p := bed.maus + Vector2(20, 18)
		var r := get_viewport_rect().size
		if p.x + size.x > r.x - 8.0:
			p.x = bed.maus.x - size.x - 14.0
		if p.y + size.y > r.y - 8.0:
			p.y = bed.maus.y - size.y - 14.0
		position = p


func _inhalt() -> Array:
	if Spiel.halt > 0 or bed.rad_offen:
		return []
	var b := bed.bauen
	if b.werkzeug:
		return _bau(b) if b.platz != Vector2.INF and get_viewport().gui_get_hovered_control() == null else []
	if not b.zug.is_empty():
		return _zug(b)
	if bed.unter.is_empty():
		return []
	match bed.unter.art:
		"ort":
			return _ort(Spiel.ort(bed.unter.id))
		"linie":
			return _linie(Spiel.leitung(bed.unter.id))
	return []


func _bau(b: Bauen) -> Array:
	var t: Dictionary = Spiel.arten[b.werkzeug]
	if b.grund:
		return [[Texte.grund(b.grund), Thema.ROT]]
	var z: Array = [["%s, %s" % [Texte.t("art." + b.werkzeug), Texte.geld(t.c)], Thema.TINTE]]
	if b.guete > 0.0:
		z.append([Texte.t("leitung.wind" if t.src == "wind" else "leitung.sonne", [Thema.guete(b.guete)]), Thema.GRUEN if b.guete > 1.0 else Thema.LEISE])
	if b.anschluss.is_empty():
		z.append([Texte.t("leitung.keine"), Thema.ROT])
	else:
		var a := b.anschluss
		z.append([Texte.t("leitung.naechste", [Spiel.ort(a.ort).n, Texte.km(a.d), Texte.geld(a.c)]), Thema.LEISE])
		if float(Spiel.s.cash) < float(t.c) + float(a.c):
			z.append([Texte.t("leitung.rest_fehlt"), Thema.ROT])
	return z


func _zug(b: Bauen) -> Array:
	var von := Spiel.ort(b.zug.von)
	if b.zug.nach.is_empty():
		var d := Vector2(von.x, von.z).distance_to(b.zug.punkt)
		return [[Texte.t("leitung.ziel"), Thema.TINTE], [Texte.km(d), Thema.LEISE]]
	var p: Dictionary = b.zug.plan
	if not p.has("d"):
		return [[Spiel.ort(b.zug.nach).n, Thema.TINTE], [Texte.grund(p.get("e", "")), Thema.ROT]]
	var z: Array = [["%s, %s" % [Spiel.ort(b.zug.nach).n, Texte.geld(p.c)], Thema.TINTE],
		[Texte.t("leitung.plan", [Texte.t("spannung.%d" % p.v), Texte.km(p.d), Texte.t("leitung.bauzeit", [Texte.monate(p.mon)])]), Thema.LEISE]]
	if p.e:
		z.append([Texte.grund(p.e), Thema.ROT])
	if (p.opts as Array).size() > 1:
		var o: Array = p.opts
		z.append([Texte.t("leitung.wechsel", [Texte.t("spannung.%d" % o[(o.find(p.v) + 1) % o.size()])]), Thema.LEISE])
	return z


static func zeile_ort(w: Dictionary) -> Array:
	var t := Spiel.art(w)
	if w.st == "bau":
		var p := Spiel.auftrag("site", w.id)
		return [Texte.t("tipp.bau", [Texte.monate(int(p.get("left", 1)))]), Thema.LEISE]
	if t.t == "c":
		if not w.get("on", 0):
			return [Texte.t("tipp.wartet", [Texte.mw(Spiel.R.spitze(w))]), Thema.LEISE]
		var q: Dictionary = Spiel.d.cust.get(w.id, {})
		if q.is_empty():
			return [Texte.t("tipp.kunde", [Texte.mw(w.mw)]), Thema.LEISE]
		var l := Spiel.zur_zeit(q.l)
		if Spiel.fehlt_strom(w.id):
			return [Texte.t("tipp.kunde_fehlt", [Texte.mw(Spiel.zur_zeit(q.s)), Texte.mw(l)]), Thema.ROT]
		return [Texte.t("tipp.kunde", [Texte.mw(l)]), Thema.LEISE]
	if t.t == "g":
		if not Spiel.d.gen.has(w.id):
			return [Texte.t("tipp.ohne"), Thema.ROT]
		return [Texte.t("tipp.liefert", [Texte.mw(Spiel.leistung(w.id)), Texte.mw(w.get("mw", t.get("mw", 0.0)))]), Thema.LEISE]
	if t.t == "n":
		if not Spiel.d.gen.has(w.id):
			return [Texte.t("tipp.ohne"), Thema.LEISE]
		var v := Spiel.leistung(w.id)
		return [Texte.t("tafel.grenze_ruhe") if absf(v) < 0.03 else Texte.t("tafel.grenze_kauf" if v > 0.0 else "tafel.grenze_verkauf", [Texte.mw(absf(v))]), Thema.LEISE]
	if t.has("tr") and Spiel.d.tr.has(w.id):
		return [Texte.t("tipp.trafo", [Texte.mw(Spiel.zur_zeit(Spiel.d.tr[w.id])), Texte.mw(Spiel.trafo_kapazitaet(w))]), Thema.LEISE]
	return [Texte.t("tipp.leitungen", [Spiel.leitungen_von(w.id).size()]), Thema.LEISE]


func _ort(w: Dictionary) -> Array:
	return [] if w.is_empty() else [[w.n, Thema.TINTE], zeile_ort(w)]


static func name_linie(l: Dictionary) -> String:
	return Texte.t("leitung.name", [Spiel.ort(l.a).n, Spiel.ort(l.b).n])


func _linie(l: Dictionary) -> Array:
	if l.is_empty():
		return []
	var sp := Texte.t("spannung.%d" % int(l.v))
	var z: Array = [[name_linie(l), Thema.TINTE]]
	if Spiel.liegt(l):
		z.append([Texte.t("tipp.leitung_liegt", [sp]), Thema.ROT])
	elif l.st == "bau":
		z.append([Texte.t("tipp.leitung_bau", [sp]), Thema.LEISE])
	else:
		var v := absf(Spiel.fluss(l))
		z.append([Texte.t("tipp.leitung", [sp, Texte.mw(v), Texte.mw(Spiel.kapazitaet(l))]), Thema.ROT if v > Spiel.kapazitaet(l) * 0.97 else Thema.LEISE])
	return z
