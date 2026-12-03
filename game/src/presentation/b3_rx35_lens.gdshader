shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// TextureRect keeps the existing square study plate. The glass
	// is circular, with a narrow metal rim outside the readable surface.
	vec2 p = (floor(UV * 96.0) + vec2(0.5)) / 96.0;
	float ring = length(p - vec2(0.5));
	float light = 1.0 - smoothstep(-0.22, 0.36, dot(p - vec2(0.5), vec2(0.72, 0.69)));
	vec3 rim = mix(vec3(0.28, 0.30, 0.25), vec3(0.64, 0.62, 0.51), light);
	vec3 edge = mix(vec3(0.10, 0.12, 0.10), rim,
		step(0.456, ring) * (1.0 - step(0.479, ring)));
	COLOR = vec4(mix(COLOR.rgb, edge, step(0.451, ring)), COLOR.a * (1.0 - step(0.492, ring)));
}
