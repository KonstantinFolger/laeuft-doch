shader_type spatial;
#include "res://shaders/kirmes/korn.gdshaderinc"
uniform vec3 grund : source_color;
uniform float rauheit = .6;
varying vec3 ort;

void vertex() {
	ort = VERTEX;
}

void fragment() {
	vec2 brett = vec2(ort.x+ort.z, ort.y+.33*ort.z);
	vec2 uv = vec2(brett.x,brett.y*14.0);
	float maserung = rauschen(uv*vec2(.72,.3));
	float ader = rauschen(vec2(.7*uv.x,8.*uv.y+maserung*4.));
	ALBEDO = grund * (.71 + .37*maserung + .23*ader);
	ROUGHNESS = clamp(rauheit + (ader-.5)*.11,.15,.9);
}
