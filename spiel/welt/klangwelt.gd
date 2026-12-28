class_name Klangwelt
extends Node
## Was in der Welt klingt: die Werke an ihrem Ort, dazu Wetter, Tageszeit und Wasser.
## Von nah hoert man das einzelne Werk, von weit nur noch Wind und Umgebung.

const WERKE := 6
## Klang je Modell. Was fehlt, ist still, etwa Solar.
const KLANG := {
	alt = "gas", gas = "gas", oel = "gas", kohle = "kohle", braun = "kohle", atom = "kernkraft", bio = "bio", geo = "bio",
	wind = "wind", windpark = "wind", seepark = "wind", off = "wind", wasser = "wasser", psw = "wasser", bat = "trafo",
	uw = "trafo", uw3 = "trafo", sp = "trafo", netz = "trafo", netz_m = "trafo", netz_g = "trafo", grenz = "trafo",
	saege = "saegewerk", fabrik = "fabrik", stahl = "fabrik", kuehl = "rechenzentrum", rz = "rechenzentrum", chemie = "chemie", hafen = "hafen", kohlehafen = "hafen",
	tagebau = "tagebau", bergwerk = "tagebau", gasfeld = "gas", bohrinsel = "gas",
	dorf = "dorf", kstadt = "stadt", stadt = "stadt", gstadt = "stadt",
}
const LAUT := {trafo = 0.5, dorf = 0.7, stadt = 0.8, wind = 0.8, rechenzentrum = 0.7}
const LUFT: Array[String] = ["wiese", "nacht", "wind_leicht", "sturm", "regen"]
const NASS: Array[String] = ["meer", "fluss"]
## Fruehling, Sommer, Herbst, Winter: Voegel am Tag, Grillen in der Nacht
const VOEGEL := [1.0, 0.85, 0.4, 0.08]
const GRILLEN := [0.6, 1.0, 0.35, 0.0]
## So traege folgt der Ton, je Tempo. Im Zeitraffer dauert ein Tag fuenf Sekunden, da zaehlt das Mittel.
const TRAEGE_LUFT := [1.5, 1.5, 6.0, 14.0]
const TRAEGE_WERK := [0.7, 0.7, 2.0, 5.0]
const PAUSE := 0.22

var land: Land
var kamera: Spielkamera
var wetter: Wetter
## Im Hauptmenue gibt es nur die Umgebung.
var nur_luft := false
## {spieler, id, laut, soll}
var plaetze: Array[Dictionary] = []
## Lautstaerke je Umgebungsklang, 0 bis 1
var luft: Dictionary = {}
var _lauf: Dictionary = {}
var _wunsch: Dictionary = {}
var _nass: Dictionary = {}
var _spieler: Dictionary = {}
var _schau := 0.0
var _arbeit := 0.0
var _donner := 2.0
var _horn := 40.0
var _glocke := 0.0
var _zeit := 0.0


func _ready() -> void:
	for i in WERKE:
		plaetze.append({spieler = _im_raum(), id = "", klang = "", laut = 0.0, soll = 0.0})
	for k in LUFT:
		var p := AudioStreamPlayer.new()
		p.bus = &"Umgebung"
		add_child(p)
		_spieler[k] = p
		luft[k] = 0.0
	for k in NASS:
		_spieler[k] = _im_raum()
		luft[k] = 0.0
		_nass[k] = 0.0


## Der Raum gibt nur die Richtung. Wie laut es ist, haengt daran, wie nah man herangeht.
func _im_raum() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = &"Umgebung"
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	add_child(p)
	return p


## Die Welt meldet sich an, wenn sie steht.
func betrete(l: Land, k: Spielkamera, w: Wetter, nur_luft_: bool = false) -> void:
	land = l
	kamera = k
	wetter = w
	nur_luft = nur_luft_
	_lauf.clear()
	_zeit = Spiel.zeit


func _da() -> bool:
	return is_instance_valid(land) and is_instance_valid(kamera) and is_instance_valid(wetter) and kamera.is_inside_tree() and not Spiel.s.is_empty()


func _process(dt: float) -> void:
	## Nach dem Laden kommt ein sehr langes Bild. Das soll nichts ueberspringen.
	dt = minf(dt, 0.1)
	var da := _da()
	_schau -= dt
	if da and _schau <= 0.0:
		_schau = 0.25
		_schau_werke(0.25)
		_schau_wasser()
	_stelle_werke(dt, da)
	_stelle_luft(dt, da)
	if da and not nur_luft:
		_einzelnes(dt)


# ---------- Werke ----------
static func klang(o: Dictionary) -> String:
	if o.st in ["bau", "umbau"]:
		return "baustelle"
	return KLANG.get(str(Spiel.arten[o.k].get("modell", o.k)), "")


## Wie stark ein Bauwerk gerade arbeitet, 0 = still. Fremdes, Kaputtes und Stehendes schweigt.
static func arbeitet(o: Dictionary, nacht: float) -> float:
	if not Spiel.meins(o):
		return 0.0
	if o.st in ["bau", "umbau"]:
		var trupps: int = Spiel.R.bautrupps(Spiel.s)
		for i in mini(trupps, (Spiel.s.proj as Array).size()):
			if str(Spiel.s.proj[i].id) == str(o.id):
				return 1.0
		return 0.0
	if o.st != "ok":
		return 0.0
	match str(Spiel.arten[o.k].t):
		"g":
			var u := absf(Spiel.leistung(o.id)) / maxf(0.01, Spiel.hoechstleistung(o))
			return 0.0 if u < 0.02 else 0.55 + 0.45 * minf(u, 1.0)
		"c":
			var v := Spiel.versorgung(o.id)
			return 0.0 if v < 0.25 else v * (lerpf(1.0, 0.35, nacht) if Spiel.arten[o.k].g == "Wohnen" else 1.0)
		"r":
			return 0.8
	return 0.0 if Spiel.leitungen_von(o.id).is_empty() else 1.0


func _naehe() -> float:
	return (1.0 - smoothstep(26.0, 110.0, kamera.weite)) * (1.0 - kamera.plan)


## Wer am lautesten waere, bekommt einen der sechs Plaetze. Wer schon klingt, behaelt ihn etwas laenger.
func _schau_werke(dt: float) -> void:
	_wunsch.clear()
	var nah := 0.0 if nur_luft else _naehe()
	if nah <= 0.01:
		_lauf.clear()
		return
	var a := 1.0 - exp(-dt / float(TRAEGE_WERK[Spiel.tempo]))
	var dunkel := nacht()
	var liste: Array = []
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		var weg := 1.0 - smoothstep(0.08, 0.7, Vector2(float(o.x) - kamera.ort.x, float(o.z) - kamera.ort.y).length() / kamera.weite)
		if weg <= 0.01:
			_lauf.erase(id)
			continue
		var k := klang(o)
		if k.is_empty() or not Ton.hat(k):
			continue
		var soll := arbeitet(o, dunkel)
		_lauf[id] = lerpf(_lauf.get(id, soll), soll, a)
		var laut: float = _lauf[id] * nah * weg * float(LAUT.get(k, 1.0))
		if laut > 0.02:
			liste.append({id = id, klang = k, laut = laut, zahl = laut * (1.3 if plaetze.any(func(p: Dictionary) -> bool: return p.id == id) else 1.0), wo = Vector3(o.x, 0.0, o.z)})
	liste.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.zahl > y.zahl)
	for e: Dictionary in liste.slice(0, WERKE):
		_wunsch[e.id] = e


func _stelle_werke(dt: float, da: bool) -> void:
	## In der Pause ruht die Arbeit, man hoert sie nur noch leise.
	_arbeit = lerpf(_arbeit, 1.0 if da and Spiel.laeuft() else PAUSE, 1.0 - exp(-dt / 0.5))
	var belegt := {}
	for p in plaetze:
		var e: Dictionary = _wunsch.get(p.id, {}) if da else {}
		## Ist aus der Baustelle ein Werk geworden, blendet erst das eine aus, dann das andere ein.
		if not e.is_empty() and e.klang != p.klang:
			e = {}
		p.soll = float(e.get("laut", 0.0))
		if p.id:
			belegt[p.id] = true
	for p in plaetze:
		var s: AudioStreamPlayer3D = p.spieler
		if p.id.is_empty() and da:
			for id: String in _wunsch:
				if not belegt.has(id):
					belegt[id] = true
					p.id = id
					p.klang = _wunsch[id].klang
					p.soll = _wunsch[id].laut
					s.stream = Ton.klang(p.klang)
					s.position = _wunsch[id].wo
					s.volume_linear = 0.0
					s.play(randf() * s.stream.get_length())
					break
		if p.id.is_empty():
			continue
		p.laut = lerpf(p.laut, p.soll, 1.0 - exp(-dt / 0.45))
		if p.soll <= 0.0 and p.laut < 0.004:
			s.stop()
			p.id = ""
			p.laut = 0.0
			continue
		s.volume_linear = p.laut * _arbeit


# ---------- Umgebung ----------
static func nacht() -> float:
	return smoothstep(0.32, 0.0, Licht.sonnenhoehe(Spiel.zeit, Spiel.jahreszeit()))


## Wie viel Meer rundum liegt, wie nah der Fluss ist und wo beides herkommt
func _schau_wasser() -> void:
	var weit := minf(kamera.weite * 0.7, 55.0)
	var meer := 0.0
	var ganz := 0.0
	var mitte := Vector2.ZERO
	var fluss := kamera.ort
	var nah := land.fluss(fluss.x, fluss.y)
	for r in 5:
		var w := 1.0 - r * 0.17
		for i in 16:
			var q := kamera.ort + Vector2.from_angle(TAU * i / 16.0) * weit * (r + 0.4) / 5.0
			ganz += w
			if land.bodenart(q.x, q.y).r > 0.5 and land.hoehe(q.x, q.y) < Land.SPIEGEL:
				meer += w
				mitte += q * w
			elif land.fluss(q.x, q.y) < nah:
				nah = land.fluss(q.x, q.y)
				fluss = q
	_nass.meer = smoothstep(0.0, 0.45, meer / ganz)
	_nass.fluss = 1.0 - smoothstep(0.08, 0.5, land.fluss(kamera.ort.x, kamera.ort.y) / kamera.weite)
	if meer > 0.0:
		_ruecke("meer", mitte / meer)
	_ruecke("fluss", fluss)


func _ruecke(k: String, p: Vector2) -> void:
	var s: AudioStreamPlayer3D = _spieler[k]
	s.position = Vector3(p.x, 0.0, p.y) if luft[k] < 0.01 else s.position.lerp(Vector3(p.x, 0.0, p.y), 0.25)


func _soll_luft() -> Dictionary:
	var q := Spiel.jahreszeit()
	var dunkel := nacht()
	var fern := smoothstep(30.0, 120.0, kamera.weite)
	var sturm := wetter.sturm
	var ruhig := 1.0 - sturm
	return {
		wiese = 1.0 * (1.0 - dunkel) * float(VOEGEL[q]) * ruhig * lerpf(1.0, 0.3, fern),
		nacht = 0.85 * dunkel * float(GRILLEN[q]) * ruhig * lerpf(1.0, 0.35, fern),
		wind_leicht = (0.35 + 0.65 * Spiel.wind_jetzt()) * lerpf(0.55, 1.0, fern) * (1.0 - 0.8 * sturm),
		sturm = 0.9 * sturm,
		regen = 0.8 * sturm * lerpf(1.0, 0.45, fern),
		meer = 0.9 * float(_nass.meer) * lerpf(1.0, 0.45, fern),
		fluss = 0.8 * float(_nass.fluss) * lerpf(1.0, 0.1, fern),
	}


func _stelle_luft(dt: float, da: bool) -> void:
	var soll := _soll_luft() if da else {}
	var leiser := lerpf(1.0, 0.5, kamera.plan) if da else 0.0
	var a := 1.0 - exp(-dt / float(TRAEGE_LUFT[Spiel.tempo if da else 0]))
	var a_nass := 1.0 - exp(-dt / 1.2)
	for k: String in luft:
		var ziel := float(soll.get(k, 0.0)) * leiser
		luft[k] = lerpf(luft[k], ziel, a_nass if k in NASS else a)
		var s: Node = _spieler[k]
		if luft[k] < 0.003 and ziel < 0.003:
			if s.playing:
				s.stop()
			continue
		s.volume_linear = luft[k]
		if not s.playing and Ton.hat(k):
			s.stream = Ton.klang(k)
			s.play(randf() * s.stream.get_length())


## Donner im Sturm, selten eine Glocke am Mittag und ein Schiff am Hafen
func _einzelnes(dt: float) -> void:
	_donner = minf(_donner, 3.0) if wetter.sturm < 0.3 else _donner - dt
	if _donner <= 0.0:
		_donner = randf_range(8.0, 20.0)
		Ton.umgebung("donner", randf_range(0.45, 0.9) * lerpf(1.0, 0.4, kamera.plan))
	_glocke -= dt
	_horn -= dt
	var vorher := _zeit
	_zeit = Spiel.zeit
	if not Spiel.laeuft():
		return
	if _glocke <= 0.0 and Spiel.tempo == 1 and vorher < 12.0 and _zeit >= 12.0:
		var laut := _laut_bei(["dorf", "stadt"])
		if laut > 0.12:
			_glocke = 180.0
			Ton.umgebung("kirchglocke", minf(1.0, laut * 1.5))
	if _horn <= 0.0:
		_horn = 5.0
		var laut := _laut_bei(["hafen"])
		if laut > 0.12:
			_horn = randf_range(120.0, 240.0)
			Ton.umgebung("schiffshorn", minf(1.0, laut * 1.3))


## Wie laut das naechste Bauwerk mit diesem Klang gerade ist
func _laut_bei(klaenge: Array) -> float:
	var l := 0.0
	for e: Dictionary in _wunsch.values():
		if e.klang in klaenge:
			l = maxf(l, e.laut)
	return l
