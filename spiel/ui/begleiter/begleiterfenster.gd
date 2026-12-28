class_name Begleiterfenster
extends PanelContainer
## Das feste Fenster unten links. Was wann kommt, steht in begleiter.json: die kurze Einfuehrung und die Themen.
## Themen warten auf nichts: Sie kommen, sobald das Spiel sie ausloest oder jemand das Passende aufmacht.
## Solange es etwas zu lesen gibt, steht die Zeit.

## Passt links neben die offene Bauleiste.
const BREIT := 604.0
const HOCH := 272.0
const RAND := 16.0
## Ueber die Reiter der Leitwarte
const UEBER_REITERN := 118.0
const BILD := Vector2(150, 168)
const TEXTBREIT := 420.0
## Sekunden zwischen zwei Themen, die niemand angeklickt hat, und nach allem anderen
const PAUSE := 20.0
const KURZ := 1.5
const TAKT := 0.2
const ORDNER := "res://modelle/begleiter/"
const HANDLUNG := ["gewaehlt", "markiert", "beauftragt", "offen", "zu", "geplant", "verbunden", "versorgt", "liefert"]
## Miene je Anlass. Eine Seite mit `bild` in der Datei geht vor.
const MIENE := {spielbeginn = "freut_sich", versorgt = "freut_sich", liefert = "freut_sich", kaufbar = "freut_sich", moeglich = "freut_sich", mangel = "besorgt", umwelt = "besorgt",
	anfrage = "freut_sich", export = "freut_sich", flaute = "besorgt", sturmschaden = "besorgt", leitung_voll = "besorgt", alter = "besorgt", krise = "besorgt", hitze = "besorgt", abregeln = "ueberrascht", kaelte = "ueberrascht"}

var ui: Oberflaeche
var hervor := Hervorhebung.new()
var karte := PanelContainer.new()
var lage := Begleiterlage.new()
var ziele := Begleiterziele.new()
var worte := Begleiterworte.new()
## Was gerade dran ist, leer wenn nichts
var eintrag: Dictionary = {}
var seite := 0
var _thema := false
var _tun := false
## Seiten des Eintrags, die gerade zutreffen
var _blaetter: Array = []
## Wodurch das Thema kam: klick oder spiel
var _durch := ""
## Eintraege, von denen schon etwas dastand, und die Seite, bei der sie unterbrochen wurden
var _begonnen: Dictionary = {}
var _bei: Dictionary = {}
## Seit wann ein Thema wartet: id -> {m, nr}
var _seit: Dictionary = {}
var _seit_nr := 0
var _takt := 0.0
var _ruhe := 0.0
var _auf := 0.0
var _hoeher := 0.0
## Tempo, das nach dem Lesen weitergeht
var _lief := 0
## Fenster, das zum Erledigen offen war und wieder zu ist
var _besucht := {}
var _tafel_fuer := ""
var _text := Label.new()
var _bild := TextureRect.new()
var _bildfeld := PanelContainer.new()
var _zahl: Label
var _kreuz: Symbolknopf
var _zurueck: Button
var _weiter: Button


func _ready() -> void:
	lage.ui = ui
	ziele.ui = ui
	ziele.lage = lage
	worte.lage = lage
	var d := Begleiterdatei.hole()
	theme_type_variation = "Ortsfenster"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(BREIT, HOCH)
	visible = false
	var h := Stil.reihe(18)
	add_child(h)
	_bildfeld.theme_type_variation = "Feld"
	_bildfeld.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_bild.custom_minimum_size = BILD
	_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bildfeld.add_child(_bild)
	h.add_child(_bildfeld)
	_bildfeld.visible = Ideen.an("begleiter_bild")
	var v := Stil.stapel(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var o := Stil.reihe(8)
	var n := Stil.stapel(0)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_child(Stil.text(d.name, "Titel"))
	n.add_child(Stil.text(d.rolle, "Klein"))
	o.add_child(n)
	_kreuz = Symbolknopf.neu("kreuz", Texte.t("knopf.schliessen"), _schliesse_ab, Vector2(32, 28), 16.0)
	_kreuz.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	o.add_child(_kreuz)
	v.add_child(o)
	var luft := Control.new()
	luft.custom_minimum_size.y = 8
	v.add_child(luft)
	_text.theme_type_variation = "Begleitertext"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	v.add_child(_text)
	var u := Stil.reihe(8)
	_zahl = Stil.text("", "Klein")
	_zahl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zahl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	u.add_child(_zahl)
	_zurueck = Stil.knopf(Begleiterdatei.knopf("zurueck"), func() -> void: _blaettere(-1), "KnopfLeise")
	u.add_child(_zurueck)
	_weiter = Stil.knopf(Begleiterdatei.knopf("weiter"), func() -> void: _blaettere(1), "KnopfHaupt")
	_weiter.custom_minimum_size.x = 112
	u.add_child(_weiter)
	u.custom_minimum_size.y = 38
	v.add_child(u)
	karte.visible = false
	karte.theme_type_variation = "Ortsfenster"
	_protokolliert = _verlauf_lang()
	Spiel.ereignisse.connect(lage.melde)
	Spiel.spiel_neu.connect(func() -> void:
		lage.vergiss()
		_protokolliert = _verlauf_lang()
		_lief = 0
		_ruhe = 0.0
		for d_: Dictionary in [_begonnen, _bei, _seit]:
			d_.clear()
		_leg_weg())


func _seiten() -> Array:
	return _blaetter


func _anzahl() -> int:
	return _seiten().size() + (1 if _tun else 0)


## Steht gerade die Aufforderung da, nicht eine Seite zum Lesen?
func beim_tun() -> bool:
	return not eintrag.is_empty() and seite >= _seiten().size()


func _stueck() -> Dictionary:
	return {t = eintrag.tun.t, zeige = eintrag.tun.get("ziel", "")} if beim_tun() else _seiten()[seite]


# ---------- Ablauf ----------
## Seiten, die gerade zutreffen. Ueber eine knappe Leitung oder einen neuen Punkt spricht der Begleiter nur, wenn es sie gibt.
func _passende(e: Dictionary) -> Array:
	return (e.get("seiten", []) as Array).filter(func(s: Dictionary) -> bool:
		match str(s.get("zeige", "")):
			"leitung:vollste":
				return lage.e_leitung_knapp()
			"ui:entwicklung":
				return lage.z_punkte() >= 1.0
		return true)


func _nimm(e: Dictionary, thema: bool, mit_tun: bool, ab: int) -> void:
	_unterbrich()
	## Nur ein neuer Hinweis klingt, nicht das Wiederkommen nach einer Unterbrechung.
	if not _begonnen.has(e.id):
		Ton.spiele("aiden")
	eintrag = e
	_blaetter = _passende(e)
	_thema = thema
	_tun = mit_tun
	_begonnen[e.id] = 1
	seite = clampi(ab, 0, maxi(0, _anzahl() - 1))
	_besucht = {}
	if Spiel.tempo > 0 and not beim_tun():
		_lief = Spiel.tempo
		Spiel.tempo = 0
	_zeige_seite()


func _nimm_thema(e: Dictionary, durch: String) -> void:
	_durch = durch
	if not _begonnen.has(e.id):
		_schreibe_auf(e, "thema", durch)
		if e.id == "sturm":
			_schicke_trupp()
	_nimm(e, true, false, int(_bei.get(e.id, 0)))


## Aiden sagt beim ersten Sturmschaden, dass der Bautrupp unterwegs ist. Dann muss das auch so sein.
func _schicke_trupp() -> void:
	var vorher := float(Spiel.s.cash)
	if Spiel.repariere(lage.umgestuerzt().map(func(l: Dictionary) -> int: return int(l.id))):
		ui.meldungen.melde(Texte.t("meldung.repariere"), Werte.GUT, Callable(), Texte.geld_vz(float(Spiel.s.cash) - vorher), "werkzeug")


## Mitten drin kommt etwas anderes: Die Seite bleibt gemerkt.
func _unterbrich() -> void:
	if not eintrag.is_empty() and not beim_tun():
		_bei[eintrag.id] = seite


func _schreibe_auf(e: Dictionary, art: String, durch: String) -> void:
	_ins_protokoll()
	var m := int(Spiel.s.m)
	(Begleiter.stand().verlauf as Array).append({id = e.id, art = art, durch = durch, aus = int(_seit.get(e.id, {m = m}).m) if durch == "spiel" else m, m = m, h = snappedf(Spiel.zeit, 0.1), sek = 0.0})


var _protokolliert := 0

func _verlauf_lang() -> int:
	return ((Spiel.s.get("begleiter", {}) as Dictionary).get("verlauf", []) as Array).size()


## Der vorige Eintrag ist vorbei und kommt mit seiner Dauer ins Spielprotokoll.
func _ins_protokoll() -> void:
	var v: Array = Begleiter.stand().verlauf
	for x: Dictionary in v.slice(_protokolliert):
		Regeln.protokoll_begleiter(x.art, x.id, int(x.m), float(x.sek))
	_protokolliert = v.size()


func _exit_tree() -> void:
	if not Spiel.s.is_empty():
		_ins_protokoll()
		Regeln.protokoll_speichere()


## Wie lange der Eintrag offen war, steht im Spielprotokoll.
func _zaehle(dt: float) -> void:
	var v: Array = Begleiter.stand().verlauf
	for i in range(v.size() - 1, maxi(-1, v.size() - 6), -1):
		if v[i].id == eintrag.id:
			v[i].sek = float(v[i].sek) + dt
			return


func _leg_weg() -> void:
	eintrag = {}
	_blaetter = []
	_thema = false
	hervor.formen = []
	karte.visible = false
	_tafel_fuer = ""


## Alles gelesen und getan: Die Zeit laeuft weiter wie vorher.
func _gib_frei() -> void:
	_leg_weg()
	if _lief > 0 and Spiel.tempo == 0 and not Spiel.s.over:
		Spiel.tempo = _lief
	_lief = 0


func _blaettere(um: int) -> void:
	if eintrag.is_empty():
		return
	if seite + um < _anzahl():
		seite = maxi(0, seite + um)
		_zeige_seite()
		return
	_schliesse_ab()


## Der Eintrag ist gelesen, auch wenn er mit dem Kreuz geschlossen wurde.
func _schliesse_ab() -> void:
	var s := Begleiter.stand()
	if _thema:
		s.themen[eintrag.id] = int(Spiel.s.m)
		_ruhe = PAUSE if _durch == "spiel" else maxf(_ruhe, KURZ)
		_leg_weg()
	elif beim_tun():
		s.still[eintrag.id] = 1
		_leg_weg()
	else:
		s.gelesen[eintrag.id] = 1
		_ruhe = maxf(_ruhe, KURZ)
	_takt = 0.0
	_denke()
	if eintrag.is_empty():
		_gib_frei()


## Hat der Spieler getan, worum gebeten wurde? Meist sagt das der naechste Schritt mit seinen Bedingungen.
func _getan(i: int) -> bool:
	var alle := Begleiterdatei.schritte()
	var ziel := str(alle[i].tun.get("ziel", ""))
	if ziel == "ui:tempo":
		return Spiel.tempo > 0 or _lief > 0 or int(Spiel.s.m) > 0
	if ziel.begins_with("leitung:"):
		if ziel.contains("park>"):
			return lage.parks().any(Begleiterlage.hat_leitung)
		var x := ziele.enden(ziel)
		return x.is_empty() or Begleiterlage.hat_leitung(x[1])
	var warten: Array = alle[i + 1].get("wenn", []).filter(func(b: String) -> bool: return Begleiterdatei.zerlege(b)[0] in HANDLUNG) if i + 1 < alle.size() else []
	if not warten.is_empty():
		return warten.all(func(b: String) -> bool:
			if b.begins_with("liefert:"):
				return Begleiterdatei.zerlege(b)[1].any(func(k: String) -> bool: return Begleiterlage.bauwerke(k).any(Begleiterlage.hat_leitung))
			return lage.stimmt(b))
	## Sonst reicht es, hingesehen zu haben.
	if ziel.begins_with("ui:"):
		var f := ziel.substr(3)
		if ui.ist_offen(f):
			_besucht[f] = true
		return _besucht.has(f) and not ui.ist_offen(f)
	return ziel.begins_with("ort:") and ui.ist_offen(ziel)


## Geht es nur darum, eine Seite zu oeffnen? Wer das zu frueh tut, sieht dort noch nicht, was erklaert wird.
func _nur_ansehen(i: int) -> bool:
	var alle := Begleiterdatei.schritte()
	return i + 1 < alle.size() and str(alle[i].tun.get("ziel", "")).begins_with("ui:") and (alle[i + 1].get("wenn", []) as Array).any(func(b: String) -> bool: return b.begins_with("offen:"))


## Wer das Bauwerk wieder weglegt, bekommt die Aufforderung davor noch einmal.
func _aufforderung(i: int) -> int:
	var alle := Begleiterdatei.schritte()
	while i > 0 and alle[i - 1].has("tun") and (alle[i].get("wenn", []) as Array).any(func(b: String) -> bool: return Begleiterdatei.zerlege(b)[0] in ["gewaehlt", "markiert"] and not lage.stimmt(b)):
		i -= 1
	return i


## Etwas ansehen soll nur, wer das Naechste nicht laengst allein geschafft hat: Der Ort hat Strom, das Bauwerk steht.
func _ueberholt(i: int) -> bool:
	var alle := Begleiterdatei.schritte()
	var e: Dictionary = alle[i]
	var ziel := str(e.get("tun", {}).get("ziel", ""))
	var wenn: Array = e.get("wenn", [])
	var ansehen := ziel.begins_with("ort:") or ziel.begins_with("ui:") and ziel != "ui:tempo"
	if not ansehen and (e.has("tun") or wenn.is_empty() or not wenn.all(func(b: String) -> bool: return b.begins_with("offen:"))):
		return false
	for k in range(i, alle.size()):
		if k > i and str(alle[k].get("tun", {}).get("ziel", "")).begins_with("leitung:"):
			var x := ziele.enden(str(alle[k].tun.ziel))
			return not x.is_empty() and lage.b_versorgt(x[1])
		for b: String in alle[k].get("wenn", []) if k > i else []:
			if Begleiterdatei.zerlege(b)[0] in ["gewaehlt", "markiert", "beauftragt"]:
				return (Begleiterdatei.zerlege(b)[1] as Array).any(lage.b_beauftragt)
	return false


## Bringt die Einfuehrung auf Stand. "liest": Es steht etwas zum Lesen da. "gleich": Der naechste Schritt wartet nur auf die Uhrzeit.
## "will": Der naechste Schritt ist dran. "bittet": Es fehlt noch die Tat. "wartet" und "" sonst.
func _schritt() -> String:
	if not Begleiter.fuehrt():
		return ""
	var alle := Begleiterdatei.schritte()
	var s := Begleiter.stand()
	if int(Spiel.s.m) >= Begleiter.EINF_BIS and not int(s.nochmal):
		Begleiter.beende()
		return ""
	while true:
		var i := Begleiter.nummer()
		if i >= alle.size():
			Begleiter.beende()
			return ""
		var e: Dictionary = alle[i]
		var hier := not _thema and eintrag == e
		if hier and not beim_tun() and not s.gelesen.has(e.id):
			return "liest"
		if not int(s.nochmal) and _ueberholt(i):
			_fertig(e)
			continue
		if not s.gelesen.has(e.id) and not _begonnen.has(e.id):
			## Was laengst getan ist, wird nicht mehr erklaert.
			if not int(s.nochmal) and e.has("tun") and _getan(i) and (not _nur_ansehen(i) or lage.alle(e)):
				_fertig(e)
				continue
			if not lage.alle(e):
				var offen: Array = (e.wenn as Array).filter(func(b: String) -> bool: return not lage.stimmt(b))
				return "gleich" if offen.all(func(b: String) -> bool: return b.begins_with("uhr>=")) else "wartet"
		if not s.gelesen.has(e.id):
			if not _passende(e).is_empty():
				return "will"
			s.gelesen[e.id] = 1
			_schreibe_auf(e, "schritt", "spiel")
		if e.has("tun") and not _getan(i):
			return "bittet"
		_fertig(e)
	return ""


func _fertig(e: Dictionary) -> void:
	Begleiter.fertig(e.id)
	if not _thema and eintrag == e:
		_leg_weg()
	_raeume_auf()
	Spiel.stand_neu.emit()


## Wartet der naechste Schritt darauf, dass ein Ortsfenster zugeht, schliesst es sich selbst. Sonst sagt das niemand.
func _raeume_auf() -> void:
	var alle := Begleiterdatei.schritte()
	var n := Begleiter.nummer()
	if n < alle.size() and (alle[n].get("wenn", []) as Array).any(func(b: String) -> bool: return b.begins_with("zu:ort:") and ui.bed.gewaehlt("ort", b.trim_prefix("zu:ort:"))):
		ui.bed.waehle("", "")


## Alle Themen, die gerade zutreffen und noch nicht erklaert sind, das Dringendste zuerst. Ein Ereignis ist naechsten Monat vorbei
## und geht deshalb vor, wenn beides gleich dringend ist.
func _sammle_themen() -> Array:
	var l: Array = []
	var fertig: Dictionary = Begleiter.stand().themen
	for e: Dictionary in Begleiterdatei.themen():
		if fertig.has(e.id):
			continue
		if (e.get("erledigt", []) as Array).any(lage.stimmt):
			fertig[e.id] = int(Spiel.s.m)
			continue
		var wie := lage.anlass(e)
		if wie.is_empty():
			_seit.erase(e.id)
			continue
		if not _seit.has(e.id):
			_seit[e.id] = {m = int(Spiel.s.m), nr = _seit_nr}
			_seit_nr += 1
		var eilt: bool = (e.get("wenn", []) as Array).any(func(b: String) -> bool: return b.begins_with("ereignis:")) or e.id in Begleiterlage.NUR_IM_HERBST
		l.append({e = e, wie = wie, prio = int(e.prio), nr = int(_seit[e.id].nr) - (100000 if eilt else 0)})
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.nr < b.nr if a.prio == b.prio else a.prio < b.prio)
	return l


func _denke(nur_klick: bool = false) -> void:
	Spiel.bremse = false
	if Begleiter.aus():
		if not eintrag.is_empty():
			_gib_frei()
		return
	if Spiel.notfall_offen() or Spiel.s.over or not ui.bed.bauen.zug.is_empty() or ui.bed.bauen.zellen.zieht():
		return
	var themen := _sammle_themen()
	## Was jemand selbst aufmacht, geht allem vor, auch mitten in der Einfuehrung.
	if not (_thema and _durch == "klick" and lage.anlass(eintrag) == "klick"):
		for x: Dictionary in themen:
			if x.wie == "klick" and x.e != eintrag:
				_nimm_thema(x.e, "klick")
				return
	if _thema and not eintrag.is_empty() or nur_klick:
		return
	var lage_ := _schritt()
	if lage_ in ["liest", "gleich"]:
		return
	var i := Begleiter.nummer()
	if lage_ == "will":
		var e: Dictionary = Begleiterdatei.schritte()[i]
		if not _begonnen.has(e.id):
			_schreibe_auf(e, "schritt", "spiel")
		_nimm(e, false, e.has("tun") and not _getan(i), int(_bei.get(e.id, 0)))
		return
	if _dran(themen, lage_ in ["bittet", "wartet"]):
		return
	if lage_ == "bittet":
		var j := _aufforderung(i)
		var e: Dictionary = Begleiterdatei.schritte()[j]
		if Begleiter.stand().still.has(e.id):
			if not eintrag.is_empty():
				_gib_frei()
		elif eintrag != e or not _tun:
			_nimm(e, false, true, 99)
	elif not eintrag.is_empty() or _lief > 0:
		_gib_frei()


## Themen, die das Spiel ausloest: nacheinander und mit Pause. Solange eins wartet, laeuft die Zeit hoechstens in der ersten Stufe,
## damit es nicht erst Monate spaeter kommt.
func _dran(themen: Array, einfuehrung: bool) -> bool:
	if not Begleiter.frei():
		return false
	for x: Dictionary in themen:
		if x.prio == 3 and (einfuehrung or themen.size() > 1):
			continue
		if _ruhe > 0.0 and not _begonnen.has(x.e.id):
			Spiel.bremse = x.prio < 3
			return false
		## Wer bei stehender Zeit gerade etwas plant, wird nicht unterbrochen.
		if Spiel.tempo == 0 and not ui.bed.bauen.werkzeug.is_empty():
			return false
		_nimm_thema(x.e, "spiel")
		return true
	return false


# ---------- Anzeige ----------
func _miene() -> String:
	var s := _stueck()
	var fest := str(s.get("bild", eintrag.get("bild", "")))
	if fest:
		return fest
	if beim_tun():
		return "neutral"
	if seite == 0:
		for b: String in Begleiterdatei.anlaesse(eintrag):
			var z := Begleiterdatei.zerlege(b)
			var n := Begleiterdatei.zahl(b)
			for k: Variant in [n[0]] if not n.is_empty() else [z[0]] + z[1]:
				if MIENE.has(k):
					return MIENE[k]
	return "erklaert" if s.get("zeige", "") or seite > 0 else "neutral"


func _zeige_seite() -> void:
	if beim_tun():
		Begleiter.stand().gelesen[eintrag.id] = 1
	var s := _stueck()
	_text.text = worte.setze(s.t, eintrag)
	_merke_worte()
	var pfad := ORDNER + _miene() + ".png"
	if _bildfeld.visible and ResourceLoader.exists(pfad):
		_bild.texture = load(pfad)
	var n := _anzahl()
	_zahl.text = Begleiterdatei.knopf("seite", [seite + 1, n]) if n > 1 else ""
	_zurueck.visible = seite > 0
	_weiter.visible = not beim_tun()
	## Ohne den ersten Anschluss geht nichts, darum bleibt die Bitte darum stehen.
	_kreuz.visible = not beim_tun() or Begleiter.frei()
	_weiter.text = Begleiterdatei.knopf("weiter" if seite < n - 1 else "fertig")
	_tafel_fuer = ""
	Stil.leere(karte)
	karte.visible = false
	ziele.bereite_vor(ziele.ziel(s, eintrag), freies_bild(get_viewport_rect().size))


## Zahlen im Text aendern sich spaeter. Zum Nachlesen zaehlt, was dastand.
func _merke_worte() -> void:
	if beim_tun() or Begleiterdatei.worte(_stueck().t).is_empty():
		return
	var w: Dictionary = Begleiter.stand().worte
	if not w.has(eintrag.id):
		w[eintrag.id] = {}
	w[eintrag.id][str((eintrag.seiten as Array).find(_stueck()))] = _text.text


## Der Teil des Bilds, in dem nichts verdeckt ist
static func freies_bild(b: Vector2) -> Rect2:
	return Rect2(260.0, Kopfleiste.HOCH + 60.0, b.x - 560.0, b.y - Kopfleiste.HOCH - 340.0)


## Kurve oder Zahlen, die sonst nirgends stehen, direkt ueber dem Fenster
func _setze_tafel(z: String) -> void:
	if _tafel_fuer == z or not (z.begins_with("kurve:") or z.begins_with("werte:")):
		return
	var c := ziele.tafel(z, eintrag, BREIT - 34.0)
	if c == null:
		return
	_tafel_fuer = z
	Stil.leere(karte)
	karte.add_child(c)
	karte.visible = true


## halb: Eine Anfrage ist offen. Dann kommt nur, was dazugehoert.
func folge(dt: float, still: bool, halb: bool = false) -> void:
	if not Spiel.s.has("cash") or Spiel.d.is_empty() or Spiel.strom.is_empty():
		return
	## Waehrend der Einfuehrung loesen die Regeln keinen Notfall aus.
	Spiel.s.tut = 1 if Begleiter.fuehrt() and int(Spiel.s.m) < 12 else 0
	if still:
		Spiel.bremse = false
	_takt -= dt
	if not still:
		_ruhe -= dt
		if _takt <= 0.0:
			_takt = TAKT
			_denke(halb)
	var an := not eintrag.is_empty() and not still and (not halb or lage.anlass(eintrag) == "klick")
	## Bitten beziehen sich auf die Karte und verdecken sonst nur die Leitwarte.
	an = an and not (beim_tun() and ui.leiste.gross_offen())
	if an:
		_zaehle(dt)
	visible = an
	hervor.visible = an
	if not an:
		_auf = 0.0
		karte.visible = false
		_tafel_fuer = ""
		return
	if Spiel.tempo > 0 and not beim_tun():
		_lief = Spiel.tempo
		Spiel.tempo = 0
	if _takt == TAKT:
		var neu := worte.setze(_stueck().t, eintrag)
		if neu != _text.text:
			_text.text = neu
			_merke_worte()
	_auf = lerpf(_auf, 1.0, Stil.weich(dt, 0.1)) if _auf < 0.997 else 1.0
	modulate.a = _auf
	var bild := get_viewport_rect().size
	size = Vector2(BREIT, HOCH)
	_hoeher = lerpf(_hoeher, UEBER_REITERN if ui.leiste.gross_offen() else 0.0, Stil.weich(dt))
	position = Vector2(RAND, bild.y - RAND - size.y - _hoeher + (1.0 - _auf) * 18.0).round()
	var z := ziele.ziel(_stueck(), eintrag)
	_setze_tafel(z)
	if karte.visible:
		karte.modulate.a = _auf
		karte.size = Vector2(BREIT, karte.get_combined_minimum_size().y)
		karte.position = Vector2(RAND, position.y - 10.0 - karte.size.y).round()
	hervor.formen = ziele.finde(z, eintrag)


## Der Ort, der gerade angeschlossen werden soll. Nur er traegt in der Welt ein Zeichen.
func wunschort() -> String:
	if eintrag.is_empty():
		return ""
	var x := ziele.enden(str(eintrag.get("tun", {}).get("ziel", "")))
	return "" if x.is_empty() or Begleiterlage.hat_leitung(x[1]) else x[1]


func flaechen() -> Array[Rect2]:
	var l: Array[Rect2] = []
	if visible:
		l.append(get_global_rect())
		if karte.visible:
			l.append(karte.get_global_rect())
	return l


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and not e.is_echo() and (e as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER] and _weiter.visible:
		get_viewport().set_input_as_handled()
		_blaettere(1)
