shader_type sky;
#include "res://shaders/kirmes/korn.gdshaderinc"

global uniform float dawn;
uniform bool spielzeit = false;

// Kühles Restlicht hinter dem Wald, darüber flache, dunklere Wolkenbänke.
void sky() {
	vec3 ray = EYEDIR;
	float t = clamp(ray.y, 0.0, 1.0);
	vec3 farbe = mix(vec3(.23,.078,.099), vec3(.042,.054,.127), smoothstep(.00,.32,t));
	farbe = mix(farbe, vec3(.003,.007,.029), smoothstep(.24,.83,t));
	vec2 p = ray.xz * vec2(.94, 1.68) / (.13 + t);
	p += .24*vec2(rauschen(2.1*p), rauschen(3.3*p+2.17));
	float wolke = .43*rauschen(p) + .22*rauschen(2.46*p+1.6)
		+ .15*rauschen(5.58*p) + .105*rauschen(11.98*p)
		+ .060*rauschen(27.30*p) + .035*rauschen(62.1*p);
	float decke = smoothstep(.37, .615, wolke);
	farbe *= mix(1.00, .32, decke);
	farbe += vec3(.055,.016,.018) * (1.-decke) * smoothstep(.30,.48,wolke);
	float winkel = distance(ray, normalize(vec3(.274,.458,-1)));
	farbe += (.012 / (.025 + winkel*winkel*4.)) * vec3(.33,.56,.82) * (1.-decke*.89);
	farbe += (1.-smoothstep(.017,.0188,winkel))*vec3(.90,.93,1.)*(1.-decke*.92);
	if (spielzeit) {
		farbe = mix(farbe, farbe * 1.55 + vec3(.092,.044,.036) * (1.-t), clamp(dawn*dawn,0.,1.));
	}
	COLOR = mix(vec3(.023,.018,.044), farbe, smoothstep(-.24,.015,ray.y));
}
