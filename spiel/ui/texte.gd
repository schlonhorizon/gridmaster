extends Node
## Alle sichtbaren Texte kommen aus texte.json. {0}, {1} ... werden ersetzt.

var _t: Dictionary = {}


func _enter_tree() -> void:
	_t = JSON.parse_string(FileAccess.get_file_as_string("res://daten/texte.json"))
	## Zahl und Einheit bleiben in einer Zeile.
	var einheit := RegEx.create_from_string("(?<=[0-9}]) (?=%|€|MW|kV|km|Mio|Tsd|Uhr)")
	for k: String in _t:
		_t[k] = einheit.sub(_t[k], "\u00a0", true)


## Text zu einem Schluessel. Fehlt er, erscheint der Schluessel selbst, damit es auffaellt.
func t(schluessel: String, werte: Array = []) -> String:
	if not _t.has(schluessel):
		push_warning("Text fehlt: " + schluessel)
		return schluessel
	return (_t[schluessel] as String).format(werte)


func gibt_es(schluessel: String) -> bool:
	return _t.has(schluessel)


## Gruende aus den Regeln: "grund.zu_nah|Altdorf"
func grund(g: String) -> String:
	if g.is_empty():
		return ""
	var teile := g.split("|")
	return t(teile[0], Array(teile.slice(1)))


func zahl(v: float, stellen: int = 1) -> String:
	return String.num(v, stellen).pad_decimals(stellen).replace(".", ",")


func mw(v: float) -> String:
	return t("einheit.mw", [zahl(v, 0 if absf(v) >= 100.0 else 1)])


## Menge im Monat: 12.400 MWh
func tausend(v: float) -> String:
	return t("brett.mwh", [punkte(v)])


## Ganze Zahl mit Punkt nach je drei Stellen
func punkte(v: float) -> String:
	var z := str(roundi(absf(v)))
	var i := z.length() - 3
	while i > 0:
		z = z.insert(i, ".")
		i -= 3
	return z


## Feste Werte ohne ",0"
func mw_rund(v: float) -> String:
	return t("einheit.mw", [zahl(v, 0 if absf(v - roundf(v)) < 0.05 else 1)])


func mw_vz(v: float) -> String:
	return ("−" if v < -0.05 else "+" if v > 0.05 else "") + mw(absf(v))


func geld(v: float) -> String:
	if absf(v) < 0.5:
		return t("einheit.euro_null")
	if absf(v) >= 1000.0:
		return t("einheit.mio", [zahl(v / 1000.0, 0 if absf(v) >= 1e5 else 2)])
	return t("einheit.tsd", [zahl(v, 0)])


## Fuer Achsen, wo wenig Platz ist
func geld_kurz(v: float) -> String:
	return ("−" if v < 0.0 else "") + (t("einheit.mio_kurz", [zahl(absf(v) / 1000.0, 0 if is_equal_approx(absf(v) / 1000.0, roundf(absf(v) / 1000.0)) else 1)]) if absf(v) >= 1000.0 else t("einheit.tsd_kurz", [zahl(absf(v), 0)]) if absf(v) > 0.5 else "0")


func geld_vz(v: float) -> String:
	return ("+" if v >= 0 else "−") + geld(absf(v))


func monate(n: int) -> String:
	return t("zeit.monat_1" if n == 1 else "zeit.monat_n", [n])


## Nach „in“ und „seit“
func monaten(n: int) -> String:
	return t("zeit.monaten_1" if n == 1 else "zeit.monaten_n", [n])


func km(d: float) -> String:
	return t("einheit.km", [roundi(d)])


## Monat und Jahr eines Spielmonats
func datum(m: int) -> String:
	return t("auftrag.datum", [monat(m % 12), floori(m / 12.0) + 1])


func monat(m: int) -> String:
	return t("monat.%d" % (m % 12))


func jahreszeit(m: int) -> String:
	@warning_ignore("integer_division")
	return t("jahreszeit.%d" % ((m % 12) / 3))


## Name einer Faehigkeit aus der Entwicklung.
func koennen(id: String) -> String:
	return t("koennen." + id)


## Wie gut Wind oder Sonne an einer Stelle sind, in einem Wort.
func guete(q: float) -> String:
	return t("guete.%d" % (4 if q > 1.35 else 3 if q > 1.15 else 2 if q > 0.95 else 1 if q > 0.8 else 0))
