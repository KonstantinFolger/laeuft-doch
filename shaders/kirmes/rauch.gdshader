shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
// Farbe kommt aus dem Lebensalter (INSTANCE_CUSTOM.y), nicht aus COLOR:
// CPUParticles3D liefert mit color_ramp beim Entstehen kurz deckendes Schwarz.
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D verlauf : filter_linear, repeat_disable;
uniform vec3 ton = vec3(1.);
uniform float hindernis_abstand = .27;
uniform float kamera_min = 0.;
uniform float kamera_max = 0.;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec4 farbe;

void vertex() {
	farbe = textureLod(verlauf, vec2(clamp(INSTANCE_CUSTOM.y, 0., 1.), .5), 0.);
	float s = sin(INSTANCE_CUSTOM.x), c = cos(INSTANCE_CUSTOM.x);
	float gr = length(MODEL_MATRIX[0].xyz);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * gr;
	vec3 mitte = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	MODELVIEW_MATRIX = mat4(1.);
	VERTEX = mitte + vec3(q, 0.);
	NORMAL = vec3(0., 0., 1.);
}

void fragment() {
	vec4 t = texture(bild, UV);
	ALBEDO = t.rgb * farbe.rgb * ton;
	float a = t.a * farbe.a;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., textureLod(tiefe, SCREEN_UV, 0.).r, 1.);
	a *= smoothstep(0., hindernis_abstand, VERTEX.z - p.z / p.w);
	if (kamera_max > 0.) a *= smoothstep(kamera_min, kamera_max, length(VERTEX));
	ALPHA = clamp(a, 0., 1.);
}
