shader_type spatial;
// Nasser Asphalt: Lightmap aus Blender + analytische Lampenreflexe in Pfuetzen
render_mode ambient_light_disabled, specular_schlick_ggx;

uniform sampler2D alb_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform float light_range = 4.0;
uniform float gain = 1.9;
uniform vec4 lamps[24];
uniform vec3 lamp_col[24];
uniform sampler2D refl : source_color, filter_linear, repeat_disable;
uniform float refl_on = 0.0;
uniform float rain = 1.0;
global uniform float power;
global uniform float dawn;
uniform int lamp_count = 0;
uniform vec3 sky_col = vec3(0.0060, 0.0056, 0.0060);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 ripple(vec2 p, float t) {
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
	float h2 = fract(h * 57.31);
	f += (vec2(h, h2) - 0.5) * 0.5;
	float a = fract(t * (0.9 + h * 0.6) + h2);
	float d = length(f) + 1e-4;
	float w = sin((d - a * 0.42) * 62.0) * smoothstep(0.07, 0.0, abs(d - a * 0.42)) * (1.0 - a);
	return f / d * w;
}

float line(float d, float w) {
	float aa = fwidth(d) + 0.004;
	return 1.0 - smoothstep(w - aa, w + aa, abs(d));
}

void fragment() {
	vec2 w = wp.xz;
	vec3 a = texture(alb_tex, w * 0.31).rgb;
	vec3 macro = texture(grunge, w * 0.043).rgb;
	float mid = texture(grunge, w * 0.23).r;
	a *= 0.55 + 0.9 * macro.r;
	float pud = smoothstep(0.545, 0.60, macro.r + (mid - 0.5) * 0.16);
	float damp = smoothstep(0.44, 0.58, macro.r + (mid - 0.5) * 0.10);

	// Parkplatz-Markierung im Sueden
	float bay = abs(fract(w.x / 2.7) - 0.5) * 2.7 - 1.35;
	float m = line(bay, 0.055) * step(20.6, w.y) * step(w.y, 26.0) * step(-30.0, w.x) * step(w.x, 30.0);
	m = max(m, line(w.y - 20.6, 0.055) * step(-30.0, w.x) * step(w.x, 30.0));
	m *= smoothstep(0.36, 0.52, mid + (macro.g - 0.5) * 0.4) * 0.8;
	a = mix(a, vec3(0.50, 0.49, 0.45), m);

	vec2 nn = (texture(nrm_tex, w * 0.31).rg * 2.0 - 1.0) * mix(mix(1.0, 0.55, damp), 0.035, pud);
	float near = 1.0 - smoothstep(8.0, 22.0, distance(CAMERA_POSITION_WORLD, wp));
	vec2 rp = (ripple(w * 2.3, TIME) + ripple(w * 3.1 + 7.7, TIME * 1.1)) * rain * near * pud * 0.16;
	vec3 N = normalize(vec3(nn.x + rp.x, 1.0, -nn.y + rp.y));
	float rough = mix(mix(0.80, 0.42, damp), 0.07, pud);
	a *= mix(mix(1.0, 0.62, damp), 0.40, pud);

	vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 spec = vec3(0.0);
	for (int i = 0; i < lamp_count; i++) {
		vec3 L = lamps[i].xyz - wp;
		float d2 = dot(L, L);
		float d = sqrt(d2);
		L /= d;
		vec3 H = normalize(L + V);
		float al = clamp(rough * rough + 0.10 / d, 0.0, 1.0);
		float a2 = al * al;
		float nh = max(dot(N, H), 0.0);
		float q = nh * nh * (a2 - 1.0) + 1.0;
		float F = 0.03 + 0.97 * pow(1.0 - max(dot(V, H), 0.0), 5.0);
		spec += lamp_col[i] * (lamps[i].w * a2 / (3.14159 * q * q) * F * max(dot(N, L), 0.0) / d2);
	}
	float fres = 0.03 + 0.97 * pow(1.0 - max(dot(V, N), 0.0), 5.0);
	spec *= power;
	vec3 mir = sky_col * (1.0 + 30.0 * dawn);
	if (refl_on > 0.5) {
		vec2 ruv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (VIEW_MATRIX * vec4(N.x, 0.0, N.z, 0.0)).xy * vec2(0.35, 0.8);
		mir = texture(refl, clamp(ruv, 0.002, 0.998)).rgb;
	}
	float gloss = mix(damp * 0.16, 1.0, pud);
	spec += mir * (0.05 + 0.95 * pow(1.0 - max(V.y, 0.0), 3.6)) * gloss * 1.15;
	spec += sky_col * fres * 0.3;

	vec3 l = texture(lightmap, UV2).rgb;
	ALBEDO = a;
	ROUGHNESS = max(rough, 0.12);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	float inside = step(-76.2, wp.x) * step(wp.x, -56.0) * step(6.0, wp.z) * step(wp.z, 24.2);
	EMISSION = a * (l * l * light_range * gain * mix(0.035, 1.0, power) + vec3(0.26, 0.26, 0.34) * dawn * dawn * (1.0 - inside)) + min(spec, vec3(2.0));
}