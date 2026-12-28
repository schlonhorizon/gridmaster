class_name Begleiterfenster
extends PanelContainer
## Das feste Fenster unten links. Was wann kommt, steht in begleiter.json: Ablauf der Einfuehrung und Hinweise beim ersten Mal.
## Solange es etwas zu lesen gibt, steht die Zeit.

const BREIT := 640.0
const HOCH := 252.0
const RAND := 24.0
const BILD := Vector2(150, 168)
const TEXTBREIT := 420.0
## Zeit zwischen zwei Hinweisen in Sekunden
const PAUSE := 30.0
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
var _hinweis := false
var _tun := false
var _takt := 0.0
var _ruhe := 4.0
var _auf := 0.0
## Tempo, das nach dem Lesen weitergeht
var _lief := 0
## Fenster, das zum Erledigen offen war und wieder zu ist
var _besucht := {}
var _tafel_fuer := ""
var _text := Label.new()
var _bild := TextureRect.new()
var _bildfeld := PanelContainer.new()
var _zahl: Label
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
	var x := Symbolknopf.neu("kreuz", Begleiterdatei.schalter("aus"), func() -> void: Begleiter.schalte(false), Vector2(32, 28), 16.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	o.add_child(x)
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
	Spiel.ereignisse.connect(lage.melde)
	Spiel.spiel_neu.connect(func() -> void:
		lage.vergiss()
		_lief = 0
		_ruhe = 4.0
		_leg_weg())


func _seiten() -> Array:
	return eintrag.get("seiten", [])


func _anzahl() -> int:
	return _seiten().size() + (1 if _tun else 0)


## Steht gerade die Aufforderung da, nicht eine Seite zum Lesen?
func beim_tun() -> bool:
	return not eintrag.is_empty() and seite >= _seiten().size()


func _stueck() -> Dictionary:
	return {t = eintrag.tun.t, zeige = eintrag.tun.get("ziel", "")} if beim_tun() else _seiten()[seite]


# ---------- Ablauf ----------
func _nimm(e: Dictionary, hinweis: bool, mit_tun: bool, ab: int = 0) -> void:
	eintrag = e
	_hinweis = hinweis
	_tun = mit_tun
	seite = ab
	_besucht = {}
	if Spiel.tempo > 0 and str(e.get("tun", {}).get("ziel", "")) != "ui:tempo":
		_lief = Spiel.tempo
		Spiel.tempo = 0
	_zeige_seite()


func _leg_weg() -> void:
	eintrag = {}
	hervor.formen = []
	karte.visible = false
	_tafel_fuer = ""


## Alles gelesen und getan: Die Zeit laeuft weiter wie vorher.
func _gib_frei() -> void:
	_leg_weg()
	_ruhe = PAUSE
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
	if _hinweis:
		Begleiter.stand().erst[eintrag.id] = 1
		_gib_frei()
	else:
		Begleiter.stand().gelesen[eintrag.id] = 1
		_takt = 0.0
		_denke()


## Hat der Spieler getan, worum gebeten wurde? Meist sagt das der naechste Schritt mit seinen Bedingungen.
func _getan(i: int) -> bool:
	var alle := Begleiterdatei.schritte()
	var ziel := str(alle[i].tun.get("ziel", ""))
	if ziel == "ui:tempo":
		return Spiel.tempo > 0 or int(Spiel.s.m) > 0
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


## Wer das Bauwerk wieder weglegt, bekommt die Aufforderung davor noch einmal.
func _aufforderung(i: int) -> int:
	var alle := Begleiterdatei.schritte()
	while i > 0 and alle[i - 1].has("tun") and (alle[i].get("wenn", []) as Array).any(func(b: String) -> bool: return Begleiterdatei.zerlege(b)[0] in ["gewaehlt", "markiert"] and not lage.stimmt(b)):
		i -= 1
	return i


## Kommt etwas nicht, wartet die Einfuehrung nicht ewig. Ueber ein Ereignis spricht sie nur, wenn es da ist.
func _geduld(e: Dictionary) -> String:
	var s := Begleiter.stand()
	var offen: Array = (e.wenn as Array).filter(func(b: String) -> bool: return not lage.stimmt(b))
	if offen.any(func(b: String) -> bool: return b.begins_with("monat") or b.begins_with("uhr") or b.begins_with("orte")):
		s.seit = maxi(int(s.seit), int(Spiel.s.m) - 1)
		return "warten"
	if int(Spiel.s.m) - int(s.seit) < Begleiter.GEDULD:
		return "warten"
	return "weg" if offen.any(func(b: String) -> bool: return b.begins_with("ereignis:") or b.begins_with("punkte")) else "zeigen"


func _denke() -> void:
	if Begleiter.aus():
		if not eintrag.is_empty():
			_gib_frei()
		return
	## Ein Hinweis bleibt, bis er weggeklickt ist.
	if _hinweis and not eintrag.is_empty():
		return
	var alle := Begleiterdatei.schritte()
	var s := Begleiter.stand()
	for runde in alle.size():
		var i := Begleiter.nummer()
		if i >= alle.size():
			break
		var e: Dictionary = alle[i]
		if not s.gelesen.has(e.id):
			if eintrag == e:
				return
			if not lage.alle(e):
				var g := _geduld(e)
				if g == "weg" and i < alle.size() - 1:
					Begleiter.fertig(e.id)
					continue
				if g != "zeigen":
					break
			var tun: bool = e.has("tun") and not _getan(i)
			if (e.get("seiten", []) as Array).is_empty():
				s.gelesen[e.id] = 1
			else:
				_nimm(e, false, tun)
				return
		if e.has("tun") and not _getan(i):
			var j := _aufforderung(i)
			if eintrag != alle[j] or not _tun:
				_nimm(alle[j], false, true, (alle[j].get("seiten", []) as Array).size())
			return
		Begleiter.fertig(e.id)
		Spiel.stand_neu.emit()
	if not eintrag.is_empty():
		_gib_frei()
	_denke_hinweis()


## Beim ersten Mal, einmal je Spiel, nie zwei hintereinander und nie im Notfall
func _denke_hinweis() -> void:
	if _ruhe > 0.0 or Spiel.notfall_offen() or Spiel.s.over or not ui.bed.bauen.zug.is_empty():
		return
	var erst: Dictionary = Begleiter.stand().erst
	var offen := Begleiterdatei.hinweise().filter(func(e: Dictionary) -> bool: return not erst.has(e.id) and (e.wenn as Array).all(_gilt_jetzt))
	if offen.is_empty():
		return
	## Was man gerade in der Hand oder vor sich hat, geht vor.
	for e: Dictionary in offen:
		if (e.wenn as Array).any(func(b: String) -> bool: return b.begins_with("gewaehlt:") or b.begins_with("offen:")):
			_nimm(e, true, false)
			return
	_nimm(offen[0], true, false)


## Ein Hinweis zu einem Bauwerk kommt, waehrend man es in der Hand hat, nicht danach.
func _gilt_jetzt(b: String) -> bool:
	var z := Begleiterdatei.zerlege(b)
	if z[0] == "gewaehlt":
		return (z[1] as Array).any(lage.in_der_hand)
	return lage.stimmt(b)


# ---------- Anzeige ----------
func _miene() -> String:
	var s := _stueck()
	var fest := str(s.get("bild", eintrag.get("bild", "")))
	if fest:
		return fest
	if beim_tun():
		return "neutral"
	if seite == 0:
		for b: String in eintrag.get("wenn", []):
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
	var pfad := ORDNER + _miene() + ".png"
	if _bildfeld.visible and ResourceLoader.exists(pfad):
		_bild.texture = load(pfad)
	var n := _anzahl()
	_zahl.text = Begleiterdatei.knopf("seite", [seite + 1, n]) if n > 1 else ""
	_zurueck.visible = seite > 0
	_weiter.visible = not beim_tun()
	_weiter.text = Begleiterdatei.knopf("weiter" if seite < n - 1 else "fertig")
	_tafel_fuer = ""
	Stil.leere(karte)
	karte.visible = false
	ziele.bereite_vor(ziele.ziel(s, eintrag), freies_bild(get_viewport_rect().size))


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


func folge(dt: float, still: bool) -> void:
	if not Spiel.s.has("cash") or Spiel.d.is_empty() or Spiel.strom.is_empty():
		return
	## Waehrend der Einfuehrung loesen die Regeln keinen Notfall aus.
	Spiel.s.tut = 1 if Begleiter.fuehrt() and int(Spiel.s.m) < 12 else 0
	_takt -= dt
	if not still:
		_ruhe -= dt
		if _takt <= 0.0:
			_takt = TAKT
			_denke()
	var an := not eintrag.is_empty() and not still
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
	_auf = lerpf(_auf, 1.0, Stil.weich(dt, 0.1)) if _auf < 0.997 else 1.0
	modulate.a = _auf
	var bild := get_viewport_rect().size
	size = Vector2(BREIT, HOCH)
	position = Vector2(RAND, bild.y - RAND - size.y + (1.0 - _auf) * 18.0).round()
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
