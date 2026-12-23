shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D erde : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stein : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 ort;
varying vec3 oben;

void vertex() {
	ort = VERTEX;
	oben = NORMAL;
}

void fragment() {
	vec2 p = ort.xz;
	vec4 wolke = texture(erde, p*.028);
	vec4 humus = texture(erde, p*.26+wolke.rg*.056);
	vec4 bruch = texture(stein, vec2(dot(p,vec2(.73,.68)), dot(p,vec2(-.68,.73)) + ort.y*.65)*.18);
	float nah = 1.-smoothstep(8.,34.,length(VERTEX));
	float struktur = humus.b*.56+wolke.b*.44;
	float abriss = smoothstep(.12,.43,1.-oben.y+(bruch.b-.5)*.24);
	float saum = (humus.b-.5)*.81+(wolke.b-.5)*.91;
	float weg = 1.-smoothstep(1.72,2.52,UV.x+saum);
	float pfad = 1.-smoothstep(.59,1.15,UV.y+.5*saum);
	float rille = (1.-smoothstep(.08,.38,abs(UV.x-.79+saum*.15)))*weg;
	float ufer = (1.-smoothstep(5.,11.,abs(p.x+21.)))*(1.-smoothstep(-.86,-.1,ort.y));
	float matsch = 1.-smoothstep(8.,13.,length(p-vec2(66.,-12.))+saum*4.);
	float senke = 1.-smoothstep(6.,10.,length(p-vec2(33.,-7.))+saum*3.);
	float nass = max(ufer,max(matsch*.88,senke));
	float kies = smoothstep(.45,.79,bruch.b*.56+wolke.b*.44+humus.a*.13);
	vec3 gras = mix(vec3(.016,.040,.021),vec3(.089,.112,.036),smoothstep(.28,.78,struktur));
	vec3 lehm = mix(vec3(.090,.046,.023),vec3(.212,.142,.077),struktur);
	vec3 fels = mix(vec3(.038,.042,.049),vec3(.184,.168,.126),bruch.b);
	vec3 spur = mix(lehm,vec3(.19,.168,.139),kies*.39);
	vec3 grund = mix(gras, fels, abriss);
	grund = mix(grund,mix(spur,vec3(.104,.051,.021),matsch*.84),max(weg,pfad*.88));
	grund = mix(grund,vec3(.065,.042,.023),max(ufer,matsch*.53));
	float pfuetze = smoothstep(.52,.63,nass*(.78-humus.b*.56+rille*.24));
	grund *= (.74+struktur*.54)*(1.-.44*rille);
	grund = mix(grund,vec3(.043,.079,.088),pfuetze*.8);
	ALBEDO = OUTPUT_IS_SRGB ? pow(grund,vec3(.4545)) : grund;
	ROUGHNESS = mix(.94,.26,pfuetze*.94+.06*nass);
	SPECULAR = mix(.055,.4,pfuetze);
	vec2 drall = mix(humus.rg,bruch.rg,abriss)-.5;
	vec3 n = normalize(oben+vec3(drall.x,0.,drall.y)*(.40*nah*(1.-pfuetze)));
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
