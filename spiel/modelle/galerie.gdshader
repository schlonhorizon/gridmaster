shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform bool nacht = false;
uniform bool strom = true;
uniform vec3 fensterlicht : source_color = vec3(1.0, 0.73, 0.37);

void fragment() {
	vec3 farbe = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		farbe = mix(pow((farbe + vec3(0.055)) / 1.055, vec3(2.4)), farbe / 12.92, lessThan(farbe, vec3(0.04045)));
	}
	ALBEDO = farbe;
	if (nacht && strom && COLOR.a < 0.5) {
		EMISSION = fensterlicht * 1.8;
	}
}
