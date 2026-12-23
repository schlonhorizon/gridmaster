shader_type spatial;
render_mode diffuse_lambert;
#include "res://welt/shader/bau.gdshaderinc"

instance uniform float strom = 0.0;
instance uniform vec4 faerbung : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float glut = 0.0;
instance uniform float alter : hint_range(0.0, 1.0) = 0.0;
varying vec3 lokal;

void vertex() {
	lokal = VERTEX;
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	COLOR.rgb = zu_linear(COLOR.rgb);
	licht_an = strom;
	ton = 1.0;
}

float korn(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float fleck(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(korn(i), korn(i + vec2(1,0)), t.x),
		mix(korn(i + vec2(0,1)), korn(i + vec2(1,1)), t.x), t.y);
}

void fragment() {
	vec4 farbe = COLOR;
	float jahre = clamp(alter, 0.0, 1.0);
	if (jahre > 0.0 && farbe.a > 0.5) {
		// Lokale Koordinaten halten die Spuren auch auf Rotoren fest.
		vec2 uv = lokal.xz + lokal.y * vec2(0.31, 0.57);
		float wolke = fleck(uv * 1.47);
		float dach = smoothstep(0.52, 0.95, abs(oben.y));
		vec2 streifen = vec2((lokal.x + lokal.z * 0.89) * 5.2, lokal.y * 1.4);
		float lauf = fleck(mix(streifen, uv * 4.7, dach));
		float metall = smoothstep(-0.15, 0.09, farbe.b - farbe.r);
		float grund = 1.0 - smoothstep(0.0, 1.15, lokal.y);
		float blech = (1.0 - grund) * (1.0 - 0.52 * dach) * (1.0 - smoothstep(0.58, 0.94, farbe.r));
		float hell = dot(farbe.rgb, vec3(0.29, 0.59, 0.12));
		vec3 kreide = vec3(hell) * vec3(1.07, 1.01, 0.91) + 0.08;
		farbe.rgb = mix(farbe.rgb, kreide, 0.52 * jahre);
		farbe.rgb *= 1.0 - jahre * (0.27 * grund + 0.43 * smoothstep(0.35, 0.86, wolke));
		float rost = smoothstep(0.81 - 0.26 * jahre, 1.0 - 0.28 * jahre,
			0.53 * wolke + 0.47 * lauf + 0.08 * grund);
		farbe.rgb = mix(farbe.rgb, vec3(0.32, 0.088, 0.028), rost * jahre * blech * (0.32 + 0.68 * metall));
	}
	vec3 a;
	vec3 l;
	float r;
	bau_flaeche(farbe, a, l, r);
	ALBEDO = mix(a, faerbung.rgb, faerbung.a);
	EMISSION = l + mix(COLOR.rgb, faerbung.rgb, faerbung.a) * glut;
	ROUGHNESS = r;
	SPECULAR = 0.25;
}
