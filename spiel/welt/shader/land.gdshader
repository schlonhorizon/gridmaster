shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "welt.gdshaderinc"
#include "raster.gdshaderinc"

varying vec3 ort;
varying vec3 oben;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	oben = NORMAL;
	COLOR.rgb = zu_linear(COLOR.rgb);
}

void fragment() {
	vec3 f = COLOR.rgb;
	float g = max(0.0, f.g - max(f.r, f.b));
	f = mix(f, f * vec3(1.35, 0.94, 0.62), herbst * 0.6 * smoothstep(0.0, 0.12, g));
	lege_schnee(f, oben.y, ort.y);
	vec3 l = vec3(0.0);
	float r = 1.0;
	lege_dunst(f, l, r, ort);
	lege_raster(f, l, r, ort);
	ALBEDO = f;
	EMISSION = l;
	ROUGHNESS = r;
}
