class_name Merkzettel
extends PanelContainer
## Kleines Schild neben der Maus: was hier ist, was es kostet, was danach waere oder warum es nicht geht.

var bed: Bedienung
var boegen: Boegen
## Ueber der Leitwarte und der Entwicklung gibt es nichts aus der Welt zu sagen.
var still := false
var _v := Stil.stapel(0)
var _alt: Array = []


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
	if Bauen.ist_park(b.werkzeug):
		return _parkzelle(b.zellen) if get_viewport().gui_get_hovered_control() == null else []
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
			if Planung.ist(bed.unter.id):
				return [[Spiel.ort(bed.unter.id).get("n", "")], [Texte.t("planen.rechts"), Werte.LEISE]]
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


## Neben den Boegen: wen ein Lager an dieser Stelle beliefert, wie lange es reicht und was es spart
static func _lagerplatz(v: Dictionary) -> Array:
	if v.is_empty():
		return []
	var ziele: Array = (v.ziele as Array).map(func(x: Variant) -> String: return Spiel.ort(Brennstoff.id_von(x)).get("n", ""))
	if ziele.is_empty():
		return [[Texte.t("lagerplatz.niemand_" + str(v.get("roh", "gas"))), Werte.ROT]]
	var spart := float(v.get("spart_jahr", 0.0))
	return [[Texte.t("lagerplatz.fuer", [ziele[0] if ziele.size() == 1 else Texte.t("lagerplatz.werke", [ziele[0], ziele.size() - 1]) if ziele.size() > 2 else Texte.t("lagerplatz.zwei", ziele)])],
		[Texte.t("lagerplatz.reicht", [Brennstoff.reicht_text(float(v.reicht_monate))]), Werte.LEISE],
		[Texte.t("lagerplatz.spart", [Texte.geld(spart)]), Werte.GUT] if spart > 0.5 else [Texte.t("lagerplatz.kostet", [Texte.geld(-spart)]), Werte.WARN]]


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


## Reserve nach einem Anschluss oder Bau, mit wie in Spiel.auskunft. Leer, solange gerechnet wird, danach kommt Spiel.auskunft_neu.
static func zeile_folge(mit: Dictionary) -> Array:
	var a := Spiel.auskunft(mit)
	if a.is_empty():
		return []
	var r := float(a.reserve.reserve)
	if absf(r - float(Spiel.strom.reserve.reserve)) < 0.05:
		return []
	return [Texte.t("folge.fehlen", [Texte.mw(-r)]), Werte.ROT] if r < -0.05 else [Texte.t("folge.reserve", [Texte.mw(r)]), Werte.GUT]


func _parkzelle(z: Zellenwahl) -> Array:
	var u := z.unter
	if u.is_empty() or z.wahl.has(u.id):
		return []
	if not u.frei:
		return [[Texte.grund(u.grund), Werte.ROT]]
	if z.art == "tagebau":
		return [[Texte.t("leitung.vorkommen", [roundi(float(u.guete) * 100.0)])]]
	return [[Texte.t("leitung.sonne" if z.art == "solarpark" else "leitung.wind", [Texte.guete(u.guete)])], [Texte.t("karten.ertrag", [roundi(float(u.guete) * 100.0)]), Werte.LEISE]]


func _bau(b: Bauen) -> Array:
	var k := b.gezeigt
	var t: Dictionary = Spiel.arten[k]
	var c := Spiel.kosten(k)
	var lagert := Brennstoff.da() and Brennstoff.ist_lager(k)
	if b.grund:
		return [[Texte.grund(b.grund), Werte.ROT]] + (_lagerplatz(boegen.bauvorschau()) if lagert and b.grund.begins_with("grund.kein_geld") else [])
	var z: Array = [[Texte.t("leitung.plan2", [Texte.t("art." + k), Texte.geld(c)])]]
	if not b.angebot.is_empty():
		c = float(b.angebot.eigenanteil)
		z = [[Texte.t("projekt.anteil", [Texte.t("art." + k), Texte.geld(c)])], [Texte.t("projekt.rate", [Texte.geld(b.angebot.rate), Texte.geld(b.angebot.ertrag)]), Werte.GUT]]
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
		if lagert:
			z.append_array(_lagerplatz(boegen.bauvorschau()))
		return z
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
	if not p.has("d") or p.e:
		var g := str(p.get("e", ""))
		return [[Texte.grund(g), Werte.ROT]] + (_weiter_weg(b) if g.begins_with("grund.zu_weit") else [])
	if b.zug.has("um"):
		return [[Texte.t("leitung.plan2", [Spiel.ort(b.zug.nach).n, Texte.geld(p.c)])], [Texte.t("leitung.plan", [Texte.t("spannung.%d" % p.v), Texte.km(p.d), Texte.monate(p.mon)])], [Texte.t("umhaengen.alte_bleibt"), Werte.LEISE]]
	var z: Array = [[Texte.t("leitung.plan2", [Spiel.ort(b.zug.nach).n, Texte.geld(p.c)])],
		[Texte.t("leitung.plan", [Texte.t("spannung.%d" % p.v), Texte.km(p.d), Texte.monate(p.mon)])]]
	if (p.opts as Array).size() > 1:
		var o: Array = p.opts
		z.append([Texte.t("leitung.wechsel", [Texte.t("spannung.%d" % o[(o.find(p.v) + 1) % o.size()])])])
	var arten := Leitungsart.moeglich(int(p.v))
	if b.zug.wie != Leitungsart.EINFACH:
		z.insert(1, [Texte.t("leitungsart.%d" % b.zug.wie)])
	if arten.size() > 1:
		z.append([Texte.t("leitung.wechsel_art", [Texte.t("leitungsart.%d" % arten[(arten.find(b.zug.wie) + 1) % arten.size()])])])
	return z


## Was hilft, wenn ein Ort zu weit weg ist
static func _weiter_weg(b: Bauen) -> Array:
	var z: Array = [[Texte.t("leitung.hilft_schaltpunkt"), Werte.LEISE]]
	for id: String in [b.zug.von, b.zug.nach]:
		var t := Spiel.art(Spiel.ort(id))
		if t.t == "n" and not (t.lv as Array).any(func(v: Variant) -> bool: return int(v) >= 1):
			z.append([Texte.t("leitung.hilft_netzanschluss"), Werte.LEISE])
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
		for was: String in ["site", "mod", "ausbau", "park_bau"]:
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
		if str(t.src) in ["wind", "solar", "wasser", "bat", "psw"]:
			var m := Spiel.moeglich(w.id)
			if float(m.abgeregelt) > 0.05:
				return [Begriffe.abgeregelt(m.abgeregelt, m.grund), Werte.WARN]
			return [Texte.t("tipp.liefert_moeglich", [Texte.mw(maxf(0.0, Spiel.leistung(w.id))), Texte.mw(m.moeglich)])]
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
	return [[w.n], zeile_ort(w)]


static func name_linie(l: Dictionary) -> String:
	return Texte.t("leitung.name", [Spiel.ort(l.a).n, Spiel.ort(l.b).n])


func _linie(l: Dictionary) -> Array:
	if l.is_empty():
		return []
	var z: Array = [[name_linie(l)]]
	if Spiel.planung.an and Spiel.planung.abriss().has(int(l.id)):
		z.append([Texte.t("planen.wird_abgerissen"), Werte.ROT])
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
