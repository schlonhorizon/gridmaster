extends Node3D
## Setzt Welt, Bedienung und Oberflaeche zusammen.

var land := Land.new()
var kamera := Spielkamera.new()
var licht := Licht.new()
var orte := Orte.new()
var leitungen := Leitungen.new()
var baeume := Baeume.new()
var wetter := Wetter.new()
var bauen := Bauen.new()
var fahnen := Fahnen.new()
var bed := Bedienung.new()
var ui := Oberflaeche.new()
var probe := Probe.new()
var _zuletzt := 1


func _ready() -> void:
	var p := Probe.parameter()
	Spiel.bereite_vor()
	Spiel.speichern_an = not p.has("stand") and not p.has("tu") or p.has("speichern")
	if p.has("stand"):
		Spiel.setze_stand(JSON.parse_string(FileAccess.get_file_as_string(p.stand)))
	elif p.has("tu") or not Spiel.lade():
		Spiel.setze_stand(Spiel.R.neues_spiel(77 if p.has("tu") else randi() % 1000000 + 1, Spiel.REGELWERK))
	add_child(licht)
	add_child(land)
	land.baue()
	for k: Node in [orte, leitungen, baeume, wetter, bauen, bed]:
		k.set("land", land)
	baeume.leitungen = leitungen
	for k: Node in [bauen, bed]:
		k.set("kamera", kamera)
		k.set("orte", orte)
	bed.leitungen = leitungen
	bed.bauen = bauen
	bed.fahnen = fahnen
	fahnen.orte = orte
	fahnen.kamera = kamera
	for k: Node in [orte, leitungen, baeume, wetter, fahnen]:
		add_child(k)
	_alles_neu()
	add_child(kamera)
	kamera.make_current()
	kamera.richte_ein()
	add_child(bauen)
	add_child(bed)
	ui.bed = bed
	ui.fahnen = fahnen
	ui.land = land
	add_child(ui)
	Spiel.spiel_neu.connect(_alles_neu)
	Spiel.tempo_neu.connect(func() -> void:
		if Spiel.tempo > 0:
			_zuletzt = Spiel.tempo)
	Spiel.stand_neu.connect(_gleiche_ab)
	probe.start = self
	add_child(probe)
	if Spiel.s.over:
		ui.zeige_pleite()
	probe.laufe(p)
	if (not p.has("tu") or p.has("willkommen")) and int(Spiel.s.m) == 0 and (Spiel.s.lines as Array).is_empty():
		ui.willkommen()


func _alles_neu() -> void:
	land.besitz_sofort()
	orte.gleiche_ab(true)
	leitungen.gleiche_ab()
	fahnen.gleiche_ab()
	if baeume.get_child_count() == 0:
		baeume.baue()
	else:
		baeume.pflanze()


func _gleiche_ab() -> void:
	orte.gleiche_ab()
	leitungen.gleiche_ab()
	fahnen.gleiche_ab()
	baeume.pflanze()
	bauen.erneuere()


func _process(dt: float) -> void:
	wetter.stelle(dt, kamera)
	licht.stelle(dt, kamera, wetter.sturm)
	## Der fertige Netzplan verdeckt die Welt ganz, dann muss sie niemand zeichnen.
	get_viewport().disable_3d = kamera.plan >= 1.0
	for f: String in Spiel.felder():
		var w := 0.0
		if Spiel.gehoert(f):
			w = 0.13
		elif Spiel.am_rand(f):
			w = 0.9 if bed.gewaehlt("feld", f) or bed.unter.get("id") is String and bed.unter.id == f else 0.5
		land.zeige_grenze(f, w * (1.0 - kamera.plan))


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	match (e as InputEventKey).keycode:
		KEY_N:
			kamera.plan_an = not kamera.plan_an
		KEY_B:
			ui.leiste.oeffne("" if ui.leiste.bereich == "bauen" else "bauen")
		KEY_ESCAPE:
			ui.zurueck()
		KEY_SPACE:
			if Spiel.halt == 0:
				Spiel.tempo = 0 if Spiel.tempo > 0 else _zuletzt
		KEY_1, KEY_2, KEY_3:
			if Spiel.halt == 0:
				Spiel.tempo = (e as InputEventKey).keycode - KEY_0
