shader_type sky;
#include "res://shaders/kirmes/korn.gdshaderinc"
global uniform float dawn;
uniform bool spielzeit = false;

// Kühle blaue Nacht, ein silbriger Mond und großflächige Wolken statt schwarzer Leere.
void sky() {
	vec3 ray=EYEDIR;
	float t=clamp(ray.y,0.,1.);
	vec3 farbe=mix(vec3(.135,.095,.15),vec3(.035,.070,.145),smoothstep(.0,.36,t));
	farbe=mix(farbe,vec3(.007,.018,.048),smoothstep(.30,.9,t));
	vec3 moon=normalize(vec3(.274,.458,-1.));
	float winkel=distance(ray,moon);
	float halo=exp(-winkel*6.2);
	float moon_disc=1.-smoothstep(.020,.022,winkel);
	vec2 p=ray.xz*vec2(.91,1.31)/(.16+t);
	p+=.21*vec2(rauschen(2.1*p),rauschen(3.3*p+2.17));
	float wolke=.46*rauschen(p)+.25*rauschen(2.46*p+1.6)+.14*rauschen(5.58*p)+.09*rauschen(11.98*p)+.045*rauschen(27.30*p)+.015*rauschen(62.1*p);
	float decke=smoothstep(.35,.68,wolke);
	float edge=smoothstep(.30,.47,wolke)*(1.-smoothstep(.52,.72,wolke));
	farbe=mix(farbe,vec3(.016,.029,.054)+halo*vec3(.09,.13,.20),decke*.78);
	farbe+=halo*vec3(.068,.095,.145)*(1.-decke*.70);
	farbe+=edge*vec3(.057,.066,.094)*(.25+.75*halo);
	float moon_tex=rauschen(ray.xz*182.+vec2(27.6,4.1));
	farbe+=moon_disc*mix(vec3(.72,.79,.90),vec3(1.0,1.04,1.13),moon_tex)*(1.-decke*.68);
	vec2 stars=ray.xz/(.25+t)*192.;
	float star=smoothstep(.996,1.,zufall(floor(stars)))*(1.-smoothstep(.026,.12,length(fract(stars)-.5)));
	farbe+=vec3(.47,.55,.72)*star*smoothstep(.21,.6,t)*(1.-decke);
	if(spielzeit){farbe=mix(farbe,farbe*1.64+vec3(.105,.056,.031)*(1.-t),clamp(dawn*dawn,0.,1.));}
	COLOR=mix(vec3(.032,.035,.060),farbe,smoothstep(-.24,.015,ray.y));
}
