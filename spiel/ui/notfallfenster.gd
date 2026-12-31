class_name Notfallfenster
extends Fenster
## Der Strom reicht nicht: Ursache, wie viel fehlt, wie lange. Dann Notstrom oder Orte abschalten.
## Beim Abschalten tritt das Fenster zur Seite, und die Orte werden in der Welt angeklickt. Zahlen aus Regeln.notfall_optionen.

signal entschieden

const BREIT := 760.0
const SCHMAL := 400.0
const BILDER := {sturm = "sturm", leitung = "sturm", flaute = "flaute", hitze = "hitze", brennstoff = "gaskrise"}

var bed: Bedienung
## Es werden gerade Orte gewaehlt
var waehlt := false
var _o: Dictionary = {}
var _orte: Array[String] = []
var _liste := Stil.stapel(0)
var _summe: Label
var _los: Button
var _balken: ProgressBar
var _druck := Vector2.INF
var _zieht := false


func zeige() -> void:
	_o = Spiel.R.notfall_optionen(Spiel.s)
	if not _o.aktiv:
		return
	_orte.clear()
	_frage()


## Steht ein Kraftwerk still oder fehlt Brennstoff, ist das der Grund. Die Regeln nennen dann Flaute oder einen Engpass im Netz.
static func ursache(n: Dictionary) -> String:
	var u := str(n.ursache)
	if u == "sturm":
		return u
	if Spiel.nur_leitung():
		return "leitung"
	if (Spiel.s.sites as Dictionary).values().any(func(w: Dictionary) -> bool: return str(w.get("st", "")) == "defekt" and Spiel.art(w).t == "g" and Spiel.meins(w)):
		return "ausfall"
	return "brennstoff" if Brennstoff.fehlt() else u


# ---------- Die Frage ----------
func _frage() -> void:
	waehlt = false
	Spiel.probe_dunkel.clear()
	oeffne(BREIT, true, 0.45)
	weg_klickbar = false
	var n: Dictionary = _o.notfall
	var bild := TextureRect.new()
	bild.texture = load("res://modelle/szenen/%s.png" % BILDER.get(ursache(n), "notfall"))
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bild.custom_minimum_size.y = 230
	inhalt.add_child(bild)
	titel(Texte.t("notfall.titel_netz" if ursache(n) in ["sturm", "engpass", "leitung"] and (Spiel.strom.schaden.werke as Array).is_empty() else "notfall.titel"), Texte.t("notfall.ursache." + ursache(n)), false)
	var z := Stil.stapel(4)
	z.add_child(Zeile.neu(Texte.t("notfall.fehlt"), Texte.mw(n.fehlt_mw), Werte.ROT))
	z.add_child(Zeile.neu(Texte.t("notfall.dauer"), Texte.t("notfall.ganztags") if int(n.von) == 0 and int(n.bis) == 24 else Texte.t("notfall.von_bis", [int(n.von), int(n.bis)])))
	inhalt.add_child(z)
	var h := Stil.reihe(14)
	var ns: Dictionary = _o.notstrom
	var ab := 0.0
	for id: String in _vorschlag():
		ab += float(_ort(id).entschaedigung)
	h.add_child(_karte("notstrom", Texte.geld(ns.kosten), Texte.t("notfall.notstrom_text") if ns.moeglich else Texte.t("notfall.notstrom_zu_klein", [Texte.mw(ns.max_mw)]), Texte.t("notfall.notstrom_knopf"), _entscheide.bind("notstrom"), ns.moeglich, true))
	h.add_child(_karte("abschalten", Texte.t("notfall.ab", [Texte.geld(ab)]), Texte.t("notfall.abschalten_text", [int((_o.abschalten.orte[0] as Dictionary).kuendigt_bei) if not (_o.abschalten.orte as Array).is_empty() else 3]), Texte.t("notfall.abschalten_knopf"), _waehle, not (_o.abschalten.orte as Array).is_empty(), not ns.moeglich))
	inhalt.add_child(h)


func _karte(k: String, preis: String, folge: String, knopf_: String, tat: Callable, geht: bool, haupt: bool) -> Control:
	var p := Stil.panel("Mulde")
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 1.0
	var v := Stil.stapel(6)
	v.add_child(Stil.text(Texte.t("notfall." + k), "Fett"))
	v.add_child(Stil.text(preis, "Titel"))
	var l := Stil.text(folge, "Leise", Color.TRANSPARENT, (BREIT - 150.0) * 0.5)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	var b := Stil.knopf(knopf_, tat, "KnopfHaupt" if haupt else "")
	b.custom_minimum_size.y = 40
	b.disabled = not geht
	v.add_child(b)
	p.add_child(v)
	return p


func _ort(id: String) -> Dictionary:
	for e: Dictionary in _o.abschalten.orte:
		if e.id == id:
			return e
	return {}


## Die guenstigste Auswahl: ein Ort, der allein reicht, sonst die guenstigsten je MW
func _vorschlag() -> Array[String]:
	var braucht := float(_o.abschalten.benoetigt_mw)
	var l: Array = (_o.abschalten.orte as Array).duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.entschaedigung < b.entschaedigung)
	for e: Dictionary in l:
		if float(e.mw) >= braucht:
			return [str(e.id)]
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.entschaedigung / maxf(0.01, a.mw) < b.entschaedigung / maxf(0.01, b.mw))
	var aus: Array[String] = []
	for e: Dictionary in l:
		if braucht <= 0.0:
			break
		aus.append(e.id)
		braucht -= float(e.mw)
	return aus


# ---------- Orte waehlen ----------
func _waehle() -> void:
	oeffne(SCHMAL, false)
	weg_klickbar = false
	waehlt = true
	titel(Texte.t("notfall.waehlen"), Texte.t("notfall.waehlen_text"), false)
	_summe = Stil.text("", "Fett")
	inhalt.add_child(_summe)
	_balken = ProgressBar.new()
	_balken.show_percentage = false
	_balken.custom_minimum_size.y = 8
	inhalt.add_child(_balken)
	var rolle := ScrollContainer.new()
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolle.custom_minimum_size.y = minf(12.0, (_o.abschalten.orte as Array).size()) * 52.0
	_liste = Stil.stapel(4)
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolle.add_child(_liste)
	inhalt.add_child(rolle)
	var h := Stil.reihe(8)
	h.add_child(Stil.knopf(Texte.t("notfall.zurueck"), _frage))
	_los = Stil.knopf("", func() -> void: _entscheide("abschalten"), "KnopfHaupt")
	_los.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b: Button in [h.get_child(0), _los]:
		b.custom_minimum_size.y = 40
	h.add_child(_los)
	inhalt.add_child(h)
	_male()


func _schalte(id: String) -> void:
	if _ort(id).is_empty():
		return
	if id in _orte:
		_orte.erase(id)
	else:
		_orte.append(id)
	_male()


func _male() -> void:
	var braucht := float(_o.abschalten.benoetigt_mw)
	var alle := 0.0
	var mw := 0.0
	var geld := 0.0
	for e: Dictionary in _o.abschalten.orte:
		alle += float(e.mw)
		if e.id in _orte:
			mw += float(e.mw)
			geld += float(e.entschaedigung)
	var reicht := not _orte.is_empty() and mw >= minf(braucht, alle) - 0.05
	_summe.text = Texte.t("notfall.summe", [Texte.zahl(mw), Texte.mw(braucht)])
	Stil.faerbe(_summe, Werte.GUT if reicht else Werte.TEXT)
	_balken.max_value = braucht
	_balken.value = mw
	_los.text = Texte.t("knopf.mit_preis", [Texte.t("notfall.abschalten_los"), Texte.geld(geld)]) if geld > 0.0 else Texte.t("notfall.abschalten_los")
	_los.disabled = not reicht
	Stil.leere(_liste)
	for e: Dictionary in _o.abschalten.orte:
		var geht_weg: bool = int(e.ausfaelle_bisher) + 1 >= int(e.kuendigt_bei)
		_liste.add_child(Schaltzeile.neu(e.name, Texte.mw(e.mw), Texte.t("notfall.kuendigt") if geht_weg else Texte.t("notfall.entschaedigung", [Texte.geld(e.entschaedigung)]), Werte.ROT if geht_weg else Werte.LEISE, e.id in _orte, _schalte.bind(e.id)))
	Spiel.probe_dunkel.assign(_orte)


## Fuer die Schilder in der Welt: {Ort: abgeschaltet}
func wahl() -> Dictionary:
	var aus := {}
	if visible and waehlt:
		for e: Dictionary in _o.abschalten.orte:
			aus[e.id] = e.id in _orte
	return aus


func _entscheide(was: String) -> void:
	Spiel.probe_dunkel.clear()
	if Spiel.entscheide_notfall(was, _orte):
		waehlt = false
		schliesse()
		entschieden.emit()


## Esc: von der Auswahl zurueck zur Frage. Die Frage selbst laesst sich nicht wegklicken.
func zurueck() -> void:
	if waehlt:
		_frage()


func _process(dt: float) -> void:
	super(dt)
	if visible and waehlt:
		kasten.position = Vector2(size.x - kasten.size.x - 16.0, Kopfleiste.HOCH + 16.0).round()


## Waehrend der Wahl gehoert die freie Flaeche der Welt: anklicken, ziehen, zoomen.
func _gui_input(e: InputEvent) -> void:
	if not waehlt:
		super(e)
		return
	accept_event()
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		match b.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if b.pressed:
					bed.kamera.zoome((-1.0 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * maxf(b.factor, 1.0), b.global_position)
			MOUSE_BUTTON_LEFT:
				if b.pressed:
					_druck = b.global_position
					_zieht = false
				else:
					if _zieht:
						bed.kamera.lass_los()
					elif _druck != Vector2.INF:
						_schalte(bed.triff_ort(b.global_position))
					_druck = Vector2.INF
					_zieht = false
	elif e is InputEventGesture:
		bed.kamera.zoome(Spielkamera.geste(e), get_global_mouse_position())
	elif e is InputEventMouseMotion:
		var p := (e as InputEventMouseMotion).global_position
		if _druck == Vector2.INF:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not _ort(bed.triff_ort(p)).is_empty() else Control.CURSOR_ARROW
		elif _zieht:
			bed.kamera.ziehe(p)
		elif p.distance_to(_druck) > Bedienung.SCHWELLE:
			_zieht = true
			bed.kamera.ziehe_an(_druck)
			bed.kamera.ziehe(p)
