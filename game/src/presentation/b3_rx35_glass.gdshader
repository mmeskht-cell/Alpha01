shader_type canvas_item;
render_mode unshaded;

uniform sampler2D panes : filter_nearest, repeat_disable;
uniform bool workshop = false;
uniform bool separate_counter = false;
uniform float light_step = 0.0;
uniform int effect = 0;
uniform vec4 figure_a;
uniform vec4 figure_b;
uniform vec4 figure_c;

float figure(vec2 p, vec4 shape) {
	if (shape.z <= 0.0) {
		return 0.0;
	}
	vec2 q = (p - shape.xy) / vec2(abs(shape.w), shape.z);
	float head = 1.0 - step(1.0, length((q - vec2(0.0, -0.79)) * vec2(2.8, 5.8)));
	float coat = (1.0 - step(1.0, abs(q.x + 0.21 * q.y * sign(shape.w)) + abs(q.y + 0.30)));
	float legs = step(-0.32, q.y) * step(q.y, 0.0) * step(0.12, abs(q.x)) * step(abs(q.x), 0.43);
	return max(head, max(coat, legs));
}

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	vec2 mask_uv = (p + vec2(0.5)) / vec2(640.0, 720.0);
	mask_uv.y += workshop ? 0.5 : 0.0;
	float glass = texture(panes, mask_uv).r;
	vec3 tint = mix(vec3(58.0, 64.0, 68.0), vec3(53.0, 51.0, 49.0), min(light_step, 1.0));
	tint = mix(tint, vec3(37.0, 41.0, 46.0), clamp(light_step - 1.0, 0.0, 1.0)) / 255.0;
	// Retain the authored broad glass stains. The plates contain opaque panes.
	vec3 source = COLOR.rgb;
	vec3 mottled = tint + (source - (workshop ? vec3(0.157, 0.169, 0.184) : vec3(0.227, 0.251, 0.267))) * 0.37;
	float change = 0.0;
	if (effect == 4) {
		vec2 d = (p - figure_a.xy) / max(figure_a.zw, vec2(1.0));
		change = (1.0 - smoothstep(0.0, 1.0, length(d))) * 8.0;
	} else if (effect > 0) {
		change = -max(figure(p, figure_a), max(figure(p, figure_b), figure(p, figure_c))) * 10.0;
	}
	// The front projection alone owns these source rows. Its edge uses
	// the same pixel grid and corner so coverage joins during the whole tilt.
	float corner = max(0.0, min((14.0 - min(p.x, 639.0 - p.x)) * 0.8, 12.0));
	float alpha = separate_counter ? COLOR.a * (1.0 - step(235.0 + corner, p.y)) : COLOR.a;
	COLOR = vec4(mix(source, mottled + vec3(change / 255.0), glass), alpha);
}
