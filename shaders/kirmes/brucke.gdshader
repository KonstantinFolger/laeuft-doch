shader_type spatial;
uniform vec4 grund : source_color;
uniform bool planke = true;
uniform sampler2D muster : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
void vertex(){ p=VERTEX; }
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
	ALBEDO=c*(1.-wet*.17);
	ROUGHNESS=mix(.88,.52,wet);
	SPECULAR=.26;
}
