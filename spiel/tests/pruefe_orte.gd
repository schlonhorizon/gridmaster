extends SceneTree
## Prueft, ob jedes Bauwerk richtig in der Landschaft steht, auf jeder spielbaren Karte:
## alle Orte der Karte und jede baubare Art an fuenf erlaubten Stellen (Hang, Fluss, Kueste, Gebietsrand, beliebig).
## Aufruf: godot --headless --path spiel -s res://tests/pruefe_orte.gd [-- --karte=nordland12] [--saat=9] [--stand=<Ordner>]
## Die Welt wird erst zur Laufzeit geladen, weil es die Autoloads beim Uebersetzen dieses Skripts noch nicht gibt.

const KARTEN := ["buchtal2", "nordland12"]
## So weit darf der Boden ueber der Bodenplatte stehen, bevor man ihn sieht
const LUFT := 0.06
## So viel darf unter einem Bauwerk hoechstens an Hoehe fehlen oder zu viel sein, in Einheiten auf seinem Radius
const GEFAELLE := 4.0
## Orte, zu denen bewusst keine Strasse fuehrt, mit Grund
const OHNE_STRASSE := {}

var fehler: Array[String] = []
var gut := 0
var spiel: Node
var land: Node3D
var orte: Node3D
var verkehr: Node3D
var _groessen: GDScript
var _parkbild: GDScript
var _spiegel := 0.0
var _z := RandomNumberGenerator.new()


func _initialize() -> void:
	_laufe.call_deferred()


func _laufe() -> void:
	await process_frame
	var nur := ""
	var ziel := ""
	var saat := 9
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--karte="):
			nur = a.get_slice("=", 1)
		elif a.begins_with("--stand="):
			ziel = a.get_slice("=", 1)
		elif a.begins_with("--saat="):
			saat = int(a.get_slice("=", 1))
	spiel = root.get_node("Spiel")
	spiel.speichern_an = false
	_groessen = load("res://welt/groessen.gd")
	_parkbild = load("res://welt/parkbild.gd")
	for karte: String in KARTEN:
		if nur.is_empty() or nur == karte:
			_z.seed = saat
			_baue_welt(karte)
			_pruefe_karte(karte)
			_pruefe_arten(karte, ziel)
			for k: Node in [verkehr, orte, land]:
				k.free()
	print("ORTE: %d OK, %d Fehler" % [gut, fehler.size()])
	for f in fehler:
		print("  FEHLER ", f)
	quit(1 if fehler.size() > 0 else 0)


func _meine(ok: bool, was: String) -> void:
	if ok:
		gut += 1
	else:
		fehler.append(was)


# ---------- Welt ----------
func _baue_welt(karte: String) -> void:
	spiel.karte_id = karte
	spiel.bereite_vor()
	var s: Dictionary = Regeln.neues_spiel(5, 2, "normal")
	s.cash = 9e6
	s.m = 60
	for e: Dictionary in RegelnEntwicklung.BAUM:
		s.sk[e.id] = 1
	for f: String in Regeln.karte().felder:
		if not f in s.own:
			s.own.append(f)
	for o: Dictionary in Regeln.karte().orte:
		if not s.sites.has(o.id):
			s.sites[o.id] = {id = o.id, f = o.f, k = o.k, n = o.n, x = o.x, z = o.z, st = "ok", mw = o.get("mw", 0.0), m = 0, lv = 1, base = o.get("mw", 0.0)}
	spiel.setze_stand(s)
	land = load("res://welt/land.gd").new()
	orte = load("res://welt/orte.gd").new()
	verkehr = load("res://welt/verkehr.gd").new()
	_spiegel = land.SPIEGEL
	root.add_child(land)
	land.baue()
	orte.land = land
	verkehr.land = land
	verkehr.orte = orte
	root.add_child(orte)
	root.add_child(verkehr)
	_gleiche_ab()


func _gleiche_ab() -> void:
	orte.gleiche_ab(true)
	verkehr.gleiche_ab(true)


# ---------- Orte der Karte ----------
func _pruefe_karte(karte: String) -> void:
	var liste: Array = Regeln.karte().orte
	for o: Dictionary in liste:
		var wer := "%s %s" % [karte, o.n]
		var r := float(Regeln.arten()[o.k].r)
		_meine(Regeln.feld_bei(o.x, o.z) == o.f, "%s: liegt nicht im Gebiet %s" % [wer, o.f])
		for q: Dictionary in liste:
			if q.id > o.id:
				var d := Vector2(o.x - q.x, o.z - q.z).length()
				_meine(d > r + float(Regeln.arten()[q.k].r) + 1.0, "%s: zu nah an %s (%.1f)" % [wer, q.n, d])
		if o.k != "hafen":
			var von := INF
			var bis := -INF
			for i in 13:
				var p := Vector2(o.x, o.z) + (Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 12.0) * r)
				var h := Regeln.hoehe(p.x, p.y)
				von = minf(von, h)
				bis = maxf(bis, h)
			_meine(von > _spiegel, "%s: steht im Wasser (%.1f)" % [wer, von])
			## Bergdoerfer liegen am Hang, ihr Platz ist geneigt und bekommt eine Mauer.
			_meine(bis - von < (GEFAELLE + r * 0.35) * (1.6 if Regeln.karte().felder[o.f].t == "G" else 1.0), "%s: zu steil (%.1f)" % [wer, bis - von])
		_pruefe_stand(wer, o.id)
		_pruefe_fluss(wer, Vector2(o.x, o.z))
		if spiel.arten[o.k].t == "c" or o.id == "akw":
			_pruefe_strasse(wer, o)


## Eine Strasse muss bis unter die Bodenplatte reichen, in Siedlungen bis auf den Platz.
func _pruefe_strasse(wer: String, o: Dictionary) -> void:
	var nah := INF
	for w: Dictionary in verkehr._wege.values():
		if o.id in [w.von, w.nach]:
			var k: Curve3D = w.kurve
			var e := k.get_point_position(0 if w.von == o.id else k.point_count - 1)
			nah = minf(nah, Vector2(e.x - o.x, e.z - o.z).length())
	if OHNE_STRASSE.has("%s/%s" % [Regeln.karte().id, o.id]):
		return
	_meine(nah < INF, "%s: keine Strasse" % wer)
	if nah < INF:
		var weit: float = float(orte.platz_radius(o.id)) + 0.1 if orte.STADT.has(o.k) else float(orte.tor_weite(o.id, -1.0 if _groessen.am_wasser(o.k) else 1.0)) - 0.1
		_meine(nah <= weit, "%s: Strasse endet %.1f vor dem Tor" % [wer, nah - weit])


# ---------- Wie etwas steht ----------
func _pruefe_stand(wer: String, id: String) -> void:
	var o: Dictionary = spiel.s.sites[id]
	var art: String = o.k
	if o.has("zellen"):
		_pruefe_park(wer, o)
	if orte.STADT.has(art) or art == "tagebau":
		return
	var k: Node3D = orte._da[id].k
	var m: Node3D = orte._da[id].modell
	var tief := 0.0
	for c in m.get_children():
		if c.has_meta("tief"):
			tief = maxf(tief, c.get_meta("tief"))
	if _groessen.ist_staumauer(art):
		_meine(is_equal_approx(k.position.y, _spiegel) and Regeln.fluss_abstand(o.x, o.z) < 3.0, "%s: Staumauer nicht im Fluss" % wer)
		return
	if _groessen.auf_see(art):
		_meine(float(Regeln.gelaende(o.x, o.z).M) > 0.4, "%s: steht im Fluss statt im Meer" % wer)
	for c in m.get_children():
		if not (c is MeshInstance3D and c.name.begins_with("Koerper")):
			continue
		var a: AABB = (c as MeshInstance3D).transform * orte._platte((c as MeshInstance3D).mesh)
		var hoch := -INF
		var frei := -INF
		var nass := 0
		for i in 7:
			for j in 7:
				var p := k.position + m.transform * Vector3(lerpf(a.position.x, a.end.x, i / 6.0), 0.0, lerpf(a.position.z, a.end.z, j / 6.0))
				var h: float = land.genau(p.x, p.z)
				hoch = maxf(hoch, h - k.position.y - maxf(a.end.y, 0.15))
				frei = maxf(frei, k.position.y - h)
				nass += 1 if h < _spiegel else 0
		if _groessen.auf_see(art):
			_meine(nass == 49 and is_equal_approx(k.position.y, _spiegel), "%s: %d von 49 Punkten nicht im Meer" % [wer, 49 - nass])
			continue
		_meine(hoch < LUFT, "%s: Boden ragt %.2f durch die Platte, daneben %s" % [wer, hoch, _nachbar(o)])
		_meine(frei < maxf(tief, 0.14), "%s: schwebt %.2f, Sockel nur %.2f" % [wer, frei, tief])
		if _groessen.KAI.has(art):
			_pruefe_kai(wer, o, m)
		else:
			_meine(nass == 0, "%s: %d von 49 Punkten im Wasser" % [wer, nass])


## Kein Bauwerk schuettet den Fluss zu: Wo ohne Bauten Wasser war, ist quer zum Fluss immer noch welches.
func _pruefe_fluss(wer: String, m: Vector2) -> void:
	var fl: Array = Regeln.karte().fluss
	for i in fl.size() - 1:
		var a := Vector2(fl[i][0], fl[i][1])
		var b := Vector2(fl[i + 1][0], fl[i + 1][1])
		var quer := (b - a).normalized().orthogonal()
		for n in int(a.distance_to(b)):
			var p := a.move_toward(b, n)
			if p.distance_to(m) > 16.0:
				continue
			var vorher := INF
			var jetzt := INF
			for q in range(-4, 5):
				var w := p + quer * q
				vorher = minf(vorher, land._hoch(land._roh, w.x, w.y))
				jetzt = minf(jetzt, land.hoehe(w.x, w.y))
			if vorher < _spiegel - 0.3 and jetzt > _spiegel - 0.1:
				_meine(false, "%s: Fluss zugeschuettet bei %.0f/%.0f (%.2f, jetzt %.2f)" % [wer, p.x, p.y, vorher, jetzt])
				return
	gut += 1


## Wer am naechsten steht, fuer die Fehlermeldung
func _nachbar(o: Dictionary) -> String:
	var aus := ""
	var nah := INF
	for q: Dictionary in spiel.s.sites.values():
		var d := Vector2(o.x - q.x, o.z - q.z).length()
		if q.id != o.id and d < nah:
			nah = d
			aus = "%s in %.1f" % [q.k, d]
	return aus


## Vor der Kaikante Wasser, tief genug fuer ein Schiff, dahinter Land, und ein Weg aufs Meer
func _pruefe_kai(wer: String, o: Dictionary, m: Node3D) -> void:
	var kai: Dictionary = _groessen.KAI[o.k]
	var n := Vector2(0, 1).rotated(-m.rotation.y)
	var q := Vector2(n.y, -n.x)
	var mitte := Vector2(o.x, o.z)
	var trocken := 0
	var see := 0
	var weit := 0
	for i in 7:
		var u := q * lerpf(-1.0, 1.0, i / 6.0) * float(kai.halb)
		for t: float in [0.3, 1.5, 3.5, 6.0]:
			var p := mitte + u + n * (float(kai.kante) + t)
			see += 1 if land.genau(p.x, p.y) < _spiegel - (0.3 if t > 1.0 else 0.0) else 0
		for t: float in [10.0, 14.0]:
			var p := mitte + u + n * (float(kai.kante) + t)
			weit += 1 if Regeln.hoehe(p.x, p.y) < -1.4 and Regeln.fluss_abstand(p.x, p.y) > 5.0 else 0
		var h := mitte + u - n * (float(kai.kante) + 1.5)
		trocken += 1 if Regeln.hoehe(h.x, h.y) > _spiegel else 0
	_meine(see == 28, "%s: am Kai nur %d von 28 Punkten im Wasser" % [wer, see])
	_meine(weit >= 11, "%s: vor dem Kai kein offenes Meer (%d von 14)" % [wer, weit])
	_meine(trocken >= 5, "%s: hinter dem Kai kein Land (%d von 7)" % [wer, trocken])


func _pruefe_park(wer: String, o: Dictionary) -> void:
	var da: Dictionary = orte.parks._da[o.id]
	for z: Dictionary in o.zellen:
		if not da.has(z.id):
			fehler.append("%s: Zelle ohne Modell" % wer)
			continue
		var p: Vector3 = da[z.id].k.position
		var h: float = land.genau(p.x, p.z)
		if o.k == "seepark":
			_meine(h < _spiegel - 0.3 and is_equal_approx(p.y, _spiegel), "%s: Anlage nicht im Meer (%.1f)" % [wer, h])
		else:
			_meine(absf(p.y - h) < 0.35, "%s: Anlage %.2f ueber dem Boden" % [wer, p.y - h])
			_meine(h > _spiegel, "%s: Anlage im Wasser" % wer)


# ---------- Alles, was man bauen kann ----------
func _pruefe_arten(karte: String, ziel: String) -> void:
	var stellen := _stellen()
	var alle: Dictionary = {}
	for k: String in Regeln.bauarten(spiel.s):
		var vorher: Array = spiel.s.sites.keys()
		var neu: Array[String] = []
		if spiel.arten[k].get("flaeche", 0):
			neu = _lege_parks(k, stellen)
		elif _groessen.ist_staumauer(k):
			for w: Dictionary in Regeln.wasserstellen(spiel.s):
				if w.frei and str(w.groesse) == k and neu.size() < 5:
					_baue(k, w.x, w.z, neu)
		else:
			if spiel.arten[k].get("kueste", 0):
				## Dieselben Stellen, an die die Vorschau einrastet
				var ab := Time.get_ticks_msec()
				var am_meer: Array = load("res://welt/kueste.gd").stellen(land)
				print("  %s: %d Stellen fuer %s, gesucht in %d ms" % [karte, am_meer.size(), k, Time.get_ticks_msec() - ab])
				for i in 5:
					_baue_dort(k, am_meer.slice(i * am_meer.size() / 5).map(func(p: Vector2) -> Dictionary: return {x = p.x, z = p.y}), neu)
			else:
				for art: String in ["hang", "fluss", "kueste", "rand", "beliebig"]:
					_baue_dort(k, stellen[art], neu)
		var soll := 5
		if _groessen.ist_staumauer(k):
			soll = (Regeln.wasserstellen(spiel.s) as Array).filter(func(w: Dictionary) -> bool: return str(w.groesse) == k).size()
		if neu.is_empty() and soll > 0:
			print("  %s: %s geht nirgends" % [karte, k])
		_gleiche_ab()
		for i in neu.size():
			var o: Dictionary = spiel.s.sites[neu[i]]
			_pruefe_stand("%s %s bei %.0f/%.0f" % [karte, k, o.x, o.z], neu[i])
			if not _groessen.ist_staumauer(k):
				_pruefe_fluss("%s %s bei %.0f/%.0f" % [karte, k, o.x, o.z], Vector2(o.x, o.z))
		alle[k] = neu.map(func(id: String) -> Dictionary: return spiel.s.sites[id])
		for id: String in spiel.s.sites.keys():
			if not id in vorher:
				spiel.s.sites.erase(id)
		spiel.s.proj.clear()
	if ziel:
		var d := FileAccess.open("%s/arten_%s.json" % [ziel, karte], FileAccess.WRITE)
		d.store_string(JSON.stringify(alle))
		d.close()
	print("%s: %d Arten, %d Stellen" % [karte, alle.size(), alle.values().reduce(func(n: int, l: Array) -> int: return n + l.size(), 0)])


## Zufaellige Stellen im Bauraster, nach dem Schwierigsten zuerst
func _stellen() -> Dictionary:
	var alle: Array = []
	for f: Dictionary in Regeln.karte().felder.values():
		for i in 90:
			var w := Vector2.from_angle(_z.randf() * TAU) * float(Regeln.karte().R) * sqrt(_z.randf())
			var e := Regeln.einrasten(f.x + w.x, f.z + w.y)
			var von := INF
			var bis := -INF
			var rand := false
			for q in 6:
				var p := Vector2(e[0], e[1]) + Vector2.from_angle(TAU * q / 6.0) * 6.0
				var h := Regeln.hoehe(p.x, p.y)
				von = minf(von, h)
				bis = maxf(bis, h)
				rand = rand or Regeln.feld_bei(p.x, p.y) != Regeln.feld_bei(e[0], e[1])
			alle.append({x = e[0], z = e[1], steil = bis - von if von > 0.0 else 0.0, fluss = Regeln.fluss_abstand(e[0], e[1]), nass = von < -1.4 and bis > 0.0, rand = rand})
	var aus := {}
	aus.hang = alle.duplicate()
	(aus.hang as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.steil > b.steil)
	aus.fluss = alle.duplicate()
	(aus.fluss as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fluss < b.fluss)
	aus.kueste = alle.filter(func(p: Dictionary) -> bool: return p.nass and p.fluss > 14.0)
	aus.rand = alle.filter(func(p: Dictionary) -> bool: return p.rand)
	aus.beliebig = alle
	return aus


func _baue_dort(k: String, liste: Array, neu: Array[String]) -> void:
	for p: Dictionary in liste:
		var x := float(p.x)
		var z := float(p.z)
		if _groessen.darf_bauen(spiel.s, k, x, z).is_empty() and _baue(k, x, z, neu):
			return


func _baue(k: String, x: float, z: float, neu: Array[String]) -> bool:
	var o: Dictionary = Regeln.baue(spiel.s, k, x, z)
	if o.is_empty():
		return false
	o.st = "ok"
	neu.append(o.id)
	return true


## Je Fleck Braunkohle eine Stelle
func _wo_kohle_liegt() -> Array:
	var aus: Array = []
	for f: Dictionary in Regeln.karte().felder.values():
		for i in range(-5, 6):
			for j in range(-5, 6):
				var p := Vector2(f.x + i * 8.0, f.z + j * 8.0)
				if float(Regeln.vorkommen(p.x, p.y).get("braunkohle", 0.0)) > 0.35:
					aus.append({x = p.x, z = p.y})
	return aus


func _lege_parks(k: String, stellen: Dictionary) -> Array[String]:
	var neu: Array[String] = []
	## Braunkohle liegt nur an wenigen Stellen, dort suchen statt irgendwo.
	if k == "tagebau":
		stellen = {kohle = _wo_kohle_liegt()}
	for art: String in stellen:
		var versuche := 0
		for p: Dictionary in stellen[art]:
			versuche += 1
			if versuche > 60:
				break
			var frei: Array = Regeln.parkzellen(spiel.s, k, p.x, p.z, 11.0).filter(func(c: Dictionary) -> bool: return c.frei and (k != "seepark" or _groessen.im_meer(c.x, c.z)))
			if frei.size() < 5:
				continue
			frei.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x - p.x, a.z - p.z).length() < Vector2(b.x - p.x, b.z - p.z).length())
			var ids: Array = frei.slice(0, 5).map(func(c: Dictionary) -> String: return c.id)
			if not str(Regeln.park_vorschau(spiel.s, k, ids).get("grund", "")).is_empty():
				continue
			var o: Dictionary = Regeln.lege_park_an(spiel.s, k, ids)
			if o.is_empty():
				continue
			o.st = "ok"
			for z: Dictionary in o.zellen:
				z.st = "ok"
				z.mw = float(z.get("mw", 0.0)) if float(z.get("mw", 0.0)) > 0.0 else 2.0
			neu.append(o.id)
			break
	return neu
