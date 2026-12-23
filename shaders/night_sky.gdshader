shader_type sky;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;

global uniform float dawn;

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.046, 0.030, 0.020), vec3(0.006, 0.008, 0.016), smoothstep(0.0, 0.42, h));
	c += vec3(0.035, 0.018, 0.007) * pow(max(dot(normalize(vec3(-0.7, 0.05, -0.7)), EYEDIR), 0.0), 6.0);
	vec2 uv = EYEDIR.xz / (h + 0.25);
	float cl = texture(grunge, uv * 0.10 + vec2(TIME * 0.0006, 0.0)).r * 0.65 + texture(grunge, uv * 0.31).r * 0.35;
	c *= mix(1.1, 0.55 + 1.5 * smoothstep(0.38, 0.66, cl), smoothstep(0.02, 0.22, h));
	vec3 e = normalize(vec3(0.75, 0.04, 0.66));
	float s = max(dot(EYEDIR, e), 0.0);
	vec3 d = mix(vec3(0.62, 0.30, 0.16), vec3(0.16, 0.22, 0.40), smoothstep(0.0, 0.55, h));
	d += vec3(0.9, 0.38, 0.12) * pow(s, 9.0) + vec3(1.5, 0.9, 0.5) * pow(s, 240.0);
	d *= 0.62 + 0.75 * smoothstep(0.36, 0.68, cl) * (0.6 + s);
	COLOR = mix(c, d, dawn * dawn);
}