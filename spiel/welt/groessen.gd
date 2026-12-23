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
}


## Wie Modelle.erzeuge, kennt aber auch die groesseren Arten. null, wenn es nichts gibt.
static func erzeuge(k: String, saat: int = 0) -> Node3D:
	if k in Modelle.ORTE:
		return Modelle.erzeuge(k, saat)
	var t: Dictionary = Spiel.arten.get(k, {})
	var form: String = t.get("modell", k)
	var stufe := int(t.get("stufe", 1))
	if stufe < 2 or not PLAN.has(form):
		return Modelle.erzeuge(form, saat)
	var ganz := Node3D.new()
	for p: Array in PLAN[form].get(stufe, PLAN[form][2]):
		var m := Modelle.erzeuge(form, saat)
		var lage := Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])).scaled(Vector3.ONE * float(p[2])), Vector3(p[0], 0, p[1]))
		for c: Node3D in m.get_children():
			m.remove_child(c)
			c.transform = lage * c.transform
			## Gleiche Namen wuerde Godot ersetzen, danach drehte sich kein Rotor mehr.
			c.name = "%s_%d" % [c.name, ganz.get_child_count()]
			ganz.add_child(c)
		m.free()
	return ganz


static func auf_see(k: String) -> bool:
	return str(Spiel.arten.get(k, {}).get("modell", k)) == "off"
