shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.7, 0.4);
global uniform float power;
uniform float grid = 1.0;
uniform float energy = 0.05;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.8);
	float drift = 0.8 + 0.2 * sin(TIME * 0.4 + UV.x * 12.0 + UV.y * 5.0);
	ALBEDO = color * energy * edge * pow(1.0 - clamp(UV.y * 2.0, 0.0, 1.0), 1.5) * drift * mix(1.0, power, grid);
	ALPHA = 1.0;
}