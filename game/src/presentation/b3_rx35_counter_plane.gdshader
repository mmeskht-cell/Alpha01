shader_type canvas_item;
render_mode unshaded;

uniform float gaze : hint_range(0.0, 1.0) = 0.0;
uniform float rise = 0.0;
uniform bool mat_visible = false;

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	// Both views project the same authored counter edge and wood pixels.
	float back_edge = 235.0 - rise;
	float wood_end = mix(316.0, 344.0, gaze);
	float source_y = p.y < wood_end
		? mix(235.0, 316.0, (p.y - back_edge) / (wood_end - back_edge))
		: mix(316.0, 360.0, (p.y - wood_end) / (360.0 - wood_end));
	vec2 wood_uv = (floor(vec2(p.x, source_y)) + vec2(0.5)) / vec2(640.0, 360.0);
	vec4 wood = texture(TEXTURE, wood_uv);
	float corner = max(0.0, min((14.0 - min(p.x, 639.0 - p.x)) * 0.8, 12.0));
	float coverage = step(back_edge + corner, p.y);
	float mat_top = mix(250.0, 122.0, gaze);
	float mat_bottom = mix(298.0, 311.0, gaze);
	float depth = clamp((p.y - mat_top) / (mat_bottom - mat_top), 0.0, 1.0);
	float center = mix(320.0, 295.0, gaze);
	float half_width = mix(mix(96.0, 107.0, depth), mix(220.0, 280.0, depth), gaze);
	float edge = min(min(p.y - mat_top, mat_bottom - p.y), half_width - abs(p.x - center));
	if (mat_visible && edge >= -3.0) {
		vec3 outline = vec3(0.143, 0.16, 0.137);
		vec3 felt = mix(vec3(0.31, 0.34, 0.28), vec3(0.25, 0.28, 0.235), depth);
		vec2 cluster = floor(vec2((p.x + p.y * 0.38) / 11.0, p.y / 4.0));
		float fibers = fract(sin(dot(cluster, vec2(6.91, 27.23))) * 4378.11);
		float lamplight = 1.0 - smoothstep(22.0, 240.0, length((p - vec2(243.0, mat_top + 17.0)) * vec2(1.0, 1.6)));
		felt += vec3(0.028, 0.022, 0.010) * lamplight + vec3(0.010) * floor(fibers * 3.0) / 2.0;
		vec3 surface = edge < 3.0 ? outline : felt;
		wood.rgb = edge < 0.0 ? wood.rgb * 0.74 : surface;
	}
	COLOR = vec4(wood.rgb, coverage * wood.a);
}
