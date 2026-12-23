shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/kirmes/korn.gdshaderinc"

uniform sampler2D spiegelbild : source_color, filter_linear, repeat_disable;
uniform bool spiegeln = false;
uniform float regen = 0.0;
uniform vec2 mitte;
uniform bool mit_gaesten;
uniform vec4 sohlen[6];
varying vec2 ort;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float kontakt(vec2 p) {
	float wert = 1.;
	if (mit_gaesten) {
		for (int i = 0; i < 6; i++) {
			vec2 ort_am_schuh = p - sohlen[i].xy;
			vec2 vor = sohlen[i].zw;
			float s = dot(ort_am_schuh, vec2(vor.y, -vor.x)) / .109;
			float t = dot(ort_am_schuh, vor) / .173;
			float d = s*s + t*t;
			float kern = smoothstep(.44, 2.85, d);
			float rand = smoothstep(.60, 10.5, d);
			wert = min(wert, .075 + .49*kern + .435*rand);
		}
	}
	return wert;
}

void fragment() {
	vec2 p = ort;
	// Feines Korn ausblenden, sobald es kleiner als ein Bildpunkt wird, sonst flimmert es.
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float kies = mix(rauschen(p * 132.7), .5, smoothstep(.25, .8, px * 132.7));
	float korn = mix(rauschen(p * 32.6), .5, smoothstep(.25, .8, px * 32.6));
	float scholle = rauschen(p * 3.5);
	float mulde = rauschen(p*.79) * .23 + scholle * .1 + .67 * rauschen(p * vec2(.44,.67) + .33);
	float wasser = smoothstep(.535 - .048*regen, .571 - .045*regen, mulde + .05*(korn-.5));
	float feucht = smoothstep(.28,.55,mulde);
	// Die Randzone bleibt rauer als die Mitte der Pfütze.
	vec3 grund = vec3(.043,.047,.061) * (.36 + .55*kies + .42*korn + .35*scholle);
	float abstand = length(p - mitte);
	float sockel = smoothstep(2.30,2.77,abstand);
	grund *= mix(.125,1.,sockel);
	wasser *= sockel;
	float strich = 1.0 - smoothstep(.042,.057,abs(abstand-5.64));
	float abschnitt = fract(atan(p.y-mitte.y,p.x-mitte.x)*28.0/TAU);
	float lack = strich * step(.32,abschnitt) * smoothstep(.32,.47,korn*.33+scholle*.67);
	grund = mix(grund, vec3(.79,.386,.034), lack*.84);
	float abdunklung = kontakt(p);
	ALBEDO = grund * abdunklung * mix(1.,.50,feucht) * mix(1.,.49,wasser);
	ROUGHNESS = mix(mix(.86,.48,feucht), .2, wasser);
	// Wasser spiegelt ueber das Spiegelbild. Direkte Glanzlichter bleiben schwach.
	SPECULAR = mix(.34, spiegeln ? .07 : .3, wasser) * abdunklung;
	vec2 stk = vec2(kies-.5,korn-.5);
	vec2 wellen = (vec2(rauschen(p*vec2(2.6,6.1)),rauschen(p*vec2(3.4,4.7)+.78)) - .5) * (1. - smoothstep(.25,.8,px*6.1));
	vec2 norm = mix(stk*.37, wellen*.010, wasser);
	NORMAL = normalize((VIEW_MATRIX * vec4(norm.x,1.,norm.y,0.)).xyz);
	if (spiegeln) {
		vec2 uv = vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
		// Nur sanfte Wellen verzerren das Spiegelbild, nicht die Kiesel.
		uv += (VIEW_MATRIX * vec4(wellen.x,0.,wellen.y,0.)).xy * vec2(.0036,.0058);
		uv.y += wellen.x*.004;
		vec2 w = vec2(.0009,.0016);
		vec3 spiegel = vec3(0.);
		for (int i = 0; i < 9; i++) {
			vec2 o = vec2(float(i % 3) - 1., float(i / 3) - 1.);
			// Einzelne grelle Punkte kappen, damit sie nicht blitzen.
			spiegel += min(texture(spiegelbild, clamp(uv + o*w,vec2(.001),vec2(.999))).rgb, vec3(1.6)) / 9.;
		}
		float ansicht = clamp(dot(VIEW, NORMAL), 0., 1.);
		float fresnel = .078 + .87 * pow(1.-ansicht, 3.7);
		EMISSION = spiegel * (wasser + feucht*.095) * fresnel * 1.18 * sockel * abdunklung;
	}
}
