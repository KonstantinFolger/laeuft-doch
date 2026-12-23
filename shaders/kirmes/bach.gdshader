shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;
uniform sampler2D wellen : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 ort;
varying vec2 rand_uv;
void vertex() { ort=VERTEX.xz; rand_uv=UV; }
void fragment() {
	vec2 fluss = ort-vec2(0.,TIME*.54);
	vec4 a=texture(wellen,fluss*vec2(.21,.42));
	vec4 b=texture(wellen,(fluss+vec2(TIME*.11,-TIME*.38))*vec2(.43,.73));
	float ripple=sin(fluss.y*7.+a.b*7.+sin(fluss.x*3.1)*.65);
	// Clear shallow water at the irregular edge; sparse foam only at breaks.
	float edge=abs(rand_uv.x*2.-1.);
	float ufer=smoothstep(.72,1.,edge);
	float band=smoothstep(.91,.966,edge)*(1.-smoothstep(.979,1.,edge));
	float rocks=smoothstep(.57,.76,texture(wellen,vec2(ort.x*.14,ort.y*.43)).b);
	float broken=smoothstep(.63,.84,a.b*.65+b.b*.35);
	float schaum=band*rocks*broken*.36;
	float glint=smoothstep(.89,.99,ripple*.5+.5)*smoothstep(.53,.82,a.b)*.045;
	vec3 water=mix(vec3(.012,.029,.035),vec3(.033,.050,.037),ufer*.87+b.b*.13);
	vec3 n=normalize(vec3((a.r+b.r-1.)*.44,2.2,(a.g+b.g-1.)*.48+ripple*.12));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float fresnel=pow(1.-clamp(dot(normalize(VIEW),NORMAL),0.,1.),4.);
	vec3 col=mix(water,vec3(.20,.29,.34),fresnel*.42);
	col=mix(col,vec3(.28,.35,.30),schaum+glint);
	ALBEDO=OUTPUT_IS_SRGB?pow(col,vec3(.4545)):col;
	ROUGHNESS=mix(.24,.56,schaum);
	METALLIC=.28*(1.-schaum);
	SPECULAR=.42;
	ALPHA=mix(.97,.18,smoothstep(.87,1.,edge))+schaum*.06;
	EMISSION=col*.035;
}
