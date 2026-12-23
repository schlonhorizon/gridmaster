// Bauwerke: Vertexfarbe, Fenster haben Alpha 0 und leuchten nachts mit Strom.
#include "welt.gdshaderinc"

varying vec3 ort;
varying vec3 oben;
varying float licht_an;
varying float ton;

void bau_flaeche(vec4 farbe, out vec3 albedo, out vec3 leuchten, out float rauheit) {
	vec3 f = farbe.rgb * ton;
	float fenster = 1.0 - step(0.5, farbe.a);
	f = mix(f, vec3(0.05, 0.08, 0.13), fenster * nacht * 0.8);
	lege_schnee(f, oben.y - 0.12, 5.0);
	leuchten = vec3(1.0, 0.62, 0.24) * 1.9 * fenster * nacht * licht_an;
	rauheit = mix(0.9, 0.35, fenster);
	lege_dunst(f, leuchten, rauheit, ort);
	albedo = f;
}
