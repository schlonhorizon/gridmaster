shader_type canvas_item;
uniform sampler2D hintergrund : hint_screen_texture, filter_linear;
uniform int wetter = 0;

float zufall(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (wetter == 3) {
		uv.x += 0.0013 * sin(uv.y * 116.0 + uv.x * 17.0);
	}
	vec3 f = texture(hintergrund, uv).rgb;
	if (wetter == 1 || wetter == 4) {
		bool sturm = wetter == 1;
		vec2 k = uv * (sturm ? vec2(55.0, 13.0) : vec2(33.0, 19.0));
		k.x += k.y * (sturm ? 1.76 : 0.0);
		vec2 p = fract(k) - 0.16 - vec2(zufall(floor(k)), zufall(-floor(k))) * 0.68;
		p *= 0.8 + zufall(floor(k) + 71.0) * 1.5;
		p *= sturm ? vec2(23.0, 4.2) : vec2(15.0);
		f = mix(f * vec3(0.82, 0.93, 1.09), vec3(0.91, 0.95, 1.0), (1.0 - smoothstep(0.12, 1.0, length(p))) * (sturm ? 0.27 : 0.58));
	}
	if (wetter == 2 || wetter == 3) {
		f = mix(f, vec3(1.0, 0.71, 0.35), (wetter == 2 ? 0.14 : 0.26) * (1.1 - uv.y * 0.55));
	}
	vec2 rand = abs(SCREEN_UV * 2.0 - 1.0);
	float maske = 1.0 - (1.0 - smoothstep(0.56, 1.0, rand.x)) * (1.0 - smoothstep(0.52, 1.0, rand.y));
	COLOR = vec4(mix(f, vec3(57.0, 62.0, 67.0) / 255.0, maske), 1.0);
}
