shader_type spatial;
// Statische Teile: Licht steckt vorberechnet in den Vertexfarben (sqrt-kodiert)
render_mode ambient_light_disabled, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(0.5);
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float rust = 0.2;
uniform float uv_scale = 0.6;
uniform float rough = 0.55;
uniform float metal = 0.0;
uniform float detail_amount = 0.0;
uniform float light_range = 4.0;
uniform float gain = 1.9;
global uniform float power;
global uniform float dawn;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 g = texture(grunge, uv).rgb;
	float big = texture(grunge, uv * 0.21).r;
	float mask = g.r * 0.6 + big * 0.4 + (g.b - 0.5) * 0.35;
	float r = smoothstep(1.0 - rust - 0.07, 1.0 - rust + 0.05, mask + 0.18) * step(0.001, rust);
	vec3 paint = tint * (0.70 + 0.6 * g.g);
	paint = mix(paint, paint * texture(detail, uv).rgb * 3.0, detail_amount);
	vec3 rusty = mix(vec3(0.045, 0.016, 0.007), vec3(0.135, 0.046, 0.014), smoothstep(0.25, 0.75, g.g));
	vec3 alb = mix(paint, rusty, r) * (0.62 + 0.38 * smoothstep(0.30, 0.55, big));
	ALBEDO = alb;
	ROUGHNESS = clamp(mix(rough, 0.92, r) + (g.g - 0.5) * 0.35, 0.12, 1.0);
	METALLIC = metal * (1.0 - r);
	NORMAL_MAP = texture(nrm, uv).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	vec3 l = COLOR.rgb;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float inside = step(-76.2, wp.x) * step(wp.x, -56.0) * step(6.0, wp.z) * step(wp.z, 24.2) * step(wp.y, 4.25);
	vec3 sky = mix(vec3(0.30, 0.17, 0.12), vec3(0.24, 0.30, 0.46), up * 0.5 + 0.5) * dawn * dawn * (1.0 - inside);
	EMISSION = alb * (l * l * light_range * gain * mix(0.035, 1.0, power) + sky);
}