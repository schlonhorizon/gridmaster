class_name Leitwarte
extends MarginContainer
## Der grosse Bereich, der aus der Leiste waechst. Die Reiter sitzen unten in der Leiste.

const SEITEN := [["uebersicht", "uebersicht"], ["auftraege", "flagge"], ["strom", "strom"], ["werke", "werk"], ["netz", "leitungen"], ["kunden", "kunden"], ["rohstoffe", "flamme"], ["geld", "geld"], ["finanzen", "bank"], ["bau", "baustellen"], ["umwelt", "blatt"]]

## Bitte an die Oberflaeche, siehe Auftragsblatt.mach
signal mach(was: String, wert: Variant)

var bed: Bedienung
var leiste: Leiste
var probleme: Problemliste
var _seiten: Array[Seite] = []
## Gewaehltes Stromnetz auf Uebersicht und Strom, -1 = alle
var netz := -1
var _wahl := 0
var _alt := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for s: Seite in [SeiteUebersicht.new(), SeiteAuftraege.new(), SeiteStrom.new(), SeiteWerke.new(), SeiteNetz.new(), SeiteKunden.new(), SeiteRohstoffe.new(), SeiteGeld.new(), SeiteFinanzen.new(), SeiteBau.new(), SeiteUmwelt.new()]:
		s.bed = bed
		s.lw = self
		s.visible = false
		add_child(s)
		_seiten.append(s)
	Spiel.stand_neu.connect(_veraltet)
	Spiel.rechnung_neu.connect(_veraltet)
	Spiel.spiel_neu.connect(func() -> void:
		for s in _seiten:
			s.merk.clear())


## Mehrere Meldungen in einem Bild fuehren zu einem Neubau.
func _veraltet() -> void:
	_alt = true


func _process(_dt: float) -> void:
	## Nicht zwischen Druecken und Loslassen neu bauen, sonst geht der Klick verloren.
	if _alt and is_visible_in_tree() and not Spiel.rechnet() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_alt = false
		_baue(false)


func _baue(frisch: bool) -> void:
	if Spiel.d.is_empty():
		_alt = true
		return
	for i in _seiten.size():
		_seiten[i].visible = i == _wahl
	var s := _seiten[_wahl]
	## Wer gerade in der Suche tippt, tippt nach dem Neubau weiter.
	var f := get_viewport().gui_get_focus_owner()
	s.merk.sucht = not frisch and f is LineEdit and s.is_ancestor_of(f)
	Stil.leere(s)
	s.frisch = frisch
	s.baue()


func reiter() -> Array:
	return SEITEN.map(func(e: Array) -> Array: return [e[1], Texte.t("lw." + e[0])])


func gewaehlt() -> int:
	return _wahl


func offen(seite: String) -> bool:
	return SEITEN[_wahl][0] == seite


func waehle(i: int) -> void:
	_wahl = i
	_baue(true)


func gehe(seite: String, auswahl: Variant = null) -> void:
	for i in SEITEN.size():
		if SEITEN[i][0] == seite:
			if auswahl != null:
				_seiten[i].merk.wahl = auswahl
			waehle(i)
	leiste.reiter_an()


func zeige() -> void:
	_baue(true)


## Nach einer Auswahl neu zeichnen, ohne dass sich Bilder neu aufbauen.
func zeige_ruhig() -> void:
	_baue(false)


## Leitwarte zu und in der Welt hinfliegen.
func zur_karte(art: String, id: Variant) -> void:
	leiste.oeffne("")
	bed.zeige(art, id)
