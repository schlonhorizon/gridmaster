class_name Einfuehrung
extends Zeigerkarte
## Die ersten Schritte. Jeder Hinweis haengt mit einem Zeiger an der Stelle, um die es geht.

const PLAN_GESEHEN := 1
const SYMBOLE := {leitung = "leitungen", zeit = "uhr", punkt = "entwicklung", muehl = "stecker", strom = "kraftwerke", feld = "feld", uw = "umspannwerke", hoch = "mast", plan = "netzplan"}

var bed: Bedienung
## Name des Ziels in der Oberflaeche -> Rechteck, von der Oberflaeche beantwortet
var stelle_von: Callable
## Von wo nach wo gezogen werden soll: [ort, ort] oder leer
var zeig: Array = []
var schritt := "?"
var _takt := 0.0
var _auf := 0.0
var _puls := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## [Schluessel, erledigt, schon an der Reihe]
func _schritte() -> Array:
	var s := Spiel.s
	var werke := 0
	var uw := 0
	for id: String in s.sites:
		var t := Spiel.art(Spiel.ort(id))
		if t.has("b") and t.t == "g":
			werke += 1
		if Spiel.ort(id).k == "uw":
			uw += 1
	var m := int(s.m)
	var felder: int = (s.own as Array).size()
	var hoch := (s.lines as Array).any(func(l: Dictionary) -> bool: return int(l.v) >= 1)
	return [
		["leitung", not (s.lines as Array).is_empty(), true],
		["zeit", m > 0 or Spiel.tempo > 0, true],
		["punkt", not (s.sk as Dictionary).is_empty(), int(s.pt) > 0],
		["muehl", not Spiel.leitungen_von("muehl").is_empty(), m >= 1 and s.sites.has("muehl")],
		["strom", werke > 0, m >= 1],
		["feld", felder > 1, m >= 2],
		["uw", uw > 1 or hoch, felder > 1],
		["hoch", hoch, felder > 1 and uw > 1],
		["plan", int(s.get("tut", 0)) & PLAN_GESEHEN != 0, felder > 1],
	]


## Der naechste Schritt fuer die Liste links
func eintrag() -> Dictionary:
	var l := _schritte()
	for i in l.size():
		if not l[i][1] and l[i][2]:
			var k: String = l[i][0]
			return {schluessel = k, symbol = SYMBOLE.get(k, "flagge"), kopf = Texte.t("lehre." + k), text = "", stand = Texte.t("ecke.von", [i + 1, l.size()]), blatt = func(b: Auftragsblatt) -> void:
				Stil.leere(b)
				b.add_child(Stil.text(Texte.t("lehre." + k), "Titel"))
				b.add_child(Stil.text(Texte.t("lehre." + k + "_text"), "Leise", Color.TRANSPARENT, Auftragsblatt.BREIT))}
	return {}


func merke_plan() -> void:
	if int(Spiel.s.get("tut", 0)) & PLAN_GESEHEN == 0:
		Spiel.s.tut = int(Spiel.s.get("tut", 0)) | PLAN_GESEHEN


## Wohin der Zeiger zeigt: [Mitte, Abstand] oder leer, wenn die Stelle gerade nicht da ist.
func _wohin() -> Array:
	match schritt:
		"leitung":
			return _ort("alt" if not Spiel.s.sites.has("akw") else "akw")
		"muehl":
			return _ort("muehl")
		"uw":
			return _ort("alt")
		"hoch":
			for id: String in Spiel.s.sites:
				if Spiel.ort(id).k == "uw":
					return _ort(id)
		"feld":
			for id: String in Spiel.felder():
				if Spiel.am_rand(id) and Spiel.R.darf_feld(Spiel.s, id).get_slice("|", 0) in ["", "grund.kein_geld"]:
					var f: Dictionary = Spiel.felder()[id]
					return [bed.im_bild(f.x, f.z), 70.0]
			return []
	var r: Rect2 = stelle_von.call(schritt)
	return [r.get_center(), maxf(r.size.x, r.size.y) * 0.5] if r.has_area() else []


func _ort(id: String) -> Array:
	var w := Spiel.ort(id)
	return [] if w.is_empty() else [bed.ort_im_bild(w) - Vector2(0, 14), clampf(float(Spiel.art(w).r) * bed.kamera.massstab() * 0.8, 24.0, 160.0)]


func folge(dt: float, belegt: Array[Rect2], still: bool) -> void:
	_takt -= dt
	if _takt <= 0.0:
		_takt = 0.25
		var jetzt := ""
		for e: Array in _schritte():
			if not e[1] and e[2]:
				jetzt = e[0]
				break
		if jetzt != schritt:
			schritt = jetzt
			_auf = 0.0
			zeig = {leitung = ["akw", "alt"], muehl = ["alt", "muehl"]}.get(jetzt, [])
			Stil.leere(inhalt)
			if jetzt:
				inhalt.add_child(Stil.text(Texte.t("lehre." + jetzt), "Zahl"))
				inhalt.add_child(Stil.text(Texte.t("lehre." + jetzt + "_text"), "Leise", Color.TRANSPARENT, 236))
	var p := _wohin() if schritt and not still else []
	visible = not p.is_empty()
	if not visible:
		_auf = 0.0
		return
	_auf = lerpf(_auf, 1.0, Stil.weich(dt, 0.12)) if _auf < 0.997 else 1.0
	_puls += dt
	modulate.a = _auf
	## Liegt die Stelle ausserhalb, zeigt die Karte vom Rand aus dorthin.
	var bild := get_viewport_rect().size
	var m: Vector2 = (p[0] as Vector2).clamp(Vector2(20, 60), bild - Vector2(20, 60))
	## Den vorgemachten Weg nicht zudecken.
	if zeig.size() == 2 and not Spiel.ort(zeig[0]).is_empty() and not Spiel.ort(zeig[1]).is_empty():
		var a := bed.ort_im_bild(Spiel.ort(zeig[0]))
		var b := bed.ort_im_bild(Spiel.ort(zeig[1]))
		for i in 6:
			belegt.append(Rect2(a.lerp(b, i / 5.0), Vector2.ZERO).grow(26.0))
	stelle(m, float(p[1]) + (4.0 + 4.0 * sin(_puls * 3.0) if Stil.bewegt else 4.0), belegt)
