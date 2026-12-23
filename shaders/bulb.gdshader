shader_type spatial;
render_mode unshaded;
uniform vec3 color : source_color = vec3(1.0, 0.6, 0.25);
uniform float energy = 2.0;
uniform float flicker = 0.3;
global uniform float power;
varying float ph;

void vertex() {
	vec3 c = floor((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 1.7);
	ph = fract(sin(dot(c, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

void fragment() {
	float slow = 0.5 + 0.5 * sin(TIME * (1.5 + ph * 5.0) + ph * 40.0);
	float bad = step(0.86, ph) * step(0.45, fract(sin(floor(TIME * 13.0) * 7.13 + ph * 91.0) * 437.5));
	ALBEDO = color * energy * (1.0 - flicker * slow * 0.5) * (1.0 - bad * flicker * 2.6) * mix(0.015, 1.0, power);
}