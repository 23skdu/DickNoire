shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float contrast : hint_range(0.0, 3.0) = 1.4;
uniform float brightness : hint_range(-1.0, 1.0) = -0.05;
uniform float grain_amount : hint_range(0.0, 1.0) = 0.08;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.6;
uniform float moire_strength : hint_range(0.0, 1.0) = 0.05;
uniform vec3 accent_color : source_color = vec3(0.85, 0.1, 0.1);
uniform float accent_strength : hint_range(0.0, 1.0) = 0.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 col = texture(screen_texture, SCREEN_UV).rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	lum = (lum - 0.5) * contrast + 0.5 + brightness;
	lum = clamp(lum, 0.0, 1.0);
	vec3 noir = mix(vec3(0.02), vec3(0.95), lum);

	float m1 = sin(SCREEN_UV.x * 60.0 + SCREEN_UV.y * 42.0) * 0.5 + 0.5;
	float m2 = sin(SCREEN_UV.y * 78.0 - SCREEN_UV.x * 24.0) * 0.5 + 0.5;
	noir = mix(noir, noir * (0.9 + 0.1 * m1 * m2), moire_strength);

	float grain = hash(SCREEN_UV * 1000.0 + vec2(TIME * 12.0)) - 0.5;
	noir += grain * grain_amount;

	vec2 c = SCREEN_UV - 0.5;
	float vig = 1.0 - smoothstep(0.25, 0.85, length(c) * 1.5);
	noir *= mix(1.0, vig, vignette_strength);

	// Single accent colour per case (roadmap R6): hot highlights tint toward it.
	float highlight = smoothstep(0.65, 1.0, lum);
	noir = mix(noir, accent_color, highlight * accent_strength);

	COLOR = vec4(clamp(noir, 0.0, 1.0), 1.0);
}
