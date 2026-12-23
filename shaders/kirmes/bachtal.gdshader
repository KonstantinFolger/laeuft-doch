shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D erde : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stein : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D schotter : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float grafik_detail;
uniform sampler2D gras_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gras_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weg_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weg_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matsch_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matsch_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fels_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fels_nr : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 ort;
varying vec3 oben;
void vertex() { ort = VERTEX; oben = NORMAL; }
vec4 tri(vec3 p,vec3 w){return texture(stein,p.yz)*w.x+texture(stein,p.xz)*w.y+texture(stein,p.xy)*w.z;}
vec3 linear_col(vec3 c){return OUTPUT_IS_SRGB?pow(c,vec3(2.2)):c;}
vec3 photo(sampler2D tex,vec3 q,vec3 w){return texture(tex,q.yz).rgb*w.x+texture(tex,q.xz).rgb*w.y+texture(tex,q.xy).rgb*w.z;}
void fragment() {
	vec2 p = ort.xz;
	vec3 w=pow(abs(normalize(oben)),vec3(4.)); w/=max(dot(w,vec3(1.)),.001);
	vec4 wolke = texture(erde, p*.028);
	vec4 humus = texture(erde, p*.26+wolke.rg*.056);
	vec4 bruch = tri(ort*vec3(.23,.48,.23),w);
	vec4 fein=texture(erde,p*1.67);
	vec3 q=ort*.98;
	vec4 kiesel=texture(schotter,q.yz)*w.x+texture(schotter,q.xz)*w.y+texture(schotter,q.xy)*w.z;
	float nah = 1.-smoothstep(8.,32.,length(VERTEX));
	float struktur = humus.b*.51+wolke.b*.39+fein.b*.10;
	float abriss = smoothstep(.10,.43,1.-oben.y+(bruch.b-.5)*.3);
	float saum = (humus.b-.5)*.81+(wolke.b-.5)*.91;
	float weg = 1.-smoothstep(1.72,2.52,UV.x+saum);
	float pfad = 1.-smoothstep(.59,1.15,UV.y+.5*saum);
	float rille = (1.-smoothstep(.08,.38,abs(UV.x-.79+saum*.15)))*weg;
	float cx=mix(-21.+3.8*sin((p.y+31.)*.112),-17.5+1.1*sin(p.y*.24),smoothstep(-12.,1.,p.y));
	float ufer=(1.-smoothstep(4.,8.,abs(p.x-cx)))*(1.-smoothstep(-.86,-.1,ort.y));
	float matsch = 1.-smoothstep(8.,13.,length(p-vec2(66.,-12.))+saum*4.);
	float senke = 1.-smoothstep(6.,10.,length(p-vec2(33.,-7.))+saum*3.);
	float nass = max(ufer,max(matsch*.88,senke));
	float kies = smoothstep(.48,.73,kiesel.b*.62+humus.b*.38);
	vec3 gras = mix(vec3(.019,.028,.012),vec3(.082,.116,.032),smoothstep(.21,.80,struktur));
	gras=mix(gras,vec3(.078,.050,.020),smoothstep(.59,.82,wolke.b)*.5);
	vec3 lehm = mix(vec3(.064,.037,.021),vec3(.168,.117,.068),struktur);
	vec3 fels = mix(vec3(.030,.035,.038),vec3(.199,.184,.146),bruch.b*.74+kiesel.b*.26);
	fels=mix(fels,vec3(.064,.092,.029),smoothstep(.52,.81,humus.b)*smoothstep(.25,.65,oben.y)*.65);
	vec3 spur=mix(lehm,vec3(.18,.15,.108),kies*.48);
	vec3 grund=mix(gras,fels,abriss);
	grund=mix(grund,mix(spur,vec3(.085,.044,.024),matsch*.78),max(weg,pfad*.88));
	grund=mix(grund,vec3(.064,.048,.025),max(ufer,matsch*.53));
	float pfuetze=smoothstep(.52,.68,nass*(.78-humus.b*.56+rille*.24));
	grund*= (.71+struktur*.6)*(1.-.40*rille)*(.86+.28*fein.b);
	grund=mix(grund,vec3(.022,.035,.036),pfuetze*.74);
	// Fotografische CC0-PBR-Karten, kachelbar; die bestehenden Terrainmasken
	// bestimmen weiter Straßen, nasse Senken und felsige Böschungen.
	vec2 uv=p*.53+wolke.rg*.11;
	vec2 soil_uv=p*.61+wolke.rg*.045;
	vec3 world_rock=ort*vec3(.40,.40,.40);
	vec3 actual=linear_col(texture(gras_farbe,uv).rgb)*vec3(.63,.91,.64);
	vec3 nr=vec3(.5,.5,.91);
	float near_detail=(1.-smoothstep(15.,43.,length(VERTEX)))*step(.5,grafik_detail);
	if(near_detail>0.01){nr=texture(gras_nr,uv).rgb;}
	float road_mix=clamp(max(weg,pfad*.90),0.,1.);
	if(road_mix>.01){
		actual=mix(actual,linear_col(texture(weg_farbe,soil_uv).rgb)*vec3(.90,.77,.62),road_mix);
		if(near_detail>.01){nr=mix(nr,texture(weg_nr,soil_uv).rgb,road_mix);}
	}
	float wet_mix=clamp(max(ufer,max(matsch*.90,senke*.72)),0.,1.);
	if(wet_mix>.01){
		actual=mix(actual,linear_col(texture(matsch_farbe,soil_uv*.81).rgb)*vec3(.88,.81,.70),wet_mix);
		if(near_detail>.01){nr=mix(nr,texture(matsch_nr,soil_uv*.81).rgb,wet_mix);}
	}
	float rock_mix=abriss*(1.-road_mix)*(1.-wet_mix*.52);
	vec3 rock_bump=vec3(0.);
	float rock_rough=.83;
	if(rock_mix>.01){
		actual=mix(actual,linear_col(photo(fels_farbe,world_rock,w))*vec3(.53,.57,.53),rock_mix);
		if(near_detail>.01){
			vec3 nx=texture(fels_nr,world_rock.yz).rgb;
			vec3 ny=texture(fels_nr,world_rock.xz).rgb;
			vec3 nz=texture(fels_nr,world_rock.xy).rgb;
			rock_bump=(vec3(0.,nx.r-.5,nx.g-.5)*w.x+vec3(ny.r-.5,0.,ny.g-.5)*w.y+vec3(nz.r-.5,nz.g-.5,0.)*w.z)*2.;
			rock_rough=nx.b*w.x+ny.b*w.y+nz.b*w.z;
		}
	}
	actual*=.83+.28*wolke.b;
	grund=mix(grund,actual,.78);
	grund=mix(grund,vec3(.022,.035,.036),pfuetze*.63);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(grund,vec3(0.)),vec3(.4545)):grund;
	float rough=mix(nr.b,rock_rough,rock_mix);
	ROUGHNESS=mix(mix(.92,rough,near_detail*.7),.20,pfuetze*.94+.06*nass);
	SPECULAR=mix(.13,.5,pfuetze);
	vec2 drall=mix(fein.rg,kiesel.rg,abriss)-.5;
	vec3 organic=mix(vec3(nr.r-.5,0.,nr.g-.5)*2.,rock_bump,rock_mix);
	vec3 n=normalize(oben+vec3(drall.x,0.,drall.y)*(.18*nah*(1.-pfuetze))+organic*near_detail*.55*(1.-pfuetze));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
