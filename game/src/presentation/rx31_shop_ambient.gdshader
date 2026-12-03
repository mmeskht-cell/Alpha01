shader_type canvas_item;
render_mode unshaded;
// Presentation only: the authored rear plate is retained; characters, desk,
// article, clue surfaces and reading controls never inherit this material.
uniform bool after_hours = false;
float inside_rect(vec2 p, vec4 b) {
	return step(b.x,p.x)*step(b.y,p.y)*(1.0-step(b.z,p.x))*(1.0-step(b.w,p.y));
}
float grain(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
void fragment() {
	vec4 source = COLOR;
	vec2 p = floor(UV*vec2(640.0,360.0));
	float lamp = 1.0-smoothstep(32.0,186.0,length((p-vec2(518.0,78.0))*vec2(1.0,0.86)));
	float fill = 1.0-smoothstep(48.0,245.0,length((p-vec2(326.0,178.0))*vec2(0.85,1.0)));
	float level = (after_hours ? 0.44 : 0.54)+0.25*lamp+0.12*fill;
	vec3 room = source.rgb*vec3(level*0.96,level,level*1.04);
	// Restrict frosted glass to the existing panes, leaving the timber and
	// mullions intact. No underlying exterior detail survives inside the mask.
	float upper = inside_rect(p,vec4(25.0,4.0,51.0,77.0))*step(p.y,60.0+p.x*0.12);
	upper = max(upper,inside_rect(p,vec4(57.0,9.0,94.0,80.0))*step(p.y,66.0+p.x*0.12));
	upper = max(upper,inside_rect(p,vec4(101.0,17.0,136.0,83.0))*step(p.y,66.0+p.x*0.12));
	upper = max(upper,inside_rect(p,vec4(145.0,25.0,177.0,86.0))*step(p.y,65.0+p.x*0.12));
	float door = inside_rect(p,vec4(36.0,109.0,103.0,208.0));
	float glass = max(upper,door);
	float frost = floor(grain(floor(p/5.0))*4.0)/4.0;
	float cloudy = floor(grain(floor(p/17.0))*3.0)/3.0;
	float illumination = after_hours ? 0.72 : 1.0;
	vec3 opaque = (vec3(0.19,0.235,0.27)+vec3(0.055,0.065,0.075)*(frost+cloudy))*illumination;
	COLOR = vec4(mix(room,opaque,glass),source.a);
}
