shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "welt.gdshaderinc"
instance uniform vec4 farbe : source_color = vec4(0.25, 0.30, 0.35, 1.0);
// Mindestbreite in Bildpunkten
instance uniform float mindest = 1.25;
// Laenge eines Strichs mit Luecke, 0 = durchgezogen
instance uniform float strich = 0.0;
varying vec3 ort;

void vertex() {
	vec3 zu = CAMERA_POSITION_WORLD - VERTEX;
	float punkt = 2.0 * length(zu) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	VERTEX += normalize(cross(NORMAL, zu)) * UV.x * max(UV2.x, punkt * mindest) * 0.5;
	ort = VERTEX;
}

void fragment() {
	if (strich > 0.0 && fract(UV.y / strich) > 0.58) {
		discard;
	}
	vec3 f = farbe.rgb * mix(1.0, 0.75, nacht);
	vec3 l = vec3(0.0);
	float r = 1.0;
	lege_dunst(f, l, r, ort);
	ALBEDO = f + l;
}
