shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform float staerke = 0.0;
instance uniform vec4 farbe : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	ALBEDO = farbe.rgb;
	ALPHA = staerke * farbe.a * (1.0 - smoothstep(0.55, 1.0, abs(UV.x)));
}
