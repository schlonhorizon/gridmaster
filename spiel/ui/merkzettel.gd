class_name Merkzettel
extends PanelContainer
## Kleines Schild neben der Maus: was hier ist, was es kostet, was danach waere oder warum es nicht geht.

var bed: Bedienung
## Ueber der Leitwarte und der Entwicklung gibt es nichts aus der Welt zu sagen.
var still := false
var _v := Stil.stapel(0)
var _alt: Array = []
var _folge_fuer := ""
var _folge_zeile: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = "Tipp"
	add_child(_v)
	visible = false


func _process(_dt: float) -> void:
	var z := _inhalt()
	if z != _alt:
		_alt = z
		Stil.leere(_v)
		for i in z.size():
			_v.add_child(Stil.text(z[i][0], "Fett" if i == 0 else "Klein", z[i][1] if z[i].size() > 1 else Color.TRANSPARENT))
	visible = not z.is_empty()
	if visible:
		size = get_combined_minimum_size()
		var p := bed.maus + Vector2(20, 18)
		var r := get_viewport_rect().size
		if p.x + size.x > r.x - 8.0:
			p.x = bed.maus.x - size.x - 14.0
		if p.y + size.y > r.y - 8.0:
			p.y = bed.maus.y - size.y - 14.0
		position = p.round()


func _inhalt() -> Array:
	if still or Spiel.halt > 0 or bed.rad_offen:
		return []
	var b := bed.bauen
	if b.werkzeug:
		return _bau(b) if b.platz != Vector2.INF and get_viewport().gui_get_hovered_control() == null else []
	if not b.zug.is_empty():
		return _zug(b)
	if b.ansicht and not str(bed.unter.get("art", "")) in ["ort", "linie"] and get_viewport().gui_get_hovered_control() == null:
		var q := Bauen.guete_bei(b.ansicht, bed.boden)
		if Bauen.VORKOMMEN.has(b.ansicht):
			return _vorkommen(b.ansicht, q) if Spiel.feld_bei(bed.boden.x, bed.boden.y) else []
		return [[Texte.t("leitung." + b.ansicht, [Texte.guete(q)])], [Texte.t("karten.ertrag", [roundi(q * 100.0)]), Werte.LEISE]] if Spiel.feld_bei(bed.boden.x, bed.boden.y) else []
	if bed.unter.is_empty() or get_viewport().gui_get_hovered_control() != null:
		return []
	match str(bed.unter.art):
		"ort":
			return [] if bed.gewaehlt("ort", bed.unter.id) else _ort(Spiel.ort(bed.unter.id))
		"linie":
			return [] if bed.gewaehlt("linie", bed.unter.id) else _linie(Spiel.leitung(bed.unter.id))
		"feld":
			return [] if bed.gewaehlt("feld", bed.unter.id) else _feld(bed.unter.id)
	return []


func _vorkommen(art: String, q: float) -> Array:
	if q < 0.01:
		return [[Texte.t("karten." + art)], [Texte.t("karten.nichts"), Werte.LEISE]]
	var v: Dictionary = Spiel.R.vorkommen(bed.boden.x, bed.boden.y)
	var z: Array = []
	for r: String in ["braunkohle", "steinkohle"] if art == "kohle" else [art]:
		if float(v[r]) > 0.0:
			z.append([Texte.t("karten.vorkommen", [Texte.t("rohstoff." + r), roundi(float(v[r]) * 100.0)])])
	if q < 0.3:
		z.append([Texte.t("karten.zu_wenig"), Werte.LEISE])
	return z


## Was ein Gebiet bringt, das noch nicht gekauft ist
func _feld(id: String) -> Array:
	var f: Dictionary = Spiel.felder()[id]
	var z: Array = [[f.n], [Texte.t("feld.kaufen", [Texte.geld(f.preis)])]]
	var roh := vorkommen_in(id)
	if not roh.is_empty():
		z.append([Texte.t("feld.vorkommen") + ": " + ", ".join(roh.map(func(r: String) -> String: return Texte.t("rohstoff." + r)))])
	if hat_grenze(id):
		z.append([Texte.t("feld.grenze") + ": " + Texte.t("feld.grenze_text"), Werte.STROM])
	return z


static func hat_grenze(feld: String) -> bool:
	var g := SeiteStrom.grenzort()
	return not g.is_empty() and Spiel.ort(g).f == feld


static var _roh: Dictionary = {}


## Rohstoffe, die sich in einem Gebiet foerdern lassen
static func vorkommen_in(feld: String) -> Array:
	var k := Spiel.karte_id + feld
	if not _roh.has(k):
		var da: Dictionary = {}
		var f: Dictionary = Spiel.felder()[feld]
		var r := float(Spiel.R.karte().R)
		for i in range(-6, 7):
			for j in range(-6, 7):
				var p := Vector2(f.x + i * r / 6.0, f.z + j * r / 6.0)
				if Spiel.feld_bei(p.x, p.y) == feld:
					var v: Dictionary = Spiel.R.vorkommen(p.x, p.y)
					for x: String in v:
						if float(v[x]) >= 0.3:
							da[x] = true
		_roh[k] = da.keys()
	return _roh[k]


## Was von der Stromreserve bleibt, wenn man das tut. Leer, wenn sich nichts aendert.
func folge(aktion: Dictionary) -> Array:
	var k := "%s|%d" % [aktion, Spiel.stand_nummer()]
	if k == _folge_fuer:
		return _folge_zeile
	_folge_fuer = k
	_folge_zeile = zeile_folge(aktion)
	return _folge_zeile


static func zeile_folge(aktion: Dictionary) -> Array:
	var vorher := Spiel.bilanz()
	## Solange kein Kraftwerk am Netz ist, sagt die Zahl nichts.
	if aktion.art == "ort" and float(vorher.sicher) <= 0.0:
		return []
	var nachher := Spiel.vorschau(aktion)
	var r := Spiel.reserve(nachher)
	if float(nachher.bedarf_max) <= 0.0 or absf(r - Spiel.reserve(vorher)) < 0.05:
		return []
	return [Texte.t("folge.fehlen", [Texte.mw(-r)]), Werte.ROT] if r < -0.05 else [Texte.t("folge.reserve", [Texte.mw_vz(r)]), Werte.GUT]


func _bau(b: Bauen) -> Array:
	var t: Dictionary = Spiel.arten[b.werkzeug]
	var c := Spiel.kosten(b.werkzeug)
	if b.grund:
		return [[Texte.grund(b.grund), Werte.ROT]]
	var z: Array = [[Texte.t("leitung.plan2", [Texte.t("art." + b.werkzeug), Texte.geld(c)])]]
	if not b.angebot.is_empty():
		c = float(b.angebot.eigenanteil)
		z = [[Texte.t("projekt.anteil", [Texte.t("art." + b.werkzeug), Texte.geld(c)])], [Texte.t("projekt.rate", [Texte.geld(b.angebot.rate), Texte.geld(b.angebot.ertrag)]), Werte.GUT]]
	if t.has("vork"):
		z.append([Texte.t("leitung.vorkommen", [roundi(b.guete * 100.0)]), Werte.GUT if b.guete > 0.7 else Werte.LEISE])
	elif b.guete > 0.0:
		z.append([Texte.t("leitung.wind" if t.src == "wind" else "leitung.sonne", [Texte.guete(b.guete)]), Werte.GUT if b.guete > 1.0 else Werte.LEISE])
	if t.t == "r":
		var o := {}
		if t.has("vork"):
			var v: Dictionary = Spiel.R.vorkommen(b.platz.x, b.platz.y)
			o = {q = b.guete, roh = t.roh if t.roh != "gas_oel" else "oel" if float(v.oel) > float(v.gas) else "gas"}
		z.append([LeisteBauen.rohstoffzeile(b.werkzeug, o)])
		return z
	var f := folge({art = "bauen", k = b.werkzeug, x = b.platz.x, z = b.platz.y})
	if not f.is_empty():
		z.append(f)
	if b.anschluss.is_empty():
		z.append([Texte.t("leitung.keine"), Werte.WARN])
	else:
		var a := b.anschluss
		z.append([Texte.t("leitung.naechste", [Spiel.ort(a.ort).n, Texte.km(a.d), Texte.geld(a.c)])])
		if float(Spiel.s.cash) < c + float(a.c):
			z.append([Texte.t("leitung.rest_fehlt"), Werte.WARN])
	return z


func _zug(b: Bauen) -> Array:
	if b.zug.linie >= 0:
		return _abzweig(b)
	var von := Spiel.ort(b.zug.von)
	if b.zug.nach.is_empty():
		var d := Vector2(von.x, von.z).distance_to(b.zug.punkt)
		return [[Texte.km(d)]]
	var p: Dictionary = b.zug.plan
	if not p.has("d"):
		return [[Texte.grund(p.get("e", "")), Werte.ROT]]
	if p.e:
		return [[Texte.grund(p.e), Werte.ROT]]
	var z: Array = [[Texte.t("leitung.plan2", [Spiel.ort(b.zug.nach).n, Texte.geld(p.c)])],
		[Texte.t("leitung.plan", [Texte.t("spannung.%d" % p.v), Texte.km(p.d), Texte.monate(p.mon)])]]
	## Beim Ziehen zaehlt, wer am anderen Ende noch wartet.
	var neu_dran := [b.zug.nach, b.zug.von].filter(func(i: String) -> bool: return Spiel.leitungen_von(i).is_empty())
	for id: String in neu_dran if neu_dran.size() < 2 else []:
		if Spiel.leitungen_von(id).is_empty():
			var f := folge({art = "ort", id = id})
			if not f.is_empty():
				z.append(f)
			break
	if (p.opts as Array).size() > 1:
		var o: Array = p.opts
		z.append([Texte.t("leitung.wechsel", [Texte.t("spannung.%d" % o[(o.find(p.v) + 1) % o.size()])])])
	return z


func _abzweig(b: Bauen) -> Array:
	var x := Spiel.leitung(b.zug.linie)
	var p: Dictionary = b.zug.plan
	var name_ := Texte.t("leitung.abzweig", [Spiel.ort(x.a).n, Spiel.ort(x.b).n])
	if p.is_empty():
		return [[name_], [Texte.km((b.zug.stelle as Vector2).distance_to(b.zug.punkt)), Werte.LEISE]]
	if p.get("e", ""):
		return [[name_], [Texte.grund(p.e), Werte.ROT]]
	return [[name_], [Texte.t("leitung.plan", [Texte.t("spannung.%d" % p.v), Texte.km(p.d), Texte.monate(p.mon)])], [Texte.geld(p.c)]]


static func zeile_ort(w: Dictionary) -> Array:
	var t := Spiel.art(w)
	if w.st in ["bau", "umbau"]:
		for was: String in ["site", "mod", "ausbau"]:
			var p := Spiel.auftrag(was, w.id)
			if not p.is_empty():
				return [Texte.t("tipp.bau", [Texte.monate(int(p.left))])]
	if w.st == "defekt":
		return [Texte.t("ort.defekt"), Werte.ROT]
	if t.t == "c":
		if not w.get("on", 0):
			return [Texte.t("tipp.wartet", [Texte.mw(Spiel.R.spitze(w))])]
		var q: Dictionary = Spiel.d.cust.get(w.id, {})
		if q.is_empty():
			return [Texte.t("tipp.kunde", [Texte.mw(w.mw)])]
		var l := Spiel.jetzt("last", w.id)
		if Spiel.fehlt_strom(w.id):
			return [Texte.t("tipp.kunde_fehlt", [Texte.mw(Spiel.jetzt("kommt", w.id)), Texte.mw(l)]), Werte.ROT]
		return [Texte.t("tipp.kunde", [Texte.mw(l)])]
	if t.t == "g":
		if not Spiel.d.gen.has(w.id):
			return [Texte.t("tipp.ohne"), Werte.WARN]
		return [Texte.t("tipp.liefert", [Texte.mw(Spiel.leistung(w.id)), Texte.mw(w.get("mw", t.get("mw", 0.0)))])]
	if t.t == "r":
		return [LeisteBauen.rohstoffzeile(w.k, w)]
	if t.t == "n":
		if not Spiel.d.gen.has(w.id):
			return [Texte.t("feld.grenze_text")]
		var v := Spiel.leistung(w.id)
		return [Texte.t("tafel.grenze_ruhe") if absf(v) < 0.03 else Texte.t("tafel.grenze_kauf" if v > 0.0 else "tafel.grenze_verkauf", [Texte.mw(absf(v))])]
	if t.has("tr") and Spiel.d.tr.has(w.id):
		return [Texte.t("tipp.trafo", [Texte.mw(Spiel.jetzt("tr", w.id)), Texte.mw(Spiel.trafo_kapazitaet(w))])]
	return [Texte.t("tipp.leitungen", [Spiel.leitungen_von(w.id).size()])]


func _ort(w: Dictionary) -> Array:
	if w.is_empty():
		return []
	var z: Array = [[w.n], zeile_ort(w)]
	if Spiel.wartet(w):
		var f := folge({art = "ort", id = w.id})
		if not f.is_empty():
			z.append(f)
	return z


static func name_linie(l: Dictionary) -> String:
	return Texte.t("leitung.name", [Spiel.ort(l.a).n, Spiel.ort(l.b).n])


func _linie(l: Dictionary) -> Array:
	if l.is_empty():
		return []
	var z: Array = [[name_linie(l)]]
	if Spiel.liegt(l):
		z.append([Texte.t("leitung.liegt"), Werte.ROT])
		var r := Spiel.reparatur(l)
		if r.grund:
			z.append([Texte.grund(r.grund)])
		elif bed.unter.get("zeichen", false):
			z.append([Texte.t("leitung.reparieren", [Texte.geld(r.preis)])])
	elif l.st == "bau":
		z.append([Texte.t("leitung.bau")])
	else:
		var v := absf(Spiel.fluss(l))
		z.append([Texte.t("tipp.leitung", [Texte.t("spannung.%d" % int(l.v)), Texte.mw(v), Texte.mw(Spiel.kapazitaet(l))]), Werte.ROT if v > Spiel.kapazitaet(l) * 0.97 else Werte.LEISE])
	return z
