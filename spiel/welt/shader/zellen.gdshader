shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

// Bauflaechen der Parks. UV.x: Abstand zum Rand der Zelle in Einheiten.
global uniform vec2 raster_maus;
uniform float da = 1.0;
varying vec3 ort;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float weich = max(fwidth(UV.x), 0.01);
	float drin = smoothstep(0.08, 0.08 + weich, UV.x);
	float kante = 1.0 - smoothstep(0.12, 0.6, UV.x);
	float nah = mix(1.0, 0.72, smoothstep(12.0, 60.0, distance(ort.xz, raster_maus)));
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.93, 0.76), kante * 0.6);
	ALPHA = clamp(COLOR.a * mix(0.95, 1.5, kante) * drin * nah * da, 0.0, 0.92);
}
