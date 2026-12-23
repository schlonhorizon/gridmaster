shader_type spatial;
render_mode diffuse_lambert;
#include "bau.gdshaderinc"
#include "res://modelle/versorgung.gdshaderinc"
instance uniform float strom = 0.0;
instance uniform vec4 faerbung : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float glut = 0.0;
// 1 = am Netz, aber ohne Strom: grau und ohne Licht
instance uniform float aus = 0.0;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = zu_linear(COLOR.rgb);
	licht_an = strom;
	ton = 1.0;
}

void fragment() {
	vec3 a;
	vec3 l;
	float r;
	bau_flaeche(COLOR, a, l, r);
	a = versorgungsfarbe(a, 1.0 - aus, 1.0 - step(0.5, COLOR.a));
	ALBEDO = mix(a, faerbung.rgb, faerbung.a);
	EMISSION = l + mix(COLOR.rgb, faerbung.rgb, faerbung.a) * glut;
	ROUGHNESS = r;
	SPECULAR = 0.25;
}
