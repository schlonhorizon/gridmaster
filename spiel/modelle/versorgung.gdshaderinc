// In linearem Farbraum nach Schnee anwenden, damit auch helle Dächer reagieren.
vec3 versorgungsfarbe(vec3 farbe, float stromwert, float fensteranteil) {
	float grau = dot(farbe, vec3(0.30, 0.59, 0.11));
	vec3 kalt = mix(vec3(grau), farbe, 0.24) * vec3(0.22, 0.29, 0.39);
	kalt = mix(kalt, vec3(0.006, 0.011, 0.018), fensteranteil);
	return mix(kalt, farbe, smoothstep(0.0, 0.96, stromwert));
}
