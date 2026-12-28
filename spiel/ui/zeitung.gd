class_name Zeitung
extends Fenster
## Eigene Idee: der Buchtaler Anzeiger. Einmal im Jahr steht darin, was wirklich passiert ist.
## Kommt als Meldung, nie von selbst als Fenster.

const BREIT := 660.0
const FOTO := Vector2i(1224, 500)

var bed: Bedienung
## Was in diesem Jahr war: [{art, m, id, name, n}]
var _jahr: Array = []
var _ausgabe: Dictionary = {}


func vergiss() -> void:
	_jahr.clear()
	_ausgabe = {}


func sammle(liste: Array) -> void:
	var m := int(Spiel.s.m) - 1
	for e: Dictionary in liste:
		match str(e.t):
			"done":
				if e.p.t == "site" and not Spiel.ort(str(e.p.id)).is_empty() and Spiel.art(Spiel.ort(str(e.p.id))).t == "g":
					_merke("werk", m, str(e.p.id))
			"join":
				_merke("licht" if Orte.STADT.has(Spiel.ort(e.id).k) else "kunde", m, e.id)
			"defekt":
				_merke("defekt", m, e.id)
			"weg":
				_jahr.append({art = "weg", m = m, id = "", name = str(e.n), n = 1})
			"krise":
				_merke("krise", m, "")
			"hitze":
				_merke("hitze", m, "")


func sturm(ids: Array) -> void:
	var l := Spiel.leitung(int(ids[0]))
	_jahr.append({art = "sturm", m = int(Spiel.s.m), id = str(l.get("a", "")), name = "", n = ids.size()})


func _merke(art: String, m: int, id: String) -> void:
	_jahr.append({art = art, m = m, id = id, name = Spiel.ort(id).get("n", "") if id else "", n = 1})


## Am Jahresende die Ausgabe zusammenstellen. Gibt die Schlagzeile zurueck.
## Jede Region hat ihre eigene Zeitung.
static func name_() -> String:
	return Texte.t("zeitung.name_nordland" if Spiel.karte_id.begins_with("nordland") else "zeitung.name")


func drucke() -> String:
	var letzte: Array = (Spiel.s.hist as Array).slice(-12)
	var gewinn := 0.0
	var dunkel := 0
	var spitze := 0.0
	for h: Dictionary in letzte:
		for w: float in (h.get("einnahmen", {}) as Dictionary).values():
			gewinn += w
		for w: float in (h.get("ausgaben", {}) as Dictionary).values():
			gewinn -= w
		dunkel += int(float(h.U) > 0.05)
		spitze = maxf(spitze, float(h.get("bedarf_max", 0.0)))
	var texte: Array = []
	for e: Dictionary in _jahr:
		texte.append([_gewicht(e), e])
	texte.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1].m > b[1].m)
	var geschichten: Array = []
	var schon := {}
	for t: Array in texte:
		## Von jeder Sorte nur das Wichtigste, sonst liest es sich wie eine Liste.
		if schon.has(t[1].art):
			continue
		schon[t[1].art] = true
		geschichten.append(_geschichte(t[1]))
		if geschichten.size() == 4:
			break
	if geschichten.is_empty():
		geschichten.append({kopf = Texte.t("zeitung.ruhig"), text = Texte.t("zeitung.ruhig_text"), id = "alt"})
	@warning_ignore("integer_division")
	_ausgabe = {jahr = int(Spiel.s.m) / 12, geschichten = geschichten, gewinn = gewinn, dunkel = dunkel, spitze = spitze, kunden = int(Spiel.s.st.orte)}
	_jahr.clear()
	return geschichten[0].kopf


func _gewicht(e: Dictionary) -> float:
	var g: float = {sturm = 4.0, werk = 2.0, licht = 5.0, kunde = 1.5, defekt = 1.8, weg = 3.0, krise = 4.5, hitze = 1.0}[e.art]
	match e.art:
		"sturm":
			g += minf(3.0, e.n * 0.7)
		"licht":
			g += minf(3.0, float(Spiel.R.spitze(Spiel.ort(e.id))) * 0.15) if not Spiel.ort(e.id).is_empty() else 0.0
		"werk":
			var k := str(Spiel.ort(e.id).get("k", ""))
			g += 8.0 if k.begins_with("atom") else 5.0 if k.begins_with("off") or k == "seepark" else 0.0
	return g


func _geschichte(e: Dictionary) -> Dictionary:
	var monat := Texte.monat(e.m)
	var kopf := "zeitung." + str(e.art)
	if e.art == "sturm" and e.n == 1:
		kopf += "_1"
	var werte: Array = {sturm = [e.n] if e.n > 1 else [], krise = [], hitze = []}.get(e.art, [e.name])
	return {kopf = Texte.t(kopf, werte), text = Texte.t("zeitung.%s_text" % e.art, [monat]), id = e.id}


func zeige() -> void:
	if _ausgabe.is_empty() or visible:
		return
	bed.waehle("", "")
	oeffne(BREIT)
	var a := _ausgabe
	var kopf := Stil.text(name_(), "Zeitung")
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inhalt.add_child(kopf)
	inhalt.add_child(Stil.strich())
	var zeile := Stil.reihe()
	zeile.add_child(Stil.text(Texte.t("zeitung.jahr", [a.jahr]), "Klein"))
	zeile.add_child(Stil.luft())
	zeile.add_child(Stil.text(Texte.t("zeitung.preis"), "Klein"))
	inhalt.add_child(zeile)
	inhalt.add_child(Stil.strich())
	var erste: Dictionary = a.geschichten[0]
	inhalt.add_child(Stil.text(erste.kopf, "Schlagzeile", Color.TRANSPARENT, BREIT - 60.0))
	if Spiel.s.sites.has(erste.id):
		_fotografiere(erste.id)
	satz(erste.text)
	if a.geschichten.size() > 1:
		inhalt.add_child(Stil.strich())
		var h := Stil.reihe(20)
		for g: Dictionary in a.geschichten.slice(1):
			var v := Stil.stapel(2)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(Stil.text(g.kopf, "Fett", Color.TRANSPARENT, 120.0))
			v.add_child(Stil.text(g.text, "Klein", Color.TRANSPARENT, 120.0))
			h.add_child(v)
		inhalt.add_child(h)
	inhalt.add_child(Stil.strich())
	var u := Stil.reihe(20)
	for e: Array in [["zeitung.gewinn" if a.gewinn >= 0.0 else "zeitung.verlust", Texte.geld(absf(a.gewinn))], ["zeitung.kunden", str(a.kunden)], ["zeitung.spitze", Texte.mw_rund(a.spitze)], ["zeitung.dunkel", str(a.dunkel)]]:
		var v := Stil.stapel(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Stil.text(e[1], "Zahl"))
		v.add_child(Stil.text(Texte.t(e[0]), "Klein"))
		u.add_child(v)
	inhalt.add_child(u)
	knoepfe([[Texte.t("zeitung.weglegen"), schliesse, true]])


## Ein Foto vom Ort der Geschichte, mit eigener Kamera in derselben Welt.
func _fotografiere(id: String) -> void:
	var w := Spiel.ort(id)
	var v := SubViewport.new()
	v.size = FOTO
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var k := Camera3D.new()
	k.fov = 26.0
	k.far = 900.0
	v.add_child(k)
	var weit := 24.0 + float(Spiel.art(w).r) * 3.4
	var ziel := Vector3(w.x, bed.orte.hoehe_von(id) + 1.5, w.z)
	k.position = ziel + Vector3(sin(0.5) * cos(0.42), sin(0.42), cos(0.5) * cos(0.42)) * weit
	k.look_at_from_position(k.position, ziel)
	var b := TextureRect.new()
	b.custom_minimum_size = Vector2(FOTO) * 0.49
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	b.add_child(v)
	b.texture = v.get_texture()
	inhalt.add_child(b)
