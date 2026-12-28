shader_type canvas_item;
// Weicher Schatten der Leiste, aus ihren Massen gerechnet. So folgt er jeder Bewegung ohne Verzug.
uniform vec2 groesse;
uniform vec4 masse; // links, rechts, hoch, mitte
uniform vec2 fluegel; // links, rechts
uniform vec4 farbe : source_color;
uniform float weite = 10.0;

float kasten(vec2 p, vec2 a, vec2 b, float r) {
	vec2 q = abs(p - (a + b) * 0.5) - (b - a) * 0.5 + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Der Rand um den Knopf, gleiche Masse wie in Form.leiste: 63.5 breit, oben 33, halb 51 hoch, 18 Abstand
float sechseck(vec2 p) {
	p = abs(p);
	return max(dot(p - vec2(63.5, 0.0), vec2(0.8583, 0.5133)), p.y - 51.0) - 18.0;
}

void fragment() {
	vec2 p = vec2(UV.x * groesse.x - groesse.x * 0.5, (1.0 - UV.y) * groesse.y + 2.0);
	float d = kasten(p, vec2(-masse.x, -60.0), vec2(masse.y, masse.z), 18.0);
	d = min(d, sechseck(vec2(p.x, p.y - masse.w)));
	if (fluegel.x > 0.5) d = min(d, kasten(p, vec2(-masse.x, -60.0), vec2(-104.0, masse.z + fluegel.x), 18.0));
	if (fluegel.y > 0.5) d = min(d, kasten(p, vec2(104.0, -60.0), vec2(masse.y, masse.z + fluegel.y), 18.0));
	float x = d / (weite * 1.414);
	// Naeherung der Glockenkurve
	float a = 0.5 - 0.5 * sign(x) * sqrt(1.0 - exp(-1.2732 * x * x));
	COLOR = vec4(farbe.rgb, farbe.a * a);
}
