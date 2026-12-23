shader_type spatial;
render_mode unshaded;
uniform vec3 farbe : source_color = vec3(1.,.65,.25);
uniform float strahlkraft = 2.;
uniform float tempo = 0.;
uniform bool lauf = true;
uniform bool vertikal = false;
global uniform float power;
varying vec3 position_lokal;
void vertex() { position_lokal = VERTEX; }
void fragment() {
	float winkel = atan(vertikal ? position_lokal.y : position_lokal.z, position_lokal.x);
	float band = .70 + .30*cos(winkel*12. - TIME*(.8+tempo*4.2));
	float leuchten = mix(1.,band,float(lauf));
	ALBEDO = farbe * mix(.055, strahlkraft * leuchten, power);
}
