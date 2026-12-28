shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "welt.gdshaderinc"
// Stuetzmauern. Das Gras obendrauf nimmt die Farbe des Bodens darunter an (INSTANCE_CUSTOM) und ist nur ein schmaler Streifen.
const vec3 GRAS = vec3(0.439, 0.565, 0.314);
const float VORN = 0.75;

varying vec3 ort;
varying vec3 oben;
varying float gras;

void vertex() {
	VERTEX.z = min(VERTEX.z, VORN - (VORN - VERTEX.z) * 0.3);
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	gras = 1.0 - step(0.02, distance(COLOR.rgb, GRAS));
	COLOR.rgb = zu_linear(mix(COLOR.rgb, INSTANCE_CUSTOM.rgb, gras));
}

void fragment() {
	vec3 f = COLOR.rgb;
	float g = max(0.0, f.g - max(f.r, f.b));
	f = mix(f, f * vec3(1.35, 0.94, 0.62), herbst * 0.6 * smoothstep(0.0, 0.12, g));
	lege_schnee(f, oben.y, ort.y);
	vec3 l = vec3(0.0);
	float r = 1.0;
	lege_dunst(f, l, r, ort);
	ALBEDO = f;
	EMISSION = l;
	ROUGHNESS = r;
}
