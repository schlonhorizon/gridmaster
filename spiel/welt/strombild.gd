class_name Strombild
extends RefCounted
## Buendelt, was Leiste, Fenster und Leitwarte ueber Strom wissen wollen. Gerechnet wird in den Regeln
## (docs/auftraege/runde5-absprache.md). Laeuft auch im Hintergrund, darum ohne Zugriff auf Spiel.

const R := preload("res://regeln/regeln.gd")
const TAGE := ["soa", "sob", "soc", "wia", "wib", "wic"]
const JAHRESZEIT := {so = 4, wi = 10}
const SPEICHER := ["bat", "psw"]
## Stunden mit weniger Luecke zaehlen nicht als Ausfall.
const NICHTS := 0.05


## Alles zum jetzigen Stand. probleme aus Spiel._suche_probleme.
static func berechne(s: Dictionary, probleme: Array = []) -> Dictionary:
	var k := _mit_sturm(s)
	var aus := {tage = R.typtage(k), reserve = reserve(k), netz = R.netzanschluss(s), preise = preise(s), netze = R.netze(s), abregeln = abregelfolge(s), krise = R.krisenreserve(k)}
	aus.merge(heute(s, -1, probleme))
	return aus


# ---------- Was heute ist ----------
## {moeglich, nicht_an: MW je Stunde, quellen: {Ort: {moeglich, hoechst, abgeregelt, grund}}, schaden}
## nicht_an: Strom waere da, er kommt nur nicht durch. Fehlt er wegen eines abgeschnittenen Kraftwerks, zaehlt er nicht dazu.
static func heute(s: Dictionary, netz: int = -1, probleme: Array = []) -> Dictionary:
	var k := _mit_sturm(s)
	var sch := schaden(k, netz)
	var moeglich_: Array[float] = []
	var quellen := {}
	var blank := _nur_was_steht(s)
	for h in 24:
		var j: Dictionary = R.strom_jetzt(blank, float(h), netz)
		moeglich_.append(float(j.moeglich))
		for g: Dictionary in j.quellen:
			for o: Dictionary in g.get("orte", []):
				if not quellen.has(o.id):
					quellen[o.id] = {moeglich = _nullen(), abgeregelt = _nullen(), hoechst = o.hoechst, grund = ""}
				var q: Dictionary = quellen[o.id]
				q.moeglich[h] = float(o.get("moeglich", o.mw))
				q.abgeregelt[h] = float(o.get("abgeregelt", 0.0))
				if o.get("abregeln_grund", ""):
					q.grund = o.abregeln_grund
	return {moeglich = moeglich_, nicht_an = _nicht_an(k, netz, sch, probleme), quellen = quellen, schaden = sch}


## Wie kommt_nicht_an in Regeln.strom_jetzt, nur fuer alle Stunden auf einmal. Dort wird das heile Netz fuer jede
## Stunde neu gerechnet, das dauert auf grossen Karten fuenf Sekunden.
static func _nicht_an(k: Dictionary, netz: int, sch: Dictionary, probleme: Array) -> Array[float]:
	var aus := _nullen()
	var liegt := not (sch.leitungen as Array).is_empty()
	## Volle Leitungen und fehlende Verbindungen: Die Kraftwerke wuerden reichen.
	var netzorte: Array = probleme.filter(func(p: Dictionary) -> bool: return str(p.grund) in ["leitung_voll", "trafo_voll", "getrennt"]).map(func(p: Dictionary) -> String: return p.ort)
	if not liegt and netzorte.is_empty():
		return aus
	var d: Dictionary = RegelnNetz.heute(RegelnStromdaten._teilzustand_mit_schaden(k, netz))
	var heil: Dictionary = RegelnNetz.heute(RegelnStromdaten._teilzustand_fuer_netz(RegelnStromdaten._heiler_zustand(k), netz)) if liegt else {}
	for h in 24:
		var fehlt := maxf(0.0, float(d.load[h]) - float(d.srv[h]))
		if not liegt:
			for id: String in netzorte:
				aus[h] += maxf(0.0, float(d.cust[id].l[h]) - float(d.cust[id].s[h])) if d.cust.has(id) else 0.0
			aus[h] = minf(aus[h], fehlt)
			continue
		var ab := 0.0
		for id: String in sch.abgeschnitten:
			ab += float(d.cust[id].l[h]) if d.cust.has(id) else 0.0
		aus[h] = minf(fehlt, ab if not (sch.werke as Array).is_empty() else maxf(ab, fehlt - maxf(0.0, float(heil.load[h]) - float(heil.srv[h]))))
	return aus


static func _nullen() -> Array[float]:
	var a: Array[float] = []
	a.resize(24)
	a.fill(0.0)
	return a


## Derselbe Stand ohne die umgestuerzten Leitungen. Eine Doppelleitung hat dann nur noch einen Stromkreis.
static func _nur_was_steht(s: Dictionary) -> Dictionary:
	if not (s.lines as Array).any(func(l: Dictionary) -> bool: return l.st == "aus"):
		return s
	var k := s.duplicate()
	k.lines = []
	for l: Dictionary in s.lines:
		if l.st != "aus":
			k.lines.append(l)
		elif int(l.get("sys", 1)) >= 2:
			k.lines.append(l.merged({st = "ok", sys = 1}, true))
	return k


## Regeln.schaden, dazu abgeschnitten: Orte ganz ohne Verbindung, werke: Kraftwerke, die deshalb niemanden mehr erreichen
static func schaden(s: Dictionary, netz: int = -1) -> Dictionary:
	var k := _mit_sturm(s)
	var e: Dictionary = (R.schaden(k, netz) as Dictionary).duplicate()
	e.abgeschnitten = []
	e.werke = []
	if (e.leitungen as Array).is_empty():
		return e
	var liegt := RegelnStromdaten._aktive_hit_ids(k)
	var da := RegelnStromdaten._erreichbare_orte(k, liegt, true)
	e.abgeschnitten = (e.orte as Array).filter(func(id: String) -> bool: return not da.has(id))
	if float(e.erzeugung_mw) > NICHTS:
		var heil := RegelnStromdaten._erreichbare_orte(RegelnStromdaten._heiler_zustand(k))
		var ist := RegelnStromdaten._erreichbare_orte(k, liegt)
		e.werke = (k.sites as Dictionary).keys().filter(func(id: String) -> bool:
			return k.sites[id].st == "ok" and RegelnDaten.ARTEN[k.sites[id].k].t == "g" and heil.has(id) and not ist.has(id))
	return e


## Die Schadensrechnung der Regeln sucht im Sturmmonat unter hit.l, die Leitungen stehen aber in hit.ids.
static func _mit_sturm(s: Dictionary) -> Dictionary:
	if not s.get("hit") is Dictionary or (s.hit as Dictionary).has("l"):
		return s
	var k := s.duplicate()
	k.hit = (s.hit as Dictionary).duplicate()
	k.hit.l = s.hit.ids
	return k


## Die Tagesrechnung in der Form von typtage, mit „kommt nicht an“ getrennt von „fehlt“
static func form_heute(d: Dictionary, nicht_an: Array) -> Dictionary:
	var f := form(d)
	f.nicht_an = nicht_an
	f.fehlt = range(24).map(func(h: int) -> float: return maxf(0.0, float(f.fehlt[h]) - float(nicht_an[h])))
	return f


## Ein Tag im Einzelnen, auch fuer ein einzelnes Netz: {d, tag, tage, reserve}. wann ist leer fuer heute oder einer aus TAGE.
static func tagesbild(s: Dictionary, wann: String, netz: int) -> Dictionary:
	if wann.is_empty():
		var k := RegelnStromdaten._teilzustand_mit_schaden(_mit_sturm(s), netz)
		var d := RegelnNetz.heute(k)
		return {d = d, tag = form_heute(d, heute(s, netz).nicht_an), tage = R.typtage(_mit_sturm(s), {}, netz), reserve = reserve(_mit_sturm(s), netz)}
	## Ein typischer Tag fragt, ob das Netz grundsaetzlich reicht. Umgestuerzte Leitungen gelten dort als repariert.
	var k := RegelnStromdaten._teilzustand_fuer_netz(RegelnStromdaten._heiler_zustand(_mit_sturm(s)), netz)
	var w := RegelnStromdaten._typtag_wetter(wann)
	var d := RegelnNetz.rechne_tag(k, int(w.m), w.wx, {soc = 0.45, brenn_fak = RegelnRohstoffe.reserve_faktoren(k)} if RegelnR2.ist_r2(k) else {soc = 0.45})
	return {d = d, tag = form(d), tage = R.typtage(k), reserve = reserve(k)}


## Eine Tagesrechnung in der Form von typtage
static func form(d: Dictionary) -> Dictionary:
	return RegelnStromdaten._baue_typtag_ergebnis(d)


## import_max ist hier, was davon bei den Kunden ankommt.
static func reserve(s: Dictionary, netz: int = -1) -> Dictionary:
	var r: Dictionary = R.reserve(s, {}, netz).duplicate()
	r.import_max = r.get("import_ankommend", r.import_max)
	return r


## Preise des Tages je Stunde: {import, export}
static func preise(s: Dictionary) -> Dictionary:
	var imp: Array[float] = []
	var ex: Array[float] = []
	var q := RegelnDaten.jahreszeit(int(s.m))
	for h in 24:
		imp.append(RegelnNetz._import_preis(s, h, q, s.wx))
		ex.append(RegelnNetz._export_preis(s, h, q, s.wx))
	return {import = imp, export = ex}


## Wer bei zu viel Strom zuerst heruntergefahren wird: erst nach Wunsch, dann die teuersten zuerst
static func abregelfolge(s: Dictionary) -> Array:
	var netz := {}
	for x: Dictionary in s.lines:
		if x.st == "ok":
			netz[x.a] = true
			netz[x.b] = true
	var l: Array = []
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o.k]
		if t.t == "g" and o.st == "ok" and netz.has(id) and not str(t.src) in SPEICHER:
			var k := RegelnDaten.brennstoff_kosten_je_mwh(s, o) + (RegelnR2.co2_kosten_je_mwh(s, o) if RegelnR2.ist_r2(s) else 0.0)
			l.append([["zuerst", "normal", "zuletzt"].find(o.get("abregeln", "normal")), -k, id])
	l.sort()
	return l.map(func(e: Array) -> String: return e[2])


# ---------- Spielstand mit einem gedachten Anschluss ----------
## mit: {ort, von} fuer einen Kunden, {bau, x, z} fuer ein Kraftwerk
static func _mit(s: Dictionary, mit: Dictionary) -> Dictionary:
	if mit.is_empty():
		return s
	var k := s.duplicate()
	k.sites = (s.sites as Dictionary).duplicate()
	k.lines = (s.lines as Array).duplicate()
	var id := ""
	if mit.has("ort"):
		id = mit.ort
		var o: Dictionary = (k.sites[id] as Dictionary).duplicate()
		o.on = 1
		o.st = "ok"
		k.sites[id] = o
	else:
		id = "?"
		var t: Dictionary = RegelnDaten.ARTEN[mit.bau]
		k.sites[id] = {id = id, k = mit.bau, n = "", st = "ok", f = "", x = float(mit.get("x", 0.0)), z = float(mit.get("z", 0.0)), mw = float(t.get("mw", 0.0)), q = float(mit.get("q", 1.0)), m0 = int(s.m), bau = int(s.m)}
		if t.t == "c":
			k.sites[id].on = 1
			k.sites[id].mw = float(mit.get("mw", t.get("mw", 1.0)))
	for l: Dictionary in k.lines:
		if (l.a == id or l.b == id) and l.st == "ok":
			return k
	var von: String = mit.get("von", "")
	var v := 0
	if von.is_empty():
		var a := _naechster(s, k.sites[id])
		von = a[0]
		v = a[1]
	else:
		v = int(mit.get("v", _gemeinsam(k.sites[id], k.sites[von])))
	if von:
		k.lines.append({id = -7, a = von, b = id, v = maxi(0, v), st = "ok", d = 5.0, age = 0})
	return k


static func _gemeinsam(a: Dictionary, b: Dictionary) -> int:
	var hoch := -1
	for v: int in RegelnDaten.ARTEN[a.k].lv:
		if v in (RegelnDaten.ARTEN[b.k].lv as Array):
			hoch = maxi(hoch, v)
	return hoch


## Der naechste Ort im Netz, an den sich etwas anschliessen laesst: [Ort, Spannung]
static func _naechster(s: Dictionary, o: Dictionary) -> Array:
	var netz: Dictionary = RegelnNetz.erreichbar(s)
	var best := INF
	var wahl := ["", 0]
	for id: String in s.sites:
		var w: Dictionary = s.sites[id]
		if id == str(o.id):
			continue
		var v := _gemeinsam(o, w)
		if v < 0 or not netz.has("%s%d" % [id, v]):
			continue
		var weit := Vector2(float(w.x) - float(o.x), float(w.z) - float(o.z)).length()
		if weit < best:
			best = weit
			wahl = [id, v]
	return wahl


# ---------- Was ein neuer Anschluss oder Bau ausloest ----------
## Alles auf einmal fuer das Fenster: {tage, reserve, ergebnis, einzel, kosten_mwh}
static func auskunft(s: Dictionary, mit: Dictionary) -> Dictionary:
	var k := _mit(s, mit)
	var aus := {tage = R.typtage(k), reserve = reserve(k), ergebnis = float(R.geld_lage(k).erwartet), einzel = _einzel(k, mit)}
	if mit.has("bau") and RegelnDaten.ARTEN[mit.bau].t == "g" and not str(RegelnDaten.ARTEN[mit.bau].src) in SPEICHER:
		## Ueber Tage ohne, mit etwas und mit viel Wind. Ein windiger Tag allein laesst ein Gaskraftwerk viel zu teuer aussehen.
		var geld := 0.0
		var mwh := 0.0
		for tag: String in ["wia", "wib", "wic", "sob"]:
			var w := RegelnStromdaten._typtag_wetter(tag)
			var e: Dictionary = R.ertrag(k, k.sites["?"], RegelnNetz.rechne_tag(k, int(w.m), w.wx, {}))
			geld += float(e.get("ausgaben", 0.0))
			mwh += float(e.get("mwh_monat", 0.0))
		aus.kosten_mwh = geld * 1000.0 / mwh if mwh > 1.0 else 0.0
	return aus


## Derselbe Wintertag ohne und mit diesen Kraftwerken: {vorher, nachher} mit {import, kosten, preis} in MWh am Tag und Euro je MWh
static func vergleich(s: Dictionary, werke: Array) -> Dictionary:
	var ohne := s.duplicate()
	ohne.sites = (s.sites as Dictionary).duplicate()
	for id: String in werke:
		var o: Dictionary = (s.sites[id] as Dictionary).duplicate()
		o.st = "aus"
		ohne.sites[id] = o
	return {vorher = _mischpreis(ohne), nachher = _mischpreis(s)}


## Derselbe windige Wintertag ohne und mit diesen Kraftwerken, je in der Form von typtage
static func vergleichstage(s: Dictionary, werke: Array) -> Dictionary:
	var ohne := s.duplicate()
	ohne.sites = (s.sites as Dictionary).duplicate()
	for id: String in werke:
		var o: Dictionary = (s.sites[id] as Dictionary).duplicate()
		o.st = "aus"
		ohne.sites[id] = o
	var w := RegelnStromdaten._typtag_wetter("wib")
	return {vorher = form(RegelnNetz.rechne_tag(ohne, int(w.m), w.wx, {soc = 0.45})), nachher = form(RegelnNetz.rechne_tag(s, int(w.m), w.wx, {soc = 0.45}))}


## Was eine MWh im Durchschnitt kostet, eigene Kraftwerke und Import zusammen
static func _mischpreis(s: Dictionary) -> Dictionary:
	var w := RegelnStromdaten._typtag_wetter("wib")
	var d := RegelnNetz.rechne_tag(s, int(w.m), w.wx, {soc = 0.45})
	var geld := 0.0
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		if o.st == "ok" and RegelnDaten.ARTEN[o.k].t in ["g", "n"]:
			geld += float(R.ertrag(s, o, d).get("ausgaben", 0.0))
	return {import = summe(d.imp), kosten = geld * 1000.0 / maxf(1.0, summe(d.srv) * 30.0), preis = kundenpreis(s)}


## Was die Kunden am Netz im Durchschnitt je MWh zahlen
static func kundenpreis(s: Dictionary) -> float:
	var geld := 0.0
	var mw := 0.0
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		if RegelnDaten.ARTEN[o.k].t == "c" and o.get("on", 0):
			geld += float(R.ortsdaten(s, id).preis) * float(o.mw)
			mw += float(o.mw)
	return geld / maxf(0.01, mw)


static func monat(s: Dictionary, tag: String) -> int:
	@warning_ignore("integer_division")
	return int(s.m) / 12 * 12 + int(JAHRESZEIT[tag.left(2)])


## Der Verbrauch des neuen Kunden je Tag
static func _einzel(k: Dictionary, mit: Dictionary) -> Dictionary:
	var aus := {}
	if mit.has("ort"):
		for t: String in TAGE:
			aus[t] = verbrauch(k, k.sites[mit.ort], monat(k, t))
	return aus


static func stunden(fehlt: Array) -> Array:
	return range(24).filter(func(h: int) -> bool: return float(fehlt[h]) > NICHTS)


static func summe(a: Array) -> float:
	var x := 0.0
	for v: float in a:
		x += v
	return x


static func verbrauch(s: Dictionary, o: Dictionary, m: int) -> Array:
	return range(24).map(func(h: int) -> float: return RegelnDaten.bedarf(s, o, m, h))
