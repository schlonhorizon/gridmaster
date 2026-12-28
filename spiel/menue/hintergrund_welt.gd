# Lebendige 3D-Hintergrundwelt fuer das Hauptmenue:
# Kamera gleitet ruhig ueber buchtal, Tag und Nacht laufen weich durch.
class_name MenueHintergrundWelt
extends Node3D

var _kamera: Camera3D
var _sonne: DirectionalLight3D
var _zeit: float = 0.0
var _tageszeit: float = 0.35


func _ready() -> void:
	Regeln.lade_karte("buchtal2")
	_baue_licht()
	_baue_gelaende()
	_kamera = Camera3D.new()
	_kamera.fov = 42.0
	_kamera.far = 700.0
	add_child(_kamera)
	_aktualisiere_kamera()


func _baue_licht() -> void:
	_sonne = DirectionalLight3D.new()
	_sonne.shadow_enabled = true
	add_child(_sonne)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _baue_gelaende() -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var schritte: int = 44
	var kf: float = RegelnLand.karten_faktor()
	var min_x: float = -70.0 * kf
	var max_x: float = 95.0 * kf
	var min_z: float = -85.0 * kf
	var max_z: float = 85.0 * kf
	var dx: float = (max_x - min_x) / float(schritte)
	var dz: float = (max_z - min_z) / float(schritte)

	var hoehen: PackedFloat32Array = PackedFloat32Array()
	hoehen.resize((schritte + 1) * (schritte + 1))
	for iz: int in range(schritte + 1):
		var z: float = min_z + float(iz) * dz
		for ix: int in range(schritte + 1):
			var x: float = min_x + float(ix) * dx
			hoehen[iz * (schritte + 1) + ix] = float(Regeln.hoehe(x, z))

	for iz: int in range(schritte):
		var z0: float = min_z + float(iz) * dz
		var z1: float = z0 + dz
		for ix: int in range(schritte):
			var x0: float = min_x + float(ix) * dx
			var x1: float = x0 + dx
			var h00: float = hoehen[iz * (schritte + 1) + ix]
			var h10: float = hoehen[iz * (schritte + 1) + ix + 1]
			var h01: float = hoehen[(iz + 1) * (schritte + 1) + ix]
			var h11: float = hoehen[(iz + 1) * (schritte + 1) + ix + 1]
			var p00: Vector3 = Vector3(x0, h00, z0)
			var p10: Vector3 = Vector3(x1, h10, z0)
			var p01: Vector3 = Vector3(x0, h01, z1)
			var p11: Vector3 = Vector3(x1, h11, z1)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)

	st.generate_normals()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.roughness = 0.9
	mi.material_override = mat
	add_child(mi)


func _process(delta: float) -> void:
	_zeit += delta
	_tageszeit = fposmod(_tageszeit + delta * 0.018, 1.0)
	_aktualisiere_kamera()
	_aktualisiere_sonne()


func _aktualisiere_kamera() -> void:
	var kf: float = RegelnLand.karten_faktor()
	var winkel: float = _zeit * 0.055
	var radius: float = 78.0 * kf
	var ziel: Vector3 = Vector3(14.0 * kf, 2.0, 0.0)
	var pos: Vector3 = Vector3(
		ziel.x + cos(winkel) * radius,
		42.0 * kf + sin(_zeit * 0.08) * 5.0,
		ziel.z + sin(winkel) * radius
	)
	_kamera.position = pos
	_kamera.look_at(ziel, Vector3.UP)


func _aktualisiere_sonne() -> void:
	var sonnen_winkel: float = _tageszeit * TAU
	var hoehe: float = sin(sonnen_winkel)
	_sonne.rotation_degrees = Vector3(clampf(-hoehe * 70.0 - 10.0, -85.0, 25.0), _tageszeit * 360.0, 0.0)
	_sonne.light_energy = clampf(hoehe * 1.4 + 0.35, 0.12, 1.4)
