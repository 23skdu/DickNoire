shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 base_color : source_color = vec4(0.1, 0.1, 0.12, 1.0);
uniform float contrast : hint_range(0.0, 3.0) = 1.6;
uniform float grain_amount : hint_range(0.0, 1.0) = 0.1;
uniform float moire_strength : hint_range(0.0, 1.0) = 0.12;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.7;
uniform float time_scale : hint_range(0.0, 5.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = UV;
	float lum = dot(base_color.rgb, vec3(0.299, 0.587, 0.114));
	lum = (lum - 0.5) * contrast + 0.5;
	lum = clamp(lum, 0.0, 1.0);

	// moiré fringe based on world position
	float m1 = sin(world_pos.x * 4.0 + world_pos.y * 3.0 + TIME * time_scale) * 0.5 + 0.5;
	float m2 = sin(world_pos.z * 5.0 - world_pos.x * 2.0 - TIME * time_scale * 0.7) * 0.5 + 0.5;
	float moire = m1 * m2;

	vec3 noir = mix(vec3(0.02), vec3(0.92), lum);
	noir = mix(noir, noir * (0.8 + 0.2 * moire), moire_strength);

	// grain
	float grain = hash(uv * 800.0 + vec2(TIME * 10.0)) - 0.5;
	noir += grain * grain_amount;

	// vignette
	vec2 c = uv - 0.5;
	float vig = 1.0 - smoothstep(0.2, 0.8, length(c) * 1.4);
	noir *= mix(1.0, vig, vignette_strength);

	ALBEDO = clamp(noir, 0.0, 1.0);
	ALPHA = base_color.a;
}
