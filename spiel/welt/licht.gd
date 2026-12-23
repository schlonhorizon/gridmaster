class_name Licht
extends Node3D
## Sonne, Himmel und Tageslauf.

const TAG := [[6.0, 19.5], [5.0, 21.0], [7.0, 18.0], [8.3, 16.4]]
const HOCH := [0.85, 1.0, 0.7, 0.45]
const STUFEN := [-0.28, -0.03, 0.16, 0.42]
const DUNST := ["#39496b", "#d9a99a", "#ecd6b8", "#cfe1e4"]
const SONNE := ["#8fa9e6", "#ff9d78", "#ffd09a", "#fff1da"]

var sonne := DirectionalLight3D.new()
var umwelt := WorldEnvironment.new()
var env := Environment.new()
var _schnee := 0.0
var _herbst := 0.0
var _erst := true
var hoehe := 1.0
var nacht := 0.0


func _ready() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	umwelt.environment = env
	add_child(umwelt)
	sonne.shadow_enabled = true
	sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sonne.shadow_blur = 1.4
	sonne.shadow_normal_bias = 1.2
	sonne.light_angular_distance = 0.0
	add_child(sonne)


## Bildqualitaet aus den Optionen
func stelle_ein(bild: Dictionary) -> void:
	var stufe: int = maxi(0, Optionen.QUALITAETEN.find(bild.qualitaet))
	env.ssao_enabled = bild.ssao and stufe > 0
	env.glow_enabled = stufe > 0
	sonne.shadow_enabled = bild.schatten != "aus"
	var gross: int = {"niedrig": 1024, "mittel": 2048, "hoch": 4096}.get(bild.schatten, 1024)
	RenderingServer.directional_shadow_atlas_set_size(gross, true)
	get_viewport().msaa_3d = maxi(0, Optionen.MSAA_WERTE.find(bild.msaa)) as Viewport.MSAA


static func sonnenhoehe(t: float, q: int) -> float:
	var a: float = TAG[q][0]
	var b: float = TAG[q][1]
	var m := (a + b) * 0.5
	if absf(t - m) <= (b - a) * 0.5:
		return cos((t - m) / (b - a) * PI) * float(HOCH[q])
	var weg := minf(minf(absf(t - a), 24.0 - absf(t - a)), minf(absf(t - b), 24.0 - absf(t - b)))
	return -minf(1.0, weg / 2.4) * 0.5


static func rampe(stufen: Array, e: float) -> Color:
	var i := 0
	while i < 2 and e > STUFEN[i + 1]:
		i += 1
	return Color(stufen[i]).lerp(Color(stufen[i + 1]), clampf((e - STUFEN[i]) / (STUFEN[i + 1] - STUFEN[i]), 0.0, 1.0))


func stelle(dt: float, kamera: Spielkamera, sturm: float = 0.0) -> void:
	var q := Spiel.jahreszeit()
	var t := Spiel.zeit
	hoehe = lerpf(sonnenhoehe(t, q), 0.55, kamera.plan)
	nacht = smoothstep(0.32, 0.0, hoehe)
	var dunkel := smoothstep(0.14, -0.12, hoehe)
	var k := 1.0 if _erst else 1.0 - exp(-dt * 1.5)
	_erst = false
	_schnee = lerpf(_schnee, 0.66 if q == 3 else 0.0, k)
	_herbst = lerpf(_herbst, 1.0 if q == 2 else 0.0, k)
	var himmel := rampe(DUNST, hoehe).lerp(Color("#7f8a94").darkened(dunkel * 0.5), sturm * 0.75)
	env.background_color = himmel
	RenderingServer.global_shader_parameter_set("dunst", himmel.srgb_to_linear())
	RenderingServer.global_shader_parameter_set("nacht", nacht)
	RenderingServer.global_shader_parameter_set("schnee", _schnee)
	RenderingServer.global_shader_parameter_set("herbst", _herbst)
	var bogen := (t - 12.0) / 12.0 * 1.15
	var dir := Vector3(sin(bogen) * 1.4, lerpf(0.75 + maxf(0.0, hoehe) * 1.1, 1.5, dunkel), 0.75)
	if dunkel > 0.5:
		dir.x = -0.7
	sonne.look_at_from_position(dir.normalized() * 100.0, Vector3.ZERO)
	sonne.light_color = rampe(SONNE, hoehe)
	sonne.light_energy = lerpf(0.42 + 0.48 * clampf(hoehe * 2.4, 0.0, 1.0), 0.42, dunkel) * (1.0 - sturm * 0.55)
	sonne.directional_shadow_max_distance = kamera.weite * 2.1 + 20.0
	env.ambient_light_color = Color("#e9eef2").lerp(Color("#6f86cf"), dunkel)
	env.ambient_light_energy = lerpf(0.36, 0.38, dunkel) * (1.0 - sturm * 0.12)
