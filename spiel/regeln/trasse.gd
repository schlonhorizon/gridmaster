# Leitungsfuehrung (Umgehung von Gebaeuden mit bis zu 3 Knicken) und Trassenpruefung.
# Reine 64-Bit-float-Geometrie, nur aktiv in Regelwerk 2.
class_name RegelnTrasse
extends RefCounted

const TRASSE_ABSTAND: float = 1.2
const UMGEHUNG_PUFFER: float = 1.4
const KNICK_PUFFER: float = 2.6
const MAX_KNICKE: int = 3


static func punkte_von_leitung(s: Dictionary, l: Dictionary) -> Array:
	var sites: Dictionary = s["sites"]
	var a_id: String = String(l["a"])
	var b_id: String = String(l["b"])
	if not sites.has(a_id) or not sites.has(b_id):
		return []
	var a: Dictionary = sites[a_id]
	var b: Dictionary = sites[b_id]
	var pts: Array = [[float(a["x"]), float(a["z"])]]
	var weg: Variant = l.get("weg", null)
	if weg is Array:
		for p: Variant in weg:
			if p is Array and (p as Array).size() >= 2:
				pts.append([float(p[0]), float(p[1])])
	pts.append([float(b["x"]), float(b["z"])])
	return pts


static func laenge_weg(ax: float, az: float, bx: float, bz: float, weg: Array) -> float:
	var summe: float = 0.0
	var lx: float = ax
	var lz: float = az
	for p: Variant in weg:
		if p is Array and (p as Array).size() >= 2:
			var nx: float = float(p[0])
			var nz: float = float(p[1])
			summe += RegelnLand.hypot(nx - lx, nz - lz)
			lx = nx
			lz = nz
	summe += RegelnLand.hypot(bx - lx, bz - lz)
	return summe


static func punkt_segment_abstand(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
	var dx: float = bx - ax
	var dz: float = bz - az
	var len2: float = dx * dx + dz * dz
	if len2 <= 1e-12:
		return RegelnLand.hypot(px - ax, pz - az)
	var t: float = RegelnLand.clamp64(((px - ax) * dx + (pz - az) * dz) / len2, 0.0, 1.0)
	var cx: float = ax + dx * t
	var cz: float = az + dz * t
	return RegelnLand.hypot(px - cx, pz - cz)


static func _segment_projektion_t(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
	var dx: float = bx - ax
	var dz: float = bz - az
	var len2: float = dx * dx + dz * dz
	if len2 <= 1e-12:
		return 0.0
	return ((px - ax) * dx + (pz - az) * dz) / len2


static func darf_auf_trasse(s: Dictionary, x: float, z: float, r_neu: float, ignorier_ort: String = "") -> String:
	if not RegelnR2.ist_r2(s):
		return ""
	var grenze: float = r_neu + TRASSE_ABSTAND
	var grenze2: float = grenze * grenze
	var sites: Dictionary = s["sites"]
	for l: Dictionary in s["lines"]:
		var la: String = String(l["a"])
		var lb: String = String(l["b"])
		if not ignorier_ort.is_empty() and (la == ignorier_ort or lb == ignorier_ort):
			continue
		if not sites.has(la) or not sites.has(lb):
			continue
		var a: Dictionary = sites[la]
		var b: Dictionary = sites[lb]
		var ax: float = float(a["x"])
		var az: float = float(a["z"])
		var bx: float = float(b["x"])
		var bz: float = float(b["z"])
		var weg: Variant = l.get("weg", null)
		if not (weg is Array) or (weg as Array).is_empty():
			# Schneller AABB-Ausschluss ohne Array-Allokation fuer gerade Leitungen
			if x < minf(ax, bx) - grenze or x > maxf(ax, bx) + grenze or z < minf(az, bz) - grenze or z > maxf(az, bz) + grenze:
				continue
			var dx: float = bx - ax
			var dz: float = bz - az
			var len2: float = dx * dx + dz * dz
			var t: float = clampf(((x - ax) * dx + (z - az) * dz) / len2, 0.0, 1.0) if len2 > 1e-12 else 0.0
			var rx: float = x - (ax + dx * t)
			var rz: float = z - (az + dz * t)
			if rx * rx + rz * rz < grenze2:
				return "grund.auf_leitung"
		else:
			var lx: float = ax
			var lz: float = az
			for p: Variant in weg:
				if p is Array and (p as Array).size() >= 2:
					var nx: float = float(p[0])
					var nz: float = float(p[1])
					if punkt_segment_abstand(x, z, lx, lz, nx, nz) < grenze:
						return "grund.auf_leitung"
					lx = nx
					lz = nz
			if punkt_segment_abstand(x, z, lx, lz, bx, bz) < grenze:
				return "grund.auf_leitung"
	return ""


static func _hindernisse(s: Dictionary, a_id: String, b_id: String) -> Array:
	var erg: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		if id == a_id or id == b_id:
			continue
		var o: Dictionary = sites[id]
		var r_o: float = float(RegelnDaten.ARTEN[o["k"]]["r"])
		erg.append({
			"id": id,
			"x": float(o["x"]),
			"z": float(o["z"]),
			"r": r_o,
		})
	return erg


static func _zaehle_kollisionen(pts: Array, hind: Array) -> int:
	var treffer: int = 0
	for i: int in range(pts.size() - 1):
		var ax: float = float(pts[i][0])
		var az: float = float(pts[i][1])
		var bx: float = float(pts[i + 1][0])
		var bz: float = float(pts[i + 1][1])
		for h: Dictionary in hind:
			var hx: float = float(h["x"])
			var hz: float = float(h["z"])
			var t: float = _segment_projektion_t(hx, hz, ax, az, bx, bz)
			if t <= 0.01 or t >= 0.99:
				continue
			if punkt_segment_abstand(hx, hz, ax, az, bx, bz) < float(h["r"]) + UMGEHUNG_PUFFER:
				treffer += 1
	return treffer


static func _schlimmste_kollision(pts: Array, hind: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_tiefe: float = 0.0
	for i: int in range(pts.size() - 1):
		var ax: float = float(pts[i][0])
		var az: float = float(pts[i][1])
		var bx: float = float(pts[i + 1][0])
		var bz: float = float(pts[i + 1][1])
		for h: Dictionary in hind:
			var hx: float = float(h["x"])
			var hz: float = float(h["z"])
			var t: float = _segment_projektion_t(hx, hz, ax, az, bx, bz)
			if t <= 0.01 or t >= 0.99:
				continue
			var grenze: float = float(h["r"]) + UMGEHUNG_PUFFER
			var d: float = punkt_segment_abstand(hx, hz, ax, az, bx, bz)
			var tiefe: float = grenze - d
			if tiefe > best_tiefe:
				best_tiefe = tiefe
				best = {"seg": i, "h": h}
	return best


static func _gesamte_laenge(pts: Array) -> float:
	var s_len: float = 0.0
	for i: int in range(pts.size() - 1):
		s_len += RegelnLand.hypot(float(pts[i + 1][0]) - float(pts[i][0]), float(pts[i + 1][1]) - float(pts[i][1]))
	return s_len


static func berechne_weg(s: Dictionary, a_id: String, b_id: String) -> Array:
	if not RegelnR2.ist_r2(s):
		return []
	var sites: Dictionary = s["sites"]
	if not sites.has(a_id) or not sites.has(b_id):
		return []
	var a: Dictionary = sites[a_id]
	var b: Dictionary = sites[b_id]
	var ax: float = float(a["x"])
	var az: float = float(a["z"])
	var bx: float = float(b["x"])
	var bz: float = float(b["z"])
	var hind: Array = _hindernisse(s, a_id, b_id)
	var pts: Array = [[ax, az], [bx, bz]]

	for _step: int in range(MAX_KNICKE):
		var koll: Dictionary = _schlimmste_kollision(pts, hind)
		if koll.is_empty():
			break
		var seg_i: int = int(koll["seg"])
		var h: Dictionary = koll["h"]
		var p0: Array = pts[seg_i]
		var p1: Array = pts[seg_i + 1]
		var dx: float = float(p1[0]) - float(p0[0])
		var dz: float = float(p1[1]) - float(p0[1])
		var seg_l: float = RegelnLand.hypot(dx, dz)
		if seg_l <= 1e-6:
			break
		var nx: float = -dz / seg_l
		var nz: float = dx / seg_l
		var abstand: float = float(h["r"]) + KNICK_PUFFER

		var best_pts: Array = []
		var best_koll: int = 1000000
		var best_len: float = 1e18
		for seite: float in [1.0, -1.0]:
			var wx: float = RegelnLand.runde_stellen(float(h["x"]) + nx * abstand * seite, 1)
			var wz: float = RegelnLand.runde_stellen(float(h["z"]) + nz * abstand * seite, 1)
			var cand: Array = pts.duplicate()
			cand.insert(seg_i + 1, [wx, wz])
			var c_koll: int = _zaehle_kollisionen(cand, hind)
			var c_len: float = _gesamte_laenge(cand)
			if c_koll < best_koll or (c_koll == best_koll and c_len < best_len):
				best_koll = c_koll
				best_len = c_len
				best_pts = cand
		if best_pts.is_empty():
			break
		pts = best_pts

	# Unnoetige Zwischenknicke entfernen, falls das Entfernen 0 Kollisionen erzeugt
	var i: int = 1
	while i < pts.size() - 1:
		var ohne: Array = pts.duplicate()
		ohne.remove_at(i)
		if _zaehle_kollisionen(ohne, hind) <= _zaehle_kollisionen(pts, hind):
			pts = ohne
		else:
			i += 1

	if pts.size() <= 2:
		return []
	return pts.slice(1, pts.size() - 1)
