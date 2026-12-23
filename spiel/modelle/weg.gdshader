shader_type spatial;
#include "res://welt/shader/welt.gdshaderinc"
varying vec3 ort;
varying float oben;

void vertex() {
	vec2 uv = clamp(VERTEX.xz / 8.0 + 0.5, 0.0, 1.0);
	VERTEX.y += mix(mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, uv.x),
		mix(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, uv.x), uv.y);
	oben = (MODEL_NORMAL_MATRIX * NORMAL).y;
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	COLOR.rgb = zu_linear(COLOR.rgb);
}

void fragment() {
	vec3 f = COLOR.rgb;
	vec3 l = vec3(0.0);
	float r = 0.94;
	lege_schnee(f, oben, 5.0);
	lege_dunst(f, l, r, ort);
	ALBEDO = f;
	EMISSION = l;
	ROUGHNESS = r;
}
