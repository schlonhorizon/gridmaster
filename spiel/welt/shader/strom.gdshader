// Wandernde Lichtpunkte auf den Seilen.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
instance uniform vec4 farbe : source_color = vec4(1.0, 0.76, 0.24, 1.0);
instance uniform float weg = 0.0;
instance uniform float groesse = 0.0;
const float ABSTAND = 7.0;

void vertex() {
	vec3 zu = CAMERA_POSITION_WORLD - VERTEX;
	VERTEX += normalize(cross(NORMAL, zu)) * UV.x * UV2.x * 0.5 + normalize(zu) * 0.2;
}

void fragment() {
	float s = (fract((UV.y - weg) / ABSTAND + UV2.y) - 0.5) * ABSTAND;
	float d = length(vec2(s, UV.x * UV2.x * 0.5)) / max(0.001, UV2.x * 0.5 * groesse);
	float kern = 1.0 - smoothstep(0.42, 0.56, d);
	float hof = 1.0 - smoothstep(0.3, 1.0, d);
	ALBEDO = mix(farbe.rgb * 1.3, vec3(1.0, 0.97, 0.86) * 1.6, kern * 0.55);
	ALPHA = clamp(kern + hof * 0.35, 0.0, 1.0);
}
