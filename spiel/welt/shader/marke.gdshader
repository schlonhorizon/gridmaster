shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform vec4 farbe : source_color = vec4(1.0);
uniform float strich = 0.0;

void fragment() {
	ALBEDO = farbe.rgb;
	float a = 1.0 - smoothstep(0.8, 1.0, abs(UV.x));
	if (strich > 0.0) {
		a *= step(fract(UV.y / strich - TIME * 0.6), 0.6);
	}
	ALPHA = farbe.a * a;
}
