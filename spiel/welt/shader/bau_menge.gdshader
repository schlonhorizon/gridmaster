shader_type spatial;
render_mode diffuse_lambert;
#include "bau.gdshaderinc"

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = zu_linear(COLOR.rgb);
	licht_an = INSTANCE_CUSTOM.x;
	ton = 0.92 + 0.16 * INSTANCE_CUSTOM.y;
}

void fragment() {
	vec3 a;
	vec3 l;
	float r;
	bau_flaeche(COLOR, a, l, r);
	ALBEDO = a;
	EMISSION = l;
	ROUGHNESS = r;
	SPECULAR = 0.25;
}
