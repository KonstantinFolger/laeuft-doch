// Kleinteiliges Korn ohne Bildtextur.
float zufall(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float rauschen(vec2 p) {
	vec2 s = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float r0 = mix(zufall(s), zufall(s + vec2(1,0)), t.x);
	float r1 = mix(zufall(s + vec2(0,1)), zufall(s + vec2(1,1)), t.x);
	return mix(r0, r1, t.y);
}
