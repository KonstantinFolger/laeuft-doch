shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/kirmes/korn.gdshaderinc"

uniform vec3 grund : source_color;
uniform bool blumen = false;
varying vec3 ort;

void vertex() {
	ort = VERTEX;
}

void fragment() {
	vec2 uv = vec2(ort.x + .21*ort.z, ort.y - .19*ort.z);
	vec2 faden = uv * 160.;
	float nah = 1.-smoothstep(.18,.63,length(fwidth(faden)));
	float gewebe = (.5+.5*cos(faden.x*TAU)*cos(faden.y*TAU))*nah;
	vec3 farbe = grund;
	if (blumen) {
		// Selbst gezeichnete, unregelmäßig versetzte Hibiskusblüten.
		vec2 kachel = uv * 7.;
		kachel.x += .52 * mod(floor(kachel.y), 2.);
		float zufallston = zufall(floor(kachel));
		vec2 punkt = fract(kachel) - .5 + vec2(.11,.15)*(zufallston-.5);
		float v = atan(punkt.y,punkt.x) + 8.5*zufallston;
		float r = length(punkt);
		float blatt = .191 + .064*cos(5.*v);
		float kraut = 1.-smoothstep(blatt-.014,blatt+.014,r);
		farbe = mix(farbe, mix(vec3(1.,.165,.043), vec3(.99,.74,.211),step(.46,zufallston)), kraut);
		farbe = mix(farbe, vec3(1.,.89,.51), 1.-smoothstep(.049,.064,r));
	}
	ALBEDO = farbe * (1.-.081*gewebe);
	ROUGHNESS = .87+.08*gewebe;
	RIM = .12;
	RIM_TINT = .81;
}
