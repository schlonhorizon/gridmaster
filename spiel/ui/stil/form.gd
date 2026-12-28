class_name Form
extends RefCounted
## Gezeichnete Umrisse: runde Ecken als Punktlisten, damit Flaeche und Linie genau dieselbe Form haben.

const TEILE := 8
## Der gelbe Knopf: oben halb so breit, halb so hoch, und wie weit seine Spitze reicht
const KNOPF := Vector2(33.0, 51.0)
const KNOPF_SEITE := 63.5


## Runde Ecke als quadratische Kurve, wie im Entwurf.
static func bogen(p: PackedVector2Array, a: Vector2, m: Vector2, b: Vector2) -> void:
	for i in range(0, TEILE + 1):
		var t := float(i) / TEILE
		punkt(p, a.lerp(m, t).lerp(m.lerp(b, t), t))


## Doppelte Punkte vertraegt das Fuellen nicht.
static func punkt(p: PackedVector2Array, q: Vector2) -> void:
	if p.is_empty() or p[-1].distance_squared_to(q) > 0.0025:
		p.append(q)


static func kreis(m: Vector2, r: float, von: float = 0.0, bis: float = TAU, n: int = 48) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		p.append(m + Vector2.from_angle(lerpf(von, bis, float(i) / n)) * r)
	return p


## Das Sechseck des Bauen-Knopfs, ringsum um weit groesser. Geschlossen, fuer Linien.
static func knopfrand(m: Vector2, weit: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var h := KNOPF.y + weit
	var dx := (KNOPF_SEITE - KNOPF.x) / KNOPF.y
	var seite := KNOPF_SEITE + Vector2(dx, 1.0).length() * weit
	var oben := seite - h * dx
	var e: Array[Vector2] = [Vector2(oben, -h), Vector2(seite, 0), Vector2(oben, h), Vector2(-oben, h), Vector2(-seite, 0), Vector2(-oben, -h)]
	for i in 7:
		var o := e[i % 6]
		bogen(p, m + o + (e[(i + 5) % 6] - o).limit_length(9.0), m + o, m + o + (e[(i + 1) % 6] - o).limit_length(9.0))
	return p


## Rechteck mit eigenem Radius je Ecke: oben links, oben rechts, unten rechts, unten links.
static func rechteck(r: Rect2, e: Vector4) -> PackedVector2Array:
	var p := PackedVector2Array()
	var a := r.position
	var b := r.end
	_ecke(p, Vector2(a.x + e.x, a.y + e.x), e.x, PI)
	_ecke(p, Vector2(b.x - e.y, a.y + e.y), e.y, PI * 1.5)
	_ecke(p, Vector2(b.x - e.z, b.y - e.z), e.z, 0.0)
	_ecke(p, Vector2(a.x + e.w, b.y - e.w), e.w, PI * 0.5)
	return p


static func _ecke(p: PackedVector2Array, m: Vector2, r: float, von: float) -> void:
	if r <= 0.0:
		punkt(p, m)
		return
	for i in TEILE + 1:
		punkt(p, m + Vector2.from_angle(von + PI * 0.5 * i / TEILE) * r)


## Der Umriss der Leiste, y zeigt nach oben, 0/0 ist unten in der Mitte. m.e ist der Versatz nach innen.
## m: links, rechts (halbe Breiten), hoch, mitte (Hoehe des Knopfs), hl, hr (Fluegel)
static func leiste(m: Dictionary, e: float) -> PackedVector2Array:
	## Abstand zum gelben Sechseck, ueberall gleich
	const LUFT := 18.0
	var r := Werte.RUND_AUSSEN - e
	var b: float = m.hoch - e
	var al: float = m.links - e
	var ar: float = m.rechts - e
	var luft := LUFT - e
	var innen := 104.0 + e
	var cy: float = m.mitte
	var p := PackedVector2Array()
	var kl := minf(18.0, m.hl * 0.5)
	var kr := minf(18.0, m.hr * 0.5)
	var yl: float = b + m.hl
	var yr: float = b + m.hr
	punkt(p, Vector2(-al, -20))
	bogen(p, Vector2(-al, yl - r), Vector2(-al, yl), Vector2(-al + r, yl))
	bogen(p, Vector2(-innen - kl, yl), Vector2(-innen, yl), Vector2(-innen, yl - kl))
	bogen(p, Vector2(-innen, b + kl), Vector2(-innen, b), Vector2(-innen + kl, b))
	## Jede Kante des Knopfs rueckt um luft nach aussen.
	var kante := Vector2(KNOPF_SEITE - KNOPF.x, KNOPF.y)
	var schraeg := kante.length() / kante.y * luft
	var oben := cy + KNOPF.y + luft
	if b < oben - 1.0:
		## x auf der schraegen Kante in Hoehe y
		var bei := func(y: float) -> float: return KNOPF_SEITE + schraeg - (y - cy) * kante.x / kante.y
		var fuss: float = bei.call(maxf(b, cy))
		var ecke: float = bei.call(oben)
		var k := minf(10.0, (oben - b) * 0.4)
		var hin := Vector2(kante.x, -kante.y).normalized()
		bogen(p, Vector2(-fuss - k, b), Vector2(-fuss, b), Vector2(-fuss - hin.x * -k, b - hin.y * k))
		bogen(p, Vector2(-ecke - hin.x * k, oben + hin.y * k), Vector2(-ecke, oben), Vector2(-ecke + k, oben))
		bogen(p, Vector2(ecke - k, oben), Vector2(ecke, oben), Vector2(ecke + hin.x * k, oben + hin.y * k))
		bogen(p, Vector2(fuss - hin.x * k, b - hin.y * k), Vector2(fuss, b), Vector2(fuss + k, b))
	bogen(p, Vector2(innen - kr, b), Vector2(innen, b), Vector2(innen, b + kr))
	bogen(p, Vector2(innen, yr - kr), Vector2(innen, yr), Vector2(innen + kr, yr))
	bogen(p, Vector2(ar - r, yr), Vector2(ar, yr), Vector2(ar, yr - r))
	punkt(p, Vector2(ar, -20))
	return p


## Das Sechseck des Knopfs, y nach unten, 132 breit. unten: Lage der Unterkante (106 oben auf, 112 fuer die Kante).
static func sechseck(unten: float) -> PackedVector2Array:
	var h := (unten - 4.0) * 0.5 + 4.0
	var p := PackedVector2Array()
	bogen(p, Vector2(94, 4), Vector2(99, 4), Vector2(101.5, 8.5))
	bogen(p, Vector2(127, h - 4.0), Vector2(129.5, h), Vector2(127, h + 4.5))
	bogen(p, Vector2(101.5, unten - 4.5), Vector2(99, unten), Vector2(94, unten))
	bogen(p, Vector2(38, unten), Vector2(33, unten), Vector2(30.5, unten - 4.5))
	bogen(p, Vector2(5, h + 4.5), Vector2(2.5, h), Vector2(5, h - 4.0))
	bogen(p, Vector2(30.5, 8.5), Vector2(33, 4), Vector2(38, 4))
	return p


## Gleichmaessiges Sechseck wie der gelbe Knopf, r ist der halbe Durchmesser von Spitze zu Spitze.
static func sechseck_um(m: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 6:
		p.append(m + Vector2.from_angle(PI + TAU * i / 6.0) * r)
	return p
