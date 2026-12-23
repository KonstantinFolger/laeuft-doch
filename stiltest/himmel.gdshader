shader_type sky;
#include "res://stiltest/korn.gdshaderinc"

// Kühles Restlicht hinter dem Wald, darüber flache, dunklere Wolkenbänke.
void sky() {
	vec3 ray = EYEDIR;
	float t = clamp(ray.y, 0.0, 1.0);
	vec3 farbe = mix(vec3(.18,.059,.089), vec3(.031,.04,.103), smoothstep(.00,.32,t));
	farbe = mix(farbe, vec3(.003,.007,.029), smoothstep(.24,.83,t));
	vec2 p = ray.xz * vec2(.94, 1.68) / (.13 + t);
	float wolke = .54*rauschen(p) + .27*rauschen(2.46*p+1.6) +
		.13*rauschen(5.58*p) + .06*rauschen(11.98*p);
	float decke = smoothstep(.36, .64, wolke);
	farbe *= mix(1.00, .32, decke);
	farbe += vec3(.055,.016,.018) * (1.-decke) * smoothstep(.30,.48,wolke);
	float winkel = distance(ray, normalize(vec3(.56,.57,-1)));
	farbe += (.008 / (.019 + winkel*winkel*6.)) * vec3(.31,.43,.65) * (1.-decke*.78);
	farbe += (1.-smoothstep(.020,.0228,winkel))*vec3(.56,.68,.87)*(1.-decke*.85);
	COLOR = mix(vec3(.023,.018,.044), farbe, smoothstep(-.24,.015,ray.y));
}
