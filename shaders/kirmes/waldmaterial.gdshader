shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D muster : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float grafik_detail;
uniform sampler2D fels_farbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fels_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rinde_farbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rinde_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int art = 0; // 0 Wald/Gras, 1 Fels, 2 Holz
varying vec3 p;
varying vec3 n;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){p=VERTEX; n=NORMAL; world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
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
	float bark=(art==2)?1.:((art==0)?smoothstep(.015,.09,COLOR.r-COLOR.g):0.);
	float near_detail=(1.-smoothstep(12.,35.,length(VERTEX)))*step(.5,grafik_detail);
	vec3 photo_color=c;
	vec3 norm=vec3(.5,.5,.9);
	vec3 wn=normalize(world_n);
	vec3 w_world=pow(abs(wn),vec3(4.));w_world/=max(dot(w_world,vec3(1.)),.001);
	vec3 offset=world_p*.65;
	if(art==1){
		photo_color=texture(fels_farbe,offset.yz).rgb*w_world.x+texture(fels_farbe,offset.xz).rgb*w_world.y+texture(fels_farbe,offset.xy).rgb*w_world.z;
		if(near_detail>.01){norm=texture(fels_nr,offset.yz).rgb*w_world.x+texture(fels_nr,offset.xz).rgb*w_world.y+texture(fels_nr,offset.xy).rgb*w_world.z;}
		c=mix(c,photo_color*.72,.76);
	}else if(bark>.15){
		// Rinde läuft am Stamm hoch, mit uneinheitlicher Maserung pro Instanz.
		vec2 bark_uv=vec2(atan(p.z,p.x)/6.283185*1.6,p.y*3.2);
		photo_color=texture(rinde_farbe,bark_uv).rgb;
		if(near_detail>.01){norm=texture(rinde_nr,bark_uv).rgb;}
		c=mix(c,photo_color*.82,bark*.78);
	}
	ALBEDO=c;
	ROUGHNESS=mix(.9,norm.b,near_detail*.7);
	SPECULAR=.19;
	vec3 tangent=normalize(cross(NORMAL,abs(NORMAL.y)<.98?vec3(0.,1.,0.):vec3(1.,0.,0.)));
	vec3 bitangent=normalize(cross(NORMAL,tangent));
	NORMAL=normalize(NORMAL+(tangent*(norm.r-.5)+bitangent*(norm.g-.5))*near_detail*.45);
	BACKLIGHT=c*nadel*.17;
}
