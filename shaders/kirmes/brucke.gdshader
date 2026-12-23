shader_type spatial;
uniform vec4 grund : source_color;
uniform bool planke = true;
uniform sampler2D muster : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D holz_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D holz_nr : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float grafik_detail;
varying vec3 p;
varying vec3 center;
void vertex(){ p=VERTEX; center=MODEL_MATRIX[3].xyz; }
void fragment(){
	vec2 uv=planke?vec2(p.z*.55,p.x*2.7):vec2(p.x*.45,(p.y+p.z)*2.7);
	vec4 a=texture(muster,uv);
	vec4 b=texture(muster,vec2(uv.x*1.07,uv.y*2.7+a.b*.35));
	float holz=a.b*.61+b.b*.39;
	float ader=smoothstep(.57,.72,holz);
	vec3 c=grund.rgb*(.65+.65*holz-.17*ader);
	float wet=smoothstep(.49,.75,texture(muster,vec2(p.x,p.z)*.36).b);
	if(planke){
		float edge=1.-smoothstep(.006,.026,.242-abs(p.x));
		float nagel=1.-smoothstep(.011,.017,length(vec2(abs(p.x)-.16,abs(p.z)-1.81)));
		c*=1.-edge*.24;
		c=mix(c,vec3(.11,.12,.13),nagel);
	}
	float seed=fract(sin(dot(center.xz,vec2(12.9898,78.233)))*43758.5453);
	vec2 uv_photo=planke?vec2(.045+floor(seed*9.)*.102+p.x*.18,p.z*.36+seed):vec2((p.x+p.z)*.11+seed,p.y*.65);
	vec3 photo=texture(holz_farbe,uv_photo).rgb;
	c=mix(c,photo*vec3(1.0,.88,.74),.74);
	ALBEDO=c*(1.-wet*.17);
	ROUGHNESS=mix(.88,.52,wet);
	if(grafik_detail>0.5){
		vec3 nr=texture(holz_nr,uv_photo).rgb;
		ROUGHNESS=mix(ROUGHNESS,nr.b,.52);
		float fade=1.-smoothstep(8.,26.,length(VERTEX));
		vec3 t=normalize(cross(NORMAL,abs(NORMAL.y)<.98?vec3(0.,1.,0.):vec3(1.,0.,0.)));
		vec3 b=cross(NORMAL,t);
		NORMAL=normalize(NORMAL+(t*(nr.r-.5)+b*(nr.g-.5))*fade*.45);
	}
	SPECULAR=.26;
}
