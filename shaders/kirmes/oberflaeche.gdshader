shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// In Modellmetern projiziert: kein UV-Zwang, auch an beweglichen Teilen kein Wandern.
global uniform float grafik_detail;
uniform vec4 grund : source_color = vec4(.5,.5,.5,1.);
uniform float rauheit = .5;
uniform float metall = 0.;
uniform int art = 0; // 0 Lack, 1 Metall, 2 Holz, 3 Gummi/Leder, 4 Stein/Asphalt
uniform sampler2D koernung : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D holz_farbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D holz_nr : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;

vec4 proj(vec3 q, vec3 w) {
	return texture(koernung,q.yz)*w.x + texture(koernung,q.xz)*w.y + texture(koernung,q.xy)*w.z;
}
void vertex() { p=VERTEX; n=NORMAL; }
void fragment() {
	vec3 w=pow(abs(normalize(n)),vec3(5.)); w/=max(dot(w,vec3(1.)),.001);
	vec3 scale=art==2?vec3(.55,1.8,1.8):vec3(1.5);
	vec4 macro=proj(p*.19,w);
	vec4 detail=proj(p*scale,w);
	vec4 feinkorn=detail;
	if(grafik_detail>0.5){feinkorn=proj(p*scale*4.1,w);}
	float fleck=macro.b*.63+detail.b*.37;
	float kratzer=smoothstep(.72,.86,detail.a*.75+feinkorn.b*.25);
	float kante=1.-smoothstep(.15,.43,abs(n.y));
	float schmutz=smoothstep(.55,.86,macro.b+detail.b*.22)*(.45+.55*kante);
	vec3 base=grund.rgb*(.82+.36*fleck);
	float r=rauheit;
	float m=metall;
	if(art==0) {
		base=mix(base,grund.rgb*.42+vec3(.022,.012,.006),schmutz*.30);
		base=mix(base,vec3(.32,.33,.31),kratzer*.18*(.1+.9*kante));
		r=clamp(rauheit+.22*schmutz+.08*(detail.b-.5),.17,.95);
	} else if(art==1) {
		base*=.74+.43*detail.b;
		base=mix(base,vec3(.115,.070,.041),schmutz*.24);
		r=clamp(rauheit+.32*schmutz,.15,.91);
	} else if(art==2) {
		vec3 q=p*vec3(.35,.8,.8);
		vec3 photo=texture(holz_farbe,q.yz).rgb*w.x+texture(holz_farbe,q.xz).rgb*w.y+texture(holz_farbe,q.xy).rgb*w.z;
		base=mix(base*(.56+.86*detail.b),photo*vec3(1.1,.94,.78),.68);
		r=.77+.18*macro.b;
		if(grafik_detail>.5){
			vec3 nr=texture(holz_nr,q.yz).rgb*w.x+texture(holz_nr,q.xz).rgb*w.y+texture(holz_nr,q.xy).rgb*w.z;
			r=mix(r,nr.b,.70);
		}
	} else if(art==3) {
		base*=.77+.42*feinkorn.b;
		r=max(rauheit,.61)+.13*detail.b;
	} else {
		base*=.64+.65*detail.b;
		r=.87+.1*detail.b;
	}
	ALBEDO=base;
	METALLIC=m;
	ROUGHNESS=r;
	// Vom Bildschirmmaß abhängige Stärke vermeidet Glitzern in der Ferne.
	float nah=(1.-smoothstep(8.,26.,length(VERTEX)))*step(.5,grafik_detail);
	// Bildschirm-Ableitungen springen in 2x2-Bloecken: auf glattem Lack/Metall/Gummi glitzert das.
	if(art!=2 && art!=4){nah=0.;}
	float h=(feinkorn.b-.5)*.045+ (detail.b-.5)*(.11+(art==2?.12:0.));
	vec3 normal_v=normalize(NORMAL);
	vec3 dpdx=dFdx(VERTEX), dpdy=dFdy(VERTEX);
	vec3 du=cross(dpdy,normal_v), dv=cross(normal_v,dpdx);
	float det=dot(dpdx,du);
	vec3 grad=sign(det)*(dFdx(h)*du+dFdy(h)*dv)/max(abs(det),.00001);
	NORMAL=normalize(normal_v-grad*nah*.09);
}
