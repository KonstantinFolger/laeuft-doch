shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float dawn;
varying float pulse;
varying float dist;
void vertex(){
	vec3 world=MODEL_MATRIX[3].xyz;
	float seed=dot(world.xz,vec2(1.73,.86));
	world+=vec3(sin(TIME*.63+seed)*.27, sin(TIME*.78+seed*3.)*.14, cos(TIME*.52+seed*1.6)*.31);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*.19,0.),vec4(INV_VIEW_MATRIX[1].xyz*.19,0.),vec4(INV_VIEW_MATRIX[2].xyz*.19,0.),vec4(world,1.));
	pulse=smoothstep(.22,.85,sin(TIME*.89+seed*2.7)*.5+.5);
	dist=distance(world,CAMERA_POSITION_WORLD);
}
void fragment(){
	float r=length(UV-.5)*2.;
	float core=exp(-r*r*35.);
	float halo=exp(-r*r*9.)*.35;
	float fade=smoothstep(.75,1.8,dist)*(1.-smoothstep(17.,27.,dist))*(1.-dawn);
	ALBEDO=vec3(.69,1.,.28)*(core+halo)*pulse*fade*1.8;
	ALPHA=1.-smoothstep(.85,1.,r);
}
