class_name Parktafel
extends PanelContainer
## Neben der Karte, waehrend man die Flaeche eines Parks waehlt: Pacht, moegliche Leistung, Kosten je Anlage und der Knopf zum Bauen.

const BREIT := 380.0
const INNEN := 336.0

var bed: Bedienung
var _v := Stil.stapel(6)
## Wie viele Anlagen gleich gebaut werden, -1 = so viele wie moeglich
var _anzahl := -1
var _alt: Array = []
## So viele stehen gerade im Zaehler.
var anzahl := 0
var _bauen: Button


func _ready() -> void:
	theme_type_variation = "Ortsfenster"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = BREIT
	add_child(_v)
	visible = false
	bed.bauen.zellen.neu.connect(_baue)
	Spiel.stand_neu.connect(_baue)


## Name einer einzelnen Anlage: Windrad, Solarfeld oder Abbaufeld
static func anlage(k: String, n: int) -> String:
	return Texte.t("park.anlage_%s_%s" % [k, "1" if n == 1 else "n"], [n])


func _baue() -> void:
	var z := bed.bauen.zellen
	if z.art != str(_alt[0] if not _alt.is_empty() else "") or z.ort != str(_alt[1] if _alt.size() > 1 else ""):
		_anzahl = -1
	_alt = [z.art, z.ort]
	visible = not z.art.is_empty()
	Stil.leere(_v)
	if not visible:
		return
	var n := z.wahl.size()
	var h := Stil.reihe(12)
	var t := Stil.stapel(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(Stil.text(Spiel.ort(z.ort).n if z.ort else Texte.t("art." + z.art), "Name"))
	t.add_child(Stil.text(Texte.t("park.gewaehlt", [n, z.hoechstens()]), "Leise"))
	h.add_child(t)
	var x := Symbolknopf.neu("kreuz", "", bed.brich_ab, Vector2(36, 32), 20.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(x)
	_v.add_child(h)
	if n == 0:
		_v.add_child(Stil.text(Texte.t("park.aufziehen_neben" if z.ort else "park.aufziehen"), "Leise", Color.TRANSPARENT, INNEN))
		return
	var p := z.vorschau()
	var je := float(p.kosten_je_anlage)
	_zeile("park.pacht", Texte.t("ecke.geld_monat", [Texte.geld(p.pacht_monat)]))
	if z.art == "tagebau":
		_zeile("park.foerderung", Texte.t("park.t_jahr", [Texte.tausend(p.mwh_jahr)]))
	else:
		_zeile("park.moeglich", Texte.mw_rund(p.hoechst_mw))
		_zeile("park.ertrag", Texte.t("park.mwh_jahr", [Texte.tausend(p.mwh_jahr)]))
	_zeile("park.je_" + z.art, Texte.geld(je))
	if float(p.anschluss_kosten) > 0.0:
		_zeile("park.anschluss", Texte.geld(p.anschluss_kosten))
	_v.add_child(Stil.strich())
	var bezahlbar := maxi(0, floori((float(Spiel.s.cash) - float(p.anschluss_kosten)) / maxf(je, 1.0)))
	var jetzt := mini(n, _anzahl if _anzahl >= 0 else maxi(1, mini(bezahlbar, n if z.art != "windpark" or z.ort else _fuer_den_anfang(p, n))))
	anzahl = jetzt
	_v.add_child(Zaehler.neu(Texte.t("park.gleich_bauen"), 0, n, jetzt, func(w: int) -> void:
		_anzahl = w
		_baue.call_deferred()))
	var c := float(p.anschluss_kosten) + je * jetzt
	var grund: String = p.grund if p.grund else Spiel.zahlbar(c)
	var b := Stil.knopf(Texte.t("park.bauen", [Texte.geld(c)]) if c > 0.0 else Texte.t("park.pachten"), _los.bind(jetzt), "KnopfHaupt")
	b.disabled = not grund.is_empty()
	_bauen = b
	_v.add_child(b)
	if grund:
		_v.add_child(Stil.text(Texte.grund(grund), "Klein", Werte.ROT, INNEN))


## In der Einfuehrung so viele, dass sie im Schnitt die Luecke zum hoechsten Verbrauch schliessen. Danach alles, was geht.
func _fuer_den_anfang(p: Dictionary, n: int) -> int:
	if not Begleiter.fuehrt() or n == 0:
		return n
	var schnitt := float(p.mwh_jahr) / 8760.0 / n
	var r: Dictionary = Spiel.strom.reserve
	return clampi(ceili((float(r.verbrauch_max) - float(r.eigen)) / maxf(schnitt, 0.01)), 1, n)


func _zeile(k: String, w: String) -> void:
	_v.add_child(Zeile.neu(Texte.t(k), w))


func _los(anzahl: int) -> void:
	var z := bed.bauen.zellen
	var k := z.art
	var ort := z.ort
	var ids := z.ids()
	bed.brich_ab()
	if ort:
		var g := Spiel.erweitere_park(ort, ids, anzahl)
		if g:
			bed.meldung.emit(Texte.grund(g), Werte.ROT)
		bed.waehle("ort", ort)
		return
	var id := Spiel.lege_park_an(k, ids, anzahl)
	if id:
		bed.waehle("ort", id)


func bauknopf() -> Rect2:
	return _bauen.get_global_rect() if is_visible_in_tree() and is_instance_valid(_bauen) and _bauen.is_inside_tree() else Rect2()


## Gegenueber der Liste, unter der Leiste
## rechts: was dort schon belegt ist
func stelle(rechts: float) -> void:
	size = Vector2(BREIT, get_combined_minimum_size().y)
	position = Vector2(get_viewport_rect().size.x - rechts - BREIT - Ortsfenster.RAND, Kopfleiste.HOCH + 14.0).round()
