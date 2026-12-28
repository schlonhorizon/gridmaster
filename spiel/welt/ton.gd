extends Node
## Alle Klaenge des Spiels gehen hier durch. Ton.spiele(name) fuer Klicks und Handgriffe, Ton.meldung(name) fuer Nachrichten.
## Was in der Welt klingt, steht in klangwelt.gd. Fehlt eine Datei, bleibt es still.

const ORDNER := "res://modelle/ton/"
## Diese Klaenge laufen in einer Schleife.
const SCHLEIFEN: Array[String] = ["gas", "kohle", "kernkraft", "bio", "wind", "wasser", "trafo", "saegewerk", "fabrik", "chemie", "rechenzentrum", "hafen", "tagebau", "dorf", "stadt", "baustelle", "wiese", "nacht", "wind_leicht", "sturm", "regen", "meer", "fluss"]
const EINZELN: Array[String] = ["klick", "umschalten", "oeffnen", "schliessen", "geht_nicht", "aiden", "leitung_ansetzen", "leitung_fertig", "auftrag", "fertig", "abriss", "anfrage", "vertrag", "punkt", "strom_an", "leitung_an", "kraftwerk_an", "warnung", "notfall", "geld", "donner", "kirchglocke", "schiffshorn"]
## Ein Klick loest oft mehreres aus. Es klingt nur das Wichtigste.
const VORRANG := {klick = 0, umschalten = 1, schliessen = 2, oeffnen = 3, aiden = 4, geht_nicht = 6}
const HANDGRIFF := 5
const RANG := {fertig = 1, anfrage = 2, geld = 2, vertrag = 2, punkt = 3, strom_an = 4, leitung_an = 5, kraftwerk_an = 6, warnung = 7, notfall = 8}
## Geht mit einer Leitung ein Ort ans Netz, hoert man erst die Leitung und so viel spaeter den Ort.
const DANACH := 1.15
## So lange nach einem Handgriff beim Bauen bleibt Aiden still.
const BAURUHE := 2.0
## Ab diesem Rang wartet eine Meldung, bis sie an der Reihe ist, wenn sie wichtiger ist als die davor. Alles andere faellt weg.
const WARTET := 4
const SPERRE := 0.15
const MELDEPAUSE := 2.0
const SCHWANKT := 0.04
const STIMMEN := 8
## Welche Nachricht wie klingt. Was hier fehlt, kommt still.
const EREIGNIS := {
	feed = "fertig", join = "strom_an", ziel = "punkt",
	ask = "anfrage", anfrage = "anfrage", wunsch_neu = "anfrage", vertrag = "anfrage", liefervertrag_ende = "anfrage", liefervertrag_bald = "anfrage", bauvertrag_ende = "anfrage",
	wunsch_erfuellt = "geld", umwelt_strafe = "geld", bau_nachforderung = "geld",
	weg = "warnung", defekt = "warnung", mangel_warnung = "warnung", kunde_kuendigt = "warnung", projekt_verwertet = "warnung", reserve_knapp = "warnung",
	vorrat_knapp = "warnung", lieferausfall = "warnung", kraftwerk_ohne_brennstoff = "warnung", warn_nah = "warnung", warn = "warnung", krise = "warnung",
	notfall_notstrom = "notfall", notfall_abgeschaltet = "notfall", over = "notfall",
}

var welt := Klangwelt.new()
## Zaehlt mit, was gespielt wurde, fuer die Pruefung
var gespielt: Array = []
var _klaenge: Dictionary = {}
var _letzte: Dictionary = {}
var _zuletzt: Dictionary = {}
var _stimmen: Array[AudioStreamPlayer] = []
var _uhr := 0.0
var _griff := ""
var _griff_alt := false
var _nachricht := ""
## Klingt kurz nach der Leitung, und ab wann
var _folgt := ""
var _folgt_ab := INF
var _gebaut := -9.0
var _nachricht_ab := 0.0
var _nachricht_rang := 0
var _blende := AudioEffectAmplify.new()
var _blende_soll := 1.0
var _blende_ist := 1.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for k in SCHLEIFEN + EINZELN:
		_lade(k)
	Optionen.stelle_tonbusse_sicher()
	_setze_startwerte()
	var ton: Dictionary = Optionen.hole().ton
	for paar: Array in [["Master", "gesamt"], ["Effekte", "effekte"], ["Umgebung", "umgebung"]]:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(paar[0]), float(ton[paar[1]]))
	var schutz := AudioEffectHardLimiter.new()
	schutz.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, _blende)
	AudioServer.add_bus_effect(0, schutz)
	for i in STIMMEN:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_stimmen.append(p)
	add_child(welt)
	get_tree().node_added.connect(_neuer_knoten)


## Dateien heissen name.ogg oder name_1.ogg, name_2.ogg und so weiter.
func _lade(k: String) -> void:
	var l: Array[AudioStream] = []
	for d: String in [k, k + "_1", k + "_2", k + "_3"]:
		var pfad := ORDNER + d + ".ogg"
		if ResourceLoader.exists(pfad):
			var s := load(pfad) as AudioStream
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = k in SCHLEIFEN
			if s:
				l.append(s)
	_klaenge[k] = l


## Leon will Effekte mit 70 und Umgebung mit 50 Prozent. Die Vorgabe des Menues ist hoeher.
## Bis zu dieser Fassung gab es nichts zu hoeren, die alten Werte hat also niemand mit Absicht gewaehlt.
func _setze_startwerte() -> void:
	if Ansicht.hole("ton_eingerichtet", false):
		return
	Optionen.setze("ton", "effekte", 0.7)
	Optionen.setze("ton", "umgebung", 0.5)
	var p := Probe.parameter()
	if DisplayServer.get_name() != "headless" and not p.has("tu") and not p.has("stand"):
		Ansicht.setze("ton_eingerichtet", true)
		Optionen.speichere()


func hat(k: String) -> bool:
	return not (_klaenge.get(k, []) as Array).is_empty()


## Varianten wechseln sich ab, nie zweimal dieselbe hintereinander.
func klang(k: String) -> AudioStream:
	var l: Array = _klaenge.get(k, [])
	if l.is_empty():
		return null
	var i := 0
	if l.size() > 1:
		i = (int(_letzte.get(k, -1)) + 1 + randi() % (l.size() - 1)) % l.size() if _letzte.has(k) else randi() % l.size()
	_letzte[k] = i
	return l[i]


# ---------- Einzelne Klaenge ----------
## Klick, Fenster oder Handgriff. Kommt im selben Moment mehreres zusammen, klingt nur das Wichtigste.
func spiele(k: String) -> void:
	if _griff.is_empty() or _vorrang(k) > _vorrang(_griff):
		_griff = k


func _vorrang(k: String) -> int:
	return VORRANG.get(k, HANDGRIFF)


## Nachricht am Bildrand: hoechstens alle zwei Sekunden eine
func meldung(k: String) -> void:
	if k == "strom_an" and _nachricht == "leitung_an" or k == "leitung_an" and _nachricht == "strom_an":
		_folgt = "strom_an"
	if k and int(RANG.get(k, 0)) > int(RANG.get(_nachricht, 0)):
		_nachricht = k


## Was fertig geworden ist, klingt nach dem, was es ist: Leitung, Kraftwerk oder alles andere.
static func fertig(p: Dictionary) -> String:
	match str(p.t):
		"line", "line_sys2":
			var l := Spiel.leitung(int(p.id))
			return "leitung_an" if not l.is_empty() and Spiel.am_kraftwerk(l.a) and Spiel.am_kraftwerk(l.b) else "fertig"
		"site", "park_bau":
			var k: String = Spiel.ort(str(p.id)).get("k", "")
			if k.is_empty():
				return "fertig"
			var a: Dictionary = Spiel.arten[k]
			if k.begins_with("solar") or k.begins_with("bat") or a.has("tr"):
				return "leitung_an"
			if a.t == "g" or k.begins_with("psw"):
				return "kraftwerk_an"
	return "fertig"


## Einzelnes Geraeusch der Umgebung wie Donner oder Glocke
func umgebung(k: String, laut: float) -> void:
	_los(k, &"Umgebung", laut, SCHWANKT)


func _los(k: String, bus: StringName, laut: float, schwankt: float) -> void:
	if _uhr - float(_zuletzt.get(k, -9.0)) < SPERRE or not hat(k):
		return
	## Sind alle Stimmen belegt, faellt der neue Klang weg. So bricht keiner ab.
	for p in _stimmen:
		if not p.playing:
			_zuletzt[k] = _uhr
			p.stream = klang(k)
			p.bus = bus
			p.volume_linear = laut
			p.pitch_scale = 1.0 + randf_range(-schwankt, schwankt)
			p.play()
			gespielt.append([_uhr, k])
			if gespielt.size() > 200:
				gespielt.pop_front()
			return


func _process(dt: float) -> void:
	_uhr += dt
	## Ein Bild warten: Das Fenster zu einem Klick geht oft erst danach auf.
	if _griff:
		if _griff_alt:
			if _vorrang(_griff) == HANDGRIFF:
				_gebaut = _uhr
			if _griff != "aiden" or _uhr - _gebaut > BAURUHE:
				_los(_griff, &"Effekte", 1.0, SCHWANKT)
			_griff = ""
		_griff_alt = not _griff_alt
	if _nachricht:
		if _uhr >= _nachricht_ab:
			_los(_nachricht, &"Effekte", 1.0, 0.0)
			_nachricht_ab = _uhr + MELDEPAUSE
			if _folgt and _nachricht == "leitung_an":
				_folgt_ab = _uhr + DANACH
				_nachricht_ab += DANACH
			else:
				_folgt = ""
			_nachricht_rang = RANG[_nachricht]
			_nachricht = ""
		elif int(RANG[_nachricht]) < WARTET or int(RANG[_nachricht]) <= _nachricht_rang:
			_nachricht = ""
	if _uhr >= _folgt_ab:
		_los(_folgt, &"Effekte", 1.0, 0.0)
		_folgt = ""
		_folgt_ab = INF
	if _blende_ist != _blende_soll:
		_blende_ist = move_toward(_blende_ist, _blende_soll, dt * 5.0)
		_blende.volume_db = linear_to_db(maxf(_blende_ist, 0.0001))


## Liegt das Fenster im Hintergrund, ist es still. Beim Mitschneiden nicht.
func _notification(was: int) -> void:
	if OS.has_feature("movie"):
		return
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_blende_soll = 0.0
	elif was == NOTIFICATION_APPLICATION_FOCUS_IN:
		_blende_soll = 1.0


# ---------- Oberflaeche ----------
## Jeder Knopf, der irgendwo entsteht, bekommt hier seinen Klang.
func _neuer_knoten(n: Node) -> void:
	if n is CanvasItem or n is Window:
		if n is BaseButton:
			_verbinde((n as BaseButton).pressed, _umschalten if (n as BaseButton).toggle_mode and not n is OptionButton else _klick)
		elif n is TabBar:
			_verbinde((n as TabBar).tab_clicked, _klick_mit)
		elif n is PopupMenu:
			_verbinde((n as PopupMenu).index_pressed, _klick_mit)
		elif n is Lasche:
			_verbinde((n as Lasche).geklickt, _klick)
		elif n is Wahlschiene:
			_verbinde((n as Wahlschiene).gewaehlt, _umschalten_mit)
		elif n is Sechstage:
			_verbinde((n as Sechstage).gewaehlt, _klick_mit)
		elif n is Groessenwahl:
			_verbinde((n as Groessenwahl).gewaehlt, _umschalten_mit)
		elif n is Ziehliste:
			_verbinde((n as Ziehliste).neu, _umschalten_mit)
		elif n is Leiste:
			_verbinde((n as Leiste).gewechselt, _bereich)
		elif n is Fenster:
			if not n.has_meta("ton_offen"):
				n.set_meta("ton_offen", false)
				(n as Fenster).visibility_changed.connect(_fenster.bind(n))
		elif n is Pausemenue:
			spiele("oeffnen")
			_verbinde(n.tree_exiting, spiele.bind("schliessen"))
		elif n is OptionenPanel:
			_optionen.call_deferred(n)


func _verbinde(s: Signal, c: Callable) -> void:
	if not s.is_connected(c):
		s.connect(c)


func _klick() -> void:
	spiele("klick")


func _klick_mit(_was: Variant) -> void:
	spiele("klick")


func _umschalten() -> void:
	spiele("umschalten")


func _umschalten_mit(_was: Variant) -> void:
	spiele("umschalten")


func _bereich(b: String) -> void:
	spiele("oeffnen" if b else "schliessen")


func _fenster(f: Fenster) -> void:
	if f.visible == f.get_meta("ton_offen"):
		return
	f.set_meta("ton_offen", f.visible)
	if f.visible and f is Notfallfenster:
		meldung("notfall")
	else:
		spiele("oeffnen" if f.visible else "schliessen")


## Ein Knopf, der gerade nicht geht, antwortet trotzdem.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var b := get_viewport().gui_get_hovered_control() as BaseButton
		if b and b.disabled:
			spiele("geht_nicht")


## Solange es keine Musik gibt, braucht sie keinen Regler. Die anderen hoert man beim Ziehen.
## Das Panel stellt bei jeder Bewegung auch das Fenster neu, dann bleibt der Griff an der Maus haengen. Hier aendert sich nur der Ton.
func _optionen(p: OptionenPanel) -> void:
	if not is_instance_valid(p):
		return
	var regler := {MenueTexte.t("opt.ton_gesamt"): ["gesamt", "Master"], MenueTexte.t("opt.ton_effekte"): ["effekte", "Effekte"], MenueTexte.t("opt.ton_umgebung"): ["umgebung", "Umgebung"]}
	for l: Label in p.find_children("*", "Label", true, false):
		var zeile := l.get_parent() as Control
		if l.text == MenueTexte.t("opt.ton_musik"):
			zeile.visible = false
		elif regler.has(l.text):
			for s in zeile.get_children():
				if s is HSlider:
					var wert := (s as HSlider).value_changed
					for c: Dictionary in wert.get_connections():
						wert.disconnect(c.callable)
					wert.connect(_regle.bind(regler[l.text][0], regler[l.text][1]))


func _regle(wert: float, was: String, bus: String) -> void:
	Optionen.setze("ton", was, wert)
	Optionen.speichere()
	Optionen._setze_bus_lautstaerke(bus, wert)
	## Die Umgebung laeuft ohnehin, bei den anderen beiden hilft ein Klick als Probe.
	if was != "umgebung":
		spiele("klick")
