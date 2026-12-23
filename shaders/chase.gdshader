shader_type spatial;
render_mode unshaded;
// Lauflicht an Riesenrad und Karussell
uniform float flat_ring = 0.0;
uniform float energy = 1.25;
global uniform float power;
varying vec3 v;

void vertex() {
	v = VERTEX;
}

void fragment() {
	vec2 q = mix(v.xy, v.xz, flat_ring);
	float a = atan(q.y, q.x) / TAU;
	float r = length(q);
	float t = TIME * 0.22;
	float mode = floor(mod(TIME * 0.09, 3.0));
	float k = a * 2.0 - t;
	if (mode > 0.5) { k = r * 0.11 - t * 1.6; }
	if (mode > 1.5) { k = a * 3.0 + r * 0.12 - t; }
	vec3 c = 0.52 + 0.48 * cos(TAU * (fract(k) + vec3(0.0, 0.36, 0.68)));
	c = c * c * c;
	float run = 0.35 + 0.65 * smoothstep(0.15, 0.6, 0.5 + 0.5 * sin((a * 16.0 - TIME * 1.1) * TAU));
	ALBEDO = c * energy * run * mix(0.015, 1.0, power);
}
