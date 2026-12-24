shader_type spatial;
render_mode diffuse_lambert;
#include "bau.gdshaderinc"
#include "res://modelle/versorgung.gdshaderinc"
varying float aus;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = zu_linear(COLOR.rgb);
	licht_an = INSTANCE_CUSTOM.x;
	aus = INSTANCE_CUSTOM.z;
	ton = 0.92 + 0.16 * INSTANCE_CUSTOM.y;
}

void fragment() {
	vec3 a;
	vec3 l;
	float r;
	bau_flaeche(COLOR, a, l, r);
	a = versorgungsfarbe(a, 1.0 - aus, 1.0 - step(0.5, COLOR.a));
	ALBEDO = a;
	EMISSION = l;
	ROUGHNESS = r;
	SPECULAR = 0.25;
}
