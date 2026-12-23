shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D muster : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int art = 0; // 0 Wald/Gras, 1 Fels, 2 Holz
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX; n=NORMAL;}
void fragment(){
	vec3 w=pow(abs(normalize(n)),vec3(4.)); w/=max(dot(w,vec3(1.)),.001);
	vec3 q=p*(art==2?vec3(5.,.85,5.):vec3(4.));
	vec4 t=texture(muster,q.yz)*w.x+texture(muster,q.xz)*w.y+texture(muster,q.xy)*w.z;
	vec3 c=COLOR.rgb;
	float fels=art==1?1.:0.;
	float nadel=art==0?smoothstep(0.,.12,c.g-c.r):0.;
	float moss=smoothstep(.60,.78,t.b)*max(n.y,0.)*fels;
	c*=.75+.48*t.b;
	c=mix(c,vec3(.22,.31,.15),moss*.42);
	if(!OUTPUT_IS_SRGB) {c=pow(c,vec3(2.2));}
	ALBEDO=c;
	ROUGHNESS=.9;
	SPECULAR=.19;
	// Kleiner Beitrag von durchscheinendem Mond-/Kirmeslicht in Nadeln.
	BACKLIGHT=c*nadel*.17;
}
