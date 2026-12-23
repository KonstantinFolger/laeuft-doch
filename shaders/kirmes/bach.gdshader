shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wellen : repeat_enable, filter_linear_mipmap;
varying vec2 ort;
void vertex() { ort=VERTEX.xz; }
void fragment() {
	vec2 fluss = ort-vec2(0.,TIME*.67);
	vec4 a=texture(wellen,fluss*vec2(.13,.41));
	vec4 b=texture(wellen,(fluss+vec2(TIME*.11,-TIME*.38))*vec2(.29,.55));
	float schaum=smoothstep(.71,.81,a.b*.7+b.b*.3);
	vec3 blau=mix(vec3(.015,.051,.071),vec3(.025,.107,.116),b.b);
	vec3 n=normalize(vec3(a.r+b.r-1.,2.8,a.g+b.g-1.));
	NORMAL=(VIEW_MATRIX*vec4(n,0.)).xyz;
	vec3 col=mix(blau,vec3(.37,.58,.54),schaum);
	ALBEDO=OUTPUT_IS_SRGB?pow(col,vec3(.4545)):col;
	ROUGHNESS=.23+schaum*.4;
	EMISSION=col*.13;
}
