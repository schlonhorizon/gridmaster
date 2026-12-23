shader_type spatial;
render_mode diffuse_lambert;
#include "res://welt/shader/bau.gdshaderinc"
#include "versorgung.gdshaderinc"

uniform bool menge = false;
instance uniform float strom = 0.0;
instance uniform vec4 faerbung : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float glut = 0.0;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = zu_linear(COLOR.rgb);
	licht_an = menge ? INSTANCE_CUSTOM.x : strom;
	ton = menge ? 0.92 + 0.16 * INSTANCE_CUSTOM.y : 1.0;
}

void fragment() {
	vec3 a;
	vec3 l;
	float r;
	bau_flaeche(COLOR, a, l, r);
	a = versorgungsfarbe(a, licht_an, 1.0 - step(0.5, COLOR.a));
	ALBEDO = mix(a, faerbung.rgb, faerbung.a);
	EMISSION = l + mix(COLOR.rgb, faerbung.rgb, faerbung.a) * glut * licht_an;
	ROUGHNESS = r;
	SPECULAR = 0.25;
}
