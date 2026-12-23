// Gemeinsames fuer alle Oberflaechen der Welt: Dunst ueber fremdem Land, Schnee, Farben.
global uniform float nacht;
global uniform float schnee;
global uniform float herbst;
global uniform float wind_staerke;
global uniform vec4 dunst : source_color;
global uniform vec4 eigen_rahmen;
global uniform sampler2D eigen_karte : filter_linear, repeat_disable;

vec3 zu_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

// r: gehoert mir, g: ausserhalb aller Felder
void lege_dunst(inout vec3 farbe, inout vec3 leuchten, inout float rauheit, vec3 ort) {
	vec4 k = texture(eigen_karte, (ort.xz - eigen_rahmen.xy) / eigen_rahmen.zw);
	float fremd = 1.0 - k.r;
	float weg = k.g;
	float grau = dot(farbe, vec3(0.32, 0.56, 0.12));
	vec3 blass = mix(farbe, vec3(grau), 0.6) * 0.6;
	farbe = mix(farbe, blass, fremd);
	leuchten = mix(leuchten, dunst.rgb * 0.40, fremd);
	farbe *= 1.0 - weg;
	leuchten = mix(leuchten, dunst.rgb, weg);
	rauheit = mix(rauheit, 1.0, fremd);
}

void lege_schnee(inout vec3 farbe, float oben, float hoehe) {
	float s = schnee * smoothstep(0.35, 0.8, oben) * smoothstep(-0.6, 0.2, hoehe);
	farbe = mix(farbe, vec3(0.83, 0.88, 0.93), s);
}
