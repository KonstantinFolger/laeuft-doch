shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/kirmes/korn.gdshaderinc"
// Übergangsmaterial für noch unveränderte Parkgeometrie. Keine gebackene Beleuchtung.
uniform vec3 farbe : source_color = vec3(.1);
uniform float rauheit = .7;
uniform float metall = 0.;
uniform float verschleiss = .08;
uniform float holz = 0.;
varying vec3 ort;
void vertex() { ort = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float n = rauschen(ort.xz*4. + ort.y*vec2(2.4,6.));
	float klein = rauschen(ort.xz*29. + ort.y*vec2(16.1,7.));
	float schaden = smoothstep(.90-verschleiss,.97-verschleiss,n) * verschleiss;
	float maserung = rauschen(vec2(ort.x+ort.z, ort.y*22.)*2.7);
	vec3 alb = farbe * (.88 + .19*n + .11*klein) * mix(1.,.75 + .25*maserung,holz);
	ALBEDO = mix(alb,vec3(.11,.042,.024),schaden);
	ROUGHNESS = clamp(rauheit + .14*(klein-.5),.1,1.);
	METALLIC = metall * (1.-schaden);
}
