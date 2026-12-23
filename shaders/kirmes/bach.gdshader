shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D wellen : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 ort;
varying vec2 rand_uv;
void vertex() { ort=VERTEX.xz; rand_uv=UV; }
void fragment() {
	vec2 fluss = ort-vec2(0.,TIME*.54);
	vec4 a=texture(wellen,fluss*vec2(.21,.42));
	vec4 b=texture(wellen,(fluss+vec2(TIME*.11,-TIME*.38))*vec2(.43,.73));
	float ripple=sin(fluss.y*7.+a.b*7.+sin(fluss.x*3.1)*.65);
	float ufer=smoothstep(.63,1.,abs(rand_uv.x*2.-1.));
	float schaum=smoothstep(.68,.81,a.b*.70+b.b*.30+ufer*.13)*(.53+.47*ufer);
	// Unterbrochener, weich auslaufender Uferschaum: keine weiße harte Kante.
	float edge=abs(rand_uv.x*2.-1.);
	float band=smoothstep(.69,.94,edge)*(1.-smoothstep(.97,1.,edge));
	float foam_rhythm=smoothstep(.42,.72,a.b*.65+b.b*.35);
	schaum=max(schaum,band*foam_rhythm*.72);
	float glint=smoothstep(.81,.985,ripple*.5+.5)*smoothstep(.45,.72,a.b)*.13;
	vec3 water=mix(vec3(.012,.029,.035),vec3(.042,.063,.050),ufer*.87+b.b*.13);
	vec3 n=normalize(vec3((a.r+b.r-1.)*.44,2.2,(a.g+b.g-1.)*.48+ripple*.12));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float fresnel=pow(1.-clamp(dot(normalize(VIEW),NORMAL),0.,1.),4.);
	vec3 col=mix(water,vec3(.20,.29,.34),fresnel*.42);
	col=mix(col,vec3(.40,.48,.42),schaum*.80+glint);
	ALBEDO=OUTPUT_IS_SRGB?pow(col,vec3(.4545)):col;
	ROUGHNESS=mix(.16,.76,schaum);
	METALLIC=.28*(1.-schaum);
	SPECULAR=.58;
	EMISSION=col*.035;
}
