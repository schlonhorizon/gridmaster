shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "welt.gdshaderinc"

uniform float laub = 0.0;
varying vec3 ort;
varying vec3 oben;
varying float ton;

void vertex() {
	vec3 fuss = MODEL_MATRIX[3].xyz;
	float w = wind_staerke * 0.05 * VERTEX.y;
	VERTEX.x += sin(TIME * 1.7 + fuss.x * 0.8 + fuss.z * 0.5) * w * 0.5 + w * 0.4;
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = zu_linear(COLOR.rgb);
	ton = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec3 f = COLOR.rgb;
	float gruen = smoothstep(0.0, 0.05, f.g - f.r);
	f *= 0.88 + 0.24 * ton;
	vec3 bunt = mix(vec3(0.72, 0.24, 0.06), vec3(0.80, 0.48, 0.09), ton);
	f = mix(f, bunt, herbst * laub * gruen * 0.85);
	f = mix(f, vec3(0.36, 0.29, 0.23), schnee * laub * gruen * 0.6);
	lege_schnee(f, oben.y + 0.1, 5.0);
	vec3 l = vec3(0.0);
	float r = 1.0;
	lege_dunst(f, l, r, ort);
	ALBEDO = f;
	EMISSION = l;
	ROUGHNESS = r;
}
