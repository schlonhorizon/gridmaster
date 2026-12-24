class_name Fristen
extends Control
## Fester Platz unter der Leiste in der Mitte: nur Warnungen vor dem Wetter und dem Markt. Auftraege stehen in der Liste links.

const ABSTAND := 20.0
const KRISE_MONATE := 5.0
const NEBEN_LISTE := 385.0

var bed: Bedienung
var _muster := ""
var _da: Array[Fristsymbol] = []
var _sturm := Sturmkarte.new()
var _sturm_bei: Fristsymbol


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sturm.bed = bed
	add_child(_sturm)
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	frische_auf()


func _sammle() -> Array:
	var liste: Array = []
	var st: Dictionary = Spiel.R.sturm_vorlauf(Spiel.s)
	## Im ersten Jahr halten die Regeln den Herbststurm zurueck.
	if st.aktiv and not (Spiel.r2() and int(Spiel.s.m) < 12) and Spiel.s.get("hit") == null and not (st.sturm_jetzt and Spiel.zeit > 16.5):
		var tage := maxi(1, roundi((16.0 - Spiel.zeit) / 24.0 * 30.0))
		liste.append({art = "sturm", text = Texte.monate(int(st.monate)) if int(st.monate) > 0 else Texte.t("frist.tag_1" if tage == 1 else "frist.tag_n", [tage]), anteil = (float(st.monate) + 0.5) / 2.5, eilig = true})
	if int(Spiel.s.get("kris", 0)) > 0:
		var n := int(Spiel.s.kris)
		liste.append({art = "krise", text = Texte.monate(n), anteil = n / KRISE_MONATE, eilig = false})
	if Spiel.s.wx.get("hitze", 0):
		liste.append({art = "hitze", text = Texte.t("frist.dieser_monat"), anteil = 1.0, eilig = false})
	return liste


func frische_auf() -> void:
	var liste := _sammle()
	var muster := str(liste)
	if muster == _muster:
		return
	_muster = muster
	for f in _da:
		f.queue_free()
	_da.clear()
	_sturm_bei = null
	for e: Dictionary in liste:
		var f := _symbol(e)
		_da.append(f)
		add_child(f)
		f._auf = 0.8
	move_child(_sturm, -1)
	if _sturm_bei == null:
		_sturm.zu()
	_stelle()


func _symbol(e: Dictionary) -> Fristsymbol:
	var f: Fristsymbol
	if e.art == "sturm":
		f = Fristsymbol.neu(func() -> Variant: return "" if _sturm.visible else [[Texte.t("frist.sturm"), "Fett"], [Texte.t("frist.sturm_in", [e.text]), "Klein"]], func() -> void: _sturm.schalte())
		_sturm_bei = f
	else:
		f = Fristsymbol.neu([[Texte.t("frist." + str(e.art)), "Fett"], [Texte.t("frist.%s_text" % e.art), "Klein"]], Callable())
		f.mouse_default_cursor_shape = Control.CURSOR_ARROW
	f.symbol = {sturm = "sturm", krise = "flamme", hitze = "sonne"}[e.art]
	f.rest = e.text
	f.anteil = e.anteil
	f.dringend = e.eilig
	return f


func _stelle() -> void:
	var n := _da.size()
	var b := n * Fristsymbol.GROSS.x + (n - 1) * ABSTAND
	## Im Netzplan stehen in der Mitte Namen, daneben ist Platz.
	var links := lerpf(size.x * 0.5 - b * 0.5, NEBEN_LISTE, bed.kamera.plan if bed.kamera else 0.0)
	for i in n:
		_da[i].size = Fristsymbol.GROSS
		_da[i].position = Vector2(roundf(links + i * (Fristsymbol.GROSS.x + ABSTAND)), Kopfleiste.HOCH + 12.0)


func _process(_dt: float) -> void:
	_stelle()
	if _sturm.visible and _sturm_bei:
		_sturm.stelle(_sturm_bei.position + Vector2(39, 40), 54.0, [Rect2(0, 0, size.x, Kopfleiste.HOCH + 80.0)])


func _notification(was: int) -> void:
	if was == NOTIFICATION_RESIZED:
		_stelle()


func sturm_offen() -> bool:
	return _sturm.visible


func zeige_sturm() -> void:
	if _sturm_bei and not _sturm.visible:
		_sturm.schalte()


## Leitungen, die in der Welt hervorgehoben werden sollen: [{id, risiko}]
func gefahr() -> Array:
	return _sturm.gefahr if _sturm.visible else []


func zurueck() -> bool:
	if _sturm.visible:
		_sturm.zu()
		return true
	return false


func flaechen() -> Array[Rect2]:
	var l: Array[Rect2] = []
	for f in _da:
		l.append(f.get_global_rect())
	if _sturm.visible:
		l.append(_sturm.get_global_rect())
	return l
