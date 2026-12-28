class_name Groessen
extends RefCounted
## Modelle fuer die groesseren Kraftwerke. Eigene Modelle gibt es dafuer noch nicht,
## darum stehen die vorhandenen mehrfach oder groesser da. Kommt ein eigenes dazu, gilt das.

## Je Groesse: [x, z, Massstab, Drehung in Grad]
const PLAN := {
	wind = {2: [[-2.1, -1.5, 0.95, 0], [2.0, 1.7, 0.95, 0]], 3: [[-3.1, -2.0, 1.12, 0], [3.0, -1.4, 1.12, 0], [0.1, 3.1, 1.12, 0]]},
	solar = {2: [[-2.55, 0, 0.88, 0], [2.55, 0, 0.88, 0]], 3: [[-2.7, -2.65, 0.92, 0], [2.7, -2.65, 0.92, 0], [-2.7, 2.65, 0.92, 0], [2.7, 2.65, 0.92, 0]]},
	wasser = {2: [[0, 0, 1.3, 0]], 3: [[0, 0, 1.65, 0]]},
	off = {2: [[-3.4, -2.6, 0.85, 0], [3.4, 2.6, 0.85, 0]]},
	bat = {2: [[0, -2.0, 0.88, 0], [0, 2.0, 0.88, 0]], 3: [[-2.5, -1.95, 0.84, 0], [2.5, -1.95, 0.84, 0], [-2.5, 1.95, 0.84, 0], [2.5, 1.95, 0.84, 0]]},
	gas = {2: [[0, 0, 1.24, 0]], 3: [[0, -2.95, 0.98, 0], [0, 2.95, 0.98, 0]]},
	kohle = {2: [[0, 0, 1.3, 0]]},
	braun = {2: [[0, 0, 1.25, 0]]},
	atom = {2: [[0, -4.4, 0.8, 0], [0, 4.4, 0.8, 0]]},
	bio = {2: [[0, 0, 1.28, 0]]},
	geo = {2: [[0, 0, 1.28, 0]]},
	oel = {2: [[0, 0, 1.33, 0]]},
}


## So sieht ein Park im Kleinen aus: [Modell, x, z]
const PARK := {
	windpark = [["windrad", -2.1, -1.3], ["windrad", 2.2, -0.5], ["windrad", -0.1, 2.1]],
	solarpark = [["solarfeld_1", -2.17, -1.88], ["solarfeld_1", 2.17, -1.88], ["solarfeld_1", 0.0, 1.88]],
	seepark = [["seerad", -2.2, -1.4], ["seerad", 2.4, -0.4], ["seeplattform", -0.2, 2.6]],
}


## Was am Anschluss eines Parks steht
static func station(k: String) -> String:
	return "seeplattform" if k == "seepark" else "" if k == "tagebau" else "parkanschluss"


static func ist_staumauer(k: String) -> bool:
	return str(Spiel.arten.get(k, {}).get("modell", k)) == "wasser"


## Unter welchem Namen die Modelle die Anschlussplaetze dieses Orts kennen
static func anschlussform(w: Dictionary) -> String:
	return station(w.k) if w.has("zellen") else str(w.k)


## Modelle am Wasser haben ihre Wasserseite in Richtung +Z.
static func am_wasser(k: String) -> bool:
	return k == "hafen" or k == "kohlehafen" or k.begins_with("wasser")


## Kaikante vor der Mitte und halbe Breite, aus den Modellen gemessen
const KAI := {hafen = {kante = 2.44, halb = 6.34}, kohlehafen = {kante = 3.75, halb = 4.82}}


## Wie Regeln.darf_bauen, dazu zwei Dinge, die man erst in der Landschaft sieht: Grosse Bauwerke lassen dem Fluss
## sein Bett, und was ins Meer gehoert, steht nicht im Fluss. Faellt weg, sobald die Regeln das selbst pruefen.
static func darf_bauen(s: Dictionary, k: String, x: float, z: float) -> String:
	var grund: String = Spiel.R.darf_bauen(s, k, x, z)
	if grund or ist_staumauer(k):
		return grund
	if auf_see(k):
		return "" if im_meer(x, z) else "grund.nur_meer"
	return "grund.zu_nah_fluss" if not KAI.has(k) and Spiel.R.fluss_abstand(x, z) < 4.2 + float(Spiel.arten[k].r) else ""


## Wie Regeln.parkzellen, ein Seepark nur im Meer
static func parkzellen(s: Dictionary, k: String, x: float, z: float, r: float) -> Array:
	var alle: Array = Spiel.R.parkzellen(s, k, x, z, r)
	if auf_see(k):
		for c: Dictionary in alle:
			c.frei = c.frei and im_meer(c.x, c.z)
	return alle


static func im_meer(x: float, z: float) -> bool:
	return float(Spiel.R.gelaende(x, z).M) > 0.4


## Wie ein Ort aussieht. Betriebe haben ein eigenes Feld modell (Molkerei, Papierfabrik), alles andere seine Art.
static func form(w: Dictionary) -> String:
	var m := str(w.get("modell", ""))
	return m if not Orte.STADT.has(w.k) and m != str(w.k) and m in Modelle.ORTE else str(w.k)


## Wie Modelle.erzeuge, kennt aber auch die groesseren Arten. null, wenn es nichts gibt.
static func erzeuge(k: String, saat: int = 0) -> Node3D:
	if PARK.has(k):
		var park := Node3D.new()
		for p: Array in PARK[k]:
			_lege_dazu(park, Modelle.erzeuge(p[0], saat), Transform3D(Basis(), Vector3(p[1], 0, p[2])))
		return park
	if k in Modelle.ORTE:
		return Modelle.erzeuge(k, saat)
	var t: Dictionary = Spiel.arten.get(k, {})
	var form: String = t.get("modell", k)
	var stufe := int(t.get("stufe", 1))
	if stufe > 1 and k in Modelle.arten():
		return Modelle.erzeuge(k, saat)
	if stufe < 2 or not PLAN.has(form):
		return _einfach(form, saat)
	var ganz := Node3D.new()
	for p: Array in PLAN[form].get(stufe, PLAN[form][2]):
		_lege_dazu(ganz, _einfach(form, saat), Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])).scaled(Vector3.ONE * float(p[2])), Vector3(p[0], 0, p[1])))
	return ganz


static func _lege_dazu(ganz: Node3D, m: Node3D, lage: Transform3D) -> void:
	for c: Node3D in m.get_children():
		m.remove_child(c)
		c.transform = lage * c.transform
		## Gleiche Namen wuerde Godot ersetzen, danach drehte sich kein Rotor mehr.
		c.name = "%s_%d" % [c.name, ganz.get_child_count()]
		ganz.add_child(c)
	m.free()


static func _einfach(form: String, saat: int) -> Node3D:
	return Modelle.erzeuge(form, saat) if form in Modelle.arten() else Uebergang.erzeuge(form)


static func auf_see(k: String) -> bool:
	return str(Spiel.arten.get(k, {}).get("modell", k)) in ["off", "bohrinsel", "seepark"]


## Ein Stueck Leitung zum Zeigen: zwei Masten mit Seilen. Gibt es ein eigenes Modell, gilt das.
static func leitung(v: int) -> Node3D:
	var name_: String = Leitungen.EBENE[v]
	if ("leitung_" + name_) in Modelle.arten():
		return Modelle.erzeuge("leitung_" + name_, 1)
	var ganz := Node3D.new()
	var netz := Modelle.netz("mast_" + name_)
	var weit: float = netz.get_aabb().size.y * 0.95
	var dick: float = netz.get_aabb().size.y * 0.013
	for z: float in [-0.5, 0.5]:
		var m := MeshInstance3D.new()
		m.mesh = netz
		m.position.z = z * weit
		ganz.add_child(m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color("#aab4bd"))
	for q: Vector3 in Modelle.SEILPUNKTE["mast_" + name_]:
		for feld: float in [-1.0, 0.0, 1.0]:
			var alt := Vector3.INF
			for i in 9:
				var t := i / 8.0
				## Vorn und hinten laeuft das Seil nur ein Stueck weiter.
				if feld != 0.0 and (t if feld > 0.0 else 1.0 - t) > 0.45:
					alt = Vector3.INF
					continue
				var p := q + Vector3(0, -weit * 0.42 * t * (1.0 - t), (feld - 0.5 + t) * weit)
				if alt != Vector3.INF:
					for d: Vector3 in [Vector3(dick, 0, 0), Vector3(0, dick, 0)]:
						for e: Vector3 in [alt - d, p - d, p + d, alt - d, p + d, alt + d, alt - d, p + d, p - d, alt - d, alt + d, p + d]:
							st.add_vertex(e)
				alt = p
	st.generate_normals()
	var s := MeshInstance3D.new()
	s.mesh = st.commit()
	ganz.add_child(s)
	return ganz
