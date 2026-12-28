class_name Begleiterziele
extends RefCounted
## Die eine Stelle, die findet, worauf der Begleiter zeigt: ort:ID, leitung:A>B, ui:NAME, kurve:NAME, werte:NAME, karte:NAME, park:erster.
## finde() liefert Formen im Bild: {art = "kasten", r}, {art = "kreis", m, r}, {art = "sechseck", m}, {art = "zug", p}, {art = "ziehen", a, b}. Leer, wenn nichts zu sehen ist.

const LEISTE := ["leitwarte", "netzplan", "entwicklung", "karten", "baustellen", "menue"]
const UI := ["leitwarte", "netzplan", "entwicklung", "karten", "baustellen", "menue", "bauen", "tempo", "reserve", "balken", "auftraege", "probleme", "park_anlagen", "netzansichten", "vorsorge", "lager_stand", "lager_ziele", "lager_bezug"]
const KURVEN := ["last", "spitze", "hoechst", "eigen", "gesamt", "import", "vorher", "nachher"]
const WERTE := ["preis_kosten", "import_kosten", "vergleich"]
const KARTEN := ["wind", "sonne"]
const LEITUNGEN := ["vollste", "volle", "umgestuerzt"]
const ORTE := ["netz", "mangel", "alter", "abschaltbar", "lager"]
## Nennt die Datei kein Ziel, zeigt der Begleiter bei diesen Anlaessen auf das, was gemeint ist.
const ANLASS := {"ereignis:leitung_voll" = "leitung:volle", "ereignis:sturmschaden" = "leitung:umgestuerzt", "mangel" = "ort:mangel", "ereignis:alter" = "ort:alter", "moeglich:abschaltvertrag" = "ort:abschaltbar", "ereignis:vorrat_knapp" = "ort:lager"}

var ui: Oberflaeche
var lage: Begleiterlage


static func _teile(z: String) -> Array:
	var art := z.get_slice(":", 0)
	return [art, z.substr(art.length() + 1)]


## Kennung aus der Datei zum Ort auf der Karte
func _ort(k: String) -> String:
	match k:
		"netz":
			for id: String in Spiel.s.sites:
				if Spiel.art(Spiel.ort(id)).t == "n" and Begleiterlage.hat_leitung(id):
					return id
			return ""
		"mangel":
			k = str(lage.mangel().get("ort", ""))
		"alter":
			k = lage.altes()
		"abschaltbar":
			k = lage.abschaltbar()
		"lager":
			k = str(lage.knappes_lager().get("id", ""))
		"park", "erster":
			var p := lage.parks()
			return p[0] if not p.is_empty() else ""
	return k if Spiel.s.sites.has(k) else ""


func _linie(k: String) -> Dictionary:
	match k:
		"volle":
			return Spiel.leitung(lage.volle())
		"umgestuerzt":
			var l := lage.umgestuerzt()
			return l[0] if not l.is_empty() else {}
	return lage.vollste()


## Das Ziel einer Seite, notfalls aus dem Anlass
static func ziel(seite: Dictionary, e: Dictionary) -> String:
	var z := str(seite.get("zeige", ""))
	if z.is_empty():
		for b: String in Begleiterdatei.anlaesse(e):
			for k: String in ANLASS:
				if b.begins_with(k):
					return ANLASS[k]
	return z


## Beide Enden einer Leitung aus der Datei: [von, nach], leer wenn es sie nicht gibt
func enden(z: String) -> Array:
	var t := _teile(z)
	if t[0] != "leitung" or not str(t[1]).contains(">"):
		return []
	var a := _ort(str(t[1]).get_slice(">", 0))
	var b := str(t[1]).get_slice(">", 1)
	b = _naechster(a) if b == "nahe" else _ort(b)
	return [a, b] if a and b else []


## Der naechste eigene Ort, der schon am Netz haengt
func _naechster(von: String) -> String:
	var w := Spiel.ort(von)
	var best := ""
	var nah := INF
	for id: String in Spiel.s.sites:
		var o := Spiel.ort(id)
		if id == von or not Spiel.meins(o) or Spiel.art(o).t == "n" or w.is_empty() or not Begleiterlage.hat_leitung(id):
			continue
		var d := Vector2(o.x - w.x, o.z - w.z).length()
		if d < nah:
			nah = d
			best = id
	return best


## Einmal, wenn eine Seite aufgeht: hinfliegen oder das Fenster oeffnen, in dem das Gemeinte steht.
func bereite_vor(z: String, frei: Rect2) -> void:
	var t := _teile(z)
	match str(t[0]):
		"ort", "park":
			var id := _ort(t[1])
			if id:
				_fliege([id], frei)
		"leitung":
			if t[1] in LEITUNGEN:
				var l := _linie(t[1])
				if not l.is_empty():
					_fliege([l.a, l.b], frei)
			else:
				_fliege(enden(z), frei)
		"ui":
			if t[1] == "vorsorge":
				ui.leitstand.seite("strom").merk.ansicht = "vorsorge"
				ui.leitwarte("strom")
			elif t[1] == "netzansichten" and ui.bed.kamera.plan_an:
				ui.netzplan.zeige("winter")
			elif t[1] == "entwicklung" and ui.leiste.bereich == "bauen" and ui.bed.bauen.werkzeug.is_empty():
				## Das Baumenue verdeckt das Symbol.
				ui.leiste.oeffne("")


func _fliege(ids: Array, frei: Rect2) -> void:
	if ids.is_empty():
		return
	var m := Vector2.ZERO
	var alle_da := true
	for id: String in ids:
		var w := Spiel.ort(id)
		m += Vector2(w.x, w.z) / ids.size()
		alle_da = alle_da and frei.has_point(ui.bed.ort_im_bild(w))
	if alle_da and ui.leiste.bereich != "leitwarte":
		return
	if ui.leiste.gross_offen():
		ui.leiste.oeffne("")
	var weit := 0.0
	for id: String in ids:
		weit = maxf(weit, Vector2(Spiel.ort(id).x, Spiel.ort(id).z).distance_to(m))
	ui.bed.kamera.fliege(m, clampf(maxf(ui.bed.kamera.ziel_weite, weit * 4.0), 45.0, 150.0))


func finde(z: String, e: Dictionary) -> Array:
	if z.is_empty():
		return []
	var t := _teile(z)
	match str(t[0]):
		"ort", "park":
			return _kreis(_ort(t[1]))
		"leitung":
			return _leitung(z, t[1])
		"ui":
			return _ui(t[1], e)
		"kurve":
			return _kurve(t[1])
		"karte":
			return _zellen()
	return []


func _in_der_welt() -> bool:
	return not ui.leiste.gross_offen()


func _kreis(id: String) -> Array:
	if id.is_empty() or not _in_der_welt():
		return []
	var w := Spiel.ort(id)
	var b := ui.bed
	if w.has("zellen") and not b.kamera.plan_an:
		## Ein Park ist so gross wie seine Anlagen.
		var r := Rect2(b.im_bild(w.zellen[0].x, w.zellen[0].z, b.orte.hoehe_von(id)), Vector2.ZERO)
		for q: Dictionary in w.zellen:
			r = r.expand(b.im_bild(q.x, q.z, b.orte.hoehe_von(id)))
		return [{art = "kreis", m = r.get_center() - Vector2(0, 8), r = clampf(r.size.length() * 0.5 + 24.0, 40.0, 260.0)}]
	return [{art = "kreis", m = b.ort_im_bild(w) - Vector2(0, 8), r = clampf(float(Spiel.art(w).r) * b.kamera.massstab() * 1.15, 34.0, 200.0)}]


func _leitung(z: String, was: String) -> Array:
	if not _in_der_welt():
		return []
	if was in LEITUNGEN:
		var l := _linie(was)
		return [] if l.is_empty() else [{art = "zug", p = ui.bed.linie_im_bild(l)}]
	var x := enden(z)
	if x.is_empty() or not ui.bed.bauen.zug.is_empty():
		return []
	return [{art = "ziehen", a = ui.bed.ort_im_bild(Spiel.ort(x[0])) - Vector2(0, 14), b = ui.bed.ort_im_bild(Spiel.ort(x[1])) - Vector2(0, 14)}]


static func _kasten(r: Rect2) -> Array:
	return [{art = "kasten", r = r}] if r.has_area() else []


func _ui(was: String, e: Dictionary) -> Array:
	match was:
		"tempo":
			return _kasten(ui.kopf.tempo_stelle())
		"reserve":
			return _kasten(ui.kopf.reserve_stelle())
		"balken":
			return _kasten(ui.kopf.balken_stelle())
		"auftraege", "probleme":
			var a := lage.anfrage()
			var r := ui.aufgaben.stelle("auftrag:" + str(a.id)) if was == "auftraege" and not a.is_empty() else Rect2()
			return _kasten(r if r.has_area() else ui.aufgaben.stelle("auftrag" if was == "auftraege" else "problem"))
		"park_anlagen":
			return _kasten(ui.park.bauknopf())
		"netzansichten":
			return _kasten(ui.netzleiste.ansichten()) if ui.netzleiste.is_visible_in_tree() else []
		"vorsorge", "lager_stand", "lager_ziele", "lager_bezug":
			## Teile eines Fensters melden sich selbst mit ihrem Namen als Gruppe.
			var v := ui.get_tree().get_first_node_in_group(was) as Control
			return _kasten(v.get_global_rect()) if v and v.is_visible_in_tree() else []
		"bauen":
			## Ist das Menue schon offen, geht es um das Bauwerk darin.
			if ui.leiste.bereich == "bauen":
				var l: Array = []
				for k in gesucht(e):
					l.append_array(_kasten(ui.leiste.bauen.stelle_von(k)))
				return l
			var s := ui.leiste.symbolstelle(was)
			return [{art = "sechseck", m = s.get_center()}] if not ui.leiste.gross_offen() else []
	return _kasten(ui.leiste.symbolstelle(was)) if not ui.leiste.gross_offen() and ui.leiste.bereich != was else []


## Bauwerke, auf die der naechste Schritt wartet
static func gesucht(e: Dictionary) -> Array[String]:
	var l: Array[String] = []
	var alle := Begleiterdatei.schritte()
	var i := alle.find(e) + 1
	if i <= 0 or i >= alle.size():
		return l
	for b: String in alle[i].get("wenn", []):
		var z := Begleiterdatei.zerlege(b)
		if z[0] in ["gewaehlt", "beauftragt", "liefert"]:
			l.assign(z[1])
	return l


func _kurve(was: String) -> Array:
	var k := _groesste(was)
	if k == null and was == "hoechst":
		## In der Kurve eines Orts fehlt die Linie der eigenen Kraftwerke, hier kommt sie dazu.
		k = _groesste("last")
		if k:
			k.setze_eigen(float(Spiel.strom.reserve.eigen))
	return k.zeichen(was) if k else []


## Die groesste sichtbare Tageskurve, in der es das Gesuchte gibt
func _groesste(was: String) -> Tageskurve:
	var beste: Tageskurve = null
	for n in ui.get_tree().get_nodes_in_group("tageskurve"):
		var k := n as Tageskurve
		if k.klein or not k.is_visible_in_tree() or k.size.x < 100.0 or k.modulate.a < 0.1 or not k.hat(was):
			continue
		if beste == null or k.size.x > beste.size.x:
			beste = k
	return beste


## Ein paar gute, freie Zellen nebeneinander, vorgemacht als Zug mit der Maus
func _zellen() -> Array:
	var z := ui.bed.bauen.zellen
	if z.art.is_empty() or not ui.bed.bauen.zellen.wahl.is_empty() or z.zieht():
		return []
	var x := z.vorschlag(Begleiterfenster.freies_bild(ui.flaeche.size), ui.bed.im_bild)
	return [] if x.is_empty() else [{art = "ziehen", a = x[0], b = x[1], feld = true}]


# ---------- Tafel ----------
## Kurven und Zahlen, die gerade nirgends stehen, kommen ueber das Fenster des Begleiters. Leer, wenn nichts dazugehoert.
func tafel(z: String, e: Dictionary, breit: float) -> Control:
	var t := _teile(z)
	if t[0] == "werte":
		var v := Stil.stapel(6)
		for x: Array in _zahlen(t[1]):
			v.add_child(Stil.strich() if x.is_empty() else Zeile.wechsel(x[0], x[1], x[2], x[3]) if x.size() == 4 else Zeile.neu(x[0], x[1], x[2] if x.size() > 2 else Werte.TEXT))
		return v
	if t[0] != "kurve" or not _kurve(t[1]).is_empty():
		return null
	var k := Tageskurve.neu(breit, 210.0)
	var s: Dictionary = Spiel.strom
	match str(t[1]):
		"last", "spitze", "hoechst":
			if not Spiel.d.get("cust", {}).has("alt"):
				return null
			k.linien = [{name = Spiel.ort("alt").n, werte = Spiel.d.cust.alt.l, farbe = Werte.TEXT}]
			if t[1] == "hoechst":
				k.setze_eigen(float(s.reserve.eigen))
			k.fertig()
		"vorher", "nachher":
			var x := Strombild.vergleichstage(Spiel.s, lage.parks())
			k.zeige_tag(x[t[1]])
		"eigen":
			## So saehe es aus, wenn der Ort aus der Aufforderung dazukommt.
			var x := enden(str(e.get("tun", {}).get("ziel", "")))
			if x.is_empty() or Begleiterlage.hat_leitung(x[1]):
				k.zeige_tag(Strombild.form(Spiel.d), s.reserve)
			else:
				var a := Spiel.auskunft({ort = x[1], von = x[0], v = 0})
				if a.is_empty():
					## Noch nicht gerechnet, der Begleiter fragt gleich wieder.
					k.free()
					return null
				var tag := Sechstage.schlimmster(a.tage)
				k.zeige_tag(a.tage[tag], a.reserve, s.tage[tag])
		_:
			k.zeige_tag(Strombild.form(Spiel.d), s.reserve)
	return k


func _je(v: float) -> String:
	return Texte.t("lw.je_mwh", [roundi(v)])


## [Name, Wert, Farbe], [Name, vorher, nachher, Farbe] oder leer fuer einen Strich
func _zahlen(was: String) -> Array:
	var werk := Begleiterworte.kosten(Begleiterworte.eigenes_werk())
	match was:
		"preis_kosten":
			var p := Begleiterworte.preis("alt")
			return [[Texte.t("begleiter.z_altdorf"), _je(p)], [Texte.t("begleiter.z_werk"), _je(werk)], [], [Texte.t("begleiter.z_bleibt"), _je(roundf(p) - roundf(werk)), Werte.GUT if p > werk else Werte.ROT]]
		"import_kosten":
			return [[Texte.t("begleiter.z_import"), _je(Begleiterworte.importpreis()), Werte.WARN], [Texte.t("begleiter.z_werk"), _je(werk)]]
		"vergleich":
			var v := Begleiterworte.parkvergleich(lage.parks())
			return [[Texte.t("begleiter.z_menge"), str(roundi(v.vorher.import)), Texte.t("begleiter.mwh_tag", [roundi(v.nachher.import)]), Werte.GUT if v.nachher.import < v.vorher.import else Werte.TEXT],
				[Texte.t("begleiter.z_mittel"), str(roundi(v.vorher.kosten)), _je(v.nachher.kosten), Werte.GUT if v.nachher.kosten < v.vorher.kosten else Werte.WARN]]
	return []
