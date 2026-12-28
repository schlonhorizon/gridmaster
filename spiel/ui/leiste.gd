class_name Leiste
extends Control
## Die eine Leiste unten in der Mitte. Eine gezeichnete Form um den gelben Knopf, aus der alles herauswaechst.
## Vorlage: docs/entwuerfe/Kompakt.dc.html. Alle Masse laufen gemeinsam mit derselben Traegheit.

signal netzplan
signal menue
signal kartenart(art: String)
## Bereich gewechselt: "", bauen, karten, baustellen, leitwarte, entwicklung
signal gewechselt(bereich: String)

const RUHE := {links = 316.0, rechts = 316.0, hoch = 62.0, mitte = 66.0, hl = 0.0, hr = 0.0}
const BAUEN := {links = 514.0, rechts = 514.0, hoch = 154.0, mitte = 76.0, hl = 0.0, hr = 0.0}
## Unter dem grossen Bereich liegen die Reiter, so hoch wie der Knopf.
const REITER_HOCH := 140.0

var bed: Bedienung
var bereich := ""
var masse: Dictionary = RUHE.duplicate()
## Wie weit die einzelnen Inhalte da sind, 0 bis 1
var da := {bauen = 0.0, fluegel_l = 0.0, fluegel_r = 0.0, karten = 0.0, baustellen = 0.0, gross = 0.0}

var bauen := LeisteBauen.new()
var karten := LeisteKarten.new()
var baustellen := LeisteBaustellen.new()
## Grosse Bereiche: Name -> Control mit reiter(), waehle(i), gewaehlt(), zeige(), unten()
var grosse: Dictionary = {}

var _schatten := ColorRect.new()
var _form := LeisteForm.new()
var _knopf := Hauptknopf.new()
var _menue := Control.new()
var _reiter := Control.new()
var _k: Dictionary = {}
var _still := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schatten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := ShaderMaterial.new()
	s.shader = preload("res://ui/stil/leistenschatten.gdshader")
	s.set_shader_parameter("farbe", Color(Werte.SCHATTEN, 0.35))
	_schatten.material = s
	add_child(_schatten)
	_form.leiste = self
	add_child(_form)
	for c: Control in [_menue, _reiter]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_form.add_child(c)
	for e: Array in [["netzplan", -266.0], ["karten", -198.0], ["entwicklung", -130.0], ["leitwarte", 130.0], ["baustellen", 198.0], ["menue", 266.0]]:
		var n: String = e[0]
		var b := Symbolknopf.neu(n, _tipp.bind(n), _druecke.bind(n))
		b.position = Vector2(float(e[1]) - 33.0, -55.0)
		_menue.add_child(b)
		_k[n] = b
	bauen.bed = bed
	bauen.leiste = self
	karten.leiste = self
	karten.gewaehlt.connect(func(a: String) -> void: kartenart.emit(a))
	baustellen.bed = bed
	for c: Control in [bauen, karten, baustellen]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_form.add_child(c)
	_knopf.pressed.connect(func() -> void:
		if bereich.is_empty() and bed.kamera.plan_an:
			netzplan.emit()
		else:
			oeffne("" if _fertig() else "bauen"))
	add_child(_knopf)
	Spiel.stand_neu.connect(frische_auf)
	bed.kamera.plan_neu.connect(frische_auf)
	frische_auf()
	_stelle()


## Einen grossen Bereich anmelden, er waechst dann aus der Leiste.
func melde_gross(name_: String, c: Control) -> void:
	grosse[name_] = c
	c.visible = false
	_form.add_child(c)


func _tipp(n: String) -> Variant:
	if n == bereich:
		return ""
	if not Begleiter.frei(n):
		return [[Texte.t("leiste." + n), "Fett"], [Texte.t("begleiter.spaeter"), "Klein"]]
	match n:
		"entwicklung":
			var p := int(Spiel.s.pt)
			return [[Texte.t("leiste.entwicklung"), "Fett"]] + ([[Texte.t("leiste.punkte_1" if p == 1 else "leiste.punkte_n", [p]), "Klein", Werte.STROM]] if p > 0 else [])
		"baustellen":
			var z := (Spiel.s.proj as Array).size()
			return [[Texte.t("leiste.baustellen"), "Fett"]] + ([[Texte.t("leiste.im_bau", [z]), "Klein"]] if z > 0 else [])
		"menue" when Ideen.an("fotomodus"):
			return [[Texte.t("leiste.menue"), "Fett"], [Texte.t("leiste.foto"), "Klein"]]
	return Texte.t("leiste." + n)


func _druecke(n: String) -> void:
	match n:
		"netzplan":
			if Begleiter.frei(n):
				netzplan.emit()
		"menue":
			menue.emit()
		_:
			oeffne("" if bereich == n else n)


func oeffne(b: String) -> void:
	if b == bereich or b and not Begleiter.frei(b):
		return
	var alt := bereich
	bereich = b
	if alt == "bauen":
		bauen.lege_weg()
	if alt == "karten":
		karten.schliesse()
	if b in ["karten", "baustellen"]:
		(karten if b == "karten" else baustellen).zeige()
	if grosse.has(b):
		for n: String in grosse:
			grosse[n].visible = n == b
		grosse[b].zeige()
		_baue_reiter()
	gewechselt.emit(b)
	frische_auf()


## Eine Stufe zurueck. Falsch, wenn es nichts zu schliessen gab.
func zurueck() -> bool:
	if bereich.is_empty():
		return false
	if bereich == "bauen" and bauen.zurueck():
		return true
	if grosse.has(bereich) and grosse[bereich].has_method("zurueck") and grosse[bereich].zurueck():
		return true
	oeffne("")
	return true


## Der Knopf beendet das Bauen, die grossen Bereiche und den Netzplan. Neben den kleinen Fluegeln heisst er weiter „Bauen“.
func _fertig() -> bool:
	return bereich == "bauen" or gross_offen() or bed.kamera.plan_an


## Rechteck eines Symbols oder des Knopfs, fuer die Einfuehrung.
func symbolstelle(n: String) -> Rect2:
	if n == "bauen":
		return _knopf.get_global_rect()
	## Hinter dem Baumenue sind die Symbole nicht zu sehen.
	return Rect2() if bereich == "bauen" else (_k[n] as Control).get_global_rect()


func gross_offen() -> bool:
	return grosse.has(bereich)


func frische_auf() -> void:
	for n: String in _k:
		(_k[n] as Symbolknopf).gesperrt = n != "menue" and not Begleiter.frei(n)
	_knopf.gesperrt = not Begleiter.frei("bauen") and not _fertig()
	_k.entwicklung.marke = "." if int(Spiel.s.pt) > 0 else ""
	var n := (Spiel.s.proj as Array).size()
	_k.baustellen.marke = str(n) if n > 0 and Begleiter.frei("baustellen") else ""
	bauen.frische_auf()
	var weit := _fertig()
	_knopf.symbol = "haken" if weit else "schaufel"
	_knopf.schrift = Texte.t("leiste.fertig" if weit else "leiste.bauen")
	_knopf.queue_redraw()


func _baue_reiter() -> void:
	Stil.leere(_reiter)
	var c: Control = grosse[bereich]
	var liste: Array = c.reiter()
	var links := ceili(liste.size() / 2.0)
	var breit := minf(152.0, (float(_gross_ziel().links) - 96.0) / links)
	for i in liste.size():
		var b := Reiterknopf.neu(liste[i][0], liste[i][1], func() -> void:
			c.waehle(i)
			reiter_an(), Vector2(breit, 60))
		b.position = Vector2(86.0 + breit * (i - links) if i >= links else -86.0 - breit * (links - i), -106.0)
		_reiter.add_child(b)
	reiter_an()


func reiter_an() -> void:
	var c: Control = grosse.get(bereich)
	if c:
		for i in _reiter.get_child_count():
			(_reiter.get_child(i) as Reiterknopf).gewaehlt = c.gewaehlt() == i


# ---------- Bewegung ----------
## Groesse des grossen Bereichs: laesst oben die Leiste frei.
func _gross_ziel() -> Dictionary:
	var a := minf(860.0, size.x * 0.5 - 24.0)
	return {links = a, rechts = a, hoch = minf(1120.0, size.y - 128.0), mitte = 76.0, hl = 0.0, hr = 0.0}


func _ziel() -> Dictionary:
	match bereich:
		"":
			return RUHE
		"bauen":
			var z := BAUEN.duplicate()
			var f := bauen.fluegel()
			z.hl = bauen.fluegel_hoch() if f < 0 else 0.0
			z.hr = bauen.fluegel_hoch() if f > 0 else 0.0
			return z
		"karten":
			var z := RUHE.duplicate()
			z.hl = karten.hoch()
			return z
		"baustellen":
			var z := RUHE.duplicate()
			z.rechts = 104.0 + baustellen.breit()
			z.hr = baustellen.hoch()
			return z
	return _gross_ziel()


func _process(dt: float) -> void:
	var z := _ziel()
	var k := Stil.weich(dt)
	var ruhig := true
	for n: String in z:
		var d: float = z[n] - masse[n]
		if absf(d) < 0.3:
			masse[n] = z[n]
		else:
			masse[n] += d * k
			ruhig = false
	var f := bauen.fluegel() if bereich == "bauen" else 0
	var soll := {bauen = bereich == "bauen", fluegel_l = f < 0, fluegel_r = f > 0, karten = bereich == "karten", baustellen = bereich == "baustellen", gross = gross_offen()}
	for n: String in soll:
		var s := 1.0 if soll[n] else 0.0
		var d: float = s - da[n]
		if absf(d) < 0.003:
			da[n] = s
		else:
			da[n] += d * k
			ruhig = false
	if ruhig and _still and _schatten.size == size:
		return
	_still = ruhig
	_stelle()


## Alles sofort an seinen Platz, fuer Bilder und beim Start.
func springe() -> void:
	masse = _ziel().duplicate()
	var f := bauen.fluegel() if bereich == "bauen" else 0
	da = {bauen = float(bereich == "bauen"), fluegel_l = float(f < 0), fluegel_r = float(f > 0), karten = float(bereich == "karten"), baustellen = float(bereich == "baustellen"), gross = float(gross_offen())}
	_still = false


func _stelle() -> void:
	var breit := ceilf(maxf(masse.links, masse.rechts)) + 48.0
	var hoch := ceilf(maxf(masse.hoch + maxf(masse.hl, masse.hr), masse.mitte + 86.0)) + 48.0
	var mitte := size.x * 0.5
	_schatten.position = Vector2(mitte - breit, size.y - hoch)
	_schatten.size = Vector2(breit * 2.0, hoch)
	var s := _schatten.material as ShaderMaterial
	s.set_shader_parameter("groesse", _schatten.size)
	s.set_shader_parameter("masse", Vector4(masse.links, masse.rechts, masse.hoch, masse.mitte))
	s.set_shader_parameter("fluegel", Vector2(masse.hl, masse.hr))
	## Der Ursprung der Form liegt unten in der Mitte, y zeigt nach unten wie ueberall.
	_form.position = Vector2(mitte, size.y)
	_form.setze(masse, maxf(da.bauen, da.gross * 0.0))
	_knopf.position = Vector2(mitte - 66.0, size.y - float(masse.mitte) + 58.0 - 116.0)
	var weg: float = maxf(maxf(da.bauen, da.gross), 0.0)
	_menue.modulate.a = maxf(0.0, 1.0 - weg * 1.8)
	_menue.visible = _menue.modulate.a > 0.02
	bauen.stelle(da)
	karten.position = Vector2(-float(masse.links), -float(masse.hoch) - karten.hoch())
	_blende(karten, da.karten)
	baustellen.position = Vector2(104.0, -float(masse.hoch) - baustellen.hoch())
	_blende(baustellen, da.baustellen)
	_reiter.modulate.a = clampf(da.gross * 1.8 - 0.8, 0.0, 1.0)
	_reiter.visible = _reiter.modulate.a > 0.02
	var ziel := _gross_ziel()
	for n: String in grosse:
		var c: Control = grosse[n]
		c.modulate.a = clampf(da.gross * 2.2 - 1.2, 0.0, 1.0)
		if c.visible and da.gross < 0.01 and bereich != n:
			c.visible = false
		c.size = Vector2(ziel.links * 2.0 - 60.0, ziel.hoch - REITER_HOCH - 34.0)
		c.position = Vector2(-ziel.links + 30.0, -ziel.hoch + 28.0)
	_form.gross = da.gross


static func _blende(c: Control, t: float) -> void:
	c.modulate.a = clampf(t * 1.6 - 0.6, 0.0, 1.0)
	c.visible = t > 0.35


## Rechteck, das die Leiste gerade bedeckt, damit Karten und Schilder ausweichen.
func flaeche() -> Rect2:
	var z := _ziel()
	var h: float = maxf(z.hoch + maxf(z.hl, z.hr), 152.0)
	return Rect2(size.x * 0.5 - z.links, size.y - h, z.links + z.rechts, h)
