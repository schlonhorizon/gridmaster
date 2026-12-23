shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "welt.gdshaderinc"
#include "raster.gdshaderinc"

uniform sampler2D hoehen : filter_linear, repeat_disable;
uniform vec4 rahmen;
uniform vec3 flach : source_color = vec3(0.47, 0.75, 0.80);
uniform vec3 tief : source_color = vec3(0.25, 0.53, 0.68);
uniform float spiegel = -0.85;

varying vec3 ort;

float welle(vec2 p, float t) {
	return sin(p.x * 0.55 + t) * sin(p.y * 0.48 - t * 0.8) + 0.5 * sin((p.x + p.y) * 1.1 - t * 1.4);
}

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (ort.xz - rahmen.xy) / rahmen.zw;
	float grund = texture(hoehen, uv).r;
	float tiefe = clamp((spiegel - grund) / 2.4, 0.0, 1.0);
	float t = TIME * 0.9;
	float w = welle(ort.xz, t);
	vec3 f = mix(flach, tief, smoothstep(0.05, 0.9, tiefe));
	f *= 1.0 + 0.035 * step(0.55, w) - 0.02 * step(w, -0.7);
	float saum = smoothstep(0.17, 0.10, tiefe + 0.035 * sin(ort.x * 0.7 + ort.z * 0.9 + t * 1.3));
	f = mix(f, vec3(0.86, 0.94, 0.95), saum * 0.55);
	vec3 l = vec3(0.0);
	float r = 0.32;
	lege_dunst(f, l, r, ort);
	lege_raster(f, l, r, ort);
	vec4 k = texture(eigen_karte, (ort.xz - eigen_rahmen.xy) / eigen_rahmen.zw);
	ALBEDO = f;
	EMISSION = l;
	ROUGHNESS = r;
	SPECULAR = 0.35 * k.r;
	vec3 n = normalize(vec3(cos(ort.x * 0.55 + t) * 0.05, 1.0, cos(ort.z * 0.48 - t) * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
