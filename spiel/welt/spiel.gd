extends Node
## Die einzige Stelle, die mit den Regeln spricht. Haelt Spielstand, Tagesrechnung und Uhr.
## Die Tagesrechnung laeuft in einem eigenen Thread auf einer Kopie des Spielstands.

const R := preload("res://regeln/regeln.gd")
## Neue Spiele laufen mit diesen Regeln, alte Staende behalten ihre.
const REGELWERK := 2
## Spielstunden je Sekunde
const TEMPO := [0.0, 0.8, 2.0, 5.0]
## So viele Stunden vor und nach Mitternacht gehen zwei Tage ineinander ueber.
const VORLAUF := 2.0

## Orte, Leitungen, Felder oder Geld haben sich geaendert.
signal stand_neu
## Ein anderer Spielstand ist geladen, alles neu aufbauen.
signal spiel_neu
## Tagesrechnung und Ausblick sind frisch.
signal rechnung_neu
signal ereignisse(liste: Array)
signal tempo_neu
signal sturm_los(ids: Array)
## Die Antwort auf eine Frage mit auskunft() liegt bereit.
signal auskunft_neu

var karte_id := "buchtal2"
var firmenname := ""
var schwierigkeit := "normal"
var regelwerk := REGELWERK
var s: Dictionary = {}
var d: Dictionary = {}
var o: Dictionary = {}
## Wer hat heute zu wenig Strom und warum: {ort, ab, fehlt, grund, leitung oder trafo}
var probleme: Array = []
var ergebnis := 0.0
## Bilanz mit der Frage, wie viel das Netz am kaeltesten Abend durchlaesst.
var netz_bilanz: Dictionary = {}
## Haerteste Stunde des Jahres, siehe Regeln.lage_schlimmste
var schlimmste: Dictionary = {}
## Kauf und Verkauf ueber die Grenzleitung, siehe Regeln.stromhandel
var stromhandel: Dictionary = {}
## Strommix, CO2 und Grenzwert, siehe Regeln.umwelt
var umwelt: Dictionary = {}
## Erzeugung und Verbrauch mit Schwankungsbereich, siehe Regeln.spannweite
var spanne: Dictionary = {}
## Aussichten der naechsten drei Monate mit dem, was dann fehlt
var wetter: Array = []
## Normaler Monat, letzter Monat und warum er anders war, siehe Regeln.geld_lage
var geld: Dictionary = {}
## Oekostrom: was da ist und wer ihn bekommt, siehe Regeln.gruenstrom
var oeko: Dictionary = {}
## Orte, denen schon laenger Strom fehlt, siehe Regeln.mangel, und Kraftwerke am Ende ihrer Laufzeit, siehe Regeln.altern
var mangel: Array = []
var alter: Array = []
## Die sechs Tage, Reserve, Netzanschluss und Preise, siehe Strombild.berechne
var strom: Dictionary = {}
var arten: Dictionary = {}
var spannungen: Array = []
var zeit := 7.0
var tempo := 0:
	set(v):
		if v != tempo:
			tempo = v
			tempo_neu.emit()
## Der Begleiter hat noch etwas zu sagen: Bis dahin geht es hoechstens in der ersten Stufe.
var bremse := false
## Offene Fenster halten die Zeit an.
var halt := 0
var speichern_an := true

## Planungsmodus
var planung := Planung.new()

var _nr := 0
var _gerechnet := -1
var _rechnet := -1
var _nochmal := false
## Teile des Spielstands, die die Regeln nie anfassen und nach denen niemand neu rechnet
const NUR_OBERFLAECHE: Array[String] = ["begleiter"]
var _monat := {nr = -1, fertig = false, erg = {}}
var _auftraege: Array[int] = []
var _linie_nr: Dictionary = {}
var _gesichert := -1
## Der Nachbartag, solange er um Mitternacht mitklingt: {d, linien, wind}
var _neben: Dictionary = {}
var _neben_nr := -1
var _anteil := 0.0
var _anteil_start := 0.0
var _antworten: Dictionary = {}
var _antworten_nr := -1
var _frage: Array = []
var _fragt := false
var _handel: Array = []
var _handel_m := -1


# ---------- Anfangen, laden, speichern ----------
## Neue Spiele beginnen auf der grossen Karte, sobald es sie gibt.
static func beste_karte() -> String:
	return "buchtal2" if FileAccess.file_exists("res://daten/karten/buchtal2.json") else "buchtal"


func bereite_vor() -> void:
	R.lade_karte(karte_id)
	arten = R.arten()
	spannungen = R.spannungen()


func setze_stand(neu: Dictionary) -> void:
	_nr += 1
	s = neu
	spannungen = R.spannungen(s)
	zeit = float(s.get("h", 7.0))
	_neben = {}
	_anteil = 0.0
	_uebernimm(_rechne(s.duplicate(true)))
	planung.an = false
	spiel_neu.emit()
	stand_neu.emit()
	rechnung_neu.emit()


func neues_spiel(saat: int = -1) -> void:
	tempo = 0
	setze_stand(R.neues_spiel(saat if saat >= 0 else randi() % 1000000 + 1, regelwerk, schwierigkeit))


## Was im Hauptmenue gewaehlt wurde. Ohne Auftrag ein neues Spiel mit den ueblichen Werten.
func uebernimm_auftrag() -> void:
	var a := MenueUebergabe.hole_auftrag(true)
	karte_id = a.get("karte", beste_karte())
	firmenname = a.get("firmenname", "")
	schwierigkeit = a.get("schwierigkeit", "normal")
	regelwerk = int(a.get("regelwerk", REGELWERK))
	if a.get("art") != "laden" and karte_id == "buchtal" and regelwerk >= 2:
		karte_id = beste_karte()
	bereite_vor()
	tempo = 0
	if a.get("art") == "laden" and a.get("s") is Dictionary:
		setze_stand(a.s)
	else:
		neues_spiel()
		## Ohne Einfuehrung fallen nur die Schritte weg, die Themen kommen trotzdem.
		s.einfuehrung = 1 if a.get("einfuehrung", true) else 0


## Alles, was das Menue zum Speichern braucht.
func paket() -> Dictionary:
	if s.is_empty():
		return {}
	s.h = zeit
	return {karte = karte_id, firmenname = firmenname, regelwerk = int(s.get("regelwerk", 1)), schwierigkeit = schwierigkeit, s = s}


## Sichert auf einen der drei Autosave-Plaetze. Ein verlorenes Spiel wird nicht gesichert.
func speichere(bild: Image = null) -> void:
	if speichern_an and not s.is_empty() and not s.over and _gesichert != _nr:
		_gesichert = _nr
		Spielstaende.autosave(paket(), bild)


## Die Welt wird verlassen: sichern und alles vergessen.
func verlasse(bild: Image = null) -> void:
	speichere(bild)
	MenueUebergabe.loese_spiel_ab()
	tempo = 0
	halt = 0
	s = {}


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST:
		speichere()


func _exit_tree() -> void:
	for a in _auftraege:
		WorkerThreadPool.wait_for_task_completion(a)


# ---------- Rechnen im Hintergrund ----------
static func _rechne(kopie: Dictionary) -> Dictionary:
	var tag: Dictionary = R.heute(kopie)
	var ids: Array[int] = []
	for l: Dictionary in kopie.lines:
		ids.append(int(l.id))
	## Nach jeder Aenderung neu pruefen, ob heute Strom fehlt. Einmal entschieden, bleibt es dabei.
	if not notfall_entschieden(kopie):
		kopie.notfall = null
		RegelnNotfall.pruefe(kopie, tag)
	var schwach := _suche_probleme(kopie, tag)
	return {mix = RegelnFinanzlage.monatsmix(kopie, tag) if RegelnR2.ist_r2(kopie) else {}, notfall = kopie.get("notfall"), d = tag, o = R.ausblick(kopie), linien = ids, ergebnis = R.ergebnis(kopie, tag), netz = R.bilanz(kopie, 12.0, true), schlimm = R.lage_schlimmste(kopie), handel = R.stromhandel(kopie), umwelt = RegelnUmwelt.berechne(kopie, tag), probleme = schwach, spanne = R.spannweite(kopie), wetter = Aussichten.berechne(kopie), geld = R.geld_lage(kopie), oeko = RegelnOekostrom.berechne(kopie, tag), strom = Strombild.berechne(kopie, schwach), mangel = RegelnNotfall.mangel(kopie, tag), alter = R.altern(kopie)}


## Alles, was von hier aus zu erreichen ist. Zwischen zwei Spannungen kommt Strom nur im Umspannwerk hinueber.
static func _verbunden(k: Dictionary, von: String, ueberall: bool) -> Dictionary:
	var da: Dictionary = {}
	var offen: Array = (R.arten()[k.sites[von].k].lv as Array).map(func(v: Variant) -> Array: return [von, int(v)])
	while not offen.is_empty():
		var x: Array = offen.pop_back()
		if da.has(x):
			continue
		da[x] = true
		if ueberall or x[0] != von and R.arten()[k.sites[x[0]].k].has("tr"):
			for v: Variant in R.arten()[k.sites[x[0]].k].lv:
				offen.append([x[0], int(v)])
		for l: Dictionary in k.lines:
			if l.st == "ok" and int(l.v) == x[1] and (l.a == x[0] or l.b == x[0]):
				offen.append([l.b if l.a == x[0] else l.a, x[1]])
	var orte: Dictionary = {}
	for x: Array in da:
		orte[x[0]] = true
	return orte


## Anderswo waere genug Strom, er kommt nur nicht her. uebergang: Es fehlt bloss ein Umspannwerk.
static func _getrennt(k: Dictionary, tag: Dictionary, id: String, h: int, luecke: float) -> Dictionary:
	var hier := _verbunden(k, id, false)
	var frei := 0.0
	var quellen: Array = []
	var fern: Array = []
	for g: String in tag.gen:
		var t: Dictionary = R.arten()[k.sites[g].k]
		if t.t != "g":
			continue
		if hier.has(g):
			quellen.append(g)
		elif not str(t.src) in ["wind", "solar"]:
			var uebrig := float(k.sites[g].get("mw", t.mw)) - float(tag.gen[g][h])
			if uebrig > 0.5:
				frei += uebrig
				fern.append(g)
	if quellen.is_empty() or frei < luecke:
		return {}
	var alles := _verbunden(k, id, true)
	return {grund = "getrennt", quellen = quellen, uebergang = fern.any(func(g: String) -> bool: return alles.has(g))}


## Warum fehlt Strom? Gegenprobe: Hilft es, genau diese volle Leitung zu verdoppeln?
static func _suche_probleme(k: Dictionary, tag: Dictionary) -> Array:
	var aus: Array = []
	for id: String in tag.cust:
		var q: Dictionary = tag.cust[id]
		var ab := -1
		var fehlt := 0.0
		for h in 24:
			var f: float = q.l[h] - q.s[h]
			if f > 0.05:
				if ab < 0:
					ab = h
				fehlt = maxf(fehlt, f)
		if ab >= 0:
			aus.append({ort = id, ab = ab, fehlt = fehlt, grund = "erzeugung"})
	aus.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fehlt > b.fehlt)
	var arten_: Dictionary = R.arten()
	## Wem nur wegen einer umgestuerzten Leitung Strom fehlt
	var sch := Strombild.schaden(k)
	for p in aus:
		if p.ort in sch.orte:
			p.grund = "umgestuerzt"
	for i in mini(3, aus.size()):
		var p: Dictionary = aus[i]
		if p.grund != "erzeugung":
			continue
		var h: int = p.ab
		var luecke: float = tag.cust[p.ort].l[h] - tag.cust[p.ort].s[h]
		var geprueft := 0
		for n in (k.lines as Array).size():
			var l: Dictionary = k.lines[n]
			if l.st != "ok" or absf(tag.line[n][h]) < float(R.spannungen(k)[int(l.v)].cap) * 0.98 or geprueft >= 6:
				continue
			geprueft += 1
			var probe := k.duplicate()
			var zwei := l.duplicate()
			zwei.id = -1
			probe.lines = (k.lines as Array) + [zwei]
			var opt := {hours = [h]}
			if k.get("hit") is Dictionary:
				opt["out"] = k.hit.ids
				opt["from"] = int(k.hit.h)
			var e: Dictionary = RegelnNetz.rechne_tag(probe, int(k.m), k.wx, opt)
			if luecke - (e.cust[p.ort].l[h] - e.cust[p.ort].s[h]) > 0.05:
				p.grund = "leitung_voll"
				p.leitung = int(l.id)
				break
		if p.grund != "erzeugung":
			continue
		for id: String in tag.tr:
			var voll: float = float(arten_[k.sites[id].k].tr) * (1.5 if k.sk.get("trafo", 0) else 1.0)
			if tag.tr[id][h] > voll * 0.98:
				p.grund = "trafo_voll"
				p.trafo = id
				break
		if p.grund != "erzeugung":
			continue
		var g := _getrennt(k, tag, p.ort, h, luecke)
		if not g.is_empty():
			p.merge(g, true)
	return aus


func _uebernimm(e: Dictionary) -> void:
	if r2() and not notfall_entschieden(s):
		s.notfall = e.notfall
	_gerechnet = _nr
	## Den Monatsmix gibt es sonst erst auf Nachfrage im Hauptthread, auf grossen Karten steht das Bild dafuer 300 ms.
	if not (e.mix as Dictionary).is_empty():
		RegelnFinanzlage._cache_mix_sig = RegelnFinanzlage._signatur(s, true)
		RegelnFinanzlage._cache_mix_erg = e.mix
	d = e.d
	o = e.o
	ergebnis = e.ergebnis
	probleme = e.probleme
	spanne = e.spanne
	wetter = e.wetter
	geld = e.geld
	oeko = e.oeko
	mangel = e.mangel
	alter = e.alter
	strom = e.strom
	netz_bilanz = e.netz
	stromhandel = e.handel
	umwelt = e.umwelt
	schlimmste = e.schlimm
	## Was nicht durchs Netz passt, hilft auch im schlimmsten Fall nicht.
	if netz_bilanz.get("netz_bremst", false) and not schlimmste.is_empty():
		spanne.erzeugung.sicher = minf(spanne.erzeugung.sicher, float(netz_bilanz.kommt_an))
		schlimmste.uebrig = minf(schlimmste.uebrig, float(netz_bilanz.kommt_an) - float(schlimmste.bedarf))
	_linie_nr.clear()
	for i in (e.linien as Array).size():
		_linie_nr[e.linien[i]] = i


func rechne_neu() -> void:
	if _rechnet >= 0:
		_nochmal = true
		return
	_rechnet = _nr
	var nr := _nr
	var kopie := s.duplicate(true)
	_auftraege.append(WorkerThreadPool.add_task(func() -> void: _tag_fertig.call_deferred(_rechne(kopie), nr)))


func _tag_fertig(e: Dictionary, nr: int) -> void:
	_rechnet = -1
	if nr == _nr:
		_uebernimm(e)
		rechnung_neu.emit()
	elif _nochmal or nr != _nr:
		_nochmal = false
		rechne_neu()
		return
	_nochmal = false


## Aendert sich mit jeder Aktion und jedem Monat.
func stand_nummer() -> int:
	return _nr


## Stand, zu dem die letzte fertige Rechnung gehoert
func rechnung_nummer() -> int:
	return _gerechnet


func rechnet() -> bool:
	return _rechnet >= 0


## Den Monatswechsel schon kurz vor Mitternacht vorbereiten.
func _bereite_monat_vor() -> void:
	if _monat.nr == _nr:
		return
	_monat = {nr = _nr, fertig = false, erg = {}}
	var nr := _nr
	var kopie := s.duplicate(true)
	_auftraege.append(WorkerThreadPool.add_task(func() -> void:
		var ev: Array = R.monat_weiter(kopie)
		var e := _rechne(kopie.duplicate(true))
		e.s = kopie
		e.ev = ev
		_monat_fertig.call_deferred(e, nr)))


func _monat_fertig(e: Dictionary, nr: int) -> void:
	if _monat.nr == nr:
		_monat.erg = e
		_monat.fertig = true


func _process(dt: float) -> void:
	for i in range(_auftraege.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_auftraege[i]):
			WorkerThreadPool.wait_for_task_completion(_auftraege[i])
			_auftraege.remove_at(i)
	if s.is_empty():
		return
	if laeuft():
		var schnell: float = TEMPO[mini(tempo, 1) if bremse else tempo]
		_uhr(dt * schnell)
		_mische(dt * schnell)


## Kurz vor und nach Mitternacht klingen beide Tage zusammen, damit nichts springt.
func _mische(schritt: float) -> void:
	if zeit >= 24.0 - VORLAUF:
		if _monat.fertig and _neben_nr != _monat.nr:
			_neben_nr = _monat.nr
			var linien := {}
			for i in (_monat.erg.linien as Array).size():
				linien[_monat.erg.linien[i]] = i
			_neben = {d = _monat.erg.d, linien = linien, wind = _monat.erg.s.wx.wind}
		if not _neben.is_empty():
			_anteil = minf(0.5 * smoothstep(24.0 - VORLAUF, 24.0, zeit), _anteil + schritt * 0.7)
	elif zeit < VORLAUF and not _neben.is_empty():
		_anteil = _anteil_start * (1.0 - smoothstep(0.0, VORLAUF, zeit))
	else:
		_neben = {}
		_anteil = 0.0


func laeuft() -> bool:
	return tempo > 0 and halt == 0 and not s.over


func _uhr(schritt: float) -> void:
	var alt := zeit
	zeit += schritt
	var st: Variant = s.wx.get("storm")
	if st and s.get("hit") == null and alt < float(st) and zeit >= float(st):
		zeit = float(st)
		var weg: Array = R.sturm(s, zeit)
		if weg.is_empty():
			s.wx.storm = 0
		else:
			_nr += 1
			tempo = 0
			rechne_neu()
			var ids: Array = weg.map(func(l: Dictionary) -> int: return int(l.id))
			stand_neu.emit()
			sturm_los.emit(ids)
		return
	if 24.0 - zeit < maxf(VORLAUF + 0.6, TEMPO[tempo]):
		_bereite_monat_vor()
	if zeit >= 24.0:
		if _monat.nr != _nr or not _monat.fertig:
			zeit = 23.999
			return
		var e: Dictionary = _monat.erg
		_monat = {nr = -1, fertig = false, erg = {}}
		zeit = 0.0
		_nr += 1
		_neben = {d = d, linien = _linie_nr.duplicate(), wind = s.wx.wind}
		_anteil_start = 1.0 - _anteil if _anteil > 0.0 else 0.5
		_anteil = _anteil_start
		## Der neue Monat ist seit einigen Stunden gerechnet. Was nur die Oberflaeche seitdem notiert hat, kommt mit.
		for k: String in NUR_OBERFLAECHE:
			if s.has(k):
				e.s[k] = s[k]
		s = e.s
		_uebernimm(e)
		stand_neu.emit()
		rechnung_neu.emit()
		ereignisse.emit(e.ev)
		var abstand := int(Optionen.hole().spiel.autosave_abstand)
		if abstand > 0 and int(s.m) % abstand == 0:
			speichere(MenueUebergabe.hole_vorschaubild())


# ---------- Aktionen ----------
## Fuer Helfer wie Brennstoff, die selbst mit den Regeln sprechen
func stand_geaendert(klang: String = "") -> void:
	_geaendert(klang)


## klang: was man dazu hoert, siehe Ton
func _geaendert(klang: String = "") -> void:
	if klang:
		Ton.spiele(klang)
	_nr += 1
	planung.pruefe()
	stand_neu.emit()
	rechne_neu()


## bezahlen: "kasse" oder "projekt"
func baue(k: String, x: float, z: float, bezahlen: String = "kasse") -> String:
	if planung.an:
		return planung.bauwerk(k, x, z)
	var n: Dictionary = R.baue(s, k, x, z, {bezahlen = bezahlen})
	if n.is_empty():
		return ""
	_geaendert("auftrag")
	return n.id


## Flaeche pachten und gleich die ersten Anlagen bauen. Gibt den Ort, leer wenn es nicht geht.
func lege_park_an(k: String, ids: Array, anzahl: int) -> String:
	var n: Dictionary = R.lege_park_an(s, k, ids)
	if n.is_empty():
		return ""
	if anzahl > 0:
		R.baue_anlagen(s, n.id, anzahl)
	_geaendert("auftrag")
	return n.id


## Leer, wenn es geklappt hat, sonst der Grund
func erweitere_park(id: String, ids: Array, anzahl: int) -> String:
	var g: String = R.erweitere_park(s, id, ids)
	if g.is_empty():
		if anzahl > 0:
			g = R.baue_anlagen(s, id, anzahl)
		_geaendert("auftrag")
	return g


func baue_anlagen(id: String, anzahl: int) -> String:
	var g: String = R.baue_anlagen(s, id, anzahl)
	if g.is_empty():
		_geaendert("auftrag")
	return g


func baue_leitung(a: String, b: String, wunsch: int = -1, wie: int = Leitungsart.EINFACH) -> int:
	var l: Dictionary = R.baue_leitung(s, a, b, wunsch, Leitungsart.werte(wie))
	if l.is_empty():
		return -1
	_geaendert("leitung_fertig")
	return int(l.id)


## Neue Leitung von einer Stelle auf einer bestehenden zu einem Ort. Gibt die Nummer der neuen Leitung, -1 wenn es nicht geht.
func baue_abzweig(id: int, stelle: Vector2, nach: String) -> int:
	var e: Dictionary = R.baue_abzweig(s, id, stelle.x, stelle.y, nach)
	if e.is_empty():
		return -1
	_geaendert("leitung_fertig")
	return int(e.id)


func wandle_um(id: String, ziel: String) -> bool:
	if not R.wandle_um(s, id, ziel):
		return false
	_geaendert("auftrag")
	return true


func repariere(ids: Array) -> bool:
	var ja := false
	for id: int in ids:
		var l := leitung(id)
		if not l.is_empty() and str(reparatur(l).grund).is_empty() and R.repariere(s, l):
			ja = true
	if ja:
		_geaendert("auftrag")
	return ja


func nimm_zurueck(auftrag: Dictionary) -> bool:
	if not R.nimm_zurueck(s, auftrag):
		return false
	## Von einem Park, in dem nie etwas stand, bliebe sonst ein leerer Platz mit Pacht zurueck.
	if str(auftrag.t) == "park_bau":
		var w := ort(str(auftrag.id))
		if w.has("zellen") and (w.zellen as Array).all(func(z: Dictionary) -> bool: return z.st == "frei"):
			R.reisse_ab(s, w)
	_geaendert()
	return true


## Alles laesst sich jederzeit abreissen, auch mitten im Bau.
## Die Regel raeumt Modernisierungen und Ausbauten nicht mit weg und kann beim Abriss einer Leitung
## die eines anderen Bauwerks treffen. Darum hier aufraeumen: Es bleibt, was zu einem Bauwerk gehoert.
## Mit behalten bleibt an der Stelle ein Schaltpunkt mit den Leitungen stehen.
func reisse_ab(was: Dictionary, behalten: bool = false) -> void:
	var vorher := (s.proj as Array).duplicate()
	R.reisse_ab(s, was, behalten)
	s.proj = vorher.filter(func(p: Dictionary) -> bool:
		if str(p.t) in ["mod", "ausbau", "park_bau"]:
			return (s.sites as Dictionary).has(str(p.id))
		return p in (s.proj as Array))
	_geaendert("abriss")


func kaufe_feld(f: String) -> bool:
	if not R.kaufe_feld(s, f):
		return false
	_geaendert("geld")
	return true


func antworte(id: String, platz: int) -> String:
	var n: Dictionary = R.antworte(s, id, platz)
	_geaendert("" if n.is_empty() else "vertrag")
	return n.get("id", "")


## Einen Auftrag annehmen. Bei einer Standortfrage entscheidet das Fenster mit den Plaetzen.
func nimm_an(id: String) -> bool:
	if not R.nimm_an(s, id):
		return false
	_geaendert("vertrag")
	return true


func lehne_ab(id: String) -> bool:
	if not R.lehne_ab(s, id):
		return false
	_geaendert()
	return true


func setze_tarif(id: String, tarif: String) -> bool:
	if not R.setze_tarif(s, id, tarif):
		return false
	_geaendert()
	return true


func lerne(k: String) -> bool:
	if not R.lerne(s, k):
		return false
	_geaendert("punkt")
	return true


func kredit() -> bool:
	if not R.kredit(s):
		return false
	_geaendert("geld")
	return true


## Finanzierung aus Regelwerk 2, ziel ist das Kraftwerk, das haftet.
func nimm_kredit(art_: String, ziel: String = "") -> bool:
	if not R.kredit_aufnehmen(s, art_, ziel):
		return false
	_geaendert("geld")
	return true


func tilge(i: int) -> bool:
	if not R.sondertilgung(s, i):
		return false
	_geaendert("geld")
	return true


func r2() -> bool:
	return int(s.get("regelwerk", 1)) >= 2


func vertrag(k: String) -> bool:
	if not R.vertrag(s, k):
		return false
	_geaendert("vertrag")
	return true


func baue_aus(w: Dictionary) -> bool:
	if not R.baue_aus(s, w):
		return false
	_geaendert("auftrag")
	return true


func modernisiere(w: Dictionary) -> bool:
	if not R.modernisiere(s, w):
		return false
	_geaendert("auftrag")
	return true


## monat: ab wann gebaut wird, -1 loescht den Termin. Gibt den Grund zurueck, wenn es nicht geht.
func plane_modernisierung(id: String, monat: int) -> String:
	var g: String = R.plane_modernisierung(s, id, monat)
	if g.is_empty():
		_geaendert("auftrag")
	return g


func setze_vorsorge(werte: Dictionary) -> void:
	R.setze_vorsorge(s, werte)
	_geaendert()


func abschaltvertrag(id: String, an: bool) -> void:
	if R.abschaltvertrag(s, id, an):
		_geaendert("vertrag")


func kann_abschaltvertrag(w: Dictionary) -> bool:
	return R.darf_abschaltvertrag(s, w.id).is_empty()


func setze_gruppen(liste: Array) -> void:
	R.setze_gruppen(s, liste)
	stand_neu.emit()


func verstaerke(id: int) -> bool:
	if not R.verstaerke_leitung(s, leitung(id)):
		return false
	_geaendert("auftrag")
	return true


func bereitschaft(n: int) -> void:
	if R.sturm_bereitschaft(s, n):
		_geaendert()


func setze_regel(k: String, wert: int) -> void:
	s.rule[k] = wert
	_geaendert()


## regel: nichts, ueberschuss oder alles
func setze_rohstoffhandel(rohstoff: String, regel: String) -> void:
	if R.setze_rohstoffhandel(s, rohstoff, regel):
		_geaendert()


## Einen Auftrag eins nach vorn.
func zieh_vor(i: int) -> void:
	var p: Dictionary = s.proj[i]
	s.proj.remove_at(i)
	(s.proj as Array).insert(maxi(0, i - 1), p)
	_geaendert()


# ---------- Nachschlagen ----------
func felder() -> Dictionary:
	return R.karte().felder


func feld_bei(x: float, z: float) -> String:
	var f: Variant = R.feld_bei(x, z)
	return f if f is String else ""


func gehoert(feld: String) -> bool:
	return not s.is_empty() and (s.own as Array).has(feld)


func meins(ort: Dictionary) -> bool:
	return (s.own as Array).has(ort.f)


func nachbarn(a: String, b: String) -> bool:
	return RegelnLand.nachbar(a, b)


func am_rand(feld: String) -> bool:
	if gehoert(feld):
		return false
	for e: String in s.own:
		if nachbarn(e, feld):
			return true
	return false


## Auch geplante Bauwerke, siehe Planung
func ort(id: String) -> Dictionary:
	return planung.ort(id) if Planung.ist(id) else s.sites.get(id, {})


func art(w: Dictionary) -> Dictionary:
	return arten[w.k]


func leitung(id: int) -> Dictionary:
	for l: Dictionary in s.lines:
		if int(l.id) == id:
			return l
	return {}


func leitungen_von(id: String) -> Array:
	return (s.lines as Array).filter(func(l: Dictionary) -> bool: return l.a == id or l.b == id)


func auftrag(was: String, id: Variant) -> Dictionary:
	for p: Dictionary in s.proj:
		if p.t == was and str(p.id) == str(id) or (was in ["line", "fix", "line_sys2"] and p.t == was and int(p.id) == int(id)):
			return p
	return {}


## Fuer diese Leitung ist Hilfe schon im Bau: ein zweiter Stromkreis oder eine zweite Leitung zwischen denselben Orten.
func wird_entlastet(l: Dictionary) -> bool:
	if not auftrag("line_sys2", l.id).is_empty():
		return true
	return (s.lines as Array).any(func(x: Dictionary) -> bool: return int(x.id) != int(l.id) and [x.a, x.b] in [[l.a, l.b], [l.b, l.a]] and not auftrag("line", x.id).is_empty())


func hat(k: String) -> bool:
	return bool(s.sk.get(k, 0))


func jahreszeit() -> int:
	return RegelnDaten.jahreszeit(int(s.m)) if not s.is_empty() else 0


## Kunde, der angeschlossen werden will.
func wartet(w: Dictionary) -> bool:
	if not meins(w):
		return false
	if art(w).t == "c":
		return not w.get("on", 0) and not w.get("gekuendigt", 0) and int(w.get("m", 0)) <= int(s.m)
	return bool(w.get("due", 0))


var _erreicht := {nr = -1, orte = {}}


## Fuehrt von hier ein Weg zu einem Kraftwerk oder zum Netzanschluss?
func am_kraftwerk(id: String) -> bool:
	if _erreicht.nr != _nr:
		_erreicht = {nr = _nr, orte = RegelnNetz.erreichbar(s)}
	return (art(ort(id)).lv as Array).any(func(v: int) -> bool: return _erreicht.orte.has("%s%d" % [id, v]))


func kapazitaet(l: Dictionary) -> float:
	return RegelnNetzwerk.leitungs_kapazitaet(s, l, false) * (0.5 if halb(l) else 1.0)


func trafo_kapazitaet(w: Dictionary) -> float:
	return float(art(w).tr) * (1.5 if hat("trafo") else 1.0)


func zahlbar(betrag: float) -> String:
	return RegelnBauen.darf_zahlen(s, betrag)


## Was ein Bauwerk heute kostet, mit Teuerung und Rabatten.
func kosten(k: String) -> float:
	return R.baukosten_fuer(s, k)


## Was ein Ort im Monat bringt und kostet, siehe Regeln.ertrag. Leer, solange die Tagesrechnung ihn nicht kennt.
func ertrag(w: Dictionary) -> Dictionary:
	return {} if d.is_empty() else R.ertrag(s, w, d)


## Monatsergebnis eines Kunden, der noch nicht am Netz ist, im Mittel ueber das Jahr und voll versorgt.
func erwartet(w: Dictionary) -> float:
	var o := w.duplicate()
	o["on"] = 1
	var summe := 0.0
	for q in 4:
		var l: Array = []
		for h in 24:
			l.append(RegelnDaten.bedarf(s, o, q * 3 + 1, h))
		summe += float(R.ertrag(s, o, {cust = {o.id: {l = l, s = l}}}).netto)
	return summe / 4.0


var _schnitt := {nr = -1, wert = 0.0}


## Was eine MWh aus den eigenen Kraftwerken heute im Durchschnitt kostet.
func kosten_schnitt() -> float:
	if _schnitt.nr != _nr:
		var geld := 0.0
		var mwh := 0.0
		for id: String in s.sites:
			var w := ort(id)
			if art(w).t == "g" and not art(w).src in ["bat", "psw"] and d.gen.has(id):
				var e := ertrag(w)
				geld += float(e.ausgaben)
				mwh += float(e.mwh_monat)
		_schnitt = {nr = _nr, wert = geld * 1000.0 / mwh if mwh > 0.0 else 0.0}
	return _schnitt.wert


## So viel Verbrauch darf noch dazukommen, siehe Strombild.reserve.
func reserve() -> float:
	return float(strom.reserve.reserve)


## Was gerade gebraucht wird und was ankommt: {bedarf, geliefert, fehlt, quellen}
func lage_jetzt() -> Dictionary:
	var q := {}
	for k: String in Werte.FOLGE:
		if d.has(k):
			q[k] = maxf(0.0, jetzt(k))
	var bedarf := jetzt("load")
	var da := minf(bedarf, jetzt("srv"))
	return {bedarf = bedarf, geliefert = da, fehlt = bedarf - da if bedarf - da > 0.045 else 0.0, quellen = q}


func bauvertrag(id: String) -> void:
	if R.kuendige_bauvertrag(s) if id == "eigen" else R.schliesse_bauvertrag(s, id):
		_geaendert("vertrag")


## Laufender Projektkredit eines Kraftwerks, leer ohne
func projektkredit(ort_id: String) -> Dictionary:
	for x: Dictionary in s.loans:
		if x.get("art", "") == "projekt" and str(x.get("ziel", "")) == ort_id:
			return x
	return {}


## Die Firma unter Vertrag, leer bei eigenen Trupps
func baufirma() -> Dictionary:
	if r2():
		for f: Dictionary in R.baufirmen(s):
			if f.aktiv and f.id != "eigen":
				return f
	return {}


func grosskunde(id: String) -> void:
	if R.schliesse_grosskunden_vertrag(s, id):
		_geaendert("vertrag")


## Laufender Liefervertrag eines Kunden: Monate, die er noch gilt. 0 = keiner
func vertrag_rest(id: String) -> int:
	return maxi(0, int((s.get("gvertraege", {}) as Dictionary).get(id, {}).get("bis", 0)) - int(s.m))


func praemie(w: Dictionary) -> float:
	return float(w.get("b", 0.0)) * (2.0 if hat("ruf") else 1.0)


# ---------- Fragen an die Tagesrechnung ----------
## Wert einer 24-Stunden-Reihe zur Uhrzeit, weich zwischen den Stunden.
func zur_zeit(reihe: Array, t: float = -1.0) -> float:
	var x := clampf((zeit if t < 0.0 else t) - 0.5, 0.0, 23.0)
	var i := int(x)
	return lerpf(reihe[i], reihe[mini(23, i + 1)], x - i)


## Was gerade ist, um Mitternacht weich zwischen den Tagen. was: Name einer Reihe der Tagesrechnung, dazu
## "last" und "kommt" eines Kunden, "gen" und "tr" eines Orts, "linie" und "wind_wetter".
func jetzt(was: String, id: Variant = null) -> float:
	var v := _wert(d, _linie_nr, s.wx.wind, was, id, zeit)
	if _anteil <= 0.0 or _neben.is_empty():
		return 0.0 if is_nan(v) else v
	var n := _wert(_neben.d, _neben.linien, _neben.wind, was, id, 0.0 if zeit > 12.0 else 24.0)
	if is_nan(v):
		return 0.0 if is_nan(n) else n * _anteil
	return v if is_nan(n) else lerpf(v, n, _anteil)


func _wert(tag: Dictionary, linien: Dictionary, wind: Array, was: String, id: Variant, t: float) -> float:
	var r: Variant = null
	match was:
		"last", "kommt":
			var q: Variant = tag.cust.get(id)
			r = null if q == null else q.l if was == "last" else q.s
		"gen", "tr":
			r = tag[was].get(id)
		"linie":
			var i: int = linien.get(id, -1)
			r = tag.line[i] if i >= 0 and i < (tag.line as Array).size() else null
		"wind_wetter":
			r = wind
		_:
			r = tag.get(was)
	return NAN if r == null or (r as Array).is_empty() else zur_zeit(r, t)


## Woher der Strom gerade kommt und wohin er geht, Form wie Regeln.strom_jetzt in der Absprache.
## Ohne orte, das laeuft in jedem Bild. Einzeln steht es in strom_orte().
func strom_jetzt() -> Dictionary:
	var quellen: Array = []
	for k: String in Werte.FOLGE:
		var v := jetzt(k) if d.has(k) else 0.0
		if v > 0.02:
			quellen.append({art = k, mw = v})
	var st := 0.0
	var ind := 0.0
	for id: String in d.cust:
		var w := ort(id)
		if w.is_empty():
			continue
		if art(w).g == "Wohnen":
			st += jetzt("last", id)
		else:
			ind += jetzt("last", id)
	var laden := jetzt("chg")
	var ex := jetzt("exp")
	var fehlt := maxf(0.0, jetzt("load") - jetzt("srv"))
	if fehlt <= Strombild.NICHTS:
		fehlt = 0.0
	var nicht_an := minf(fehlt, zur_zeit(strom.nicht_an))
	## Ein Rest unter der Schwelle ist nur Rundung.
	if nicht_an <= Strombild.NICHTS:
		nicht_an = 0.0
	elif fehlt - nicht_an <= Strombild.NICHTS:
		nicht_an = fehlt
	var i := clampi(int(zeit), 0, 23)
	return {quellen = quellen, abnehmer = [{gruppe = "staedte", mw = st}, {gruppe = "industrie", mw = ind}, {gruppe = "speicher", mw = laden}, {gruppe = "export", mw = ex}],
		import = maxf(0.0, jetzt("imp")), export = ex, laden = laden, fehlt = fehlt - nicht_an, nicht_an = nicht_an, abgeregelt = maxf(0.0, jetzt("lost")),
		preis_import = strom.preise.import[i], preis_export = strom.preise.export[i], moeglich = zur_zeit(strom.moeglich)}


## Orte, bei denen gerade nicht genug ankommt
func ohne_strom() -> Array:
	return (d.cust as Dictionary).keys().filter(func(id: String) -> bool: return not ort(id).is_empty() and jetzt("last", id) - jetzt("kommt", id) > Strombild.NICHTS)


## Es fehlt nur, weil eine Leitung liegt. Ein weiteres Kraftwerk hilft dann nicht.
func nur_leitung() -> bool:
	if (strom.get("schaden", {}).get("leitungen", []) as Array).is_empty() or probleme.is_empty():
		return false
	return probleme.all(func(p: Dictionary) -> bool: return p.grund == "umgestuerzt")


## Dasselbe nach Orten: {quellen: [{id, mw, moeglich, hoechst, abgeregelt, grund}], abnehmer: [{id, mw}]}, das Groesste zuerst.
## moeglich: was Wetter, Brennstoff und Ladestand gerade hergeben. grund: warum abgeregelt wird, "leitung" oder "ueberschuss".
func strom_orte() -> Dictionary:
	var q: Array = []
	var a: Array = []
	for id: String in d.gen:
		var w := ort(id)
		if not w.is_empty() and art(w).t == "g":
			q.append({id = id, mw = maxf(0.0, jetzt("gen", id))}.merged(moeglich(id)))
	for id: String in d.cust:
		if not ort(id).is_empty():
			a.append({id = id, mw = jetzt("last", id), da = jetzt("kommt", id)})
	for l: Array in [q, a]:
		l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.mw > y.mw)
	return {quellen = q, abnehmer = a}


## Was ein Kraftwerk gerade koennte: {moeglich, hoechst, abgeregelt, grund}
func moeglich(id: String) -> Dictionary:
	var q: Dictionary = strom.quellen.get(id, {})
	var mw := maxf(0.0, jetzt("gen", id))
	if q.is_empty():
		return {moeglich = mw, hoechst = hoechstleistung(ort(id)), abgeregelt = 0.0, grund = ""}
	var weg := zur_zeit(q.abgeregelt)
	return {moeglich = maxf(mw, zur_zeit(q.moeglich)), hoechst = maxf(maxf(float(q.hoechst), hoechstleistung(ort(id))), mw), abgeregelt = weg if weg > Strombild.NICHTS else 0.0, grund = "schaden" if (strom.schaden.werke as Array).has(id) else q.grund}


## So viel liefert ein Kraftwerk hier hoechstens. Ein guter Standort bringt mehr als das Typenschild.
func hoechstleistung(w: Dictionary) -> float:
	var t := art(w)
	var mw := float(w.get("mw", 0.0)) if float(w.get("mw", 0.0)) > 0.0 else float(t.get("mw", 0.0))
	return maxf(mw, (d.gen.get(w.id, [0.0]) as Array).max()) if str(t.get("src", "")) in Werte.GESTREIFT else mw


## Was ein Anschluss oder ein Kraftwerk ausloest, siehe Strombild.auskunft. Leer, solange gerechnet wird, danach kommt auskunft_neu.
func auskunft(mit: Dictionary) -> Dictionary:
	if _antworten_nr != _nr:
		_antworten_nr = _nr
		_antworten.clear()
	var k := str(mit)
	if _antworten.has(k):
		return _antworten[k]
	_frage = [k, mit]
	_frage_weiter()
	return {}


func _frage_weiter() -> void:
	if _fragt or _frage.is_empty() or strom.is_empty():
		return
	_fragt = true
	var f := _frage
	_frage = []
	var nr := _nr
	var kopie := s.duplicate(true)
	_auftraege.append(WorkerThreadPool.add_task(func() -> void:
		var e := Strombild.auskunft(kopie, f[1])
		_antwort.call_deferred(nr, f[0], e)))


func _antwort(nr: int, k: String, e: Dictionary) -> void:
	_fragt = false
	if nr == _nr and _antworten_nr == _nr:
		_antworten[k] = e
		auskunft_neu.emit()
	_frage_weiter()


## Batterien, Pumpspeicher und Brennstofflager: [{art, farbe, anteil, menge, kap}], Mengen in MWh
func speicher() -> Array:
	var kap := {bat = 0.0, psw = 0.0}
	for id: String in s.sites:
		var w := ort(id)
		var src := str(art(w).get("src", ""))
		if kap.has(src) and w.st == "ok":
			kap[src] += float(art(w).get("mwh", 0.0))
	var aus: Array = []
	var voll := clampf(jetzt("soc"), 0.0, 1.0)
	for k: String in kap:
		if kap[k] > 0.0:
			aus.append({art = k, farbe = k, anteil = voll, menge = voll * kap[k], kap = kap[k]})
	for r: String in ["braunkohle", "steinkohle", "gas", "oel"]:
		var platz := RegelnRohstoffe.lager_kapazitaet(s, r)
		var menge := float((s.get("vorrat", {}) as Dictionary).get(r, 0.0))
		if platz > 0.0 and menge > 0.0:
			aus.append({art = r, farbe = {braunkohle = "braun", steinkohle = "kohle", gas = "gas", oel = "oel"}[r], anteil = clampf(menge / platz, 0.0, 1.0), menge = menge, kap = platz})
	return aus


func setze_abregelung(id: String, wann: String) -> void:
	if R.setze_abregelung(s, id, wann):
		_geaendert()


## Mittlerer Wind des Tages, damit das Wetterzeichen nicht stuendlich wechselt
func wind_mittel() -> float:
	return Strombild.summe(s.wx.wind) / 24.0


## Was am Himmel los ist, fuer Leiste und Welt dasselbe: sturm, schnee, wind, sonne oder wolke
func wetterart() -> String:
	if s.wx.get("storm") and zeit > 11.0 and zeit < 22.5:
		return "sturm"
	if float(s.wx.sun) <= 0.62 and jahreszeit() == 3:
		return "schnee"
	if wind_mittel() > 0.72:
		return "wind"
	return "sonne" if float(s.wx.sun) > 0.62 else "wolke"


func importvertrag(id: String) -> void:
	if R.schliesse_importvertrag(s, id):
		_geaendert("vertrag")


## Import und Export je Jahr, siehe Regeln.aussenhandel
func aussenhandel() -> Array:
	if _handel_m != int(s.m) or _handel.is_empty():
		_handel_m = int(s.m)
		_handel = R.aussenhandel(s)
	return _handel


func reihe_linie(id: int) -> Array:
	var i: int = _linie_nr.get(id, -1)
	return d.line[i] if i >= 0 and i < (d.line as Array).size() else []


func fluss(l: Dictionary) -> float:
	return 0.0 if l.st == "bau" or unten(l) else jetzt("linie", int(l.id))


## Steht im Plan, der gerade gebaut wird, zum Abriss
func kommt_weg(id: int) -> bool:
	return (s.get("plan_abriss", []) as Array).any(func(e: Dictionary) -> bool: return (e.ids as Array).any(func(i: Variant) -> bool: return int(i) == id))


func spitze_linie(l: Dictionary) -> float:
	var m := 0.0
	for v: float in reihe_linie(int(l.id)):
		m = maxf(m, absf(v))
	return m


## Umgestuerzt, auch wenn der Sturm gerade erst zugeschlagen hat.
## Zwei Stromkreise auf einem Mast: Einer ist ausgefallen, der andere traegt weiter.
func halb(l: Dictionary) -> bool:
	return int(l.get("sys", 1)) == 2 and liegt(l)


## Steht gar nicht mehr und leitet nichts
func unten(l: Dictionary) -> bool:
	return liegt(l) and not halb(l)


func liegt(l: Dictionary) -> bool:
	if l.st == "aus":
		return true
	var hit: Variant = s.get("hit")
	return hit is Dictionary and zeit >= float(hit.h) - 0.5 and _in(hit.ids, int(l.id))


## Was Reparieren kostet und warum es gerade nicht geht. Gilt auch im Sturmmonat selbst.
func reparatur(l: Dictionary) -> Dictionary:
	var g := RegelnBauen.darf_reparieren(s, l)
	if l.st != "aus" and hat("auto"):
		g = "grund.repariert_selbst"
	return {preis = RegelnBauen.reparaturkosten(l, s), laeuft = not auftrag("fix", l.id).is_empty() or g == "grund.repariert_selbst", grund = g}


## Umgestuerzte Leitung zwischen zwei Orten, die noch niemand repariert. Leer, wenn es keine gibt.
func kaputte(a: String, b: String) -> Dictionary:
	for l: Dictionary in s.lines:
		if (l.a == a and l.b == b or l.a == b and l.b == a) and liegt(l) and not reparatur(l).laeuft:
			return l
	return {}


static func _in(ids: Array, id: int) -> bool:
	for i: Variant in ids:
		if int(i) == id:
			return true
	return false


## Orte, die das Notfallfenster zur Probe dunkel zeigt
var probe_dunkel: Array[String] = []


static func notfall_entschieden(von: Dictionary) -> bool:
	var n: Variant = von.get("notfall")
	return n is Dictionary and int(n.monat) == int(von.m) and bool(n.entschieden)


## Fehlt heute Strom, und es ist noch nichts entschieden? Kurz bevor es dunkel wird, muss eine Wahl her.
func notfall_offen() -> bool:
	var n: Variant = s.get("notfall")
	return n is Dictionary and int(n.monat) == int(s.m) and not n.entschieden and zeit >= float(n.von) - 0.5


func mit_notstrom() -> bool:
	return notfall_entschieden(s) and s.notfall.wahl == "notstrom"


func entscheide_notfall(was: String, orte: Array[String]) -> bool:
	if not R.notfall_entscheide(s, was, orte if was == "abschalten" else []):
		return false
	_geaendert()
	return true


## Nach der Wahl gilt sie statt der Tagesrechnung: Mit Notstrom bleibt es ueberall hell, sonst sind nur die gewaehlten Orte dunkel.
## -1, wenn die Tagesrechnung gilt.
func _nach_notfall(id: String) -> float:
	if id in probe_dunkel:
		return 0.0
	if not notfall_entschieden(s) or zeit < float(s.notfall.von) or zeit >= float(s.notfall.bis):
		return -1.0
	return 0.0 if id in s.notfall.abgeschaltet else 1.0


## Anteil des Bedarfs, der gerade ankommt. 0, wenn nicht am Netz.
func versorgung(id: String) -> float:
	var q: Variant = d.cust.get(id)
	if q == null or not s.sites.has(id) or not s.sites[id].get("on", 0):
		return 0.0
	var n := _nach_notfall(id)
	if n >= 0.0:
		return n
	return clampf(jetzt("kommt", id) / maxf(0.01, jetzt("last", id)), 0.0, 1.0)


func fehlt_strom(id: String) -> bool:
	var n := _nach_notfall(id)
	if n >= 0.0:
		return n < 0.5
	return d.cust.has(id) and jetzt("last", id) - jetzt("kommt", id) > 0.05


func leistung(id: String) -> float:
	return jetzt("gen", id)


func wind_jetzt() -> float:
	return clampf(jetzt("wind_wetter"), 0.0, 1.0)


## Wie weit eine Baustelle ist, 0 bis 1. Nur die ersten Auftraege haben einen Bautrupp.
func baufortschritt(id: Variant) -> float:
	for i in (s.proj as Array).size():
		var p: Dictionary = s.proj[i]
		if str(p.id) == str(id) or (p.t != "site" and typeof(id) == TYPE_INT and int(p.id) == id):
			return baufortschritt_i(i)
	return 0.0


## Dasselbe fuer den Auftrag an einer Stelle der Schlange.
func baufortschritt_i(i: int) -> float:
	if i >= (s.proj as Array).size():
		return 0.0
	var p: Dictionary = s.proj[i]
	return clampf((float(p.of) - float(p.left) + (zeit / 24.0 if i < R.bautrupps(s) else 0.0)) / float(p.of), 0.0, 1.0)


# ---------- Planen, ohne etwas zu aendern ----------
func plane(a: String, b: String, wunsch: int = -1, wie: int = Leitungsart.EINFACH) -> Dictionary:
	return R.plane_leitung(planung.stand(), a, b, wunsch, Leitungsart.werte(wie))


## Ein Ende einer Leitung an einen anderen Ort haengen, in der Form von plane
func plane_umhaengen(id: int, ende: String, nach: String) -> Dictionary:
	var l := leitung(id)
	var fest: String = l.b if str(l.a) == ende else l.a
	var p: Dictionary = R.plane_umhaengen(s, id, ende, nach)
	if float(p.get("km", 0.0)) <= 0.0:
		return {e = p.e}
	var weg: Array = plane(fest, nach, int(p.v), Leitungsart.von(l)).get("weg", [])
	return {e = p.e, c = p.c, d = p.km, v = p.v, mon = p.monate, opts = [p.v], n = 0, weg = weg}


## Die alte Leitung bleibt in Betrieb, bis die neue steht.
func haenge_um(id: int, ende: String, nach: String) -> String:
	var g: String = R.haenge_um(s, id, ende, nach)
	if g.is_empty():
		_geaendert("leitung_fertig")
	return g


## Auftrag, der diese Leitung ersetzt, sonst leer
func ersatz_fuer(id: int) -> Dictionary:
	for p: Dictionary in s.proj:
		if int(p.get("ersetzt_leitung", -1)) == id:
			return p
	return {}


func plane_abzweig(id: int, stelle: Vector2, nach: String) -> Dictionary:
	return R.plane_abzweig(s, id, stelle.x, stelle.y, nach)


## Wozu man einen Knoten umwandeln kann: [{ziel, preis, grund}]
func umwandlungen(id: String) -> Array:
	var aus: Array = []
	for ziel: String in RegelnAbzweig.UMWANDELBAR.get(ort(id).get("k", ""), []) if r2() else []:
		var g: String = R.darf_umwandeln(s, id, ziel)
		if not g.get_slice("|", 0) in ["grund.braucht_faehigkeit", "grund.kein_ausbau", "grund.nur_regelwerk2", "grund.spannung_passt_nicht"]:
			aus.append({ziel = ziel, preis = RegelnAbzweig.umwandlungskosten(s, ort(id), ziel), grund = g})
	return aus


## Spielstand mit einem gedachten Bauwerk "?", um Leitungen dorthin zu planen.
func mit_gedacht(k: String, x: float, z: float) -> Dictionary:
	var t := planung.stand().duplicate()
	t.sites = (t.sites as Dictionary).duplicate()
	t.sites["?"] = {id = "?", k = k, x = x, z = z, f = feld_bei(x, z), n = "", st = "bau"}
	return t


## Naechster sinnvoller Anschluss fuer ein gedachtes Bauwerk: {ort, d, c, v} oder {}
func naechster_anschluss(k: String, x: float, z: float) -> Dictionary:
	var t := mit_gedacht(k, x, z)
	var best := {}
	for id: String in s.sites:
		var w: Dictionary = s.sites[id]
		if not meins(w) or (art(w).t == "g" and w.k != "alt"):
			continue
		var p: Dictionary = R.plane_leitung(t, "?", id)
		if p.has("d") and int(p.n) == 0 and (best.is_empty() or p.d < best.d):
			best = {ort = id, d = p.d, c = p.c, v = p.v, mon = p.mon}
	return best


func bilanz() -> Dictionary:
	return R.bilanz(s, zeit, false)


func vorschau(aktion: Dictionary) -> Dictionary:
	return R.vorschau(s, aktion, zeit)


## Je Leitung, wer bei ihrem Ausfall dunkel wird. Rechnet im Hintergrund und ruft danach auf.
func frage_kritisch(nur: Array, danach: Callable) -> void:
	var kopie := s.duplicate(true)
	var ids: Array = nur
	_auftraege.append(WorkerThreadPool.add_task(func() -> void:
		var l: Array = []
		for x: Dictionary in kopie.lines:
			if ids.is_empty() or ids.has(int(x.id)):
				l.append(x)
		var e: Dictionary = R.kritisch(kopie, l) if not l.is_empty() else {}
		danach.call_deferred(e)))


## Siehe Strombild.tagesbild. Rechnet im Hintergrund und ruft danach auf.
func rechne_tagesbild(wann: String, netz: int, danach: Callable) -> void:
	var kopie := s.duplicate(true)
	_auftraege.append(WorkerThreadPool.add_task(func() -> void: danach.call_deferred(Strombild.tagesbild(kopie, wann, netz))))


## Etwas im Hintergrund auf einer Kopie des Stands rechnen, danach mit dem Ergebnis weiter
func nebenher(rechne: Callable, danach: Callable) -> void:
	var kopie := s.duplicate(true)
	_auftraege.append(WorkerThreadPool.add_task(func() -> void: danach.call_deferred(rechne.call(kopie))))


func ruste_nach(l: Dictionary) -> void:
	R.zweites_system(s, l)
	_geaendert()


func rechne_monat(m: int, danach: Callable) -> void:
	var kopie := s.duplicate(true)
	_auftraege.append(WorkerThreadPool.add_task(func() -> void:
		var q := RegelnDaten.jahreszeit(m)
		var w: Array[float] = []
		for i in 24:
			w.append(RegelnDaten.WIND_MITTEL[q] + 0.12 * sin(i / 4.0))
		danach.call_deferred(RegelnNetz.rechne_tag(kopie, m, {wind = w, sun = 0.8, cold = 1.0}))))
