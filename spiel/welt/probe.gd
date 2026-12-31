class_name Probe
extends Node
## Bedient das Spiel von selbst, um Bilder zu machen und Ablaeufe zu pruefen.
## Aufruf: godot --path spiel -- --stand=<json> --bild=<datei>
## oder    godot --path spiel -- --tu="kamera 0 0 80;warte 1;bild a.png;klick 800 450;ende"

var start: Node


static func parameter() -> Dictionary:
	var p := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var i := a.find("=")
			p[a.substr(2) if i < 0 else a.substr(2, i - 2)] = "" if i < 0 else a.substr(i + 1)
	return p


func laufe(p: Dictionary) -> void:
	if p.has("rahmenlos"):
		## Genau so gross wie verlangt, ohne Titelleiste. Echte Maus und Tastatur sollen nicht dazwischenfunken.
		get_window().unfocusable = true
		var g := (p.rahmenlos as String).split("x")
		get_window().mode = Window.MODE_WINDOWED
		get_window().borderless = true
		get_window().size = Vector2i(int(g[0]), int(g[1]))
		get_window().position = DisplayServer.screen_get_position()
		await _bilder(3)
	var folge: PackedStringArray = []
	if p.has("tu"):
		folge.append_array((p.tu as String).split(";", false))
	elif p.has("bild"):
		folge = ["warte 1.5", "bild " + str(p.bild), "ende"]
	for b in folge:
		start.bed.kamera.am_rand = false
		await _tu(b.strip_edges())


func _schritte(vor: String) -> void:
	var war := ""
	while true:
		var b: Begleiterfenster = start.ui.begleiter
		var jetzt := "%s_%d" % [b.eintrag.get("id", ""), b.seite + 1]
		if b.visible and jetzt != war and not b.eintrag.is_empty():
			await get_tree().create_timer(0.45).timeout
			if b.visible and jetzt == "%s_%d" % [b.eintrag.get("id", ""), b.seite + 1]:
				war = jetzt
				await _tu("bild %s_%s.jpg" % [vor, jetzt])
		await get_tree().process_frame


func _maus(p: Vector2, taste: int, unten: bool, doppelt: bool = false) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = taste as MouseButton
	e.pressed = unten
	e.double_click = doppelt
	Input.parse_input_event(e)


func _zeige(p: Vector2, von: Vector2 = Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = p - von
	Input.parse_input_event(e)


func _taste(name: String, unten: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = OS.find_keycode_from_string(name)
	e.physical_keycode = e.keycode
	e.pressed = unten
	## Buchstaben brauchen ein Zeichen, sonst schreibt kein Textfeld etwas.
	if name.length() == 1:
		e.unicode = name.to_lower().unicode_at(0)
	Input.parse_input_event(e)


func _bilder(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tu(befehl: String) -> void:
	var w := befehl.split(" ", false)
	var z := func(i: int) -> float: return float(w[i]) if w.size() > i else 0.0
	match w[0]:
		"warte":
			await get_tree().create_timer(z.call(1)).timeout
		"bild":
			await RenderingServer.frame_post_draw
			var b := get_viewport().get_texture().get_image()
			var f := " ".join(w.slice(1))
			var e := b.save_jpg(f, 0.88) if f.ends_with(".jpg") else b.save_png(f)
			print("Bild %s: %s" % [f, error_string(e)])
		"folge":
			## folge <Anzahl> <ms> <x> <y> <b> <h> <Datei>: Bilder in der Bewegung, untereinander in eine Datei
			await _folge(int(z.call(1)), z.call(2), Rect2i(int(z.call(3)), int(z.call(4)), int(z.call(5)), int(z.call(6))), " ".join(w.slice(7)))
		"kamera":
			start.kamera.fliege(Vector2(z.call(1), z.call(2)), z.call(3))
			start.kamera.springe()
			await _bilder(2)
		"auf":
			## Kamera auf einen Ort, auch wenn er auf dem Berg liegt: auf <id> <weite>
			var o: Dictionary = Spiel.s.sites[w[1]]
			start.kamera.fliege_zu(Vector3(o.x, start.orte.land.genau(o.x, o.z), o.z), z.call(2))
			start.kamera.springe()
			await _bilder(2)
		"stunde":
			Spiel.zeit = z.call(1)
			await _bilder(2)
		"monat":
			## Nur fuer Bilder: Jahreszeit umstellen, ohne zu rechnen.
			Spiel.s.m = int(z.call(1))
			await _bilder(2)
		"weiter":
			## So viele Monate wirklich weiterrechnen.
			for i in maxi(1, int(z.call(1))):
				Spiel.ereignisse.emit(Spiel.R.monat_weiter(Spiel.s))
				Spiel._geaendert()
				while Spiel.rechnet():
					await _bilder(1)
				await _bilder(2)
		"tempo":
			Spiel.tempo = int(z.call(1))
		"geste":
			## Trackpad: geste <x> <y> <Schieben> [Zoomfaktor]
			var g: InputEventGesture
			if w.size() > 4:
				var m := InputEventMagnifyGesture.new()
				m.factor = z.call(4)
				g = m
			else:
				var s := InputEventPanGesture.new()
				s.delta = Vector2(0.0, z.call(3))
				g = s
			g.position = Vector2(z.call(1), z.call(2))
			Input.parse_input_event(g)
			await _bilder(2)
			print("> Weite %.1f" % start.kamera.ziel_weite)
		"zeig":
			_zeige(Vector2(z.call(1), z.call(2)))
			await _bilder(2)
		"klick", "rechts":
			var p := Vector2(z.call(1), z.call(2))
			var t := MOUSE_BUTTON_LEFT if w[0] == "klick" else MOUSE_BUTTON_RIGHT
			_zeige(p)
			await _bilder(2)
			_maus(p, t, true)
			await _bilder(2)
			_maus(p, t, false)
			await _bilder(3)
		"doppelklick":
			var p := Vector2(z.call(1), z.call(2))
			_zeige(p)
			await _bilder(2)
			for i in 2:
				_maus(p, MOUSE_BUTTON_LEFT, true, i == 1)
				await _bilder(1)
				_maus(p, MOUSE_BUTTON_LEFT, false)
				await _bilder(1)
			await _bilder(3)
		"zieh", "ziehe":
			## zieh x y x y im Bild. ziehe a b mit Orten oder Leitungen (Nummer), Leitungen fasst es in der Mitte an.
			var a := Vector2(z.call(1), z.call(2)) if w[0] == "zieh" else _punkt(w[1])
			var b := Vector2(z.call(3), z.call(4)) if w[0] == "zieh" else _punkt(w[2])
			_zeige(a)
			await _bilder(2)
			_maus(a, MOUSE_BUTTON_LEFT, true)
			for i in 12:
				_zeige(a.lerp(b, (i + 1) / 12.0), a.lerp(b, i / 12.0))
				await _bilder(1)
			if w.size() < 6:
				_maus(b, MOUSE_BUTTON_LEFT, false)
			await _bilder(3)
		"dreh":
			## Mausrad halten und ziehen: dreh x y dx
			var a := Vector2(z.call(1), z.call(2))
			_zeige(a)
			_maus(a, MOUSE_BUTTON_MIDDLE, true)
			for i in 12:
				_zeige(a + Vector2(z.call(3) * (i + 1) / 12.0, 0), a + Vector2(z.call(3) * i / 12.0, 0))
				await _bilder(1)
			_maus(a + Vector2(z.call(3), 0), MOUSE_BUTTON_MIDDLE, false)
			await _bilder(3)
		"los":
			_maus(Vector2(z.call(1), z.call(2)), MOUSE_BUTTON_LEFT, false)
			await _bilder(3)
		"rad":
			for i in absi(int(z.call(3))):
				for unten: bool in [true, false]:
					_maus(Vector2(z.call(1), z.call(2)), MOUSE_BUTTON_WHEEL_UP if z.call(3) > 0 else MOUSE_BUTTON_WHEEL_DOWN, unten)
				await _bilder(2)
		"taste":
			_taste(w[1], true)
			await _bilder(2)
			_taste(w[1], false)
			await _bilder(2)
		"halte":
			_taste(w[1], true)
			await get_tree().create_timer(z.call(2)).timeout
			_taste(w[1], false)
		"sag":
			var a := Expression.new()
			a.parse(" ".join(w.slice(1)), ["start", "Spiel"])
			print("%s = %s" % [" ".join(w.slice(1)), a.execute([start, Spiel], self)])
		"bis":
			## Warten, bis der Begleiter bei diesem Eintrag ist, hoechstens 40 Sekunden: bis licht
			var t0 := Time.get_ticks_msec()
			while str(start.ui.begleiter.eintrag.get("id", "-")) != w[1] and Time.get_ticks_msec() - t0 < int(z.call(2) if w.size() > 2 else 40.0) * 1000:
				await _bilder(2)
			print("bis %s: %s nach %.1f s, Monat %d" % [w[1], str(start.ui.begleiter.eintrag.get("id", "-")), (Time.get_ticks_msec() - t0) / 1000.0, int(Spiel.s.m)])
			await get_tree().create_timer(0.9).timeout
		"schritte":
			## schritte <Vorsatz>: ab jetzt ein Bild von jeder Seite des Begleiters
			_schritte(" ".join(w.slice(1)))
		"sichere":
			var d := FileAccess.open(" ".join(w.slice(1)), FileAccess.WRITE)
			d.store_string(JSON.stringify(Spiel.s))
			d.close()
		"druecke":
			## Klick mit der Maus auf ein Bedienelement oder Rechteck: druecke start.ui.begleiter._weiter
			var x := Expression.new()
			x.parse(" ".join(w.slice(1)), ["start", "Spiel"])
			var wo: Variant = x.execute([start, Spiel], self)
			var m: Vector2 = get_viewport().get_final_transform() * ((wo as Control).get_global_rect() if wo is Control else wo as Rect2).get_center()
			await _tu("klick %f %f" % [m.x, m.y])
		"triff":
			## Klick auf einen Ort oder eine Leitung in der Welt: triff b12, triff 66
			var m := _punkt(w[1])
			await _tu("klick %f %f" % [m.x, m.y])
		"knopf":
			## Klick auf den ersten sichtbaren Knopf, dessen Aufschrift so anfaengt: knopf Fläche erweitern
			var wie := " ".join(w.slice(1))
			var alle := get_tree().root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.begins_with(wie))
			if alle.is_empty():
				print("knopf %s: nicht da" % wie)
			else:
				var b: Button = alle[0]
				print("knopf %s%s" % [b.text.replace("\n", " / "), " (gesperrt: %s)" % b.tooltip_text if b.disabled else ""])
				var m: Vector2 = get_viewport().get_final_transform() * b.get_global_rect().get_center()
				await _tu("klick %f %f" % [m.x, m.y])
		"dauer":
			## Wie lange braucht ein Aufruf?
			var x := Expression.new()
			x.parse(" ".join(w.slice(1)), ["start", "Spiel"])
			var t0 := Time.get_ticks_usec()
			x.execute([start, Spiel], self)
			print("%s: %.1f ms" % [" ".join(w.slice(1)), (Time.get_ticks_usec() - t0) / 1000.0])
			await _bilder(2)
		"horcher":
			## Wie lange braucht jeder Empfaenger der grossen Signale?
			for n: String in ["stand_neu", "rechnung_neu", "tag_neu"]:
				if not Spiel.has_signal(n):
					continue
				for c: Dictionary in Spiel.get_signal_connection_list(n):
					var ruf: Callable = c.callable
					if ruf.get_argument_count() > 0:
						continue
					var t0 := Time.get_ticks_usec()
					ruf.call()
					var ms := (Time.get_ticks_usec() - t0) / 1000.0
					if ms > 1.0:
						var o := ruf.get_object()
						print("%s %s.%s: %.1f ms" % [n, (o.get_script() as Script).get_global_name() if o and o.get_script() else o, ruf.get_method(), ms])
			await _bilder(2)
		"fuelle":
			## Jeden Platz mit so vielen Eintraegen fuellen, um Ueberlauf zu finden.
			_fuelle(int(z.call(1)))
			await _bilder(2)
		"tempo_messen":
			await _miss(z.call(1) if w.size() > 1 else 4.0)
		"ende":
			get_tree().quit()
		_:
			push_error("Unbekannter Befehl: " + befehl)


func _punkt(was: String) -> Vector2:
	if not was.is_valid_int():
		return get_viewport().get_final_transform() * start.bed.ort_im_bild(Spiel.ort(was))
	var p: PackedVector2Array = start.bed.linie_im_bild(Spiel.leitung(int(was)))
	return get_viewport().get_final_transform() * p[p.size() >> 1]


func _fuelle(n: int) -> void:
	var s := Spiel.s
	s.ask = []
	s.proj = []
	start.ui.meldungen.leere()
	for i in n:
		var w: Dictionary = Spiel.ort((s.sites as Dictionary).keys()[i % (s.sites as Dictionary).size()])
		s.ask.append({id = "t%d" % i, k = ["fabrik", "ps", "dorf", "kuehl", "pw"][i % 5], mw = 3.2 + i, n = "Anfrage %d" % (i + 1), until = int(s.m) + 1 + i % 3,
			spots = [{f = s.own[0], x = w.x + 6.0, z = w.z + 6.0, d = 9.0, q = 1.1, pr = 180, b = 400}]})
		s.proj.append({t = "site", id = w.id, left = 1 + i % 4, of = 4, m = 0, c = 0.0})
		start.ui.meldungen.melde("Meldung %d" % (i + 1), Werte.GUT, Callable(), w.n)
	Spiel.stand_neu.emit()


func _miss(sekunden: float) -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var zeiten: Array[float] = []
	var ende := Time.get_ticks_usec() + int(sekunden * 1e6)
	var alt := Time.get_ticks_usec()
	while Time.get_ticks_usec() < ende:
		await get_tree().process_frame
		var jetzt := Time.get_ticks_usec()
		zeiten.append((jetzt - alt) / 1000.0)
		alt = jetzt
	zeiten.sort()
	var summe := 0.0
	for v in zeiten:
		summe += v
	var rid := get_viewport().get_viewport_rid()
	print("  Skript %.2f ms, Bildaufbau Rechner %.2f ms, Grafikkarte %.2f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(rid)])
	print("Bilder je Sekunde %.0f, mittel %.2f ms, 99 %% %.2f ms, laengstes %.2f ms, Zeichenaufrufe %d, Dreiecke %d, Speicher %.0f MB" % [
		1000.0 * zeiten.size() / summe, summe / zeiten.size(), zeiten[int(zeiten.size() * 0.99)], zeiten[-1],
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _folge(n: int, ms: float, r: Rect2i, datei: String) -> void:
	var teile: Array[Image] = []
	var t0 := Time.get_ticks_usec()
	for i in n:
		while Time.get_ticks_usec() - t0 < i * ms * 1000.0:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		teile.append(get_viewport().get_texture().get_image().get_region(r))
	var ganz := Image.create(r.size.x, (r.size.y + 4) * n, false, teile[0].get_format())
	for i in n:
		ganz.blit_rect(teile[i], Rect2i(Vector2i.ZERO, r.size), Vector2i(0, i * (r.size.y + 4)))
	print("Bild %s: %s" % [datei, error_string(ganz.save_jpg(datei, 0.9) if datei.ends_with(".jpg") else ganz.save_png(datei))])
