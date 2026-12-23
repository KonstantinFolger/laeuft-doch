shader_type canvas_item;
// Bodycam: Tonnenverzerrung, Farbsaeume, Sensorrauschen, Vignette, Stoerungen bei Treffern
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float glitch = 0.0;
uniform float barrel = 0.075;
uniform float grain = 0.026;
uniform float strength = 0.16;
uniform float sick = 0.0;
uniform float drunk = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 c = UV - 0.5;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r2 = dot(c * vec2(asp, 1.0), c * vec2(asp, 1.0));
	float k = barrel * strength;
	vec2 uv = 0.5 + c * (1.0 + k * r2) / (1.0 + k * 0.62);
	uv += vec2(sin(TIME * 1.7 + UV.y * 5.0), cos(TIME * 1.3 + UV.x * 4.0)) * 0.012 * (sick + drunk);
	float row = floor(UV.y * 90.0);
	float t = floor(TIME * 24.0);
	uv.x += glitch * 0.014 * (hash(vec2(row, t)) - 0.5) * step(0.72, hash(vec2(row * 0.31, t + 3.0)));
	vec2 ca = c * r2 * (0.0055 + glitch * 0.02) * strength;
	vec3 col = vec3(texture(screen, uv + ca).r, texture(screen, uv).g, texture(screen, uv - ca).b);
	float lum = dot(col, vec3(0.30, 0.59, 0.11));
	col = mix(vec3(lum), col, 1.0 - 0.16 * strength);
	col = mix(col, col * vec3(0.95, 1.02, 0.97) + vec3(0.006, 0.009, 0.010), strength);
	col = mix(col, texture(screen, uv + vec2(0.02 * sin(TIME * 0.9), 0.0)).rgb, drunk * 0.45);
	col = mix(col, vec3(lum) * vec3(0.7, 1.25, 0.35), sick * 0.5);
	vec2 gp = floor(UV / SCREEN_PIXEL_SIZE / 1.6);
	float n = hash(gp + vec2(t * 17.0, t * 31.0)) - 0.5;
	float n2 = hash(floor(gp / 3.0) + vec2(t * 7.0, t * 13.0)) - 0.5;
	col += (n * 0.75 + n2 * 0.5) * (grain + glitch * 0.12) * strength * (1.15 - 0.8 * lum);
	col *= 1.0 - smoothstep(0.16, 0.95, r2) * 0.82 * strength;
	COLOR = vec4(col, 1.0);
}
