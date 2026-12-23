shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec2 maus;
varying vec2 lage;

void vertex() {
	lage = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
}

void fragment() {
	float d = distance(lage, maus);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * mix(1.0, 0.62, smoothstep(12.0, 60.0, d));
}
