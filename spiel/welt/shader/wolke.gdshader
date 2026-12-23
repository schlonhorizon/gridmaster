shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_always;
uniform float deckung = 0.0;
uniform float sturm = 0.0;
instance uniform float sicht = 1.0;
global uniform float nacht;

void fragment() {
	ALBEDO = mix(vec3(0.95), vec3(0.30, 0.33, 0.38), sturm);
	EMISSION = mix(vec3(0.20, 0.23, 0.26), vec3(0.02, 0.03, 0.06), nacht) * (1.0 - sturm * 0.7);
	ALPHA = deckung * sicht;
}
