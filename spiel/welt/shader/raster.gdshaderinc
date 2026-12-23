// Bauraster und Kartenansicht, direkt auf Boden und Wasser gezeichnet.
// Je Rasterpunkt ein Bildpunkt in raster_karte: Farbe und Deckkraft. Zeilen sind abwechselnd um eine halbe Zelle versetzt.
global uniform sampler2D raster_karte : filter_nearest, repeat_disable;
global uniform vec4 raster_rahmen;
global uniform vec2 raster_maus;
global uniform float raster_an;
global uniform sampler2D wert_karte : filter_linear, repeat_disable;
global uniform float wert_an;

const float ZELLE = 4.4;
const float ZEILE = 4.4 * 0.8660254;

vec2 raster_mitte(vec2 p, float j, out ivec2 z) {
	float o = mod(j, 2.0) * 0.5;
	float i = floor(p.x / ZELLE - o + 0.5);
	z = ivec2(int(i), int(j));
	return vec2((i + o) * ZELLE, j * ZEILE);
}

float raster_rand(vec2 d) {
	d = abs(d);
	return ZELLE * 0.5 - max(d.x, dot(d, vec2(0.5, 0.8660254)));
}

void lege_raster(inout vec3 farbe, inout vec3 leuchten, inout float rauheit, vec3 ort) {
	if (wert_an > 0.004) {
		vec2 uv = (ort.xz - eigen_rahmen.xy) / eigen_rahmen.zw;
		vec4 w = texture(wert_karte, uv);
		// Wo nichts im Boden liegt, bleibt das Land zu sehen.
		float a = wert_an * (1.0 - texture(eigen_karte, uv).g) * mix(0.55, 1.0, smoothstep(0.0, 0.2, w.a));
		// Feine Linien gleicher Staerke, wie auf einer Wetterkarte
		float s = w.a * 10.0;
		float linie = 1.0 - smoothstep(0.6, 1.6, abs(fract(s + 0.5) - 0.5) / max(fwidth(s), 0.0001));
		// Keine Linie um null herum, sonst faerbt sie das ganze leere Land.
		linie *= smoothstep(0.4, 0.7, s);
		vec3 c = mix(w.rgb, w.rgb * 0.55, linie * 0.7);
		float licht = 0.75 + 0.5 * dot(farbe, vec3(0.32, 0.56, 0.12));
		farbe = mix(farbe, c * licht, a * 0.8);
		leuchten = mix(leuchten, c * mix(0.06, 0.34, nacht), a * 0.8);
		rauheit = mix(rauheit, 1.0, a);
	}
	if (raster_an > 0.004) {
		float j = floor(ort.z / ZEILE);
		ivec2 z;
		ivec2 y;
		vec2 m = raster_mitte(ort.xz, j, z);
		vec2 n = raster_mitte(ort.xz, j + 1.0, y);
		if (distance(ort.xz, n) < distance(ort.xz, m)) {
			m = n;
			z = y;
		}
		ivec2 t = z - ivec2(raster_rahmen.xy);
		if (t.x >= 0 && t.y >= 0 && t.x < int(raster_rahmen.z) && t.y < int(raster_rahmen.w)) {
			vec4 w = texelFetch(raster_karte, t, 0);
			float r = raster_rand(ort.xz - m);
			float weich = max(length(vec2(dFdx(ort.x), dFdy(ort.z))), 0.02);
			float drin = smoothstep(0.13 - weich * 0.5, 0.13 + weich * 0.5, r);
			// Innen ruhiger, zur Kante hin kraeftiger
			float kante = 1.0 - smoothstep(0.2, 0.75, r);
			float nah = mix(1.0, 0.68, smoothstep(12.0, 60.0, distance(m, raster_maus)));
			float a = w.a * raster_an * drin * nah * mix(0.95, 1.5, kante);
			// Heller Rand, damit sich gruene Zellen auch von der Wiese abheben
			vec3 c = mix(zu_linear(w.rgb), vec3(1.0, 0.93, 0.76), kante * 0.6);
			a = clamp(a, 0.0, 0.92);
			farbe = mix(farbe, c, a);
			leuchten = mix(leuchten, c * mix(0.10, 0.42, nacht), a);
			rauheit = mix(rauheit, 1.0, a);
		}
	}
}
